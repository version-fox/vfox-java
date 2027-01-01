# Development

[中文](zh-CN/development.md) | [English](development.md)

## Layout

```
metadata.lua                    plugin name, version, and .sdkmanrc as a legacy file
hooks/available.lua             vfox search
hooks/pre_install.lua           vfox install: choose the package and name the install
hooks/post_install.lua          macOS: move the Java home to the install root
hooks/env_keys.lua              JAVA_HOME and PATH
hooks/pre_use.lua               vfox use: map what was typed to an installed name
hooks/parse_legacy_file.lua     .sdkmanrc
hooks/detect.lua                vfox link --detect: find JDKs already on the machine
hooks/pre_uninstall.lua         vfox uninstall: remove the IDEA link the install created
lib/jdk_checksum.lua            the checksum of a download, from Foojay's record of the package
lib/distribution_version.lua    distribution names, parsing of specs, GraalVM feature releases
lib/foojay.lua                  the Foojay request, and fixes to what it answers
lib/github_mirror.lua           the mirror of the downloads from GitHub
lib/installed_version.lua       matching against installed names
lib/loongnix.lua                the Loongnix archive
lib/detect_jdk.lua              finding installed JDKs by their release file
lib/idea_links.lua              opt-in links in IDEA's folder for the installed JDKs
tests/*_test.lua                offline hook tests, run by vfox plugin test
tests/post_install_layouts.lua  the macOS layouts PostInstall handles, with its real shell script
tests/fixtures/loongnix/        a saved copy of the Loongnix archive listing
tests/e2e/                      container tests, see e2e.md
Injection.lua                   type hints for what vfox injects, never loaded
README.md, docs/                the documentation; README_CN.md and docs/zh-CN/ are the Chinese version
opencode.jsonc                  lets OpenCode agent sessions in this repository run git push, gh pr create and gh pr comment without asking
```

vfox loads `metadata.lua`, calls a hook when a command needs it, and puts `PLUGIN` and `RUNTIME` (`osType`, `archType`, `version`) in scope. `osType` and `archType` are Go's `GOOS` and `GOARCH` of the vfox binary.

## What runs for a command

| You run | Hooks |
| --- | --- |
| `vfox search java tem` | `Available` |
| `vfox install java@21-tem` | `PreInstall` returns the URL and the name. vfox downloads and unpacks, then calls `PostInstall` |
| `vfox use java@21-tem` | `PreUse` returns the installed name to select. `EnvKeys` provides the variables |
| a shell hook, `cd` into a directory with `.sdkmanrc` | `ParseLegacyFile` |
| `vfox link --detect java` | `Detect` returns the JDKs already on the machine (`lib/detect_jdk.lua`) |
| `vfox uninstall java@21.0.8+9-tem` | `PreUninstall` removes the IDEA link the install created; the name has to be exact |

A few contracts that cost time to find:

- `PreInstall` returns `url`, `version` and `note`, and the package's checksum where Foojay lists one, under the name of its algorithm: `sha256`, `sha512`, `sha1` or `md5` ([foojay.md](foojay.md#checksums)). `version` becomes the name of the install, which is why it carries the build number.
- vfox hashes the download with the algorithm of that key and compares the hex digest with the value as it stands: lower case, with nothing around it, or the install fails with `Checksum error`. So `lib/jdk_checksum.lua` takes the digest out of the vendor's file (`<digest>  <name>`, `MD5 (<name>) = <digest>`) and lower-cases it, and it returns nothing rather than a digest it is not sure of. Without a checksum vfox prints `WARNING: Checksum is not provided, skip verify...` and goes on. That is also what happens when Foojay lists a checksum that cannot be used, such as a file that does not answer: it must not stop an install that worked before, so the plugin prints why (`Cannot verify the download: ...`) and leaves the rest to vfox.
- For a package from Foojay, `url` is its `direct_download_uri`, behind `$VFOX_JAVA_GITHUB_MIRROR` when it is on GitHub (`lib/github_mirror.lua`, [mirror.md](mirror.md)). vfox downloads from `http://` and `https://` addresses and takes anything else for a file on disk. It names the download after the last part of the URL's path and unpacks it by the extension of that name, which a prefix in front of the URL does not change.
- `PreUse` returns a table or `nil`. For a bare major it returns `nil` so that vfox matches it itself. vfox 1.0.13 and later reject a bare string such as `""`.
- `ParseLegacyFile` calls `ctx.getInstalledVersions()` with no argument. vfox 1.x binds it as a Go `func() []string` and rejects the extra argument that `ctx:getInstalledVersions()` adds. vfox ignores errors from this hook, so the failure is silent.
- In mise 2026.12.22, [`ctx.getInstalledVersions()` calls `Available`](https://github.com/jdx/mise/blob/v2026.12.22/crates/vfox/src/hooks/parse_legacy_file.rs). It lists OpenJDK builds online. When `ctx.args` is present and `ctx.strategy` is absent, `ParseLegacyFile` skips that lookup and returns the requested name in the plugin's spelling. Even vfox 0.4.0, which has no `strategy`, differs here because it has no `args` either.
- vfox hands over the installed versions sorted as strings, descending: `21.0.8+9-tem`, `21.0.12+8-tem`, `21.0.1+12-tem`. The first one that starts with a release is not the right one, so `lib/installed_version.lua` compares numbers one by one.
- `EnvKeys` sets no `GRAALVM_HOME`. Users point it at a GraalVM of their own.

## Names

Installed names are `<java_version>[-<short name>][-fx]`, with no short name for OpenJDK, Foojay's `distribution_version` in place of `java_version` for Mandrel and Liberica NIK, and GraalVM's own version for `graal` and `graalce` ([versions.md](versions.md#installed-names)). `lib/distribution_version.lua` reads a spec into a version, a distribution and the JavaFX flag, in either order (`21-tem`, `tem-21`). `lib/installed_version.lua` turns a version the user typed into an installed name: the name itself first. A bare major then takes the newest installed release of it, and any other version takes the release itself or its newest build. `PreUse` stops there. `ParseLegacyFile` goes one step further and falls back to the newest installed release of the major. Both leave out Oracle GraalVM's feature releases when they take the newest release of a major, unless nothing else of it is installed (`bare_major_skips`, see below).

SDKMAN spells some things differently (`jbr`, `21.0.12.fx-zulu`, `21.0.12-fx+1.1-librca`, `28.0.0+ea.19-open`), and `plugin_spelling` in `hooks/parse_legacy_file.lua` rewrites them into the plugin's before parsing. For the distributions SDKMAN no longer lists, `sdkman_flavours` there turns the virtual machine or JDK in SDKMAN's version into the short name (`22.3.3.r17-grl` is `22.3.3-grl17`). For Mandrel and Liberica NIK (`sdkman_jdks`) the JDK is dropped (`25.0.4.r25-nik` is `25.0.4-nik`). An identifier with the older JDK of a release that comes for two, which `older_jdk` returns, selects nothing (`22.1.r11-mandrel`). `installed_version.unpad` drops the zeros SDKMAN pads releases with (`27.0.0+36` is `27+36`). In the identifiers of Oracle GraalVM and GraalVM Community (`sdkman_graalvm`) the number after the `+` is the fifth number of GraalVM's version and no build, so `ParseLegacyFile` looks for the installed name with a dot before the others (`25.0.5.0+3-graal` is `25.0.5.0.3-graal`). Where the short names differ from SDKMAN's is in [distributions.md](distributions.md#short-names-and-sdkman).

## Foojay

- A `+` in a query has to be percent-encoded. Foojay reads a bare one as a space and drops the build, so `21.0.5+63130` would match every 21.0.5 build.
- `version=21` is the GA build `21+35`, so a bare major asks for every package, the question `vfox search` asks, and `lib/foojay.lua` keeps the major's packages, newest first as Foojay lists them. It does not use `latest=available`, which picks the newest 21.x: Foojay's answers are cached per question, and for half an hour after a release that one can hold a build a search does not list yet ([foojay.md](foojay.md#what-the-plugin-asks)).
- Windows asks for `zip` and `tar.gz` in one request. JetBrains Runtime ships Windows zips for its newer builds only. `PreInstall` takes the zip when a version has both.
- Elsewhere `other_archive_type` in `lib/foojay.lua` adds one archive type for the distributions that ship no tar.gz there for some or all releases: `tar.xz` for Red Hat, `zip` for OJDKBuild, OpenLogic and Gluon GraalVM. vfox unpacks both, and the zips carry their Unix permissions, so `bin/java` stays executable.
- `own_numbers` in `lib/foojay.lua` holds Mandrel and Liberica NIK, which carry the GraalVM version they are built from. Foojay gives it as `distribution_version` and the Java version as `java_version`, for Mandrel the major only, so every package of these two is asked for, as for a search, and picked by `distribution_version`: a longer version keeps only its own release, and a bare major takes the newest of the major, as `latest=available` picks an older one for them. The answer is sorted newest first, then by the newest Java for a release that comes for several, then by BellSoft's later build for the same Java, which only the file name carries. `distribution_version` then goes into `java_version`, so the hooks name and list them like the rest.
- Oracle GraalVM and GraalVM Community go by GraalVM's own version, which Foojay has given as `distribution_version` since October 2026, with the JDK's as `java_version`. `graalvm_packages` in `lib/foojay.lua` asks for every package, the question `vfox search` asks, so that installing sees the builds a search lists ([foojay.md](foojay.md#what-the-plugin-asks)). It renames each package after GraalVM's version (`graalvm_version`: the newer of `java_version` and `distribution_version`, as GraalVM Community's feature releases are also listed the old way round), sorts them newest first, and keeps those of a bare major, or the release a longer version names, without its zero padding. For `vfox search` it keeps a download once, under the newer of its two names (`25.4.4.1.1`, not `25.4.4.1`). `latest=available` would miss releases there too: on 2026-10-20 its answer for 25 on Windows had GraalVM `25.0.4.1` but not `25.0.4.1.1`, both Java 25.0.4.1. Early-access builds still go by `version`.
- `fixes` in `lib/foojay.lua` drops packages before the hooks see them: the JREs, installer bundles and RHEL 6 builds that Foojay lists among OJDKBuild's Windows JDKs, and the JDK 11 builds of Gluon GraalVM's 22.x releases, which share their version with the JDK 17 ones. A bare major picks its release from what they keep.
- The package's record (`links.pkg_info_uri`) holds `checksum_type` and either `checksum` or `checksum_uri`. `checksum.lookup` in `lib/jdk_checksum.lua` takes the digest of the record first, which also costs no request, and fetches the file only where the record has none. `PreInstall` hands it the function that fetches, which sends a GitHub address through `$VFOX_JAVA_GITHUB_MIRROR`, so the library needs no `http` and the tests need no stub for it. A file that lists other packages only gives none, because the digest of another file would fail an install that is fine: Microsoft's file for its EA build of 11.0.14 for macOS names the GA build.
- `Available` lists a name once where Foojay has two records for it.
- Foojay marks GraalVM Community's monthly feature releases (`25.1.3` and on) as LTS where it lists them the old way round, as it did Oracle GraalVM's. `is_feature_release` in `lib/distribution_version.lua` recognises them, by the minor number, and `Available` drops the note. It is for `graal` and `graalce` only: Mandrel and Liberica NIK carry GraalVM's older numbers up to 24, whose minor is no feature release (`mandrel` `23.1.12` is LTS), and the JDK's from 25 on.
- For a bare major of Oracle GraalVM (`graal`) only, `PreInstall` skips the feature releases, so the 25.0 line is installed. A major that has nothing but feature releases keeps them. GraalVM Community is not filtered, because its feature releases are what it still ships. `bare_major_skips` in `lib/distribution_version.lua` holds that rule. `PreUse` and `ParseLegacyFile` apply it to the installed versions as well, so that `vfox use` and a `.sdkmanrc` select the build `PreInstall` installs: the newest installed release of the major that is no feature release, else the newest feature release. `ParseLegacyFile` applies it to the fallback for a release that is not installed too, except when the file names a feature release (`25.4.4.1+1-graal`, as SDKMAN spells one, or `25.4.4+1-graal`), which takes the newest release of the major as before.
- The CPU names are `arm64` to `aarch64`, and on Windows `amd64` to `x64`. `darwin` becomes `macos`. On Linux `ldd --version` decides between glibc and musl.

## Tests

The hook tests run offline under `vfox plugin test`, which vfox 1.0.13 and later has. It finds every `tests/**/*_test.lua` and runs each file in a VM of its own, so a new test file needs no entry anywhere:

```bash
vfox plugin test .
vfox plugin test . --file tests/pre_use_test.lua
```

Run it from the repository root. The Test Plugin workflow installs the release pinned in `.github/workflows/test.yml`, and the dev container carries the same one.

A test file calls `test.load()` from `vfox.test` once, and calls the real hooks through what it returns, as in `plugin:PreInstall({ version = "21-tem" })`. `test.load` takes the platform (`os`, `arch`), the environment variables (`env`) and a function that answers every HTTP request (`http`). The modules in `lib` can be required after it, and `RUNTIME.osType` and `RUNTIME.archType` can be changed to try another platform. See vfox's [Test and debug a plugin](https://vfox.dev/plugins/create/testing.html). The context and the result of a hook go through the decoding vfox does, so a hook that returns a bare string where vfox wants a table fails the test, and a string the result lacks comes back as `""`, not `nil`.

The VM disables `os.execute` and `io.popen`, so `tests/pre_install_test.lua` answers the `ldd --version` that decides between glibc and musl itself. It keeps Foojay's answers in a table at the top, keyed by `<distribution> [<version>]`, with `windows` or `macos` in front for those systems, and its `http` function sends them as JSON. Add the answer a new case needs there, and note the day you observed it.

`tests/post_install_layouts.lua` is the one test that is not a `*_test.lua`: it runs the shell script of `PostInstall` on directories it makes, which the VM does not allow. It runs under `gopher-lua`, the Lua interpreter vfox embeds:

```bash
go run github.com/yuin/gopher-lua/cmd/glua@v1.1.1 tests/post_install_layouts.lua
```

Lint, license headers and the container tests are in [e2e.md](e2e.md#local-checks).

To call a single hook against the real Foojay, vfox 1.0.13 and later has `vfox plugin run`. It does not register the plugin, and `--os` and `--arch` answer for another platform:

```bash
vfox plugin run . Available --input '{"args":["tem"]}' --json
vfox plugin run . PreInstall --input '{"version":"21-tem"}' --os windows --arch arm64 --json
vfox plugin run . ParseLegacyFile --input '{"filename":".sdkmanrc","filepath":"/tmp/p/.sdkmanrc","installedVersions":["21.0.8+9-tem"]}' --json
```

`vfox --debug <command>` shows what vfox does with a hook, which is how to find an error it swallows.

## Detecting installed JDKs

`hooks/detect.lua` implements `Detect` for `vfox link --detect java`: it scans Gradle's provisioning folder (`$GRADLE_USER_HOME/jdks`), IntelliJ IDEA's folder (`~/.jdks`, `~/Library/Java/JavaVirtualMachines` on macOS), the system directories (`/usr/lib/jvm`, `/Library/Java/JavaVirtualMachines` on macOS, `C:\Program Files\*` on Windows), the version managers SDKMAN, asdf, mise and jabba, Homebrew kegs (`/opt/homebrew/opt`, `/usr/local/opt`, Linuxbrew), Scoop apps (`~/scoop/apps`), the CI runner tool cache and `JAVA_HOME`, and reports every JDK home it finds as `{ version, path, note }`. winget, Chocolatey and the vendor installers all land in `Program Files`, so the same Windows roots cover them; nvm manages Node.js only, so there is nothing Java-related to find in it.

`lib/detect_jdk.lua` reads each candidate's `release` file. The version is the runtime version (`SEMANTIC_VERSION`, else the leading `release+build` of `JAVA_RUNTIME_VERSION`), GraalVM's own version (`GRAALVM_VERSION`) for that family, then `-<short name>` from `IMPLEMENTOR` and `-fx` where `MODULES` mentions JavaFX, with no suffix for OpenJDK. System OpenJDKs (Ubuntu, Debian, `N/A`) map to no suffix; Oracle Corporation without `oracle` in the path stays OpenJDK, otherwise it is `oracle`. Mandrel's release file is the Temurin JDK it was built from, with no Mandrel version of its own, so it reports as Temurin (`tem`), and Liberica NIK without its own `GRAALVM_VERSION` reports as Liberica (`librca`); both stay usable JDKs under those names. Unknown vendors report with no suffix instead of a made-up one.

Unreleased: detection requires a compiler in the same home as the `release` file. It checks for `bin/javac` (`bin\javac.exe` on Windows) without running it. A JRE can have a `release` file with no `IMAGE_TYPE` field.

`tests/detect_test.lua` (plus `detect_env_test.lua`, `detect_darwin_test.lua` and `detect_windows_test.lua` for the environment, macOS and Windows roots) takes the platform and the environment through `test.load` (`os`, `arch`, `env`), fakes the directory listings and `release` files (`io.popen`, `io.open`) instead of touching real JDKs, and covers the naming, the macOS bundles and Homebrew kegs (`Contents/Home`, `libexec/openjdk.jdk/Contents/Home`), asdf/mise/jabba/Linuxbrew homes, Scoop's nested apps and mise on Windows, duplicate versions (the first path wins) and the `.vfox`-managed homes that must never be reported.

## Adding a distribution

1. Find its id in Foojay ([foojay.md](foojay.md)), and check that it has packages for the platforms you care about.
2. Add `["<short name>"] = "<foojay id>"` to `short_name` in `lib/distribution_version.lua`. Use SDKMAN's identifier when SDKMAN has or had the distribution. Otherwise make one the way SDKMAN does: keep a short vendor name whole, and cut a longer one down, mostly by dropping vowels (`opnlgc`). If SDKMAN spells it differently, map it in `plugin_spelling` in `hooks/parse_legacy_file.lua`, and add the difference to [distributions.md](distributions.md#short-names-and-sdkman).
3. If its version numbers need special care, as those of GraalVM and Mandrel do, handle them where `lib/foojay.lua` reads Foojay's answer (`graalvm_packages`, `own_numbers`), and its LTS marks or the pick for a bare major in `hooks/available.lua` and `hooks/pre_install.lua`. If it ships no tar.gz outside Windows, add its archive type to `other_archive_type` in `lib/foojay.lua`, and if Foojay lists packages of it that do not install as they are, add a fix to `fixes` there.
4. Add a case to `tests/pre_install_test.lua`.
5. Update the tables in `README.md`, [distributions.md](distributions.md) and [platforms.md](platforms.md), the number of distributions that `README.md` and distributions.md give, and the translations of all of them in `README_CN.md` and `docs/zh-CN`.
6. For a new code path, also add it to the e2e matrix ([e2e.md](e2e.md)). Distributions outside the matrix still run every check except the `java.vendor` assertion and the asdf-style `PreUse` spelling. One that only brings a name goes into `nameOnly` in `tests/e2e/common/common.go` instead, with the runner platforms Foojay has it for.

## Refreshing the platform table

[platforms.md](platforms.md) was taken from Foojay. This prints, for each platform, which distributions have a build there, in 14 requests. Outside Windows a second request per platform asks for the archive types that Red Hat, OJDKBuild, OpenLogic and Gluon GraalVM ship there besides tar.gz, as the plugin does:

```bash
base='https://api.foojay.io/disco/v3.0/packages/jdks?directly_downloadable=true&latest=per_distro'
while read -r name query; do
  printf '%-14s ' "$name"
  {
    curl -s "$base&$query&archive_type=tar.gz" | jq -r '.result[].distribution'
    case $name in windows-*) ;; *)
      curl -s "$base&$query&archive_type=tar.xz&archive_type=zip" | jq -r '.result[].distribution
        | select(. == "redhat" or . == "ojdk_build" or . == "openlogic" or . == "gluon_graalvm")' ;;
    esac
  } | sort -u | tr '\n' ' '; echo
done <<'EOF'
linux-x64 architecture=amd64&operating_system=linux&lib_c_type=glibc
linux-arm64 architecture=aarch64&operating_system=linux&lib_c_type=glibc
alpine-x64 architecture=amd64&operating_system=linux&lib_c_type=musl
alpine-arm64 architecture=aarch64&operating_system=linux&lib_c_type=musl
macos-intel architecture=amd64&operating_system=macos
macos-arm64 architecture=aarch64&operating_system=macos
windows-x64 architecture=x64&operating_system=windows&archive_type=zip
windows-arm64 architecture=aarch64&operating_system=windows&archive_type=zip
EOF
```

The ids are Foojay's (`oracle_open_jdk` is `open`). It prints `redhat` for Linux arm64 and Windows x64 too, which the table leaves out, as those downloads answer 404. The notes under "Only some releases" need one query per distribution and platform without `latest`, grouped by `major_version`.

## Known gaps

- A download is verified only where Foojay lists a checksum for the package, see [foojay.md](foojay.md#checksums). Loongnix's archive has an `.md5sum` file next to each tarball, which the plugin does not read yet.
- `vfox search` lists GA releases only. Early-access builds install by name.
- JRE packages are not offered, and neither are the JDK 11 builds of Gluon GraalVM's 22.x releases. Of a Mandrel or Liberica NIK release only the build for its newest Java installs, so Mandrel 21.3.6 for Java 11 does not.
- Only Linux loong64 has a source besides Foojay.

## Releasing

A maintainer publishes from **Actions → Plugin → Run workflow** on the default branch, entering a stable plugin version without the `v` prefix. The shared workflow, [plugin-manifest-action](https://github.com/version-fox/plugin-manifest-action), updates `metadata.lua`, creates the version commit and the tag, and publishes the ZIP and the manifest in this repository. No local tag or extra release token is needed. Pull requests run the checks only.

Pushing a version tag publishes too, when `PLUGIN.version` already matches the tag. If publication fails, re-run the failed job to resume it. The workflow follows the shared `@v1` release tool, and updating the tool does not release this plugin. The shared workflow's documentation has the package contract and the requirements of a first rollout. Afterwards `plugins/java.json` in [vfox-plugins](https://github.com/version-fox/vfox-plugins) shows the version that `vfox add java` serves.

### After a release

The documentation marks what is newer than the last release with "Unreleased" ("未发布" in Chinese). Once the release is out:

1. Move those entries in [changes.md](changes.md) under the new version, with the date of the release, and take the remarks out, in both languages: `grep -rn -i -e unreleased -e 未发布 docs README*`.
2. Search for the number of the previous release: a few sentences compare against it without saying "Unreleased".
3. Pages that quote Foojay give the day the data was taken. Bring up to date the quotes that name the newest release of something (`21.0.13+9-tem` on 2026-11-10), and check the tables against Foojay again, see [Refreshing the platform table](#refreshing-the-platform-table).

## Writing the docs

English pages are in `docs/`, the Chinese ones in `docs/zh-CN/` under the same names (the Chinese README is `README_CN.md`), and each page starts with a link to the other language. A new page goes into the Documentation list of both READMEs. The notes that `vfox add java` prints link to `README.md` (`PLUGIN.notes` in `metadata.lua`, checked by the e2e suite), so the README keeps the list of short names and the way to search a distribution. Pages that quote Foojay give the day the data was taken. Nothing in CI checks them, so run the commands you add.
