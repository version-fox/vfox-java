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

local detect = require("detect_jdk")

--- Record the JDK's release identity for `vfox doctor`. A linked JDK that is
--- replaced in place changes these facts. A directory without a release file
--- leaves the fact out.
--- @param ctx { path: string }
function PLUGIN:Fingerprint(ctx)
    local file = io.open(ctx.path .. "/release", "r")
    if not file then
        return nil
    end
    local text = file:read("*a")
    file:close()
    local fields = detect.parse_release(text or "")
    if fields.JAVA_RUNTIME_VERSION == nil and fields.IMPLEMENTOR == nil then
        return nil
    end
    return {
        facts = {
            runtime = fields.JAVA_RUNTIME_VERSION,
            implementor = fields.IMPLEMENTOR,
        },
    }
end
