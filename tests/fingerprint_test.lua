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

local test = require("vfox.test")
local plugin = test.load({ os = "linux", arch = "amd64" })

local root = "/tmp/jdk"
local function call(content)
    local real_open = io.open
    io.open = function(path, mode)
        if path == root .. "/release" and content ~= nil then
            return {
                read = function(_, pattern)
                    if pattern == "*a" then
                        return content
                    end
                    return nil
                end,
                close = function() end,
            }
        end
        return real_open(path, mode)
    end
    local ok, result = pcall(function()
        return plugin:Fingerprint({ path = root })
    end)
    io.open = real_open
    if not ok then
        error(result)
    end
    return result
end

local jdk8 = call('JAVA_VERSION="1.8.0_422"\nJAVA_RUNTIME_VERSION="1.8.0_422-b05"\nIMPLEMENTOR="Eclipse Adoptium"\n')
assert(jdk8 ~= nil and jdk8.facts.runtime == "1.8.0_422-b05" and jdk8.facts.implementor == "Eclipse Adoptium")
local jdk21 = call(
    'JAVA_VERSION="21.0.8"\nJAVA_RUNTIME_VERSION="ignored"\nJAVA_RUNTIME_VERSION="21.0.8+9-LTS"\nIMPLEMENTOR="Eclipse Adoptium"\n'
)
assert(jdk21 ~= nil and jdk21.facts.runtime == "21.0.8+9-LTS")
assert(call(nil) == nil)
assert(call("not a release file") == nil)

print("PASS: Fingerprint records JDK release facts")
