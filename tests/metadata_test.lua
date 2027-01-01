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

require("vfox.test").load({ os = "linux", arch = "amd64" })

if PLUGIN == nil or PLUGIN.shadowHints == nil then
    dofile(RUNTIME.pluginDirPath .. "/metadata.lua")
end

local function matching(path)
    local lower = path:lower()
    local names = {}
    for _, hint in ipairs(PLUGIN.shadowHints) do
        if lower:find(hint.match:lower(), 1, true) ~= nil then
            table.insert(names, hint.match)
        end
    end
    return names
end

local expected = {
    { "/home/me/.sdkman/candidates/java/21.0.8-tem/bin/java", "sdkman" },
    { "/home/me/.local/share/mise/shims/java", "/mise/shims" },
    { "/home/me/.local/share/mise/installs/java/21.0.8/bin/java", "/mise/installs" },
    { "C:\\Users\\me\\AppData\\Local\\mise\\shims\\java.exe", "\\mise\\shims" },
    { "C:\\Users\\me\\AppData\\Local\\mise\\installs\\java\\21.0.8\\bin\\java.exe", "\\mise\\installs" },
    { "/home/me/.asdf/shims/java", "asdf" },
}
for _, case in ipairs(expected) do
    local names = matching(case[1])
    assert(#names == 1 and names[1] == case[2], case[1] .. ": " .. table.concat(names, ", "))
end
assert(#matching("/home/me/premise/tools/bin/java") == 0)
assert(#matching("/home/me/tools/java/bin/java") == 0)
for _, hint in ipairs(PLUGIN.shadowHints) do
    assert(hint.url:find("docs/troubleshooting.md#another-java-shadows-the-one-vfox-selected", 1, true))
end

print("PASS: shadowHints match each version manager path once")
