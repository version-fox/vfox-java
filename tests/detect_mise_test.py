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

import os
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import detect_mise


class IntegrationControls(unittest.TestCase):
    def test_same_version_in_system_root_requires_a_distinct_build(self):
        """Simulated host inventory: the real-link assertion may not accept a preinstalled JDK."""
        primary = "21.0.13.1+2"
        fallback = "21.0.12.1+1"
        chosen = None
        installs = []
        host_path = "/Library/Java/JavaVirtualMachines/Preinstalled/Contents/Home"

        def run(args, *, cwd, env, **kwargs):
            nonlocal chosen
            if args[:2] == ("vfox", "add"):
                return subprocess.CompletedProcess(args, 0, "added java")
            if args == ("vfox", "link", "--detect", "java"):
                return subprocess.CompletedProcess(args, 1,
                    f"Found:\n  java@{primary}-tem  {host_path}  (system JDK)\n"
                    "Use the -y flag to link what was found in non-interactive environments\n")
            if args[:3] == ("mise", "use", "-g"):
                request = args[3]
                installs.append(request)
                chosen = primary if request in ("java@temurin-21", f"java@temurin-{primary}.0.LTS") else fallback
                root = Path(env["MISE_DATA_DIR"]) / "installs" / "java" / ("temurin-" + chosen + ".0.LTS")
                root.mkdir(parents=True)
                (root / "release").write_text(f'SEMANTIC_VERSION="{chosen}"\n', encoding="utf8")
                return subprocess.CompletedProcess(args, 0, "installed java")
            if args == ("mise", "where", "java"):
                return subprocess.CompletedProcess(args, 0, str(root_path(cwd, chosen)))
            if args == ("vfox", "link", "--detect", "-y", "java"):
                target = host_path if chosen == primary else root_path(cwd, chosen)
                return subprocess.CompletedProcess(args, 0, f"Linked java@{chosen}-tem -> {target}")
            if args[:2] == ("vfox", "exec"):
                return subprocess.CompletedProcess(args, 0, "javac 21.0.12.1")
            raise AssertionError(args)

        def root_path(cwd, build):
            home = cwd / "home"
            data = home / ("AppData/Local/mise" if os.name == "nt" else ".local/share/mise")
            return data / "installs" / "java" / ("temurin-" + build + ".0.LTS")

        with tempfile.TemporaryDirectory() as tmp, \
             patch.object(detect_mise.subprocess, "check_output", return_value=b""), \
             patch.object(detect_mise.subprocess, "run", side_effect=run):
            detect_mise.exercise(Path(tmp).resolve())
        self.assertEqual(installs, [f"java@temurin-{fallback}.0.LTS"])

    def test_windows_environment_excludes_same_version_runner_and_vendor_roots(self):
        with tempfile.TemporaryDirectory() as tmp:
            home = Path(tmp) / "home"
            host = {"RUNNER_TOOL_CACHE": "C:/hostedtoolcache/windows",
                    "PROGRAMFILES": "C:/Program Files",
                    "ProgramFiles(x86)": "C:/Program Files (x86)",
                    "JAVA_HOME": "C:/foreign/jdk", "GRADLE_USER_HOME": "C:/foreign/gradle",
                    "MiSe_Data_Dir": "C:/foreign/mise", "PATH": "C:/some-bin"}
            env, _ = detect_mise.isolated_environment(home, True, host)
            for key in ("RUNNER_TOOL_CACHE", "ProgramFiles", "ProgramFiles(x86)"):
                path = Path(env[key])
                self.assertEqual(path.parent, home)
                self.assertTrue(path.is_dir())
                self.assertEqual(list(path.iterdir()), [])
            self.assertFalse({"JAVA_HOME", "GRADLE_USER_HOME", "PROGRAMFILES", "MiSe_Data_Dir"} & env.keys())
            self.assertEqual(env["PATH"], host["PATH"])

    def test_pinned_build_selection_and_exhausted_inventory(self):
        builds = detect_mise.TEMURIN_BUILDS
        self.assertEqual(detect_mise.select_build("No new java installations found."), builds[0])
        def inventory(versions):
            return "".join(f"  java@{v}-tem  /system/jdk  (system JDK)\n" for v in versions)
        self.assertEqual(detect_mise.select_build(inventory(builds[:2])), builds[2])
        with self.assertRaises(RuntimeError):
            detect_mise.select_build(inventory(builds))

    def test_link_assertion_rejects_moving_and_wrong_paths(self):
        expected = Path("/isolated/mise/installs/java/temurin-21.0.13.1+2.0.LTS")
        detect_mise.check_link(f"Linked java@21.0.13.1+2-tem -> {expected}", "21.0.13.1+2-tem", expected)
        for wrong in (expected.parent / "global", Path("/preinstalled/temurin")):
            with self.assertRaises(RuntimeError):
                detect_mise.check_link(f"Linked java@21.0.13.1+2-tem -> {wrong}", "21.0.13.1+2-tem", expected)


if __name__ == "__main__":
    unittest.main()
