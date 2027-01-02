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

local installed_version = require("installed_version")

local foojay = {}

local URL =
    "https://api.foojay.io/disco/v3.0/packages/jdks?version=%s&distribution=%s&architecture=%s&%s&operating_system=%s&lib_c_type=%s&directly_downloadable=true"

-- Outside Windows a few distributions ship some or all releases in another
-- archive type than tar.gz, which vfox unpacks too: Red Hat's Linux builds
-- are tar.xz, OJDKBuild's Linux builds and OpenLogic's macOS builds zip, and
-- so are Gluon GraalVM's releases before 22.1.
local other_archive_type = {
    redhat = "tar.xz",
    ojdk_build = "zip",
    openlogic = "zip",
    gluon_graalvm = "zip",
}

-- Fixes for the packages Foojay lists for a distribution, each returning the
-- ones to keep.
local fixes = {
    -- Dragonwell 25.0.5 and 25.0.5.1 come with archives that hold only the
    -- .jmod files (Alibaba_Dragonwell_Standard_25.0.5.1.6.2_x64_linux-jmods.tar.gz).
    -- Foojay lists them as JDKs, some before the JDK itself.
    dragonwell = function(packages)
        local result = {}
        for _, package in ipairs(packages) do
            if not (package.filename or ""):find("-jmods.", 1, true) then
                table.insert(result, package)
            end
        end
        return result
    end,
    -- Among OJDKBuild's Windows JDKs, Foojay lists JREs
    -- (java-17-openjdk-17.0.3.0.6-1.jre.win.x86_64.zip), installer bundles,
    -- which have the JDK one directory down, and RHEL 6 builds for Linux
    -- (java-1.8.0-openjdk-1.8.0.161-3.b14.el6_9.x86_64.zip).
    ojdk_build = function(packages)
        local result = {}
        for _, package in ipairs(packages) do
            local filename = package.filename or ""
            if
                not filename:find(".jre.", 1, true)
                and not filename:find("installer_bundle", 1, true)
                and not filename:find("%.el%d")
            then
                table.insert(result, package)
            end
        end
        return result
    end,
    -- Gluon GraalVM's 22.x releases come for JDK 11 and JDK 17 under one
    -- java_version, with the JDK as distribution_version (11 and 17 for
    -- 22.1.0.1), so an installed name could not tell them apart; the JDK 17
    -- ones stay.
    gluon_graalvm = function(packages)
        local newest = {}
        for _, package in ipairs(packages) do
            local jdk = tonumber(package.distribution_version) or 0
            newest[package.java_version] = math.max(newest[package.java_version] or 0, jdk)
        end
        local result = {}
        for _, package in ipairs(packages) do
            if (tonumber(package.distribution_version) or 0) == newest[package.java_version] then
                table.insert(result, package)
            end
        end
        return result
    end,
}

-- Mandrel and Liberica NIK go by the numbers of the GraalVM they are built
-- from: Mandrel 23.1.12.1 runs on JDK 21, and only from 25 on do the numbers
-- follow the JDK's (25.0.4.1). Foojay gives them as distribution_version, and
-- the JDK as java_version, Mandrel's as the major alone (21), so the plugin
-- looks up and names their releases by distribution_version.
local own_numbers = {
    mandrel = true,
    liberica_native = true,
}

--- Returns BellSoft's build number of a Liberica NIK release, which only the
--- file name carries (...-openjdk25.0.3+12-25.0.3+2-linux-amd64.tar.gz), or 0.
local function bellsoft_build(package)
    local build = (package.filename or ""):match("%-[%d.]+%+(%d+)%-")
    return tonumber(build) or 0
end

--- Whether package a goes before b among the releases of own_numbers: the
--- newer release first, then the build for the newer JDK, as some releases
--- come for several (Mandrel 21.3.6 for JDK 11 and 17), then BellSoft's later
--- build for the same JDK (25.0.3+2 before 25.0.3+1).
local function newest_first(a, b)
    for _, field in ipairs({ "distribution_version", "java_version" }) do
        if installed_version.newer(a[field], b[field]) then
            return true
        elseif installed_version.newer(b[field], a[field]) then
            return false
        end
    end
    return bellsoft_build(a) > bellsoft_build(b)
end

--- Detects the libc type on Linux systems (glibc or musl)
--- @return string "glibc" or "musl"
local function detect_lib_c_type()
    local handle = io.popen("ldd --version 2>&1")
    if handle then
        local result = handle:read("*a")
        handle:close()
        if result and result:lower():find("musl") then
            return "musl"
        end
    end
    return "glibc"
end

--- Percent-encodes a query string value. Foojay reads a bare + as a space and
--- drops the build after it, so 21.0.5+63130 would match every 21.0.5 build.
--- @param value string
--- @return string
local function encode(value)
    return (value:gsub("[^%w%-._~]", function(c)
        return ("%%%02X"):format(c:byte())
    end))
end

-- Oracle GraalVM and GraalVM Community, whose packages are named after
-- GraalVM's own version (see graalvm_version).
local graalvm = {
    graalvm = true,
    graalvm_community = true,
}

--- Returns GraalVM's own version of a GA package. Since 2026-10 Foojay gives
--- it as distribution_version and the JDK's as java_version, so the monthly
--- feature releases share Java versions with the 25.0 line: GraalVM
--- 25.4.4.1.1 (25i4), 25.3.4.1 (25i3), 25.0.4.1.1 and 25.0.4.1 all have the
--- java_version 25.0.4.1. GraalVM Community's feature releases are listed
--- the old way round too (java_version 25.4.4.1, distribution_version
--- 25.0.4.1.1). GraalVM numbers a release after the JDK it builds on, with
--- the feature release in the second component, so GraalVM's version is the
--- newer of the two either way. For those old records that is 25.4.4.1, the
--- name release 0.6.2 gave them, as their java_version stops at four
--- components while the build is GraalVM 25.4.4.1.1.
--- @param package table Foojay package
--- @return string
local function graalvm_version(package)
    local version = package.distribution_version or package.java_version
    return installed_version.newer(version, package.java_version) and version or package.java_version
end

--- Lists Oracle GraalVM's or GraalVM Community's packages under GraalVM's
--- own version, newest first: those of version, every one of its major for
--- a bare major, or every one for a search (version ""). Foojay's version
--- parameter matches Java versions only, so every package is asked for, the
--- way a search asks, and picked here. Asking the same question also keeps
--- installing in step with searching: Foojay's answers are cached per
--- question, and half an hour after GraalVM 25.0.5 came out, a search still
--- left it out while a lookup by distribution_version had it.
--- @param request function Foojay lookup taking the version
--- @param version string
--- @return table
local function graalvm_packages(request, version)
    local packages = request("") or {}
    local order = {}
    for i, package in ipairs(packages) do
        package.java_version = graalvm_version(package)
        order[package] = i
    end
    -- table.sort is not stable, and a long list loses Foojay's order among
    -- equal versions, so ties go by that order.
    table.sort(packages, function(a, b)
        if installed_version.newer(a.java_version, b.java_version) then
            return true
        end
        return not installed_version.newer(b.java_version, a.java_version) and order[a] < order[b]
    end)
    local result = {}
    if version == "" then
        -- A download Foojay lists both ways round is searched once, under
        -- its full version (25.4.4.1.1, not 25.4.4.1).
        local seen = {}
        for _, package in ipairs(packages) do
            local filename = package.filename or ""
            if filename == "" or not seen[filename] then
                seen[filename] = true
                table.insert(result, package)
            end
        end
    elseif version:match("^%d+$") then
        for _, package in ipairs(packages) do
            if package.java_version:match("^%d+") == version then
                table.insert(result, package)
            end
        end
    else
        -- That version alone, not one it is a prefix of (25.0.4.1 is not
        -- 25.0.4.1.1), less any zeros padding it, which Foojay drops from
        -- Java versions too (25.0 is 25).
        for _, package in ipairs(packages) do
            if installed_version.unpad(package.java_version) == installed_version.unpad(version) then
                table.insert(result, package)
            end
        end
    end
    return result
end

foojay.fetchtJdkList = function(distribution, version)
    local os = RUNTIME.osType
    local arch = RUNTIME.archType
    -- Convert arm64 to aarch64 for foojay API compatibility
    if arch == "arm64" then
        arch = "aarch64"
    end

    if os == "darwin" then
        os = "macos"
    end

    local archive_types = "archive_type=tar.gz"
    if os == "windows" then
        -- JetBrains Runtime ships Windows zips for its newer builds only. Foojay
        -- lists both archive types in one answer, still newest version first.
        archive_types = "archive_type=zip&archive_type=tar.gz"
        if arch == "amd64" then
            arch = "x64"
        end
    elseif other_archive_type[distribution] then
        archive_types = archive_types .. "&archive_type=" .. other_archive_type[distribution]
    end

    local lib_c_type = ""
    if os == "linux" then
        lib_c_type = detect_lib_c_type()
    end

    local function request(query)
        local reqUrl = URL:format(encode(query), distribution, arch, archive_types, os, lib_c_type)

        local resp, err = http.get({
            url = reqUrl,
        })
        if err ~= nil then
            error("Failed to fetch jdk info from foojay: " .. err)
        end
        if resp.status_code ~= 200 then
            error("Failed to fetch jdk info from foojay: status_code =>" .. resp.status_code)
        end

        local respBody = json.decode(resp.body)
        return respBody.result
    end

    -- GraalVM goes by its own version, except for early-access builds, whose
    -- Java version Foojay matches.
    if graalvm[distribution] and not version:find("-ea", 1, true) then
        return graalvm_packages(request, version)
    end

    -- A bare major such as 21 asks for every package, as a search does, and
    -- the major's packages are picked here. version=21 alone matches the GA
    -- build only (21+35), and latest=available, which picks the newest 21.x,
    -- is another question, which Foojay's cache answers on its own: for half
    -- an hour after a release, it could install a build that a search leaves
    -- out.
    local major = version:match("^%d+$")

    if own_numbers[distribution] then
        -- Every package is asked for whatever the version, as Foojay's version
        -- parameter matches the JDK, and the releases are picked by the number
        -- they go by: a bare major takes the newest release of the major, as
        -- latest=available takes an older one (23.1.8 for 23.1), and a longer
        -- version the release it names, whose zeros Foojay leaves out
        -- (23.1.12.0 is 23.1.12).
        local release = installed_version.unpad(version)
        local function wanted(number)
            if version == "" then
                return true
            elseif major then
                return number:match("^%d+") == major
            end
            return installed_version.unpad(number) == release
        end
        local result = {}
        for _, package in ipairs(request("") or {}) do
            if package.distribution_version and wanted(package.distribution_version) then
                table.insert(result, package)
            end
        end
        table.sort(result, newest_first)
        for _, package in ipairs(result) do
            package.java_version = package.distribution_version
        end
        return result
    end

    local result = request(major and "" or version) or {}
    local fix = fixes[distribution]
    if fix then
        result = fix(result)
    end
    if major then
        local packages = {}
        for _, package in ipairs(result) do
            if package.java_version:match("^%d+") == major then
                table.insert(packages, package)
            end
        end
        result = packages
    end

    return result
end

return foojay
