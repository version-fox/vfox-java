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

-- Windows roots: Program Files vendors (where winget, Chocolatey and the
-- vendor installers land), the Gradle cache, mise, and Scoop's nested apps.
local test = require("vfox.test")
local plugin = test.load({
    os = "windows",
    arch = "amd64",
    env = {
        HOME = "C:\\Users\\test",
        USERPROFILE = "C:\\Users\\test",
        ProgramFiles = "C:\\Program Files",
    },
})
require("detect_jdk")

local files = {}
local dirs = {}
local links = {}

local function norm(path)
    return ((path or ""):gsub("\\", "/"):gsub("/+", "/"):gsub("/%./", "/"))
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
    -- Windows dir excludes reparse points when its attribute filter requests it.
    if cmd:find("/a:dl", 1, true) then
        local entries = {}
        for _, name in ipairs(children) do
            local target = links[norm(dir .. "/" .. name)]
            if target then
                table.insert(entries, "01/01/2026  12:00    <JUNCTION>     " .. name .. " [" .. target .. "]")
            end
        end
        children = entries
    elseif cmd:find("/ad-l", 1, true) then
        local physical = {}
        for _, name in ipairs(children) do
            if not links[norm(dir .. "/" .. name)] then
                table.insert(physical, name)
            end
        end
        children = physical
    end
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
        lines = not cmd:find("/a:dl", 1, true) and not cmd:find("cd /d ", 1, true) and function(self)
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

local win_jdk = "C:\\Program Files\\Eclipse Adoptium\\jdk-21.0.8.9-hotspot"
files[norm(win_jdk .. "/bin/javac.exe")] = ""
files[norm(win_jdk .. "/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "21.0.8+9-LTS",
    JAVA_VERSION = "21.0.8",
    SEMANTIC_VERSION = "21.0.8+9",
})
dirs[norm("C:\\Program Files\\Eclipse Adoptium")] = { "jdk-21.0.8.9-hotspot" }
dirs[norm("C:\\Program Files\\Java")] = {}
dirs[norm("C:\\Program Files\\Microsoft")] = {}
dirs[norm("C:\\Program Files\\Amazon Corretto")] = {}
dirs[norm("C:\\Program Files\\Zulu")] = {}
dirs[norm("C:\\Program Files\\BellSoft")] = {}
dirs[norm("C:\\Program Files\\OpenJDK")] = {}
dirs[norm("C:\\Program Files\\GraalVM")] = {}
dirs[norm("C:\\Program Files\\SapMachine")] = {}
dirs[norm("C:\\Program Files\\JetBrains")] = {}
dirs[norm("C:\\Program Files\\Oracle")] = {}
dirs[norm("C:\\Users\\test\\.gradle\\jdks")] = {}
dirs[norm("C:\\Users\\test\\.jdks")] = {}
dirs[norm("C:\\Users\\test\\.sdkman\\candidates\\java")] = {}
dirs[norm("C:\\Users\\test\\.asdf\\installs\\java")] = {}
dirs[norm("C:\\Users\\test\\.local\\share\\mise\\installs\\java")] = { "temurin-21.0.12" }
dirs[norm("C:\\Users\\test\\.jabba\\jdk")] = {}
local gradle_win = "C:\\Users\\test\\.gradle\\jdks\\eclipse_adoptium-17-amd64-windows.2"
files[norm(gradle_win .. "/bin/javac.exe")] = ""
files[norm(gradle_win .. "/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "17.0.21+9",
    JAVA_VERSION = "17.0.21",
    SEMANTIC_VERSION = "17.0.21+9",
})
dirs[norm("C:\\Users\\test\\.gradle\\jdks")] = { "eclipse_adoptium-17-amd64-windows.2" }
-- mise on Windows keeps the same layout as elsewhere.
local mise_win = "C:\\Users\\test\\.local\\share\\mise\\installs\\java\\temurin-21.0.12"
files[norm(mise_win .. "/bin/javac.exe")] = ""
files[norm(mise_win .. "/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "21.0.12+7-LTS",
    JAVA_VERSION = "21.0.12",
    SEMANTIC_VERSION = "21.0.12+7",
})
-- mise's aliases have the same release file and compiler as their target.
local mise_dir = mise_win:match("^(.*)\\[^\\]+$")
local names = { "latest", "global", "temurin-21", "temurin-21.0.12" }
dirs[norm(mise_dir)] = names
for i = 1, #names - 1 do
    local alias = norm(mise_dir .. "\\" .. names[i])
    links[alias] = mise_win
    files[alias .. "/bin/javac.exe"] = ""
    files[alias .. "/release"] = files[norm(mise_win .. "/release")]
end

-- Scoop nests builds under apps/<app>/<version> with a current link.
local scoop_current = "C:\\Users\\test\\scoop\\apps\\temurin-lts-jdk\\current"
files[norm(scoop_current .. "/bin/javac.exe")] = ""
files[norm(scoop_current .. "/release")] = release({
    IMPLEMENTOR = "Eclipse Adoptium",
    JAVA_RUNTIME_VERSION = "17.0.22+7",
    JAVA_VERSION = "17.0.22",
    SEMANTIC_VERSION = "17.0.22+7",
})
dirs[norm("C:\\Users\\test\\scoop\\apps")] = { "temurin-lts-jdk" }
dirs[norm("C:\\Users\\test\\scoop\\apps\\temurin-lts-jdk")] = { "current", "21.0.8.9" }
dirs[norm("C:\\Users\\test\\scoop\\apps\\temurin-lts-jdk\\21.0.8.9")] = {}

local found = plugin:Detect({})
local versions = {}
local found_notes = {}
for _, item in ipairs(found) do
    versions[item.version] = item.path
    found_notes[item.path] = item.note
end
assert(versions["21.0.8+9-tem"] == win_jdk, "windows program files jdk")
assert(versions["17.0.21+9-tem"] == gradle_win, "windows gradle jdk")
assert(versions["21.0.12+7-tem"] == mise_win, "windows mise jdk")
assert(versions["17.0.22+7-tem"] == scoop_current, "windows scoop jdk via deep scan")
assert(found_notes[mise_win] == "installed by mise", "windows mise note")
assert(found_notes[scoop_current] == "installed by Scoop", "windows scoop note")
cases = cases + 1

files[norm(win_jdk .. "/bin/javac.exe")] = nil
files[norm(win_jdk .. "/bin/java.exe")] = ""
local without_compiler = plugin:Detect({})
assert(#without_compiler == #found - 1, "keep the other Windows JDKs")
for _, item in ipairs(without_compiler) do
    assert(item.path ~= win_jdk, "a Windows runtime without javac.exe is not a JDK")
end
cases = cases + 1

-- Activation may expose the same build again through JAVA_HOME, including
-- through the moving alias. Neither spelling should change the linked path.
local original_getenv = os.getenv
for _, selected in ipairs({ mise_win, mise_dir .. "\\global", mise_dir .. "\\.\\global", mise_dir .. "\\\\global" }) do
    os.getenv = function(key)
        return key == "JAVA_HOME" and selected or original_getenv(key)
    end
    local n = 0
    for _, item in ipairs(plugin:Detect({})) do
        if item.version == "21.0.12+7-tem" then
            assert(
                item.path == mise_win and item.note == "installed by mise",
                "JAVA_HOME must not reintroduce an alias"
            )
            n = n + 1
        end
    end
    assert(n == 1, "one entry for the same installation")
    cases = cases + 1
end
os.getenv = original_getenv

-- A real directory with a partial-looking name is not a moving link.
links[norm(mise_dir .. "\\temurin-21")] = nil
files[norm(mise_dir .. "\\temurin-21/release")] =
    release({ IMPLEMENTOR = "Eclipse Adoptium", SEMANTIC_VERSION = "21+35" })
local count = 0
for _, item in ipairs(plugin:Detect({})) do
    if item.version == "21.0.12+7-tem" then
        assert(item.path == mise_win and item.note == "installed by mise", "stable mise JDK")
        count = count + 1
    elseif item.version == "21+35-tem" then
        assert(item.path == mise_dir .. "\\temurin-21" and item.note == "installed by mise", "real short name")
        count = count + 1
    end
end
assert(count == 2, "one entry for each real mise JDK")
cases = cases + 1

-- A manually linked fixed version without a physical sibling remains
-- available when the user explicitly selects it through JAVA_HOME.
local external = mise_dir .. "\\temurin-25.0.1+8.0.LTS"
local explicit_global = mise_dir .. "\\global"
dirs[norm(mise_dir)] = { "temurin-25.0.1+8.0.LTS", "global" }
local external_release = release({ IMPLEMENTOR = "Eclipse Adoptium", SEMANTIC_VERSION = "25.0.1+8" })
for _, entry in ipairs({ external, explicit_global }) do
    links[norm(entry)] = entry == external and "D:\\External 25" or external
    files[norm(entry .. "/bin/javac.exe")] = ""
    files[norm(entry .. "/release")] = external_release
end
for _, selected in ipairs({ external, explicit_global }) do
    os.getenv = function(key)
        return key == "JAVA_HOME" and selected or original_getenv(key)
    end
    local matches = 0
    for _, item in ipairs(plugin:Detect({})) do
        if item.version == "25.0.1+8-tem" then
            assert(item.path == external and item.note == "installed by mise", "explicit fixed mise link")
            matches = matches + 1
        end
    end
    assert(matches == 1, "preserve explicit fixed mise link without exposing global")
    cases = cases + 1
end
os.getenv = original_getenv
dirs[norm(mise_dir)] = names
-- Remove fixtures before scanning the runner (which uses the same version).
files[norm(external .. "/bin/javac.exe")] = nil
files[norm(external .. "/release")] = nil
files[norm(explicit_global .. "/bin/javac.exe")] = ""
files[norm(explicit_global .. "/release")] = files[norm(mise_win .. "/release")]
links[norm(explicit_global)] = mise_win

-- mise link registers an external fixed installation. Its moving sibling
-- aliases must not hide it, even when JAVA_HOME is unset or selects a prefix.
local fixed = mise_dir .. "\\temurin-29.1.2+724.0.LTS"
local actual = "D:\\External JDK [fixed]"
local linked_names = { "temurin-29", "temurin-29.1", "temurin-latest", "temurin-29.1.2+724.0.LTS" }
dirs[norm(mise_dir)] = linked_names
local linked_release = release({ IMPLEMENTOR = "Eclipse Adoptium", SEMANTIC_VERSION = "29.1.2+724" })
for _, name in ipairs(linked_names) do
    local path = mise_dir .. "\\" .. name
    links[norm(path)] = name == "temurin-29.1.2+724.0.LTS" and actual or fixed
    files[norm(path .. "/bin/javac.exe")] = ""
    files[norm(path .. "/release")] = linked_release
end
for _, selected in ipairs({ false, fixed, mise_dir .. "\\temurin-29", mise_dir .. "\\temurin-29.1" }) do
    os.getenv = function(key)
        if key == "JAVA_HOME" then
            return selected or nil
        end
        return original_getenv(key)
    end
    local matches = 0
    for _, item in ipairs(plugin:Detect({})) do
        if item.version == "29.1.2+724-tem" then
            assert(item.path == fixed and item.note == "installed by mise", "stable linked mise install")
            matches = matches + 1
        end
    end
    assert(matches == 1, "fixed external install must also be detected automatically")
    cases = cases + 1
end
os.getenv = original_getenv
dirs[norm(mise_dir)] = names

-- Java_<vendor>/<version>/<architecture>, from both runner root choices.
local getenv = os.getenv
for _, custom in ipairs({ "", "D:\\Runner Tools" }) do
    local root = custom ~= "" and custom or "C:\\hostedtoolcache\\windows"
    os.getenv = function(key)
        if key == "RUNNER_TOOL_CACHE" then
            return custom
        end
        return getenv(key)
    end
    local vendor = root .. "\\Java_Temurin-Hotspot_jdk"
    local build = vendor .. "\\25.0.1-8"
    local arch = build .. "\\x64"
    dirs[norm(root)] = { "Java_Temurin-Hotspot_jdk" }
    dirs[norm(vendor)] = { "25.0.1-8" }
    dirs[norm(build)] = { "x64" }
    files[norm(arch .. "/bin/javac.exe")] = ""
    files[norm(arch .. "/release")] = release({ IMPLEMENTOR = "Eclipse Adoptium", SEMANTIC_VERSION = "25.0.1+8" })
    local matches = 0
    for _, item in ipairs(plugin:Detect({})) do
        if item.version == "25.0.1+8-tem" then
            assert(item.path == arch and item.note == "CI runner tool cache", "nested runner JDK: " .. root)
            matches = matches + 1
        end
    end
    assert(matches == 1, "expected exactly one runner JDK from " .. root)
    cases = cases + 1
end
os.getenv = getenv

print("PASS: " .. cases .. " Detect Windows cases")
