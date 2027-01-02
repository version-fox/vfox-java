# 问题排查

[中文](troubleshooting.md) | [English](../troubleshooting.md)

## 插件给出的提示

### `No JDK found for 21-bsg on darwin/arm64. Please check available versions with 'vfox search java'`

Foojay 在这个平台上没有对应的包：版本、发行版、带不带 JavaFX，三者要同时对上。提示里的平台是插件实际请求的平台，比如 `linux/amd64`、`darwin/arm64`、`windows/arm64`。检查这三点：

- 这个发行版在这个平台上有没有包，见 [platforms.md](platforms.md)。
- 这个版本是否存在：`vfox search java <发行版>` 列出的是这个平台能装的版本。
- 是不是漏写了发行版。`java@17.0.17` 指的是 jdk.java.net 上的 OpenJDK，它停在 17.0.2。`java@17.0.17-tem` 可以装，见 [versions.md](versions.md#不写发行版)。

提示里出现 `with JavaFX` 或 `without JavaFX`，说明这个版本是有的，只是没有对应的构建（带或不带 JavaFX），见 [javafx.md](javafx.md)。

### `No version in tem; add one, such as 21-tem. Please check available versions with 'vfox search java tem'`

`java@` 后面只有发行版，没有版本。`java@-tem`、`java@temurin-` 和 `java@zulu-fx` 都属于这种情况。

### `Could not extract a valid distribution: 21-foo`

`-` 前后两部分都不是发行版名。名字都是小写，取自 [distributions.md](distributions.md) 里的表。

### `Unsupported distribution: foo`

`vfox search java foo` 报的是这一条。

### `Failed to fetch jdk info from foojay: ...`

向 Foojay 的请求失败了。`status_code =>` 后面是 HTTP 状态码；没有这一段时，后面是网络错误。见下面的[网络](#网络)。第二次请求（取下载链接）失败时，报的是 `Failed to fetch jdk info: ...`。

### `source file not found`

下载时服务器返回 404。厂商会下线旧的构建，而 Foojay 仍保留它们的记录。最常见的是 EA 构建（见 [versions.md](versions.md#早期访问ea构建)）。换一个较新的构建。Red Hat 除了 Linux x64 以外的构建都会报这个错，见 [distributions.md](distributions.md#red-hat-build-of-openjdkrdht)。经过镜像（[mirror.md](mirror.md)）下载时，镜像返回的 404 也会走到这里：取消设置 `VFOX_JAVA_GITHUB_MIRROR` 再试一次。

### `Checksum error`

vfox 打印了 `Checksum error, file: <路径>`，接着是 `failed to install java` 和 `checksum error`，并在解压任何东西之前就停了下来，所以什么也没有装上。下载的文件和 Foojay 给它的校验和对不上，见 [foojay.md](foojay.md#校验和)。最常见的原因是下载中途被截断或损坏：再试一次。如果经过镜像（[mirror.md](mirror.md)）总是出现，可能是镜像给了别的文件，取消设置 `VFOX_JAVA_GITHUB_MIRROR`。没有镜像也出现，则可能是 Foojay 记下校验和之后，厂商换掉了文件：带上发行版和版本，向 [Foojay](https://github.com/foojayio/discoapi) 报告。

### `Cannot verify the download: ...`

Foojay 给这个包列出了校验和，但插件用不上，所以安装照常进行、下载的文件没有校验，下载完成后 vfox 会打印 `WARNING: Checksum is not provided, skip verify...`。冒号后面是原因：存放校验和的文件打不开时是 `failed to fetch <地址>: ...`（见[网络](#网络)），文件里根本没有摘要时是 `<地址> has no digest`（比如防火墙或认证页面返回了一个网页），文件里只列了别的包时是 `<地址> has no digest for <文件>`，算法是 vfox 不认识的则是 `vfox cannot verify a sha3_256 checksum`。第一种再试一次就行。其余两种请带上发行版和版本报告，因为需要修插件，或者 Foojay 的记录有误。

### `VFOX_JAVA_GITHUB_MIRROR must start with http:// or https://, such as https://gh-proxy.org/, but is gh-proxy.org`

这个值不是以 `http://` 或 `https://` 开头。vfox 只从 `http://` 和 `https://` 开头的地址下载，别的写法它会当成磁盘上的文件，所以从 GitHub 下载时，插件在下载开始之前就停在这里；其他下载不读这个变量。改正这个值，或者取消设置这个变量，见 [mirror.md](mirror.md)。

### `java@21-tem is not installed`

`vfox use` 和 `vfox uninstall` 只认已安装的版本。`vfox list java` 能看到它们，名字里带构建号：`21.0.8+9-tem`。`vfox uninstall` 需要写完整的名字。

### macOS 上关于 Java home 的提示

每次在 macOS 上安装都会打印 `Checking Java home layout...`。如果后面跟着 `Failed to normalize Java home`，说明压缩包的目录结构不是插件预期的：`Multiple Java homes found in <dir>`、`No Java home containing bin/java found in <dir>`，或者 `Cannot normalize Java home: destination already exists: <path>`。请带上发行版和版本号来报告。

### Loongnix

`Loongnix JDKs require linux/loong64`、`Foojay does not support loong64; use vfox search java loongnix`、`Choose a Loongnix ABI explicitly`、`No Loongnix JDK found for ...` 和 `No Loongnix JDK packages found` 的含义见 [loongnix.md](loongnix.md)。

## 网络

插件向 Foojay 取版本列表，压缩包则由 vfox 从厂商的服务器下载，常常是 GitHub Releases。对从 GitHub 下载的部分，插件有镜像设置，见 [mirror.md](mirror.md)。

vfox 自己的代理设置对 Foojay 请求和下载都有效：

```bash
vfox config proxy.enable true
vfox config proxy.url http://127.0.0.1:7890
```

`proxy.enable` 为 `false` 时，通常的 `HTTP_PROXY`、`HTTPS_PROXY` 和 `NO_PROXY` 环境变量依然有效。只支持 `http` 和 `https` 代理。

## 看起来不对，其实没问题

- **`vfox search` 里没有你预期的版本。** vfox 会缓存搜索结果 12 小时。`vfox config cache.availableHookDuration 0` 可以关闭缓存。也可能是 Foojay 那边还没有这个版本。
- **装某个 JDK 时出现 `WARNING: Checksum is not provided, skip verify...`。** Foojay 没有给这个包列出校验和（Dragonwell、Bisheng、Trava、AdoptOpenJDK、OpenLogic、Gluon GraalVM、Corretto，以及其余发行版里较旧的版本），vfox 没有可以拿来比对的东西，只能信任下载的内容。Foojay 给了校验和的包，vfox 会打印 `Verifying checksum <摘要>...`，见 [foojay.md](foojay.md#校验和)。
- **安装后的版本名里多了一个你没写的构建号。** `java@21.0.8-tem` 装出来是 `21.0.8+9-tem`。构建号是版本名的一部分，见 [versions.md](versions.md#安装后的版本名)。
- **`vfox install java@21-tem` 和 `vfox install java tem` 做的是不同的事。** 后者是两个 SDK，`java` 和 `tem`。
- **你设置的 `GRAALVM_HOME` 不会被改动。** 插件只设置 `JAVA_HOME` 和 `PATH`。
- **`vfox use java@21` 选中了 `21.3.1-grl11`，而它运行的是 Java 11。** GraalVM CE 8 到 19、23 以前的 Gluon GraalVM，以及 25 以前的 Mandrel 和 Liberica NIK，用的都是 GraalVM 的版本号；对只写大版本号的写法，vfox 只按版本号匹配，不分发行版，见 [distributions.md](distributions.md#按-graalvm-编号的版本)。请写成 `java@21-tem`。
- **`java@21-mandrel` 装上的 Mandrel 运行的是 Java 17。** Mandrel 和 Liberica NIK 的大版本号是 GraalVM 的：`21.3.6-mandrel` 是最新的 Mandrel 21.x。它们为 Java 21 发布的是 23.1.x，所以要写 `java@23-mandrel`，见 [distributions.md](distributions.md#mandrel-与-liberica-nik-的行为)。
- **`native-image` 停在 `Default native-compiler executable 'gcc' not found via environment variable PATH`，或者在最后一步报 `cannot find -lz`。** 插件只安装 JDK，而 `native-image` 需要系统里的 C 工具链和 zlib。Ubuntu 上执行 `sudo apt install --assume-yes build-essential zlib1g-dev` 即可装上，见 [native-image.md](native-image.md#ubuntu)。
- **GraalVM CE 8 到 19（比如 `22.3.3-grl17`）里 `native-image: command not found`。** 这些版本不带 `native-image`，用 `gu install native-image` 添加。`21.3.1-grl8` 上这条命令会失败，见 [native-image.md](native-image.md#graalvm-ce-8-到-19)。

## JDK 在哪里

`JAVA_HOME` 是一个链接，由 `vfox use` 指向你选的 JDK：`--global` 时是 `~/.vfox/sdks/java`，`--project` 时是项目里的 `.vfox/sdks/java`，会话作用域下是 `~/.vfox/tmp` 下的一个目录。想让 IDE 或构建工具跟随全局选择，可以直接指向 `~/.vfox/sdks/java`。要固定指向某个 JDK，`vfox info java@21.0.8+9-tem` 会打印一个目录，JDK 就在其中的 `java-21.0.8+9-tem` 目录里。`~/.vfox` 是 `$VFOX_HOME` 的默认值。设置了 `VFOX_HOME` 之后，JDK（`cache/`）和插件放在那里，`sdks/java` 链接和会话目录仍留在 `~/.vfox`。`storage.sdkPath` 同样可以改变 JDK 的存放位置，见 vfox 的[配置文档](https://vfox.dev/zh-hans/guides/configuration.html)。

IntelliJ IDEA 只会列出它在固定几个位置找到的 JDK：系统常见的 JDK 目录、`JAVA_HOME` 和 `PATH`、它自己下载 JDK 的目录，以及 SDKMAN、asdf、mise、jabba 这类版本管理工具的目录。vfox 不在其中，所以 IDEA 只列出正在使用的那个 JDK（通过 `JAVA_HOME` 和 `PATH` 找到），`cache/` 里的其他 JDK 都不会出现。可以像上面说的那样按路径添加它们，也可以把它们链接到 IDEA 的下载目录 `~/.jdks`（macOS 上是 `~/Library/Java/JavaVirtualMachines`）：

```bash
mkdir -p ~/.jdks
for d in ~/.vfox/cache/java/v-*/java-*; do ln -sfn "$d" ~/.jdks/"$(basename "$d")"; done
```

装了新的 JDK 后再执行一遍，卸载了的 JDK 留下的链接删掉即可。Windows 上的目录是 `%USERPROFILE%\.jdks`，链接用 `mklink /J` 建立。想让 IDEA 不用这些步骤就能找到 JDK，得由 JetBrains 把 vfox 的目录（`~/.vfox/cache/java/v-<版本>/java-<版本>`）加进它的扫描清单。[IDEA-341256](https://youtrack.jetbrains.com/issue/IDEA-341256) 为 RTX（现在叫 mise）提过同样的需求，已经修复；vfox 的需求可以照样到 [IDEA 项目](https://youtrack.jetbrains.com/newIssue?project=IDEA)里提。

反过来，本机上已有、但不是 vfox 装的 JDK，可以用 `vfox link --detect java` 直接采用，而不用再下载一份。如果事先设置了 `VFOX_JAVA_JDKS_LINKS=1`，每次安装本来就会在 IDEA 的目录里留链接，也就不用手工加了。详见 [link.md](link.md)。

## 另一个 Java 遮蔽了 vfox 选择的版本

`vfox use` 之后，如果 `PATH` 中更靠前的目录提供了另一个 `java`，vfox 会给出警告，`vfox doctor` 会报告 `path.shadowed`。SDKMAN!、mise 和 asdf 是常见的第二个 Java 来源。SDKMAN! 要求在 `vfox activate` 之后初始化，所以它的目录可能抢先。可以把这个目录从 `PATH` 中移除，或把 vfox 的初始化行移到它后面。如果想移除另一个 Java，运行 `sdk uninstall java <version>`、`mise uninstall java@<version>` 或 `asdf uninstall java <version>`。mise 也可能把它的 shims 或 installs 目录加入 `PATH`。

## 报告问题

请到 [version-fox/vfox-java](https://github.com/version-fox/vfox-java/issues) 提 issue，附上 `vfox --version` 和 `vfox info java` 的输出、操作系统和 CPU、你执行的命令以及它打印的全部内容。`vfox --debug <命令>` 会打印更多信息。Foojay 数据本身的错误请向 [Foojay](https://github.com/foojayio/discoapi) 反馈。
