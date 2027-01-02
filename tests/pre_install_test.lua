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
local JDKS = "https://api.foojay.io/disco/v3.0/packages/jdks?"
local IDS = "https://api.foojay.io/disco/v3.0/ids/"
local GITHUB = "https://github.com/graalvm/graalvm-ce-builds/releases/download/"

local function pkg(java_version, fx, archive_type)
    archive_type = archive_type or "tar.gz"
    return {
        java_version = java_version,
        major_version = tonumber(java_version:match("^%d+")),
        javafx_bundled = fx == true,
        archive_type = archive_type,
        links = { pkg_info_uri = IDS .. java_version .. (fx and "-fx" or "") .. "." .. archive_type },
    }
end

local function lts(jdk)
    jdk.term_of_support = "lts"
    return jdk
end

-- A package whose download is named after its file, for distributions that
-- list several packages of one version: Gluon GraalVM's builds for JDK 11 and
-- JDK 17, whose JDK Foojay gives as distribution_version, and OJDKBuild's JRE
-- next to its JDK.
local function file(jdk, filename, distribution_version)
    jdk.filename = filename
    jdk.distribution_version = distribution_version
    jdk.links.pkg_info_uri = IDS .. filename
    return jdk
end

-- An Oracle GraalVM or GraalVM Community package as Foojay listed them on
-- 2026-10-20: the JDK's version, GraalVM's (distribution_version), the term
-- of support and the file, on Linux x64 unless the file says otherwise.
-- Where Foojay lists a file twice, host tells the two downloads apart.
local function graal(java_version, graalvm_version, term, filename, host)
    local jdk = file(pkg(java_version, false, filename:match("%.zip$") and "zip" or nil), filename, graalvm_version)
    jdk.term_of_support = term
    jdk.host = host
    if host then
        jdk.links.pkg_info_uri = IDS .. host .. "/" .. filename
    end
    return jdk
end

-- Oracle GraalVM on Linux x64, in Foojay's order, observed on 2026-10-20
-- before 25.0.5 came out; abridged before 25. The feature releases share Java
-- versions with the 25.0 line, and come first for each. Most files are listed
-- twice, and GA 25 comes as two files.
local graalvm_linux = {
    graal("25.0.4.1", "25.4.4.1.1", "sts", "graalvm-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz"),
    graal("25.0.4.1", "25.3.4.1", "sts", "graalvm-jdk-25i3-25.0.4.1_linux-x64_bin.tar.gz"),
    graal("25.0.4.1", "25.0.4.1.1", "lts", "graalvm-jdk-25.0.4.1.1_linux-x64_bin.tar.gz"),
    graal("25.0.4.1", "25.0.4.1", "lts", "graalvm-jdk-25.0.4.1_linux-x64_bin.tar.gz"),
    graal("25.0.4", "25.2.4", "sts", "graalvm-jdk-25i2-25.0.4_linux-x64_bin.tar.gz"),
    graal("25.0.4", "25.0.4", "lts", "graalvm-jdk-25.0.4_linux-x64_bin.tar.gz"),
    graal("25.0.4", "25.0.4", "lts", "graalvm-jdk-25.0.4_linux-x64_bin.tar.gz"),
    graal("25.0.3", "25.1.3", "sts", "graalvm-jdk-25i1-25.0.3_linux-x64_bin.tar.gz"),
    graal("25.0.3", "25.0.3", "lts", "graalvm-jdk-25.0.3_linux-x64_bin.tar.gz"),
    graal("25.0.3", "25.0.3", "lts", "graalvm-jdk-25.0.3_linux-x64_bin.tar.gz"),
    graal("25.0.2", "25.0.2", "lts", "graalvm-jdk-25.0.2_linux-x64_bin.tar.gz"),
    graal("25.0.2", "25.0.2", "lts", "graalvm-jdk-25.0.2_linux-x64_bin.tar.gz"),
    graal("25.0.1", "25.0.1", "lts", "graalvm-jdk-25.0.1_linux-x64_bin.tar.gz"),
    graal("25.0.1", "25.0.1", "lts", "graalvm-jdk-25.0.1_linux-x64_bin.tar.gz"),
    graal("25", "25", "lts", "graalvm-jdk-25.0.0_linux-x64_bin.tar.gz"),
    graal("25", "25", "lts", "graalvm-jdk-25_linux-x64_bin.tar.gz"),
    graal("24.0.2", "24.0.2", "sts", "graalvm-jdk-24.0.2_linux-x64_bin.tar.gz"),
    graal("21.0.12", "21.0.12", "lts", "graalvm-jdk-21.0.12_linux-x64_bin.tar.gz"),
    graal("17.0.12", "17.0.12", "lts", "graalvm-jdk-17.0.12_linux-x64_bin.tar.gz"),
    graal("17.0.11", "17.0.11", "lts", "graalvm-jdk-17.0.11_linux-x64_bin.tar.gz"),
}

-- GraalVM Community on Linux x64, observed on 2026-10-20; abridged before 25.
-- Its feature releases are listed under GraalVM's version, as they used to
-- be, with downloads from GitHub, and again under the JDK's, as Oracle
-- GraalVM's are, from Oracle's GraalVM Download Service; its 25.0 line ended
-- with 25.0.2.
local graalvm_community_linux = {
    graal("25.4.4.1", "25.0.4.1.1", "lts", "graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz", "github"),
    graal("25.3.4.1", "25.0.4.1", "lts", "graalvm-community-jdk-25i3-25.0.4.1_linux-x64_bin.tar.gz", "github"),
    graal("25.2.4", "25.0.4", "lts", "graalvm-community-jdk-25i2-25.0.4_linux-x64_bin.tar.gz", "github"),
    graal("25.1.3", "25.0.3", "lts", "graalvm-community-jdk-25i1-25.0.3_linux-x64_bin.tar.gz", "github"),
    graal("25.0.4.1", "25.4.4.1.1", "sts", "graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz", "gds"),
    graal("25.0.4.1", "25.3.4.1", "sts", "graalvm-community-jdk-25i3-25.0.4.1_linux-x64_bin.tar.gz", "gds"),
    graal("25.0.4", "25.2.4", "sts", "graalvm-community-jdk-25i2-25.0.4_linux-x64_bin.tar.gz", "gds"),
    graal("25.0.3", "25.1.3", "sts", "graalvm-ce-jdk-25i1-25.0.3_linux-x64_bin.tar.gz", "gds"),
    graal("25.0.2", "25.0.2", "lts", "graalvm-community-jdk-25.0.2_linux-x64_bin.tar.gz"),
    graal("25", "25", "lts", "graalvm-community-jdk-25.0.0_linux-x64_bin.tar.gz"),
    graal("24.0.2", "24.0.2", "sts", "graalvm-community-jdk-24.0.2_linux-x64_bin.tar.gz"),
}

-- The same packages for windows/amd64, where Foojay lists them as zips.
local function zips(list)
    local result = {}
    for _, jdk in ipairs(list) do
        local filename = jdk.filename:gsub("_linux%-x64_bin%.tar%.gz$", "_windows-x64_bin.zip")
        table.insert(result, graal(jdk.java_version, jdk.distribution_version, jdk.term_of_support, filename, jdk.host))
    end
    return result
end

-- Foojay answers observed on 2026-10-17 for linux/amd64 tar.gz packages, keyed
-- by "<distribution>[ <version>]", and for windows/amd64 zip and tar.gz
-- packages, keyed by "windows <distribution>[ <version>]" (darwin/amd64:
-- "macos ...").
local foojay = {
    ["temurin 21.0.8"] = { pkg("21.0.8+9") },
    -- Oracle GraalVM's early-access builds are asked for by version.
    ["graalvm 26-ea+13"] = { graal("26-ea+13", "26", "sts", "graalvm-jdk-26.0.0-ea.13_linux-x64_bin.tar.gz") },
    ["openjdk 25.0.2"] = { pkg("25.0.2+10") },
    ["openjdk 28-ea"] = { pkg("28-ea+19"), pkg("28-ea+18"), pkg("28-ea+15") },
    ["openjdk 28-ea+15"] = { pkg("28-ea+15") },
    -- JetBrains Runtime has nine 21.0.5 builds; abridged.
    ["jetbrains 21.0.5"] = { pkg("21.0.5+79248"), pkg("21.0.5+76240"), pkg("21.0.5+63130"), pkg("21.0.5+6318") },
    ["jetbrains 21.0.5+63130"] = { pkg("21.0.5+63130") },
    -- The packages of the checksum cases, observed on 2026-11-02: their records
    -- hold a checksum, see there.
    ["liberica 25.0.4"] = { pkg("25.0.4+9", true) },
    ["kona 25.0.4"] = { pkg("25.0.4+1") },
    ["jetbrains 25.0.4.1"] = { pkg("25.0.4.1+329136") },
    -- Searching asks for no version, and so does a bare major, which takes the
    -- newest release of the major; abridged, newest first as Foojay lists them.
    ["openjdk"] = { pkg("25.0.2+10"), pkg("21.0.2+13") },
    ["temurin"] = { pkg("25.0.2+10"), pkg("21.0.12.1+1"), pkg("21.0.8+9"), pkg("21+35") },
    ["zulu"] = { pkg("25.0.2+10"), pkg("21.0.12.1+1"), pkg("21.0.12.1+1", true), pkg("21+35"), pkg("21+35", true) },
    -- Installing Oracle GraalVM or GraalVM Community asks for every package,
    -- as searching does.
    ["graalvm"] = graalvm_linux,
    ["graalvm_community"] = graalvm_community_linux,
    -- JetBrains Runtime ships Windows zips for its newer builds only, and Foojay
    -- lists a version's zip and tar.gz in either order; abridged.
    ["windows jetbrains 21.0.5"] = { pkg("21.0.5+79248"), pkg("21.0.5+76240") },
    -- Windows lists the same GraalVM packages as zips.
    ["windows graalvm"] = zips(graalvm_linux),
    ["windows graalvm_community"] = zips(graalvm_community_linux),
    ["windows jetbrains"] = {
        pkg("21.0.11+1163116"),
        pkg("21.0.11+1163116", false, "zip"),
        pkg("21.0.8+895146", false, "zip"),
        pkg("21.0.8+895146"),
        pkg("21.0.5+79248"),
    },
    -- Observed on 2026-10-20. Outside Windows, Red Hat ships tar.xz only,
    -- OJDKBuild's Linux builds and OpenLogic's macOS ones are zips, and so are
    -- Gluon GraalVM's releases before 22.1 (macos in front for macOS).
    ["redhat"] = { pkg("21.0.8+9", false, "tar.xz") },
    ["ojdk_build"] = { pkg("11.0.15", false, "zip") },
    ["macos openlogic"] = { pkg("25.0.4+7", false, "zip") },
    -- Gluon's 22.1.0.1 comes for JDK 11 first and JDK 17, which supersedes
    -- it, as OJDKBuild's 17.0.3 JRE comes before its JDK.
    ["gluon_graalvm 22.1.0.1"] = {
        file(pkg("22.1.0.1"), "graalvm-svm-java11-linux-gluon-22.1.0.1-Final.tar.gz", "11"),
        file(pkg("22.1.0.1"), "graalvm-svm-java17-linux-gluon-22.1.0.1-Final.tar.gz", "17"),
    },
    ["gluon_graalvm"] = {
        file(pkg("23+25"), "graalvm-java23-linux-amd64-gluon-23+25.1-dev.tar.gz", "23"),
        file(pkg("22.1.0.1"), "graalvm-svm-java11-linux-gluon-22.1.0.1-Final.tar.gz", "11"),
        file(pkg("22.1.0.1"), "graalvm-svm-java17-linux-gluon-22.1.0.1-Final.tar.gz", "17"),
        file(pkg("21.2", false, "zip"), "graalvm-svm-linux-gluon-21.2.0-dev.zip", "21.2"),
    },
    -- Dragonwell 25.0.5 and 25.0.5.1 come with archives of the .jmod files alone,
    -- which Foojay lists as JDKs, on Linux x64 first. Observed on 2027-01-02;
    -- abridged, and on Windows without the Standard edition, whose JDK is first.
    ["dragonwell"] = {
        file(pkg("25.0.5.1"), "Alibaba_Dragonwell_Standard_25.0.5.1.6.2_x64_linux-jmods.tar.gz"),
        file(pkg("25.0.5.1"), "Alibaba_Dragonwell_Standard_25.0.5.1.6.2_x64_linux.tar.gz"),
        file(pkg("25.0.5.1"), "Alibaba_Dragonwell_Extended_25.0.5.1.6.2_x64_linux.tar.gz"),
        file(pkg("25.0.5.1"), "Alibaba_Dragonwell_Extended_25.0.5.1.6.2_x64_linux-jmods.tar.gz"),
        file(pkg("25.0.5"), "Alibaba_Dragonwell_Extended_25.0.5.0.5.8_x64_linux-jmods.tar.gz"),
        file(pkg("25.0.5"), "Alibaba_Dragonwell_Extended_25.0.5.0.5.8_x64_linux.tar.gz"),
    },
    ["dragonwell 25.0.5"] = {
        file(pkg("25.0.5"), "Alibaba_Dragonwell_Extended_25.0.5.0.5.8_x64_linux-jmods.tar.gz"),
        file(pkg("25.0.5"), "Alibaba_Dragonwell_Standard_25.0.5.0.5.8_x64_linux-jmods.tar.gz"),
        file(pkg("25.0.5"), "Alibaba_Dragonwell_Extended_25.0.5.0.5.8_x64_linux.tar.gz"),
    },
    ["windows dragonwell"] = {
        file(pkg("25.0.5.1", false, "zip"), "Alibaba_Dragonwell_Extended_25.0.5.1.6.2_x64_windows-jmods.zip"),
        file(pkg("25.0.5.1", false, "zip"), "Alibaba_Dragonwell_Extended_25.0.5.1.6.2_x64_windows.zip"),
    },
    -- Among OJDKBuild's Windows JDKs Foojay lists JREs, installer bundles, which
    -- have the JDK one directory down, and RHEL 6 builds for Linux.
    ["windows ojdk_build 11.0.14"] = {
        file(pkg("11.0.14", false, "zip"), "java-11-openjdk-11.0.14.9-2.windows.ojdkbuild.x86_64.installer_bundle.zip"),
        file(pkg("11.0.14", false, "zip"), "java-11-openjdk-11.0.14.9-2.windows.ojdkbuild.x86_64.zip"),
    },
    ["windows ojdk_build 8.0.161"] = {
        file(pkg("8.0.161+14", false, "zip"), "java-1.8.0-openjdk-1.8.0.161-3.b14.el6_9.x86_64.zip"),
        file(pkg("8.0.161+14", false, "zip"), "java-1.8.0-openjdk-1.8.0.161-1.b14.ojdkbuild.windows.x86_64.zip"),
    },
    ["windows ojdk_build"] = {
        file(pkg("17.0.3", false, "zip"), "java-17-openjdk-17.0.3.0.6-1.jre.win.x86_64.zip"),
        file(pkg("17.0.3", false, "zip"), "java-17-openjdk-17.0.3.0.6-1.win.x86_64.zip"),
        file(pkg("11.0.14", false, "zip"), "java-11-openjdk-11.0.14.9-2.windows.ojdkbuild.x86_64.installer_bundle.zip"),
        file(pkg("11.0.14", false, "zip"), "java-11-openjdk-11.0.14.9-2.windows.ojdkbuild.x86_64.zip"),
        file(pkg("8.0.161+14", false, "zip"), "java-1.8.0-openjdk-1.8.0.161-3.b14.el6_9.x86_64.zip"),
        file(pkg("8.0.161+14", false, "zip"), "java-1.8.0-openjdk-1.8.0.161-1.b14.ojdkbuild.windows.x86_64.zip"),
    },
}

-- The 13 distributions added after release 0.6.2, with their Foojay name and the
-- newest release of a major each lists on Linux x64 (2026-10-20). Their
-- versions follow Foojay's java_version, GraalVM's own numbers for GraalVM CE
-- and Gluon GraalVM.
local others = {
    { "adpt", "aoj", "16.0.1" },
    { "adptj9", "aoj_openj9", "16.0.1" },
    { "eliya", "eliya", "25.0.3" },
    { "gln", "gluon_graalvm", "23+25" },
    { "grl8", "graalvm_ce8", "21.3.1" },
    { "grl11", "graalvm_ce11", "22.3.3" },
    { "grl16", "graalvm_ce16", "21.2" },
    { "grl17", "graalvm_ce17", "22.3.3" },
    { "grl19", "graalvm_ce19", "22.3.1" },
    { "ojdkbld", "ojdk_build", "11.0.15", "zip" },
    { "opnlgc", "openlogic", "25.0.4+7" },
    { "rdht", "redhat", "21.0.8+9", "tar.xz" },
    { "semcrt", "semeru_certified", "25.0.4" },
}
for _, other in ipairs(others) do
    foojay[other[2]] = foojay[other[2]] or { pkg(other[3], false, other[4]) }
end

-- A package of Mandrel or Liberica NIK: its JDK, the GraalVM number it goes by,
-- its file and term_of_support.
local function own(java_version, distribution_version, filename, term_of_support, fx)
    local jdk = file(pkg(java_version, fx), filename, distribution_version)
    jdk.term_of_support = term_of_support
    return jdk
end

-- Mandrel's file names carry the JDK major and Mandrel's number in four parts.
local function mandrel(jdk, number, term_of_support)
    local parts = number
    while select(2, parts:gsub("%.", "")) < 3 do
        parts = parts .. ".0"
    end
    return own(jdk, number, ("mandrel-java%s-linux-amd64-%s-Final.tar.gz"):format(jdk, parts), term_of_support)
end

-- BellSoft's file names carry the JDK and NIK's number with BellSoft's build,
-- which distribution_version leaves out, with full- for the JavaFX builds.
local function nik(jdk, number, term_of_support, fx)
    local filename = "bellsoft-liberica-vm-" .. (fx and "full-" or "") .. "openjdk" .. jdk .. "-" .. number
    return own(jdk, number:match("^[^+]*"), filename .. "-linux-amd64.tar.gz", term_of_support, fx)
end

-- Observed on 2026-10-20 for linux/amd64: Foojay gives the numbers Mandrel and
-- Liberica NIK go by as distribution_version, and the JDK as java_version,
-- Mandrel's as the major alone; abridged, in Foojay's order. The plugin asks
-- for every package, as searching does, and picks them by that number.
local own_numbers = {
    mandrel = {
        mandrel("25", "25.0.4.1", "lts"),
        mandrel("25", "25.0.1", "lts"),
        mandrel("24", "24.2.2", "sts"),
        mandrel("22", "24.0.2", "sts"),
        mandrel("22", "24", "sts"),
        mandrel("21", "23.1.12.1", "lts"),
        mandrel("21", "23.1.12", "lts"),
        -- Foojay lists some files twice, as it did Oracle GraalVM 25.0.4.
        mandrel("21", "23.1.12", "lts"),
        mandrel("21", "23.1.8", "lts"),
        mandrel("21", "23.1.3.1", "lts"),
        mandrel("20", "23.0.1.2", "sts"),
        mandrel("17", "23.0.6", "lts"),
        mandrel("17", "23.0.1.2", "lts"),
        mandrel("17", "21.3.6", "lts"),
        mandrel("11", "21.3.6", "lts"),
    },
    liberica_native = {
        nik("25.0.4.1+2", "25.0.4.1+1", "lts"),
        nik("25.0.4.1+2", "25.0.4.1+1", "lts", true),
        -- BellSoft built 25.0.3 twice for the same JDK.
        nik("25.0.3+12", "25.0.3+1", "lts"),
        nik("25.0.3+12", "25.0.3+2", "lts", true),
        nik("25.0.3+12", "25.0.3+2", "lts"),
        nik("25.0.3+12", "25.0.3+1", "lts", true),
        nik("23.0.2+9", "24.1.2+1", "sts"),
        nik("21.0.12.1+2", "23.1.12.1+1", "lts"),
        nik("21.0.8+13", "23.1.8+1", "lts", true),
        nik("21.0.8+13", "23.1.8+1", "lts"),
        nik("20.0.2+10", "23.0.1+1", "lts"),
        nik("17.0.10+13", "23.0.3+1", "lts"),
        nik("17.0.10+13", "22.3.5+1", "sts"),
        nik("17.0.8.1+1", "23.0.1+2", "lts"),
        nik("17.0.8+7", "23.0.1+1", "lts"),
        nik("17.0.5+8", "21.3.3.1+1", "sts"),
        nik("11.0.22+12", "22.3.5+1", "sts"),
        nik("11.0.17+7", "21.3.3.1+1", "sts"),
    },
}

for distribution, packages in pairs(own_numbers) do
    foojay[distribution] = packages
end

local requests = {}
-- What Foojay's record of a package says besides the download, by id: the
-- fields a case sets override those of the stub, which gives the download only
-- (see the checksum cases).
local records = {}
-- The files that checksum_uri points to, by address: the contents, false for a
-- file that is not there, or { error = "..." } for a request that fails. Any
-- other address is not expected.
local files = {}
-- Answers as Foojay and the sites of the checksum files do. Foojay's answers
-- are JSON, which the plugin reads with json.decode.
local function answer(request)
    table.insert(requests, request.url)
    local file = files[request.url]
    if type(file) == "table" then
        return nil, file.error
    elseif file == false then
        return { status_code = 404, body = "Not Found" }
    elseif file ~= nil then
        return { status_code = 200, body = file }
    end
    local body
    if request.url:sub(1, #JDKS) == JDKS then
        local params = {}
        local archive_types = {}
        for key, value in request.url:sub(#JDKS + 1):gmatch("([^&=]+)=([^&]*)") do
            -- Foojay decodes the query string, reading a bare + as a space.
            value = value:gsub("%+", " "):gsub("%%(%x%x)", function(hex)
                return string.char(tonumber(hex, 16))
            end)
            params[key] = value
            if key == "archive_type" then
                archive_types[value] = true
            end
        end
        -- A version stops at a space: 21.0.5 63130 matches every 21.0.5 build.
        local version = params.version:match("^[^ ]*")
        local key = params.distribution
        if version ~= "" then
            key = key .. " " .. version
        end
        if params.operating_system == "windows" or params.operating_system == "macos" then
            key = params.operating_system .. " " .. key
        end
        local packages = foojay[key] or {}
        -- Only the packages of the archive types asked for are listed.
        local result = {}
        for _, package in ipairs(packages) do
            if archive_types[package.archive_type] then
                table.insert(result, package)
            end
        end
        body = { result = result }
    else
        assert(request.url:sub(1, #IDS) == IDS, "unexpected request: " .. request.url)
        local id = request.url:sub(#IDS + 1)
        -- The downloads of GraalVM Community that graal() gives the
        -- host github are on GitHub, where the id puts the file after
        -- it. All others are somewhere else.
        local site = id:sub(1, 7) == "github/" and GITHUB or "https://download.invalid/"
        local record = { direct_download_uri = site .. id }
        for field, value in pairs(records[id] or {}) do
            record[field] = value
        end
        body = { result = { record } }
    end
    return { status_code = 200, body = require("json").encode(body) }
end

-- The libc of the machine is found with ldd (lib/foojay.lua), and the test VM
-- disables io.popen. Answer as glibc's ldd does, so that the lookups do not
-- depend on the machine the tests run on.
io.popen = function(command)
    assert(command == "ldd --version 2>&1", "unexpected command: " .. command)
    return {
        read = function()
            return "ldd (Ubuntu GLIBC 2.43-0ubuntu1) 2.43\n"
        end,
        close = function()
            return true
        end,
    }
end
local plugin = test.load({ os = "linux", arch = "amd64", http = answer })

-- What searching asks Foojay for the distribution of version.
local function searched(version)
    requests = {}
    plugin:Available({ args = { require("distribution_version").parse_version(version).distribution.short_name } })
    return requests[1]
end

local cases = 0
-- Installs version, from a file ending in file_end where given, in one lookup.
-- A bare major asks what searching asks, as Foojay's answers are cached per
-- question and two of them can disagree for a while; any other version asks
-- for itself.
local function check(version, expected, bare, file_end)
    local search = searched(version)
    requests = {}
    local result = plugin:PreInstall({ version = version })
    assert(result.version == expected, version .. ": expected " .. expected .. ", got " .. tostring(result.version))
    if file_end then
        assert(
            result.url:sub(-#file_end) == file_end,
            version .. ": expected ..." .. file_end .. ", got " .. result.url
        )
    end
    local lookups = {}
    for _, url in ipairs(requests) do
        if url:sub(1, #JDKS) == JDKS then
            table.insert(lookups, url)
        end
    end
    assert(
        #lookups == 1
            and (lookups[1] == search) == bare
            and not lookups[1]:find("latest=", 1, true)
            and not lookups[1]:find("distribution_version=", 1, true),
        version .. ": asked " .. table.concat(lookups, " ") .. ", searching asks " .. search
    )
    cases = cases + 1
end

-- Installs version of Oracle GraalVM or GraalVM Community from the named file.
-- The plugin asks Foojay the question searching asks, as Foojay's answers are
-- cached per question and two of them can disagree for a while.
local function check_graalvm(version, expected, filename)
    local search = searched(version)
    requests = {}
    local result = plugin:PreInstall({ version = version })
    assert(result.version == expected, version .. ": expected " .. expected .. ", got " .. tostring(result.version))
    assert(
        result.url:sub(-#filename - 1) == "/" .. filename,
        version .. ": expected " .. filename .. ", got " .. result.url
    )
    local lookups = {}
    for _, url in ipairs(requests) do
        if url:sub(1, #JDKS) == JDKS then
            table.insert(lookups, url)
        end
    end
    assert(
        #lookups == 1 and lookups[1] == search,
        version .. ": asked " .. table.concat(lookups, " ") .. ", searching asks " .. search
    )
    cases = cases + 1
end

-- A bare major installs its newest release, not the GA build.
check("21-tem", "21.0.12.1+1-tem", true)
check("temurin-21", "21.0.12.1+1-tem", true)
check("21", "21.0.2+13", true)
check("21-zulu", "21.0.12.1+1-zulu", true)
check("21-zulu-fx", "21.0.12.1+1-zulu-fx", true)
-- Foojay lists no GraalVM 17 GA build, so this found nothing before.
check_graalvm("17-graal", "17.0.12-graal", "graalvm-jdk-17.0.12_linux-x64_bin.tar.gz")
-- Oracle GraalVM's bare major takes the newest build of its 25.0 line, not a
-- monthly feature release, which installs when named in full.
check_graalvm("25-graal", "25.0.4.1.1-graal", "graalvm-jdk-25.0.4.1.1_linux-x64_bin.tar.gz")
check_graalvm("graalvm-25", "25.0.4.1.1-graal", "graalvm-jdk-25.0.4.1.1_linux-x64_bin.tar.gz")
check_graalvm("25.4.4.1.1-graal", "25.4.4.1.1-graal", "graalvm-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz")
-- Oracle GraalVM and GraalVM Community go by GraalVM's own version, which
-- Foojay gives as distribution_version since 2026-10-20. A version names one
-- release, though 25.0.4.1 shares its Java version with 25.0.4.1.1 and two
-- feature releases, which came first and installed (vfox-java#105).
check_graalvm("25.0.4.1-graal", "25.0.4.1-graal", "graalvm-jdk-25.0.4.1_linux-x64_bin.tar.gz")
check_graalvm("25.0.4.1.1-graal", "25.0.4.1.1-graal", "graalvm-jdk-25.0.4.1.1_linux-x64_bin.tar.gz")
check_graalvm("25.0.4-graal", "25.0.4-graal", "graalvm-jdk-25.0.4_linux-x64_bin.tar.gz")
check_graalvm("25.0.3-graal", "25.0.3-graal", "graalvm-jdk-25.0.3_linux-x64_bin.tar.gz")
-- Zeros padding the release are left out, as Foojay leaves them out of Java
-- versions.
check_graalvm("25.0.4.1.0-graal", "25.0.4.1-graal", "graalvm-jdk-25.0.4.1_linux-x64_bin.tar.gz")
check_graalvm("25.0-graal", "25-graal", "graalvm-jdk-25.0.0_linux-x64_bin.tar.gz")
-- GraalVM Community's feature releases are the only ones it still updates.
-- The newest comes from the GraalVM Download Service, where Foojay links its
-- record under the JDK's version. Foojay lists them under GraalVM's version
-- as well, as it used to, with GitHub downloads, so 25.4.4.1-graalce still
-- installs from there, and a release with a record of each kind installs
-- from the one Foojay lists first.
check_graalvm("25-graalce", "25.4.4.1.1-graalce", "gds/graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz")
check_graalvm(
    "25.4.4.1-graalce",
    "25.4.4.1-graalce",
    "github/graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz"
)
check_graalvm("25.3.4.1-graalce", "25.3.4.1-graalce", "github/graalvm-community-jdk-25i3-25.0.4.1_linux-x64_bin.tar.gz")
check_graalvm("25.0.2-graalce", "25.0.2-graalce", "graalvm-community-jdk-25.0.2_linux-x64_bin.tar.gz")
-- Its 25.0 line ended with 25.0.2, so Foojay's Java version 25.0.4.1 names
-- no release of it, and Oracle GraalVM has no 25.4.4.1.
for distribution, version in pairs({ graalvm_community = "25.0.4.1", graalvm = "25.4.4.1" }) do
    local found = require("foojay").fetchtJdkList(distribution, version)
    assert(#found == 0, distribution .. " " .. version .. ": found " .. tostring(found[1] and found[1].filename))
end
-- $VFOX_JAVA_GITHUB_MIRROR puts a mirror in front of the downloads from GitHub
-- and leaves the others alone. Foojay links GraalVM Community's 25.4.4.1 to
-- GitHub and its 25 to Oracle's download service. The mirror is a table field,
-- as the error cases at the end of the file need.
local mirror = {}
local getenv = os.getenv
os.getenv = function(name)
    if name == "VFOX_JAVA_GITHUB_MIRROR" then
        return mirror.value
    end
    return getenv(name)
end
local function download(version)
    return plugin:PreInstall({ version = version }).url
end
local github = GITHUB .. "github/graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz"
local oracle = "https://download.invalid/gds/graalvm-community-jdk-25i4-25.0.4.1.1_linux-x64_bin.tar.gz"
for _, case in ipairs({
    { nil, github },
    { "https://gh-proxy.org/", "https://gh-proxy.org/" .. github },
    { "https://gh-proxy.org", "https://gh-proxy.org/" .. github },
    { "", github },
}) do
    mirror.value = case[1]
    assert(
        download("25.4.4.1-graalce") == case[2],
        "mirror " .. tostring(case[1]) .. ": " .. download("25.4.4.1-graalce")
    )
    assert(download("25-graalce") == oracle, "mirror " .. tostring(case[1]) .. " changed a download from Oracle")
    assert(download("21-tem") == "https://download.invalid/21.0.12.1+1.tar.gz", "mirror changed a download of Temurin")
    cases = cases + 3
end
-- Windows downloads the zip of the same file.
RUNTIME.osType = "windows"
mirror.value = "https://gh-proxy.org/"
assert(
    download("25.4.4.1-graalce")
        == "https://gh-proxy.org/" .. GITHUB .. "github/graalvm-community-jdk-25i4-25.0.4.1.1_windows-x64_bin.zip",
    "mirror on Windows: " .. download("25.4.4.1-graalce")
)
RUNTIME.osType = "linux"
mirror.value = nil
cases = cases + 1

-- Checksums. Foojay's record of a package names the algorithm of its checksum
-- and holds the digest, or the address of a file that does. PreInstall hands
-- vfox the digest under the name of the algorithm, and vfox verifies the
-- download against it; without one it prints "Checksum is not provided, skip
-- verify...". The digests and files are as Foojay and the vendors had them on
-- 2026-11-02.
local TEMURIN_DIGEST = "f2dc5418092c43003db8f9005c4a286e1c0104fea96ccdd49e8ebd037cac9219"
local LIBERICA_DIGEST = "b0c9756cc59a2a0af415387c808cf550b4181471"
local GRAALCE = "graalvm-community-jdk-25.0.2_linux-x64_bin.tar.gz"
local GRAALCE_URL = GITHUB .. "jdk-25.0.2/" .. GRAALCE
local GRAALCE_DIGEST = "e0be791c8fda4d03b6b0a0cb824fef3149736170057b3a515252b44419606af0"
local JETBRAINS = "jbrsdk_jcef-25.0.4.1-linux-x64-b329.136.tar.gz"
local JETBRAINS_URL = "https://cache-redirector.jetbrains.com/intellij-jbr/" .. JETBRAINS .. ".checksum"
local JETBRAINS_DIGEST = "173f2b8b581c914e1bd1de543f4150f54d3b768d539eef4510baf92489e80924"
    .. "d6e061ccc35089240ae71742adfff8dba4fd9ac581eda209ce396986e91eb526"
local KONA = "TencentKona-25.0.4.b1-jdk_linux-x86_64.tar.gz"
local KONA_URL = "https://github.com/Tencent/TencentKona-25/releases/download/TencentKona-25.0.4/" .. KONA .. ".md5"
local KONA_DIGEST = "78849dd1f67c2159085dcd42e307e76a"
local OPENJDK = "openjdk-25.0.2_linux-x64_bin.tar.gz"
local OPENJDK_URL = "https://download.java.net/java/GA/jdk25.0.2/b1e0dfa218384cb9959bdcb897162d4e/10/GPL/" .. OPENJDK
local OPENJDK_DIGEST = "555ce0821e4fe175ea50d54518cd6fbece9663c1998de529bc6ce429534457df"
-- Temurin's and Liberica's records hold the digest.
records["21.0.8+9.tar.gz"] = {
    filename = "OpenJDK21U-jdk_x64_linux_hotspot_21.0.8_9.tar.gz",
    checksum_type = "sha256",
    checksum = TEMURIN_DIGEST,
    checksum_uri = "",
}
records["25.0.4+9-fx.tar.gz"] = {
    filename = "bellsoft-jdk25.0.4+9-linux-amd64-full.tar.gz",
    checksum_type = "sha1",
    checksum = LIBERICA_DIGEST,
    checksum_uri = "",
}
-- GraalVM Community's 25.0.2 has a file on GitHub that holds the digest alone,
-- and JetBrains' one with its name, a SHA-512. Tencent Kona's is an MD5 in
-- BSD's form. The newest OpenJDK has a file on jdk.java.net.
records[GRAALCE] = {
    direct_download_uri = GRAALCE_URL,
    filename = GRAALCE,
    checksum_type = "sha256",
    checksum = "",
    checksum_uri = GRAALCE_URL .. ".sha256",
}
files[GRAALCE_URL .. ".sha256"] = GRAALCE_DIGEST .. "\n"
records["25.0.4.1+329136.tar.gz"] = {
    filename = JETBRAINS,
    checksum_type = "sha512",
    checksum = "",
    checksum_uri = JETBRAINS_URL,
}
files[JETBRAINS_URL] = JETBRAINS_DIGEST .. "  " .. JETBRAINS .. "\n"
records["25.0.4+1.tar.gz"] = {
    direct_download_uri = "https://github.com/Tencent/TencentKona-25/releases/download/TencentKona-25.0.4/" .. KONA,
    filename = KONA,
    checksum_type = "md5",
    checksum = "",
    checksum_uri = KONA_URL,
}
files[KONA_URL] = "MD5 (" .. KONA .. ") = " .. KONA_DIGEST .. "\n"
records["25.0.2+10.tar.gz"] = {
    direct_download_uri = OPENJDK_URL,
    filename = OPENJDK,
    checksum_type = "sha256",
    checksum = "",
    checksum_uri = OPENJDK_URL .. ".sha256",
}
files[OPENJDK_URL .. ".sha256"] = OPENJDK_DIGEST .. "\n"

-- Installs version, returning what PreInstall returns. What it prints is kept in
-- printed, and the addresses it fetches besides Foojay's in fetched.
local printed, fetched
local function install(version)
    requests = {}
    printed = {}
    local real_print = print
    print = function(...)
        table.insert(printed, table.concat({ ... }, " "))
    end
    local result = plugin:PreInstall({ version = version })
    print = real_print
    fetched = {}
    for _, url in ipairs(requests) do
        if url:sub(1, #JDKS) ~= JDKS and url:sub(1, #IDS) ~= IDS then
            table.insert(fetched, url)
        end
    end
    return result
end

local ALGORITHMS = { "sha256", "sha512", "sha1", "md5" }

-- The digest the result carries under the name of an algorithm. vfox decodes the
-- result into Go strings, so one that is not there comes back empty.
local function digest_of(result, key)
    return result[key] ~= "" and result[key] or nil
end

-- Installs version and checks that the result carries digest under the name of
-- algorithm and under no other (nil for no checksum), that nothing is printed,
-- and that the files fetched are the ones given.
local function check_checksum(version, algorithm, digest, asked)
    local result = install(version)
    for _, key in ipairs(ALGORITHMS) do
        local want = key == algorithm and digest or nil
        assert(
            digest_of(result, key) == want,
            ("%s: %s expected %s, got %s"):format(version, key, tostring(want), tostring(digest_of(result, key)))
        )
    end
    assert(#printed == 0, version .. ": printed " .. table.concat(printed, "; "))
    assert(
        table.concat(fetched, " ") == table.concat(asked, " "),
        version .. ": fetched " .. table.concat(fetched, " ") .. ", expected " .. table.concat(asked, " ")
    )
    cases = cases + 1
    return result
end

-- The digest of the record is taken as it is, and nothing is fetched for it.
check_checksum("21.0.8-tem", "sha256", TEMURIN_DIGEST, {})
check_checksum("25.0.4-librca-fx", "sha1", LIBERICA_DIGEST, {})
-- Where the record holds the address of a file, the file is fetched once and
-- the digest taken from it, whichever way it is written: GraalVM Community's
-- 25.0.2, which vfox warned about, JetBrains', Tencent Kona's and OpenJDK's.
check_checksum("25.0.2-graalce", "sha256", GRAALCE_DIGEST, { GRAALCE_URL .. ".sha256" })
check_checksum("25.0.4.1-jb", "sha512", JETBRAINS_DIGEST, { JETBRAINS_URL })
check_checksum("25.0.4-kona", "md5", KONA_DIGEST, { KONA_URL })
check_checksum("25.0.2-open", "sha256", OPENJDK_DIGEST, { OPENJDK_URL .. ".sha256" })
-- A package Foojay has no checksum for gets none, and nothing is fetched.
check_checksum("21-tem", nil, nil, {})
check_checksum("21.0.5-jb", nil, nil, {})

-- The file on GitHub comes through the mirror, as the download does. The files
-- of other hosts are fetched from where they are, and the mirror serves
-- nothing but what the address says.
mirror.value = "https://gh-proxy.org/"
files["https://gh-proxy.org/" .. GRAALCE_URL .. ".sha256"] = files[GRAALCE_URL .. ".sha256"]
files[GRAALCE_URL .. ".sha256"] = nil
files["https://gh-proxy.org/" .. KONA_URL] = files[KONA_URL]
files[KONA_URL] = nil
local mirrored =
    check_checksum("25.0.2-graalce", "sha256", GRAALCE_DIGEST, { "https://gh-proxy.org/" .. GRAALCE_URL .. ".sha256" })
assert(mirrored.url == "https://gh-proxy.org/" .. GRAALCE_URL, "mirror: the download of " .. mirrored.url)
check_checksum("25.0.4-kona", "md5", KONA_DIGEST, { "https://gh-proxy.org/" .. KONA_URL })
check_checksum("25.0.4.1-jb", "sha512", JETBRAINS_DIGEST, { JETBRAINS_URL })
check_checksum("25.0.2-open", "sha256", OPENJDK_DIGEST, { OPENJDK_URL .. ".sha256" })
check_checksum("21.0.8-tem", "sha256", TEMURIN_DIGEST, {})
files[GRAALCE_URL .. ".sha256"] = files["https://gh-proxy.org/" .. GRAALCE_URL .. ".sha256"]
files["https://gh-proxy.org/" .. GRAALCE_URL .. ".sha256"] = nil
files[KONA_URL] = files["https://gh-proxy.org/" .. KONA_URL]
files["https://gh-proxy.org/" .. KONA_URL] = nil
mirror.value = nil
cases = cases + 1

-- Windows asks for the same checksums of the zips.
RUNTIME.osType = "windows"
local GRAALCE_ZIP = "graalvm-community-jdk-25.0.2_windows-x64_bin.zip"
records[GRAALCE_ZIP] = {
    direct_download_uri = GITHUB .. "jdk-25.0.2/" .. GRAALCE_ZIP,
    filename = GRAALCE_ZIP,
    checksum_type = "sha256",
    checksum = "",
    checksum_uri = GITHUB .. "jdk-25.0.2/" .. GRAALCE_ZIP .. ".sha256",
}
files[GITHUB .. "jdk-25.0.2/" .. GRAALCE_ZIP .. ".sha256"] = GRAALCE_DIGEST .. "\n"
check_checksum("25.0.2-graalce", "sha256", GRAALCE_DIGEST, { GITHUB .. "jdk-25.0.2/" .. GRAALCE_ZIP .. ".sha256" })
RUNTIME.osType = "linux"

-- Where Foojay has a checksum that cannot be used, the install goes on as it
-- did without checksums, so vfox warns, and says why first. Of OpenJDK 25.0.2,
-- whose file is not fetched, cannot be fetched, holds no digest, or one of
-- another algorithm, and whose algorithm vfox does not verify.
local OPENJDK_SHA = OPENJDK_URL .. ".sha256"
local function check_unverified(version, reason, asked)
    local result = install(version)
    for _, key in ipairs(ALGORITHMS) do
        assert(
            digest_of(result, key) == nil,
            ("%s: %s expected none, got %s"):format(version, key, tostring(result[key]))
        )
    end
    assert(result.version == "25.0.2+10" and result.url == OPENJDK_URL, version .. ": the install changed")
    -- The reason is the whole text, or, as { start, ending }, only its two ends:
    -- the middle is what Go and the test runner add around a failed request.
    local line, head = printed[1] or "", "Cannot verify the download: "
    local told
    if type(reason) == "table" then
        told = line:sub(1, #head + #reason[1]) == head .. reason[1] and line:sub(-#reason[2]) == reason[2]
    else
        told = line == head .. reason
    end
    assert(#printed == 1 and told, version .. ": printed " .. table.concat(printed, "; "))
    assert(
        table.concat(fetched, " ") == table.concat(asked, " "),
        version .. ": fetched " .. table.concat(fetched, " ") .. ", expected " .. table.concat(asked, " ")
    )
    cases = cases + 1
end
files[OPENJDK_SHA] = false
check_unverified("25.0.2-open", "failed to fetch " .. OPENJDK_SHA .. ": status_code => 404", { OPENJDK_SHA })
files[OPENJDK_SHA] = { error = "context deadline exceeded" }
check_unverified(
    "25.0.2-open",
    { "failed to fetch " .. OPENJDK_SHA .. ": ", "context deadline exceeded" },
    { OPENJDK_SHA }
)
files[OPENJDK_SHA] = "<html><body>Blocked by the firewall</body></html>"
check_unverified("25.0.2-open", OPENJDK_SHA .. " has no digest", { OPENJDK_SHA })
files[OPENJDK_SHA] = KONA_DIGEST .. "\n"
check_unverified("25.0.2-open", OPENJDK_SHA .. " has a digest of 32 digits, where sha256 has 64", { OPENJDK_SHA })
files[OPENJDK_SHA] =
    "9dd0198ecddb04d9d04a58dd40d4499918300538a81a7504496848abb601a9c7  openjdk-25.0.2_macos-aarch64_bin.tar.gz\n"
check_unverified("25.0.2-open", OPENJDK_SHA .. " has no digest for " .. OPENJDK, { OPENJDK_SHA })
records["25.0.2+10.tar.gz"].checksum_type = "sha3_256"
check_unverified("25.0.2-open", "vfox cannot verify a sha3_256 checksum", {})
-- Once the file can be read, the install is verified again.
records["25.0.2+10.tar.gz"].checksum_type = "sha256"
files[OPENJDK_SHA] = OPENJDK_DIGEST .. "\n"
check_checksum("25.0.2-open", "sha256", OPENJDK_DIGEST, { OPENJDK_SHA })

-- Early-access builds go by their Java version.
check("26.ea.13-graal", "26-ea+13-graal", false)
-- Anything longer than a major still matches exactly.
check("21.0.8-tem", "21.0.8+9-tem", false)
check("28.ea", "28-ea+19", false)
-- A build number installs that build, not the newest one of its release.
check("28.ea.15", "28-ea+15", false)
check("21.0.5+63130-jb", "21.0.5+63130-jb", false)
-- OpenJDK versions carry no suffix, however the input spells the distribution.
check("25.0.2-open", "25.0.2+10", false)
check("openjdk-25.0.2", "25.0.2+10", false)

-- Searching lists every release, not only the newest one.
requests = {}
plugin:Available({ args = { "tem" } })
assert(#requests == 1 and not requests[1]:find("latest=", 1, true), "Available: unexpected lookup " .. requests[1])

-- Searching lists OpenJDK versions without a suffix, the way PreInstall names
-- them, so vfox marks them installed whether the query is open, openjdk or all.
local function listed(query)
    local versions = {}
    for _, item in ipairs(plugin:Available({ args = { query } })) do
        versions[item.version] = item.note
    end
    return versions
end
for _, query in ipairs({ "open", "openjdk", "all" }) do
    assert(listed(query)["25.0.2+10"], "Available " .. query .. ": 25.0.2+10 is not listed")
end
local all = listed("all")
assert(all["25.0.2+10-tem"] and all["21.0.8+9-tem"], "Available all: Temurin versions lost their suffix")

-- Searching drops the LTS note from GraalVM's feature releases, each
-- superseded within a month, whether it lists one distribution or all.
-- GraalVM's other releases keep it, and so do Mandrel's, though their GraalVM
-- numbers have a non-zero minor up to 24.
for version, note in pairs({
    ["25.4.4.1.1-graal"] = "",
    ["25.1.3-graal"] = "",
    ["25.0.4.1-graal"] = "LTS",
    ["25-graal"] = "LTS",
    ["25.4.4.1.1-graalce"] = "",
    ["25.3.4.1-graalce"] = "",
    ["25.0.2-graalce"] = "LTS",
    ["23.1.12-mandrel"] = "LTS",
}) do
    for _, query in ipairs({ version:match("%-(%a+)$"), "all" }) do
        local got = listed(query)[version]
        assert(got == note, ("Available %s: %s noted %q, want %q"):format(query, version, tostring(got), note))
    end
end

-- Windows asks for zip and tar.gz packages in one lookup: installing takes a
-- version's zip where there is one, and searching lists the releases that ship
-- only as tar.gz too, newest first and each once.
RUNTIME.osType = "windows"
check("21-jb", "21.0.11+1163116-jb", true, ".zip")
check("21.0.5-jb", "21.0.5+79248-jb", false, ".tar.gz")
check_graalvm("25-graal", "25.0.4.1.1-graal", "graalvm-jdk-25.0.4.1.1_windows-x64_bin.zip")
check_graalvm("25-graalce", "25.4.4.1.1-graalce", "gds/graalvm-community-jdk-25i4-25.0.4.1.1_windows-x64_bin.zip")
-- Searching GraalVM lists each release once, under GraalVM's own version and
-- newest first. Of the releases of 25 compared here, the 25.0 line alone has
-- the LTS note. GraalVM Community's 25i4 is listed as 25.4.4.1.1, though
-- Foojay has it as 25.4.4.1 too.
for short, want in pairs({
    graal = "25.4.4.1.1-graal, 25.3.4.1-graal, 25.2.4-graal, 25.1.3-graal, 25.0.4.1.1-graal (LTS), "
        .. "25.0.4.1-graal (LTS), 25.0.4-graal (LTS), 25.0.3-graal (LTS), 25.0.2-graal (LTS), "
        .. "25.0.1-graal (LTS), 25-graal (LTS)",
    graalce = "25.4.4.1.1-graalce, 25.3.4.1-graalce, 25.2.4-graalce, 25.1.3-graalce, 25.0.2-graalce (LTS), "
        .. "25-graalce (LTS)",
}) do
    for _, query in ipairs({ short, "all" }) do
        local entries = {}
        for _, item in ipairs(plugin:Available({ args = { query } })) do
            if item.version:sub(-#short - 1) == "-" .. short and item.version:match("^25") then
                table.insert(entries, item.version .. (item.note == "" and "" or " (" .. item.note .. ")"))
            end
        end
        local got = table.concat(entries, ", ")
        assert(got == want, ("Available %s on Windows lists %s, want %s"):format(query, got, want))
    end
end
local jb = {}
for _, item in ipairs(plugin:Available({ args = { "jb" } })) do
    table.insert(jb, item.version)
end
assert(
    table.concat(jb, " ") == "21.0.11+1163116-jb 21.0.8+895146-jb 21.0.5+79248-jb",
    "Available jb on Windows: unexpected " .. table.concat(jb, " ")
)
-- OJDKBuild's bare major installs the JDK, not the JRE Foojay lists first, and
-- no release installs an installer bundle or a Linux build.
check("17-ojdkbld", "17.0.3-ojdkbld", true, "/java-17-openjdk-17.0.3.0.6-1.win.x86_64.zip")
check("11.0.14-ojdkbld", "11.0.14-ojdkbld", false, ".windows.ojdkbuild.x86_64.zip")
check("8.0.161-ojdkbld", "8.0.161+14-ojdkbld", false, ".b14.ojdkbuild.windows.x86_64.zip")
check("25-albba", "25.0.5.1-albba", true, "/Alibaba_Dragonwell_Extended_25.0.5.1.6.2_x64_windows.zip")
RUNTIME.osType = "linux"

-- The distributions in others install by their short and long names, each from
-- its own Foojay distribution.
for _, other in ipairs(others) do
    local short, long, release, archive_type = other[1], other[2], other[3], other[4]
    local major = release:match("^%d+")
    check(major .. "-" .. short, release .. "-" .. short, true, "." .. (archive_type or "tar.gz"))
    check(long .. "-" .. major, release .. "-" .. short, true, "." .. (archive_type or "tar.gz"))
end
-- Only these distributions ask for another archive type besides tar.gz.
requests = {}
plugin:PreInstall({ version = "21-rdht" })
assert(requests[1]:find("&archive_type=tar.gz&archive_type=tar.xz&", 1, true), "21-rdht: " .. requests[1])
requests = {}
plugin:PreInstall({ version = "21-tem" })
assert(requests[1]:find("&archive_type=tar.gz&operating_system=", 1, true), "21-tem: " .. requests[1])
-- Gluon GraalVM's 22.x releases install their JDK 17 build, which they share a
-- version with the JDK 11 one, listed once by searching.
check("22-gln", "22.1.0.1-gln", true, "/graalvm-svm-java17-linux-gluon-22.1.0.1-Final.tar.gz")
check("21-gln", "21.2-gln", true, "/graalvm-svm-linux-gluon-21.2.0-dev.zip")
requests = {}
local gluon = plugin:PreInstall({ version = "22.1.0.1-gln" })
assert(gluon.url:find("/graalvm-svm-java17-", 1, true) and #requests == 2, "22.1.0.1-gln: " .. gluon.url)
local gln = {}
for _, item in ipairs(plugin:Available({ args = { "gln" } })) do
    table.insert(gln, item.version)
end
assert(
    table.concat(gln, " ") == "23+25-gln 22.1.0.1-gln 21.2-gln",
    "Available gln: unexpected " .. table.concat(gln, " ")
)
-- Dragonwell installs the JDK, not the archive of .jmod files listed before it.
check("25-albba", "25.0.5.1-albba", true, "/Alibaba_Dragonwell_Standard_25.0.5.1.6.2_x64_linux.tar.gz")
check("25.0.5-albba", "25.0.5-albba", false, "/Alibaba_Dragonwell_Extended_25.0.5.0.5.8_x64_linux.tar.gz")
-- OpenLogic installs from a zip on macOS, where it ships no tar.gz.
RUNTIME.osType = "darwin"
check("25-opnlgc", "25.0.4+7-opnlgc", true, ".zip")
RUNTIME.osType = "linux"

-- Installs version of Mandrel or Liberica NIK, which the plugin asks Foojay
-- for as searching does, and checks the end of the file name.
local function check_own_number(version, expected, file_end)
    local search = searched(version)
    requests = {}
    local result = plugin:PreInstall({ version = version })
    assert(result.version == expected, version .. ": expected " .. expected .. ", got " .. tostring(result.version))
    assert(result.url:sub(-#file_end) == file_end, version .. ": expected ..." .. file_end .. ", got " .. result.url)
    local lookups = {}
    for _, url in ipairs(requests) do
        if url:sub(1, #JDKS) == JDKS then
            table.insert(lookups, url)
        end
    end
    assert(
        #lookups == 1 and lookups[1] == search,
        version .. ": asked " .. table.concat(lookups, " ") .. ", searching asks " .. search
    )
    cases = cases + 1
end

-- Mandrel and Liberica NIK install by the GraalVM numbers they go by, which
-- Foojay gave as java_version until October 2026 and now as
-- distribution_version (vfox-java#106). A longer version takes the release it
-- names, not 23.1.12.1 for 23.1.12.
check_own_number("23.1.12-mandrel", "23.1.12-mandrel", "java21-linux-amd64-23.1.12.0-Final.tar.gz")
check_own_number("mandrel-23.1.12", "23.1.12-mandrel", "java21-linux-amd64-23.1.12.0-Final.tar.gz")
check_own_number("23.1.12.0-mandrel", "23.1.12-mandrel", "java21-linux-amd64-23.1.12.0-Final.tar.gz")
check_own_number("23.1.12.1-mandrel", "23.1.12.1-mandrel", "java21-linux-amd64-23.1.12.1-Final.tar.gz")
check_own_number("23.1.8-nik", "23.1.8-nik", "vm-openjdk21.0.8+13-23.1.8+1-linux-amd64.tar.gz")
check_own_number("23.1.8-nik-fx", "23.1.8-nik-fx", "vm-full-openjdk21.0.8+13-23.1.8+1-linux-amd64.tar.gz")
-- A bare major is theirs, not the JDK's, and takes the newest release, which
-- latest=available does not find: it answered 23.1.8 for 21 and 25.0.1 for 25.
check_own_number("23-mandrel", "23.1.12.1-mandrel", "java21-linux-amd64-23.1.12.1-Final.tar.gz")
check_own_number("25-mandrel", "25.0.4.1-mandrel", "java25-linux-amd64-25.0.4.1-Final.tar.gz")
check_own_number("24-mandrel", "24.2.2-mandrel", "java24-linux-amd64-24.2.2.0-Final.tar.gz")
check_own_number("23-nik", "23.1.12.1-nik", "vm-openjdk21.0.12.1+2-23.1.12.1+1-linux-amd64.tar.gz")
-- A release that comes for several JDKs installs the build for the newest.
check_own_number("21-mandrel", "21.3.6-mandrel", "java17-linux-amd64-21.3.6.0-Final.tar.gz")
check_own_number("23.0.1.2-mandrel", "23.0.1.2-mandrel", "java20-linux-amd64-23.0.1.2-Final.tar.gz")
check_own_number("liberica_native-21", "21.3.3.1-nik", "vm-openjdk17.0.5+8-21.3.3.1+1-linux-amd64.tar.gz")
check_own_number("22.3.5-nik", "22.3.5-nik", "vm-openjdk17.0.10+13-22.3.5+1-linux-amd64.tar.gz")
check_own_number("23.0.1-nik", "23.0.1-nik", "vm-openjdk20.0.2+10-23.0.1+1-linux-amd64.tar.gz")
-- Of two builds for the same JDK, BellSoft's later one installs.
check_own_number("25.0.3-nik", "25.0.3-nik", "vm-openjdk25.0.3+12-25.0.3+2-linux-amd64.tar.gz")
check_own_number("25.0.3-nik-fx", "25.0.3-nik-fx", "vm-full-openjdk25.0.3+12-25.0.3+2-linux-amd64.tar.gz")

-- Searching lists their releases newest first by those numbers, each once with
-- the LTS note of the build that installs. Foojay lists them by JDK, 23.0.1.2
-- for JDK 20 before 23.0.6 for JDK 17. JavaFX builds come in between.
for short, want in pairs({
    mandrel = "25.0.4.1-mandrel (LTS), 25.0.1-mandrel (LTS), 24.2.2-mandrel, 24.0.2-mandrel, 24-mandrel, "
        .. "23.1.12.1-mandrel (LTS), 23.1.12-mandrel (LTS), 23.1.8-mandrel (LTS), 23.1.3.1-mandrel (LTS), "
        .. "23.0.6-mandrel (LTS), 23.0.1.2-mandrel, 21.3.6-mandrel (LTS)",
    nik = "25.0.4.1-nik (LTS), 25.0.3-nik (LTS), 24.1.2-nik, 23.1.12.1-nik (LTS), 23.1.8-nik (LTS), "
        .. "23.0.3-nik (LTS), 23.0.1-nik (LTS), 22.3.5-nik, 21.3.3.1-nik",
}) do
    for _, query in ipairs({ short, "all" }) do
        local entries = {}
        for _, item in ipairs(plugin:Available({ args = { query } })) do
            local entry = item.version .. (item.note == "" and "" or " (" .. item.note .. ")")
            if item.version:sub(-#short - 1) == "-" .. short then
                table.insert(entries, entry)
            elseif item.version:sub(-#short - 4) == "-" .. short .. "-fx" then
                assert(item.note:find("JavaFX$"), "Available " .. query .. ": " .. entry)
            end
        end
        local got = table.concat(entries, ", ")
        assert(got == want, ("Available %s lists %s, want %s"):format(query, got, want))
    end
end
assert(listed("nik")["23.1.8-nik-fx"] == "LTS, JavaFX", "Available nik: 23.1.8-nik-fx")

-- A distribution without a version, alone or after an empty one, asks for a
-- version before any lookup (vfox-java#98). Alone it failed with a Lua error;
-- the empty version reached Foojay, which listed every release, and the newest
-- one installed.
for _, case in ipairs({
    {
        "tem",
        "No version in tem; add one, such as 21-tem. Please check available versions with 'vfox search java tem'",
    },
    { "temurin", "No version in temurin; add one, such as 21-tem." },
    { "-tem", "No version in -tem; add one, such as 21-tem." },
    { "temurin-", "No version in temurin-; add one, such as 21-tem." },
    { "zulu-fx", "such as 21-zulu-fx. Please check available versions with 'vfox search java zulu'" },
    { "openjdk", "such as 21-open. Please check available versions with 'vfox search java open'" },
}) do
    requests = {}
    local ok, err = pcall(plugin.PreInstall, plugin, { version = case[1] })
    assert(not ok and tostring(err):find(case[2], 1, true), case[1] .. ": unexpected " .. tostring(err))
    assert(#requests == 0, case[1] .. ": unexpected lookup " .. tostring(requests[1]))
end

-- A longer version of Mandrel or Liberica NIK installs only the release it
-- names, which has no build in its name: there is a Mandrel 23.1.3.1 but no
-- 23.1.3, and Liberica NIK 23.1.8 is named 23.1.8-nik.
for _, version in ipairs({ "23.1.3-mandrel", "23.1.8+1-nik", "26-mandrel" }) do
    requests = {}
    local ok, err = pcall(plugin.PreInstall, plugin, { version = version })
    local want = "No JDK found for " .. version .. " on linux/amd64"
    assert(not ok and tostring(err):find(want, 1, true), version .. ": unexpected " .. tostring(err))
    assert(#requests == 1, version .. ": expected one lookup, got " .. #requests)
end

-- A mirror that vfox would not download from stops a download from GitHub, with
-- a message that names the variable, and leaves the others alone.
mirror.value = "gh-proxy.org"
local ok, err = pcall(plugin.PreInstall, plugin, { version = "25.4.4.1-graalce" })
assert(
    not ok and tostring(err):find("VFOX_JAVA_GITHUB_MIRROR must start with http:// or https://", 1, true),
    "a mirror without a scheme: unexpected " .. tostring(err)
)
assert(download("25-graalce") == oracle, "a mirror without a scheme stopped a download from Oracle")
cases = cases + 2

print("PASS: " .. cases .. " PreInstall Foojay lookup cases")
