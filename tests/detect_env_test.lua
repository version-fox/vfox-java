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

-- GRADLE_USER_HOME moves Gradle's provisioning folder, and a JAVA_HOME that
-- points into vfox's own directory must never be reported.
local test = require("vfox.test")
local plugin = test.load({
    os = "linux",
    arch = "amd64",
    env = {
        HOME = "/home/test",
        GRADLE_USER_HOME = "/custom/gradle",
        JAVA_HOME = "/home/test/.vfox/sdks/java",
    },
})
local detect = require("detect_jdk")

local files = {}
local dirs = {}

local function norm(path)
    return (path or ""):gsub("\\", "/")
end

io.open = function(path, mode)
    mode = mode or "r"
    if mode == "r" then
        local content = files[norm(path)]
        if content == nil then
            return nil
        end
        return {
            read = function(_, pattern)
                if pattern == "*a" then
                    return content
                end
                return nil
            end,
            close = function()
                return true
            end,
        }
    end
    return nil
end

io.popen = function(cmd, mode)
    local dir = cmd:match("'([^']+)'") or cmd:match('"([^"]+)"')
    local children = (dir and dirs[norm(dir)]) or {}
    local index = 0
    return {
        read = function(_, pattern)
            if pattern == "*l" then
                index = index + 1
                return children[index]
            end
            return nil
        end,
        close = function()
            return true
        end,
        lines = function(self)
            return function()
                return self:read("*l")
            end
        end,
    }
end

local function release(fields)
    local lines = {}
    for key, value in pairs(fields) do
        table.insert(lines, key .. '="' .. value .. '"')
    end
    return table.concat(lines, "\n") .. "\n"
end

local cases = 0

-- $GRADLE_USER_HOME/jdks replaces ~/.gradle/jdks. The vfox-managed JAVA_HOME
-- below does hold a JDK, so only the .vfox filter keeps it out.
local custom_jdk = "/custom/gradle/jdks/eclipse_adoptium-21-amd64-linux.2"
files[norm(custom_jdk .. "/bin/javac")] = ""
files[norm(custom_jdk .. "/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "21.0.8+9-LTS",
    JAVA_VERSION = "21.0.8",
    SEMANTIC_VERSION = "21.0.8+9",
})
files[norm("/home/test/.vfox/sdks/java/bin/javac")] = ""
files[norm("/home/test/.vfox/sdks/java/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "25.0.4+7-LTS",
    JAVA_VERSION = "25.0.4",
    SEMANTIC_VERSION = "25.0.4+7",
})
dirs[norm("/custom/gradle/jdks")] = { "eclipse_adoptium-21-amd64-linux.2" }
dirs[norm("/home/test/.gradle/jdks")] = {}
dirs[norm("/home/test/.jdks")] = {}
dirs[norm("/home/test/.sdkman/candidates/java")] = {}
dirs[norm("/home/test/.asdf/installs/java")] = {}
dirs[norm("/home/test/.local/share/mise/installs/java")] = {}
dirs[norm("/home/test/.jabba/jdk")] = {}
dirs[norm("/usr/lib/jvm")] = {}
dirs[norm("/opt")] = {}
dirs[norm("/usr/java")] = {}
dirs[norm("/usr/local")] = {}
dirs[norm("/home/linuxbrew/.linuxbrew/opt")] = {}
dirs[norm("/home/test/.linuxbrew/opt")] = {}
dirs[norm("/opt/hostedtoolcache")] = {}

local found = plugin:Detect({})
assert(#found == 1, "expected the gradle override only, got " .. #found)
assert(found[1].version == "21.0.8+9-tem", "gradle override version: " .. found[1].version)
assert(found[1].path == custom_jdk, "gradle override path")
assert(found[1].note == "provisioned by Gradle", "gradle override note: " .. tostring(found[1].note))
-- The vfox-managed JAVA_HOME contributes nothing.
for _, item in ipairs(found) do
    assert(not item.path:find(".vfox", 1, true), "vfox-managed path leaked: " .. item.path)
end
cases = cases + 1

-- A JAVA_HOME outside vfox is adopted with its note.
assert(detect.version_for(
    detect.parse_release(release({
        IMPLEMENTOR = "Microsoft",
        JAVA_RUNTIME_VERSION = "21.0.8+9-LTS",
        JAVA_VERSION = "21.0.8",
    })),
    "/opt/java"
) == "21.0.8+9-ms", "unit check for the JAVA_HOME naming")
cases = cases + 1

-- Check the entire set for each source (not merely whether the expected
-- path appears): an override replaces its default, rather than adding to it.
local function roots(platform, env, note)
    RUNTIME.osType = platform
    os.getenv = function(key)
        return env[key]
    end
    local paths = {}
    for _, root in ipairs(detect.candidate_roots()) do
        if root.note == note then
            table.insert(paths, root.path)
        end
    end
    return table.concat(paths, "|")
end

for _, platform in ipairs({ "linux", "darwin" }) do
    local env = { HOME = "/home/test" }
    for _, value in ipairs({ false, "", "/Custom Tools/mise" }) do
        env.MISE_DATA_DIR = value or nil
        local expected = ((value and value ~= "") and value or "/home/test/.local/share/mise") .. "/installs/java"
        assert(roots(platform, env, "installed by mise") == expected, platform .. " mise root: " .. expected)
        cases = cases + 1
    end
end

-- Only a leading home-directory component is expanded; other tildes are literal.
for _, platform in ipairs({ "linux", "darwin" }) do
    local env = { HOME = "/home/test" }
    for _, fixture in ipairs({
        { "~/Java Tools", "/home/test/Java Tools" },
        { [[~\Java Tools]], [[~\Java Tools]] },
        { "~other/Java Tools", "~other/Java Tools" },
        { "/srv/~/Java Tools", "/srv/~/Java Tools" },
    }) do
        env.MISE_DATA_DIR = fixture[1]
        assert(
            roots(platform, env, "installed by mise") == fixture[2] .. "/installs/java",
            platform .. ": " .. fixture[1]
        )
        cases = cases + 1
    end
end

-- An absolute MISE_TILDE_HOME changes only paths explicitly beginning in "~/".
for _, fixture in ipairs({
    { "linux", "/Home", "/Other Home", "~/Java Tools", "/Other Home/Java Tools/installs/java" },
    { "linux", "/Home", "/missing/../Other Home/.", "~/Java Tools", "/Other Home/Java Tools/installs/java" },
    { "linux", "/Home", "relative", "~/Java Tools", "/Home/Java Tools/installs/java" },
    { "linux", "/Home", "/Other Home", nil, "/Home/.local/share/mise/installs/java" },
    { "windows", [[C:\Home]], [[D:\Other Home]], [[~\Java Tools]], [[D:\Other Home\Java Tools\installs\java]] },
    { "windows", [[C:\Home]], [[D:relative]], [[~\Tools]], [[C:\Home\Tools\installs\java]] },
    { "windows", [[C:\Home]], [[\rooted]], [[~\Tools]], [[C:\Home\Tools\installs\java]] },
    { "windows", [[C:\Home]], [[\\server\share\outside\..]], "~/Tools", [[\\server\share\Tools\installs\java]] },
}) do
    local platform, home, tilde_home, data_dir, expected = fixture[1], fixture[2], fixture[3], fixture[4], fixture[5]
    local env = { HOME = home, USERPROFILE = home, MISE_TILDE_HOME = tilde_home, MISE_DATA_DIR = data_dir }
    assert(roots(platform, env, "installed by mise") == expected, platform .. " tilde home: " .. tilde_home)
    cases = cases + 1
end

local profile = [[C:\Users\Test User]]
local app = [[D:\Local Apps]]
local override = [[E:\Java Tools\mise]]
for _, fixture in ipairs({
    { nil, nil, profile .. [[\.local\share\mise]] },
    { "", "", profile .. [[\.local\share\mise]] },
    { nil, app, app .. [[\mise]] },
    { "", app, app .. [[\mise]] },
    { override, app, override },
    { "~/Java Tools", app, profile .. [[\Java Tools]] },
    { [[~\Java Tools]], app, profile .. [[\Java Tools]] },
    { [[~other\Java Tools]], app, [[~other\Java Tools]] },
}) do
    local env = { USERPROFILE = profile, MISE_DATA_DIR = fixture[1], LOCALAPPDATA = fixture[2] }
    local expected = fixture[3] .. [[\installs\java]]
    assert(roots("windows", env, "installed by mise") == expected, "Windows mise root: " .. expected)
    cases = cases + 1
end

for _, value in ipairs({ false, "", [[D:\Runner Tools]] }) do
    local env = { USERPROFILE = profile, RUNNER_TOOL_CACHE = value or nil }
    local expected = ((value and value ~= "") and value or [[C:\hostedtoolcache\windows]])
    assert(roots("windows", env, "CI runner tool cache") == expected, "Windows runner root: " .. expected)
    cases = cases + 1
end

print("PASS: " .. cases .. " Detect environment cases")
