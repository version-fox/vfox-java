-- Copyright 2026 Han Li and contributors
--
-- Licensed under the Apache License, Version 2.0 (the "License");
-- you may not use this file except in compliance with the License.
-- You may obtain a copy of the License at
--
--   http://www.apache.org/licenses/LICENSE-2.0
--
-- Unless required by applicable law or agreed to in writing, software
-- distributed under the License is distributed on an "AS IS" BASIS,
-- WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
-- See the License for the specific language governing permissions and
-- limitations under the License.

--- !!! DO NOT EDIT OR RENAME !!!
PLUGIN = {}

--- !!! MUST BE SET !!!
--- Plugin name
PLUGIN.name = "java"
--- Plugin version
PLUGIN.version = "0.6.6"
--- Plugin homepage
PLUGIN.homepage = "https://github.com/version-fox/vfox-java"
--- Plugin license, please choose a correct license according to your needs.
PLUGIN.license = "Apache 2.0"
--- Plugin description
PLUGIN.description = "Support for multiple JDK distributions, such as: Oracle, Graalvm, Eclipse & more."

--- !!! OPTIONAL !!!
--[[
NOTE:
    Minimum compatible vfox version.
    If the plugin is not compatible with the current vfox version,
    vfox will not load the plugin and prompt the user to upgrade vfox.
 --]]
PLUGIN.minRuntimeVersion = "0.4.0"

PLUGIN.legacyFilenames = {
    ".sdkmanrc",
}
-- Some things that need user to be attention!
PLUGIN.notes = {
    "Short names and usage: https://github.com/version-fox/vfox-java/blob/main/README.md",
}
--- Hints for `vfox doctor` and `vfox use` when another Java shadows vfox's.
--- Each path matches one entry; the URL points to the troubleshooting section.
PLUGIN.shadowHints = {
    {
        match = "sdkman",
        message = "SDKMAN! installed its own Java. Run `sdk uninstall java <version>` or activate vfox after the SDKMAN! init lines so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
    {
        match = "/mise/shims",
        message = "mise installed its own Java. Run `mise uninstall java@<version>`, or take its shims and installs directories out of PATH so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
    {
        match = "/mise/installs",
        message = "mise installed its own Java. Run `mise uninstall java@<version>`, or take its shims and installs directories out of PATH so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
    {
        match = "\\mise\\shims",
        message = "mise installed its own Java. Run `mise uninstall java@<version>`, or take its shims and installs directories out of PATH so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
    {
        match = "\\mise\\installs",
        message = "mise installed its own Java. Run `mise uninstall java@<version>`, or take its shims and installs directories out of PATH so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
    {
        match = "asdf",
        message = "asdf installed its own Java (a shim in the shims directory). Run `asdf uninstall java <version>` or take the shims directory out of PATH so vfox's Java runs.",
        url = "https://github.com/version-fox/vfox-java/blob/main/docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected",
    },
}
