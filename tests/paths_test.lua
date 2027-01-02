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
local function call(os_type, existing)
    RUNTIME.osType = os_type
    local real_open = io.open
    io.open = function(path, mode)
        if existing[path] then
            return { close = function() end }
        end
        return real_open(path, mode)
    end
    local ok, result = pcall(function()
        return plugin:Paths({ path = root })
    end)
    io.open = real_open
    if not ok then
        error(result)
    end
    return result
end

local linux = call("linux", {
    [root .. "/include/jni.h"] = true,
    [root .. "/lib/server/libjvm.so"] = true,
})
assert(linux ~= nil and linux.paths.include == root .. "/include" and linux.paths.lib == root .. "/lib")

local jdk8 = call("linux", { [root .. "/lib/amd64/libjawt.so"] = true })
assert(jdk8 ~= nil and jdk8.paths.lib == root .. "/lib" and jdk8.paths.include == nil)

local win = call("windows", { [root .. "/lib/jvm.lib"] = true })
assert(win ~= nil and win.paths.lib == root .. "/lib" and win.paths.include == nil)

local mac = call("darwin", { [root .. "/include/jni.h"] = true, [root .. "/lib/server/libjvm.dylib"] = true })
assert(mac ~= nil and mac.paths.include == root .. "/include" and mac.paths.lib == root .. "/lib")
assert(call("linux", {}) == nil)

print("PASS: Paths reports existing JDK include and lib directories")
