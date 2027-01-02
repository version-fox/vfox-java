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

local LIB_FILES = {
    linux = { "lib/server/libjvm.so", "lib/libjawt.so", "lib/amd64/libjawt.so", "lib/aarch64/libjawt.so" },
    darwin = { "lib/server/libjvm.dylib", "lib/libjawt.dylib", "lib/jli/libjli.dylib" },
    windows = { "lib/jvm.lib" },
}

local function exists(path)
    local file = io.open(path, "rb")
    if not file then
        return false
    end
    file:close()
    return true
end

--- Report the JDK header and library directories for `vfox include-path java`
--- and `vfox lib-path java`. Only directories that exist are returned.
--- @param ctx { path: string }
function PLUGIN:Paths(ctx)
    local paths = {}
    local include = ctx.path .. "/include"
    if exists(include .. "/jni.h") then
        paths.include = include
    end
    for _, relative in ipairs(LIB_FILES[RUNTIME.osType] or {}) do
        if exists(ctx.path .. "/" .. relative) then
            paths.lib = ctx.path .. "/lib"
            break
        end
    end
    if next(paths) == nil then
        return nil
    end
    return { paths = paths }
end
