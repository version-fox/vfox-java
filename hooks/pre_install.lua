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

local http = require("http")
local json = require("json")

local checksum = require("checksum")
local foojay = require("foojay")
local github_mirror = require("github_mirror")
local loongnix = require("loongnix")
local distribution_version_parser = require("distribution_version")
--- @class PreInstallContext
--- @field version string User-input version

--- Fetches a checksum file for checksum.lookup. It goes through the GitHub
--- mirror when it is on GitHub, as the download does: a mirror stands in for
--- github.com, which may be out of reach.
--- @param uri string
--- @return string|nil Contents of the file
--- @return string|nil Why there are none
local function fetch_checksum(uri)
    local resp, err = http.get({
        url = github_mirror.url(uri),
    })
    if err ~= nil then
        return nil, err
    end
    if resp.status_code ~= 200 then
        return nil, "status_code => " .. resp.status_code
    end
    return resp.body
end

--- Returns some pre-installed information, such as version number, download address, local files, etc.
--- If checksum is provided, vfox will automatically check it for you.
--- @param ctx PreInstallContext
--- @return table Version information
function PLUGIN:PreInstall(ctx)
    -- Read installed names like 28-ea+15 and 26-ea+13-graal before
    -- parse_version splits on the hyphen that introduces the distribution.
    local version = ctx.version
    local major, build, suffix = version:match("^(%d+)%-ea%+(%d+)(.*)$")
    if major and (suffix == "" or suffix:sub(1, 1) == "-") then
        version = major .. ".ea." .. build .. suffix
    end
    local distribution_version = distribution_version_parser.parse_version(version)
    if not distribution_version then
        error("Could not extract a valid distribution: " .. ctx.version)
    end
    if not distribution_version.version then
        error(distribution_version_parser.missing_version_error(ctx.version, distribution_version))
    end
    if loongnix.supported() or loongnix.is_distribution(distribution_version.distribution.name) then
        return loongnix.pre_install(distribution_version)
    end
    local jdks = foojay.fetchtJdkList(distribution_version.distribution.name, distribution_version.version)
    if not jdks or #jdks == 0 then
        error(
            "No JDK found for "
                .. ctx.version
                .. " on "
                .. RUNTIME.osType
                .. "/"
                .. RUNTIME.archType
                .. ". Please check available versions with 'vfox search java'"
        )
    end

    -- Filter JDKs based on JavaFX requirement
    local filtered_jdks = {}
    for _, jdk in ipairs(jdks) do
        local jdk_has_fx = jdk.javafx_bundled == true
        if distribution_version.javafx_bundled == jdk_has_fx then
            table.insert(filtered_jdks, jdk)
        end
    end

    if #filtered_jdks == 0 then
        local fx_msg = distribution_version.javafx_bundled and " with JavaFX" or " without JavaFX"
        error(
            "No JDK found for "
                .. ctx.version
                .. fx_msg
                .. " on "
                .. RUNTIME.osType
                .. "/"
                .. RUNTIME.archType
                .. ". Please check available versions with 'vfox search java'"
        )
    end

    -- For Oracle GraalVM, the monthly feature releases (25.4.4.1.1) come
    -- before the 25.0 line, which Oracle's own 25/latest download tracks; a
    -- bare major takes the newest 25.0 build instead. PreUse and
    -- ParseLegacyFile skip the same releases among the installed ones.
    local skip = distribution_version_parser.bare_major_skips(distribution_version.distribution)
    if skip and distribution_version.version:match("^%d+$") then
        local releases = {}
        for _, candidate in ipairs(filtered_jdks) do
            if not skip(candidate.java_version) then
                table.insert(releases, candidate)
            end
        end
        -- A major with feature releases only keeps them.
        if #releases > 0 then
            filtered_jdks = releases
        end
    end

    local jdk = filtered_jdks[1]
    -- Windows lists a version's zip and tar.gz packages in either order;
    -- install the zip where there is one.
    for _, candidate in ipairs(filtered_jdks) do
        if candidate.java_version == jdk.java_version and candidate.archive_type == "zip" then
            jdk = candidate
            break
        end
    end
    if not jdk.links or not jdk.links.pkg_info_uri then
        error("Invalid JDK package info: missing download links for " .. ctx.version)
    end
    local info = json.decode(httpGet(jdk.links.pkg_info_uri, "Failed to fetch jdk info")).result[1]
    -- A mirror vfox would not download from stops the install here, before
    -- anything else is fetched.
    local url = github_mirror.url(info.direct_download_uri)

    -- Build final version string with fx suffix if needed (after distribution name)
    local fx_suffix = ""
    if jdk.javafx_bundled == true then
        fx_suffix = "-fx"
    end

    local finalV
    if distribution_version.distribution.short_name == "open" then
        finalV = jdk.java_version .. fx_suffix
    else
        finalV = jdk.java_version .. "-" .. distribution_version.distribution.short_name .. fx_suffix
    end
    local package = {
        url = url,
        version = finalV,
        note = jdk.major_version,
    }
    -- vfox checks the download against the checksum, which goes under the name
    -- of its algorithm (sha256 = "..."). Where Foojay has none, or it cannot be
    -- read, the install goes on without, and vfox warns about that.
    local found, reason = checksum.lookup(info, fetch_checksum)
    if found then
        package[found.type] = found.digest
    elseif reason then
        print("Cannot verify the download: " .. reason)
    end
    return package
end

function httpGet(url, errMsg)
    local resp, err = http.get({
        url = url,
    })
    if err ~= nil then
        error(errMsg .. ": " .. err)
    end
    if resp.status_code ~= 200 then
        error(errMsg .. ": status_code =>" .. resp.status_code)
    end
    return resp.body
end
