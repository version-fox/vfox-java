# `.sdkmanrc`

[中文](zh-CN/sdkmanrc.md) | [English](sdkmanrc.md)

vfox can read `.sdkmanrc`, the project file of [SDKMAN](https://sdkman.io/), through this plugin (the plugin lists it in `PLUGIN.legacyFilenames`). A project that already pins its JDK for SDKMAN needs no second file for vfox:

```
# .sdkmanrc
java=21.0.8-tem
```

Version 0.6.6 reads the first line that starts with `java=` and ignores other tools such as `maven=3.9.9`.

Unreleased: like [SDKMAN](https://github.com/sdkman/sdkman-cli/blob/6446bf90f7b643eb2d877beac7a463273cfc4fb9/src/main/bash/sdkman-env.sh#L183-L187), the plugin drops the first `#` and everything after it on each line, then removes all whitespace. So `java = 21.0.8-tem # LTS` selects the same JDK as `java=21.0.8-tem`. If several lines set `java`, the last non-empty value wins. A trailing `java=` or `java= # pick later` leaves the previous selection in place.

## Using it

```bash
eval "$(vfox activate bash)"       # once, in ~/.bashrc; other shells: see vfox's quick start

vfox install java@21.0.8-tem       # .sdkmanrc never installs anything
cd my-project                      # holds the .sdkmanrc above
java -version                      # Temurin 21.0.8
```

vfox's shell hook reads the file when you enter the directory and selects the JDK it names. `vfox use` is not needed. The hook is vfox's own, see its [quick start](https://vfox.dev/guides/quick-start.html) for zsh, fish, PowerShell and the others.

- The file is read from the current directory only. In a subdirectory of the project it is not found, as with SDKMAN's `sdk env`.
- A `.vfox.toml` in the same directory that names `java` wins over `.sdkmanrc`. `vfox use --project` writes one.
- In that directory the file also outranks a `vfox use` without `--project`: the next prompt switches back, while `vfox current java` still names the session's choice.
- vfox creates `.vfox/sdks/java` in that directory and does not add `.vfox/` to `.gitignore`, so `git status` lists it. Ignore it yourself.
- The JDK has to be installed already. When nothing installed matches, the file is ignored and no message is printed. `vfox list java` shows what there is.
- `vfox config legacyVersionFile.enable false` turns all legacy files off. `legacyVersionFile.strategy` has no effect on this plugin: the version in the file is what counts.

## Using it with mise (Unreleased)

To use this plugin through mise, link a checkout as the Java plugin and enable Java's idiomatic version files. For a project with `java=21-tem` in `.sdkmanrc`:

```bash
mise plugins link java /path/to/vfox-java
mise install java@21-tem
export MISE_IDIOMATIC_VERSION_FILE_ENABLE_TOOLS=java
mise ls --current java
mise exec -- java -version
```

This applies to the `vfox:java` backend (`mise tool java --backend`). The plugin passes the requested name to mise, translating SDKMAN spellings such as `21.0.5-jbr` to `21.0.5-jb`. Install the same name with mise. The rules below for finding the newest installed build apply to vfox.

## What an identifier selects

The plugin matches the identifier against the JDKs that are installed, in this order:

1. An installed name written as it is: `java=21.0.8+9-tem`, `java=28-ea+19`. For Oracle GraalVM and GraalVM Community the number after the `+` is the fifth number of the version, so `java=25.0.5.0+3-graal` names `25.0.5.0.3-graal`, see [SDKMAN's spellings](#sdkmans-spellings).
2. The release you named, with its newest installed build: `21.0.8-tem` selects `21.0.8+9-tem`.
3. Failing that, the newest installed release of the same major. `21-tem` goes straight to this step.

Step 3 does not check that the release is at least the one named. With only `21.0.8+9-tem` installed, `java=21.0.12-tem` selects it, and so does `java=21.0.3-tem`. A build number that is not installed falls back to the newest installed build of the release (`21.0.8+7-tem` selects `21.0.8+9-tem`). If the major is not installed at all, nothing is selected.

For Oracle GraalVM, step 3 leaves out the monthly feature releases (`25.4.4.1.1-graal`), as `vfox use java@25-graal` does, so `java=25-graal` and `java=25.0.3-graal` select the newest installed build of the 25.0 line. If nothing else of 25 is installed, a feature release is taken. If the file names a feature release that is not installed (SDKMAN has spelled one `25.4.4.1+1-graal` and `25.4.4+1-graal`), the newest installed release of 25 is taken.

It never crosses to another distribution, between a JavaFX build and a plain one, or between an early-access build and a release.

## SDKMAN's spellings

`sdk list java` shows two generations of identifiers side by side. The plugin reads both, and its own names:

| In `.sdkmanrc` | Selects |
| --- | --- |
| `21.0.8-tem` | Temurin 21.0.8, installed as `21.0.8+9-tem` |
| `21.0.5-jbr` | JetBrains Runtime (`jb`), which SDKMAN calls `jbr` |
| `21.0.12.fx-zulu` | Zulu with JavaFX, `21.0.12+8-zulu-fx` (older spelling) |
| `21.0.12-fx+1.1-librca` | Liberica with JavaFX (newer spelling) |
| `21.0.8+1.1-tem` | Temurin 21.0.8, see below |
| `27.0.0+36-librca`, `25.0.1.0+8-open` | `27+36-librca`, `25.0.1+8`: the zeros are dropped |
| `25.0.5.0+3-graal`, `25.4.4.1+1-graalce` | `25.0.5.0.3-graal`, `25.4.4.1.1-graalce`: the number after the `+` is the fifth number of GraalVM's version |
| `28.ea.19-open`, `28.0.0+ea.19-open` | the early-access build `28-ea+19` |
| `25.0.4.r25-nik`, `25.0.2.r25-mandrel` | `25.0.4-nik`, `25.0.2-mandrel`: `.r` and the JDK after it are dropped |
| `11.0.10.hs-adpt`, `11.0.10.j9-adpt` | AdoptOpenJDK with HotSpot, `11.0.10-adpt`, and with OpenJ9, `11.0.10-adptj9` |
| `22.3.3.r17-grl` | GraalVM CE 22.3.3 for JDK 17, `22.3.3-grl17` |
| `22.1.0.1.r17-gln` | Gluon GraalVM 22.1.0.1, `22.1.0.1-gln` |

The last three rows are SDKMAN's identifiers for distributions it no longer lists, with the virtual machine or the JDK in the version, see [distributions.md](distributions.md#short-names-and-sdkman). The plugin installs no JDK 11 build of Gluon GraalVM 22 and no AdoptOpenJDK upstream build, so `22.1.0.1.r11-gln` and `11.0.9.open-adpt` select nothing.

SDKMAN writes the JDK into some versions of Mandrel and Liberica NIK as well, which the plugin names after the GraalVM version alone, see [distributions.md](distributions.md#behavior-of-mandrel-and-liberica-nik). Of a release that comes for two JDKs, the plugin installs only the build for the newer one, so an identifier with the older one selects nothing: `22.1.r11-mandrel`, `23.0.1.r17-nik`. The older JDK is 11 from 21.3 to 22.3.5 and 17 from 23 to 23.0.1.2. `25.r25-mandrel` has only the major and selects the newest installed Mandrel 25, as `java=25-mandrel` does, while SDKMAN installs 25.0.1.0 for it.

SDKMAN also lists CRaC builds of Liberica and Zulu (`21.0.13.0-crac+12-librca`, `25.0.4.1-crac+1-zulu`) and downloads them from the vendors. Foojay lists no CRaC build, so the plugin has none to install, and an identifier with `crac` selects nothing.

The number after `+` in SDKMAN's newer identifiers is a build number, the vendor's (`25.0.5.0+8-tem` is Temurin's build 8, installed as `25.0.5+8-tem`) or SDKMAN's own count of its rebuilds (`21.0.8+1.1-tem`). The plugin looks for an installed build of that number first and otherwise takes the release. Foojay, and so the installed name, has no zero padding, which is why `27.0.0` means the release `27`. A `.0` padding in `sdk list java` is common (`25.0.1.0+8-open`, `21.0.9.0+116386-jbr`), and the plugin reads it as well.

Oracle GraalVM and GraalVM Community are the exception. Their versions have five numbers (`25.0.5.0.3`) where SDKMAN's identifiers have four before the `+`, so SDKMAN writes the fifth after it: `25.0.5.0+3-graal` is GraalVM 25.0.5.0.3, and `25.4.4.1+1-graalce` is the feature release 25.4.4.1.1. That number belongs to the release. Oracle ships `25.0.5`, `25.0.5.0.2` and `25.0.5.0.3` as three different files. The plugin looks for the installed name with the dot first, and failing that goes on with steps 2 and 3 as for any release that is not installed. `vfox install` takes the dotted name only (`java@25.0.5.0.3-graal`), not the identifier.

## Not finding it

If the JDK does not switch:

- The shell hook is not active. `eval "$(vfox activate bash)"` has to run in the shell, not only once somewhere else.
- The shell is in a subdirectory of the one with the file.
- The JDK is not installed, or only another flavour of it is. `java=21.0.8-zulu` does not select a JavaFX build, and `java=21.0.8.fx-zulu` does not select a plain one. Install the one the file names, for example `vfox install java@21.0.8-zulu-fx`.
- A `.vfox.toml` is in the way, or `legacyVersionFile.enable` is `false`.

`vfox --debug env -s bash` prints how the file was parsed.

## Differences from SDKMAN

`sdk env install` installs the JDKs a `.sdkmanrc` names. vfox only selects among what is installed, and you install with `vfox install java@<version>`. An identifier copied from the file is not always a spec that `vfox install` takes: `21.0.8-tem` is, `21.0.12.fx-zulu` is not, and `21.0.12-zulu-fx` is. [sdkman.md](sdkman.md) puts the other commands of the two tools side by side.
