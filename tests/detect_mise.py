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

"""Exercise mise's core Java backend and the vfox plugin from this checkout."""

import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile


def check_link(output, version, expected):
    prefix = f"Linked java@{version} -> "
    for line in output.splitlines():
        # Do not resolve the reported path: a moving alias resolves to the
        # right JDK today but points to a different build after a mise update.
        if line.startswith(prefix) and Path(line[len(prefix):]) == expected:
            return
    raise RuntimeError(f"Expected {prefix}{expected}\n{output}")


# Keep the JDK selection reproducible. The host's hard-coded system roots
# can contain the same build, and the plugin deliberately keeps only the
# first path for each version. Reserve alternatives for that case.
TEMURIN_BUILDS = ("21.0.13.1+2", "21.0.12.1+1", "21.0.11+10")


def isolated_environment(home, windows, inherited):
    local = home / "AppData" / "Local"
    data = local / "mise" if windows else home / ".local" / "share" / "mise"
    overridden = {"JAVA_HOME", "GRADLE_USER_HOME", "RUNNER_TOOL_CACHE"}
    if windows:
        overridden.update({"PROGRAMFILES", "PROGRAMFILES(X86)"})
    env = {k: v for k, v in inherited.items()
           if not k.upper().startswith(("MISE_", "VFOX_", "XDG_"))
           and k.upper() not in overridden}
    home.mkdir()
    if windows:
        # Non-empty overrides avoid falling back to the runner's real cache
        # or vendor installers, neither of which belong to the test.
        env.update(RUNNER_TOOL_CACHE=str(home / "empty-runner-cache"),
                   ProgramFiles=str(home / "empty-program-files"))
        env["ProgramFiles(x86)"] = str(home / "empty-program-files-x86")
        for key in ("RUNNER_TOOL_CACHE", "ProgramFiles", "ProgramFiles(x86)"):
            Path(env[key]).mkdir()

    env.update(HOME=str(home), USERPROFILE=str(home), VFOX_HOME=str(home.parent / "vfox"),
               APPDATA=str(home / "AppData" / "Roaming"), LOCALAPPDATA=str(local),
               MISE_CONFIG_DIR=str(home / "config"), MISE_CACHE_DIR=str(home / "cache"),
               MISE_STATE_DIR=str(home / "state"), MISE_DATA_DIR=str(data),
               MISE_GLOBAL_CONFIG_FILE=str(home / "config" / "config.toml"),
               MISE_YES="1", NO_COLOR="1")
    return env, data


def select_build(inventory):
    occupied = set(re.findall(r"^\s+java@(\S+)  ", inventory, re.M))
    for build in TEMURIN_BUILDS:
        if build + "-tem" not in occupied:
            return build
    raise RuntimeError("All pinned Temurin 21 test builds already exist on this host")


def exercise(work):
    repo = Path(__file__).resolve().parents[1]
    env, data = isolated_environment(work / "home", os.name == "nt", os.environ)

    def run(*args, inventory=False):
        result = subprocess.run(args, cwd=work, env=env, text=True, encoding="utf-8",
                                errors="replace", stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        output = re.sub(r"\x1b\[[0-?]*[ -/]*[@-~]", "", result.stdout)
        print(output, end="", flush=True)
        # Detect without -y prints the candidates and intentionally exits 1
        # in a noninteractive terminal. No links are created by this probe.
        if not (inventory and result.returncode == 1
                and "Use the -y flag to link what was found in non-interactive environments" in output
                and re.search(r"^\s+java@\S+  ", output, re.M)):
            result.check_returncode()
        return output.strip()

    # Pack the working tree, not a release or a possibly different HEAD.
    paths = subprocess.check_output(["git", "ls-files", "-z"], cwd=repo)
    archive = work / "java.zip"
    with ZipFile(archive, "w", ZIP_DEFLATED) as plugin:
        for name in paths.decode().split("\0"):
            if name:
                plugin.write(repo / name, name)
    run("vfox", "add", "--source", str(archive), "java")
    # The pre-scan takes place before installation, and uses the same
    # discovery environment as the final detection.
    del env["MISE_DATA_DIR"]
    build = select_build(run("vfox", "link", "--detect", "java", inventory=True))
    env["MISE_DATA_DIR"] = str(data)
    run("mise", "use", "-g", f"java@temurin-{build}.0.LTS")
    root = Path(run("mise", "where", "java")).resolve()
    if root.parent != (data / "installs" / "java").resolve():
        raise RuntimeError(f"mise used an unexpected installation root: {root}")
    jdk = root if (root / "release").is_file() else root / "Contents" / "Home"
    release = (jdk / "release").read_text(encoding="utf-8")
    version = re.search(r'^SEMANTIC_VERSION="(21[.+][^"]+)"$', release, re.M)
    if not version or version[1] != build:
        raise RuntimeError(f"Expected Temurin build {build}: {jdk}")
    version = version[1] + "-tem"
    # Exercise the OS default discovery path, not the explicit installer override.
    del env["MISE_DATA_DIR"]
    check_link(run("vfox", "link", "--detect", "-y", "java"), version, jdk)
    javac = run("vfox", "exec", f"java@{version}", "--", "javac", "-version")
    if not re.search(r"^javac 21(?:\.|$)", javac, re.M):
        raise RuntimeError(f"Linked JDK did not run javac 21: {javac}")


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="backslashreplace")
    with tempfile.TemporaryDirectory(prefix="mise-java-", dir=os.getenv("RUNNER_TEMP")) as tmp:
        exercise(Path(tmp).resolve())
