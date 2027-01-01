# Copyright 2026 Han Li and contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""Install and select JDKs with mise and the Java plugin from this checkout."""

import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

from detect_mise import isolated_environment


def exercise(work):
    repo = Path(__file__).resolve().parents[1]
    env, data = isolated_environment(work / "home", os.name == "nt", os.environ)
    env.update(MISE_IDIOMATIC_VERSION_FILE_ENABLE_TOOLS="java",
               MISE_TRUSTED_CONFIG_PATHS=str(work), MISE_NOT_FOUND_AUTO_INSTALL="0")

    def mise(*args, combined=False):
        result = subprocess.run(["mise", *args], cwd=work, env=env, text=True,
                                encoding="utf-8", errors="replace", stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT if combined else None)
        if result.returncode:
            print(result.stdout, flush=True)
            result.check_returncode()
        return result.stdout.strip()

    mise("plugins", "link", "java", str(repo))
    backend = mise("tool", "java", "--backend")
    if backend != "vfox:java":
        raise RuntimeError(f"Expected the linked vfox:java plugin, got {backend}")

    # Temurin 8 has no macOS arm64 build. Install two different majors so
    # selecting whichever happens to be first on PATH cannot pass both checks.
    other = "17" if sys.platform == "darwin" else "8"
    mise("install", "java@21-tem", f"java@{other}-tem")
    for major in ("21", other):
        spec = f"java@{major}-tem"
        root = data / "installs" / "java" / f"{major}-tem"
        home = json.loads(mise("env", "--json", spec)).get("JAVA_HOME")
        if not home or not root.samefile(home):
            raise RuntimeError(f"{spec}: expected JAVA_HOME={root}, got {home}")
        release = r"1\.8" if major == "8" else major
        for cmd, prefix in (("java", 'openjdk version "'), ("javac", "javac ")):
            output = mise("exec", spec, "--", cmd, "-version", combined=True)
            print(output, flush=True)
            if not re.search(r"^" + prefix + release + r'(?:[."]|$)', output, re.M):
                raise RuntimeError(f"{spec}: unexpected {cmd} release")

    rc = work / ".sdkmanrc"
    rc.write_text("java=21-tem\n", encoding="utf-8")
    current = json.loads(mise("ls", "--current", "java", "--json"))
    if not any(v["version"] == "21-tem" and v["installed"] and v["active"]
               and rc.samefile(v["source"]["path"]) for v in current):
        raise RuntimeError(f"Expected .sdkmanrc to select 21-tem, got {current}")
    java = Path(mise("which", "java"))
    expected = data / "installs" / "java" / "21-tem" / "bin" / ("java.exe" if os.name == "nt" else "java")
    if not java.samefile(expected):
        raise RuntimeError(f"Expected {expected}, got {java}")


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="backslashreplace")
    with tempfile.TemporaryDirectory(prefix="mise-plugin-", dir=os.getenv("RUNNER_TEMP")) as tmp:
        exercise(Path(tmp).resolve())
