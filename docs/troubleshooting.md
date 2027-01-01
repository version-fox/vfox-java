# Troubleshooting

[中文](zh-CN/troubleshooting.md) | [English](troubleshooting.md)

## Messages from the plugin

### `No JDK found for 21-bsg on darwin/arm64. Please check available versions with 'vfox search java'`

Foojay has no package for that release, distribution and flavour on this platform. The platform in the message is the one the plugin asked for, `linux/amd64`, `darwin/arm64`, `windows/arm64` and so on. Check three things:

- Whether the distribution has anything for the platform at all: [platforms.md](platforms.md).
- Whether the release exists: `vfox search java <distribution>` lists what the platform can install.
- Whether a distribution is missing from the spec. `java@17.0.17` means OpenJDK from jdk.java.net, which stops at 17.0.2. `java@17.0.17-tem` works, see [versions.md](versions.md#without-a-distribution).

`with JavaFX` or `without JavaFX` in the message means the release exists, but not in that flavour. See [javafx.md](javafx.md).

### `No version in tem; add one, such as 21-tem. Please check available versions with 'vfox search java tem'`

The spec holds a distribution and no version. `java@-tem`, `java@temurin-` and `java@zulu-fx` are the same case.

### `Could not extract a valid distribution: 21-foo`

Neither part of the spec is the name of a distribution. Names are lower case and come from the table in [distributions.md](distributions.md).

### `Unsupported distribution: foo`

The same for `vfox search java foo`.

### `Failed to fetch jdk info from foojay: ...`

The request to Foojay failed. After `status_code =>` comes the HTTP status, otherwise the network error. See [Network](#network) below. `Failed to fetch jdk info: ...` is the same for the second request, the one for the download link.

### `source file not found`

The download answered 404. Vendors take old builds down while Foojay keeps their records. Early-access builds are the common case (see [versions.md](versions.md#early-access-builds)). Pick a newer build. Red Hat's builds for anything but Linux x64 all end here, see [distributions.md](distributions.md#red-hat-build-of-openjdk-rdht). Through a mirror ([mirror.md](mirror.md)), a 404 from the mirror ends here too: unset `VFOX_JAVA_GITHUB_MIRROR` and try again.

### `Checksum error`

vfox printed `Checksum error, file: <path>`, then `failed to install java` and `checksum error`, and stopped before it unpacked anything, so nothing is installed. The download does not match the checksum that Foojay lists for it, see [foojay.md](foojay.md#checksums). A download cut short or damaged on the way is the usual cause: try again. If it keeps happening through a mirror ([mirror.md](mirror.md)), the mirror may serve another file, so unset `VFOX_JAVA_GITHUB_MIRROR`. If it happens without one, the vendor may have replaced the file after Foojay recorded its checksum: report it to [Foojay](https://github.com/foojayio/discoapi) with the distribution and version.

### `Cannot verify the download: ...`

Foojay lists a checksum for the package that the plugin could not use, so the install goes on without verifying the download, and vfox prints `WARNING: Checksum is not provided, skip verify...` after it. After the colon comes why: `failed to fetch <address>: ...` when the file that holds the checksum did not answer (see [Network](#network)), `<address> has no digest` when the file holds none (a page that a firewall or a portal answered with, say), `<address> has no digest for <file>` when it lists other packages only, or `vfox cannot verify a sha3_256 checksum` for an algorithm vfox does not know. Trying again fixes the first. Please report the others with the distribution and version, as the plugin or Foojay's record needs a fix.

### `VFOX_JAVA_GITHUB_MIRROR must start with http:// or https://, such as https://gh-proxy.org/, but is gh-proxy.org`

The value does not start with `http://` or `https://`. vfox downloads from `http://` and `https://` addresses only and takes any other for a file on disk, so a download from GitHub stops here before it starts. Other downloads do not read the variable. Fix the value or unset the variable, see [mirror.md](mirror.md).

### `java@21-tem is not installed`

`vfox use` and `vfox uninstall` only know what is installed. `vfox list java` shows it, with names that carry the build number: `21.0.8+9-tem`. `vfox uninstall` needs the whole name.

### Messages about the Java home on macOS

`Checking Java home layout...` is printed during every macOS install. If it is followed by `Failed to normalize Java home`, the archive did not have the layout the plugin expects: `Multiple Java homes found in <dir>`, `No Java home containing bin/java found in <dir>`, or `Cannot normalize Java home: destination already exists: <path>`. Please report it with the distribution and version.

### Loongnix

`Loongnix JDKs require linux/loong64`, `Foojay does not support loong64; use vfox search java loongnix`, `Choose a Loongnix ABI explicitly`, `No Loongnix JDK found for ...` and `No Loongnix JDK packages found` are explained in [loongnix.md](loongnix.md).

## Network

The plugin talks to Foojay for the lists, and vfox downloads the archive from the vendor's server, often GitHub Releases. For the downloads from GitHub the plugin has a mirror setting, see [mirror.md](mirror.md).

vfox's own proxy setting covers both the Foojay requests and the download:

```bash
vfox config proxy.enable true
vfox config proxy.url http://127.0.0.1:7890
```

While `proxy.enable` is `false`, the usual `HTTP_PROXY`, `HTTPS_PROXY` and `NO_PROXY` environment variables apply. Only `http` and `https` proxies are supported.

## Things that look wrong and are not

- **A release you expect is missing from `vfox search`.** vfox keeps the result for 12 hours. `vfox config cache.availableHookDuration 0` turns the cache off. Foojay itself may not have the release yet either.
- **`WARNING: Checksum is not provided, skip verify...` when a JDK installs.** Foojay lists no checksum for that package (Dragonwell, Bisheng, Trava, AdoptOpenJDK, OpenLogic, Gluon GraalVM, Corretto, and older releases of several others), so vfox has nothing to verify the download against and trusts it. Where Foojay lists one, vfox prints `Verifying checksum <digest>...` instead, see [foojay.md](foojay.md#checksums).
- **The installed name has a build number you did not type.** `java@21.0.8-tem` installs `21.0.8+9-tem`. The build is part of the name, see [versions.md](versions.md#installed-names).
- **`vfox install java@21-tem` and `vfox install java tem` do different things.** The second one is two SDKs, `java` and `tem`.
- **A `GRAALVM_HOME` you set is left alone.** The plugin sets `JAVA_HOME` and `PATH` only.
- **`vfox use java@21` selects `21.3.1-grl11`, which runs Java 11.** GraalVM CE 8 to 19, Gluon GraalVM before 23, and Mandrel and Liberica NIK before 25 carry GraalVM's version numbers, and vfox matches a bare major against those, see [distributions.md](distributions.md#versions-numbered-after-graalvm). Write `java@21-tem`.
- **`java@21-mandrel` installs a Mandrel that runs Java 17.** Mandrel's and Liberica NIK's majors are GraalVM's: `21.3.6-mandrel` is the newest Mandrel 21.x. Their releases for Java 21 are 23.1.x, so write `java@23-mandrel`, see [distributions.md](distributions.md#behavior-of-mandrel-and-liberica-nik).
- **`native-image` stops with `Default native-compiler executable 'gcc' not found via environment variable PATH`, or at its last step with `cannot find -lz`.** The plugin installs the JDK and nothing else, and `native-image` needs the system's C toolchain and zlib. On Ubuntu, `sudo apt install --assume-yes build-essential zlib1g-dev` installs them, see [native-image.md](native-image.md#ubuntu).
- **`native-image: command not found` with a GraalVM CE 8 to 19, such as `22.3.3-grl17`.** These come without `native-image`, and `gu install native-image` adds it. It fails for `21.3.1-grl8`, see [native-image.md](native-image.md#graalvm-ce-8-to-19).

## Where the JDK is

`JAVA_HOME` is a link that `vfox use` points at the JDK you chose. For `--global` it is `~/.vfox/sdks/java`, for `--project` it is `.vfox/sdks/java` in the project, and for a session it is a directory under `~/.vfox/tmp`. An IDE or a build tool that should follow your global choice can point at the first. For a fixed JDK, `vfox info java@21.0.8+9-tem` prints a directory, and the JDK is the `java-21.0.8+9-tem` directory inside it. `~/.vfox` is the default `$VFOX_HOME`. When `VFOX_HOME` is set, the JDKs (`cache/`) and the plugins live there, while the `sdks/java` link and the session directories stay in `~/.vfox`. `storage.sdkPath` moves the JDKs too, see vfox's [configuration](https://vfox.dev/guides/configuration.html).

IntelliJ IDEA lists the JDKs it finds in a fixed set of places: the usual system directories, `JAVA_HOME` and `PATH`, the folder it downloads JDKs to, and the directories of version managers such as SDKMAN, asdf, mise and jabba. vfox is not among them, so IDEA offers only the JDK in use, which `JAVA_HOME` and `PATH` lead to, and none of the others in `cache/`. Add those by path as above, or link them into IDEA's download folder, `~/.jdks` (`~/Library/Java/JavaVirtualMachines` on macOS):

```bash
mkdir -p ~/.jdks
for d in ~/.vfox/cache/java/v-*/java-*; do ln -sfn "$d" ~/.jdks/"$(basename "$d")"; done
```

Run it again after installing a JDK, and delete the links of JDKs you uninstalled. On Windows the folder is `%USERPROFILE%\.jdks` and `mklink /J` makes the links. For IDEA to find the JDKs without this, JetBrains has to add vfox's directory, `~/.vfox/cache/java/v-<version>/java-<version>`, to its list. [IDEA-341256](https://youtrack.jetbrains.com/issue/IDEA-341256) asked for that for RTX, now called mise, and was fixed. A request for vfox can be filed the same way in the [IDEA project](https://youtrack.jetbrains.com/newIssue?project=IDEA).

The other direction — a JDK that is already on the machine but was not installed by vfox — is `vfox link --detect java`, which adopts it instead of downloading another copy. And with `VFOX_JAVA_JDKS_LINKS=1` set, each install leaves a link in IDEA's folder in the first place, so there is nothing to add by hand. See [link.md](link.md).

## Another Java shadows the one vfox selected

After `vfox use`, vfox warns when `java` runs from another directory earlier in `PATH`, and `vfox doctor` reports `path.shadowed`. SDKMAN!, mise and asdf are common sources of a second Java. SDKMAN! asks for its init line after `vfox activate`, so its candidate directory can win. Take that directory out of `PATH` or move vfox's activation line after it. To remove the other Java instead, run `sdk uninstall java <version>`, `mise uninstall java@<version>` or `asdf uninstall java <version>`. mise also puts its shims or installs directories on `PATH`.

## Reporting a problem

Open an issue at [version-fox/vfox-java](https://github.com/version-fox/vfox-java/issues) with the output of `vfox --version` and `vfox info java`, the operating system and CPU, the command, and everything it printed. `vfox --debug <command>` prints more. Data that Foojay gets wrong belongs with [Foojay](https://github.com/foojayio/discoapi).
