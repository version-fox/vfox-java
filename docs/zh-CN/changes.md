# 变更记录

[中文](changes.md) | [English](../changes.md)

按发布版本列出用户能感受到的变化。GitHub 的 Release 页面列出了对应的 PR。

## 未发布

- [JDK 检测](link.md) 现在能从 mise 自定义数据目录和 Windows 默认目录找到 JDK，链接实际版本而非会变动的别名，也能找到 Windows runner 工具缓存中的 JDK。

- [`vfox link --detect java`](link.md) 会跳过没有编译器的 JRE。0.6.6 版可能把 JRE 链接为同一版本的 JDK，导致之后安装 JDK 时提示已安装。
- [`.sdkmanrc`](sdkmanrc.md) 中的 `java = 21.0.8-tem # LTS` 等配置现在能选中项目指定的 JDK。0.6.6 版遇到空白字符或注释时可能仍使用全局 JDK。如果多行指定了 `java`，则以最后一个非空值为准。
- 在 Linux 上，`vfox install java@25-albba` 和 `java@25.0.5-albba` 现在安装 Dragonwell 的 JDK。0.6.6 版下载的可能是只含 `.jmod` 文件的压缩包，里面没有 `java` 命令，安装却仍显示成功。这样的安装可以用 `vfox install --reinstall java@25.0.5.1-albba` 修复（[#134](https://github.com/version-fox/vfox-java/issues/134)）。
- Microsoft 重新构建的压缩包（如 `java@25.0.5.1+1-ms`）现在会用 Microsoft 发布的 SHA-256 校验。校验和文件里的文件名不带构建号，所以 0.6.6 版安装时会提示 `Cannot verify the download`，并跳过校验。

## 0.6.6（2026-11-10）

- `vfox link --detect java` 会直接采用本机上已有的 JDK，而不用再下载一份：Gradle 的、IntelliJ IDEA 的、系统目录里的，以及 SDKMAN、asdf、mise、jabba、Homebrew、Scoop、CI runner 工具缓存和 `JAVA_HOME` 指向的。需要 vfox 1.1.0 或更高版本。见 [link.md](link.md)。

- 设置 `VFOX_JAVA_JDKS_LINKS=1` 后，每次安装都会在 IDEA 的目录里留一个以版本号命名的链接（`~/.jdks`，macOS 上是 `~/Library/Java/JavaVirtualMachines`，Windows 上是 `%USERPROFILE%\.jdks`），Gradle 和 IntelliJ IDEA 就能找到 vfox 装好的每一个 JDK；`vfox uninstall` 会把当初建的那个链接删掉。见 [link.md](link.md)。

## 0.6.5（2026-11-03）

- `.sdkmanrc` 里写 SDKMAN 给 Oracle GraalVM 和 GraalVM 社区版的标识符时，会选中它指明的版本。SDKMAN 把这两个发行版版本号的第五位写在 `+` 后面：`java=25.0.5.0+3-graal` 选中 `25.0.5.0.3-graal`，`java=25.4.4.1+1-graalce` 选中 `25.4.4.1.1-graalce`。0.6.4 把这个数字当作 25.0.5 的构建号，找不到这样的名字，于是 `25.0.5-graal` 和 `25.0.5.0.3-graal` 都装着时选中前者，而它们是不同的下载（Oracle 把 `25.0.5`、`25.0.5.0.2` 和 `25.0.5.0.3` 发布成了三个文件）；没装 `25.0.5-graal` 时则选 25 里已安装的最新版本：钉在 `25.0.5.0+3-graal` 上的项目，一装了更新的 GraalVM 就会换过去。见 [sdkmanrc.md](sdkmanrc.md#sdkman-的写法)（[#124](https://github.com/version-fox/vfox-java/pull/124)）。

## 0.6.4（2026-11-03）

- vfox 会按 Foojay 给出的校验和校验下载的文件。0.6.3 不给 vfox 任何校验和，所以每次安装最后都有 `WARNING: Checksum is not provided, skip verify...`，下载的内容照单全收，尽管 Foojay 给大多数发行版都列了校验和。现在 `vfox install java@25.0.2-graalce` 会打印 `Verifying checksum e0be791c...`，下载的文件对不上校验和时以 `Checksum error` 终止，什么也不会装上。Dragonwell、Bisheng、Trava、AdoptOpenJDK、OpenLogic、Gluon GraalVM、Corretto，以及其余发行版里较旧的版本，Foojay 没有校验和，vfox 对这些仍然会警告。GitHub 上的校验和文件和下载一样经过 `VFOX_JAVA_GITHUB_MIRROR`。Foojay 给了校验和而插件用不上时，插件会打印原因（`Cannot verify the download: ...`），安装照旧。见 [foojay.md](foojay.md#校验和)。

## 0.6.3（2026-10-20）

- 新增 13 个发行版，Foojay 列出的发行版从此全都有了：AdoptOpenJDK（`adpt`、`adptj9`）、Eliya（`eliya`）、OJDKBuild（`ojdkbld`）、OpenLogic（`opnlgc`）、Red Hat（`rdht`）、Semeru 认证版（`semcrt`）、Gluon GraalVM（`gln`），以及基于 JDK 8 到 19 的 GraalVM CE（`grl8`、`grl11`、`grl16`、`grl17`、`grl19`）。Red Hat 从 tar.xz 包安装；Linux 上的 OJDKBuild、macOS 上的 OpenLogic 和 22.1 以前的 Gluon GraalVM 从 zip 包安装。`.sdkmanrc` 里写 SDKMAN 以前给它们的标识符也认，例如 `11.0.10.j9-adpt`、`22.3.3.r17-grl`。见 [distributions.md](distributions.md)。
- Mandrel 和 Liberica NIK 重新按它们沿用的 GraalVM 版本号安装：`java@23.1.12-mandrel` 和 `java@23.1.8-nik` 能装了，`vfox search java mandrel` 列出全部版本，`java@23-mandrel` 装最新的 23.x，即运行 Java 21 的 `23.1.12.1-mandrel`。2026 年 10 月，Foojay 把这个版本号从 `java_version` 挪到了 `distribution_version`，此后 0.6.2 装这样的版本都报 `No JDK found`，每个 Java 大版本只列一个 Mandrel，`java@21-mandrel` 装的是 Mandrel 23.1.8。这段时间里它装上的版本按 Java 版本号命名（`21-mandrel`、`21.0.12.1+2-nik`），vfox 仍会按这些名字找到它们；想要这个写法现在所指的版本，先把旧的卸载。见 [distributions.md](distributions.md#mandrel-与-liberica-nik-的行为)（[#106](https://github.com/version-fox/vfox-java/issues/106)）。
- `.sdkmanrc` 里写 SDKMAN 给 Mandrel 和 Liberica NIK 的、`.r` 后面带 JDK 版本的标识符，会选中标识符指明的版本：`java=25.0.4.r25-nik` 选中 `25.0.4-nik`，0.6.2 选中的则是同一大版本里已安装的最新版本。一个版本同时为两个 JDK 发布时，插件只装较新 JDK 的构建，所以 `22.1.r11-mandrel` 什么都不会选中。见 [sdkmanrc.md](sdkmanrc.md#sdkman-的写法)（[#109](https://github.com/version-fox/vfox-java/issues/109)）。
- `vfox add java`、`vfox update java` 和 `vfox info java` 打印的 Notes 改成了一个 README 链接，README 里列了全部简称，也写了怎样搜索某个发行版。0.6.2 的 Notes 只给了五个简称，没说怎样列出它们的版本，而 `vfox search java` 只列 OpenJDK（[vfox#390](https://github.com/version-fox/vfox/issues/390)）。
- Oracle GraalVM 和 GraalVM 社区版改按 GraalVM 自己的版本号命名和查找。从 2026 年 10 月起，Foojay 把这个版本号放在 `distribution_version` 里。0.6.2 仍然读 `java_version`，而它现在是 JDK 的版本号，所以 `java@25.0.4.1-graal` 装上的是特性版本 25.4.4.1.1；只要 25.0 系列最新构建所用的 JDK 上已经出了特性版本，`java@25-graal` 也会装上特性版本；`vfox search java graal` 里也一个特性版本都没有。现在 `java@25-graal` 装的是 25.0 系列的最新构建（2026-10-20 是 `25.0.5-graal`），`java@25.0.4.1-graal` 装的就是 GraalVM 25.0.4.1，那个特性版本要写成 `java@25.4.4.1.1-graal`。`java@25-graalce` 装的是 `25.4.4.1.1-graalce`，从 Oracle 的 GraalVM Download Service 下载；0.6.2 从 GitHub 下载同一个文件，起名 `25.4.4.1-graalce`（[#105](https://github.com/version-fox/vfox-java/issues/105)）。
- 在 Foojay 改格式之后用 0.6.2 装的 25.0 版本名，里面可能是特性版本：`25.0.4.1-graal` 是 GraalVM 25.4.4.1.1，`25.0.4-graal` 是 25.2.4，`25.0.3-graal` 是 25.1.3，这几个名字换成 `-graalce` 也一样。名字已经装过的，vfox 不会重装，所以如果 `java -version` 打印的 GraalVM 版本和名字对不上，先 `vfox uninstall` 再重新安装。`25.0.4.1-graalce`、`25.0.4-graalce` 和 `25.0.3-graalce` 现在根本装不上了，因为 GraalVM 社区版的 25.0 系列到 `25.0.2` 为止。
- 只写大版本号（如 `java@21-tem`）时，向 Foojay 发的请求和 `vfox search` 相同，装的是搜索列出的这个大版本里最新的版本。0.6.2 让 Foojay 来挑（`latest=available`），而 Foojay 按请求分别缓存结果，新版本发布后的半小时里，可能装上 `vfox search` 还没列出的构建。Windows x64 和 musl 的 Linux x64 上，Dragonwell 11 现在装 11.0.32 的 Extended 构建，和 `java@11.0.32-albba` 一样；0.6.2 的 `java@11-albba` 装的是 Standard 构建（[#113](https://github.com/version-fox/vfox-java/issues/113)）。
- `vfox use java@25-graal` 和写着 `java=25-graal` 的 `.sdkmanrc`，选中的是 Oracle GraalVM 25.0 系列里已安装的最新构建，也就是 `vfox install java@25-graal` 装的那个。0.6.2 选的是 25 里已安装的最新版本，所以一旦装了特性版本，选中的就是它：装了 `25.0.5-graal` 和 `25.4.4.1.1-graal` 时，`vfox use java@25-graal` 选中后者，而 `vfox install java@25-graal` 报告前者已经安装。现在特性版本要写全版本号才会被选中（`java@25.4.4.1.1-graal`），只写大版本号时，只有 25 里没有装别的版本才会选它。`.sdkmanrc` 里写了没装的 25.0 版本（例如 `java=25.0.3-graal`），退到同一大版本时也这样挑。`java=25.4.4+1-graal` 是 SDKMAN 指明特性版本的写法，仍然选 25 里已安装的最新版本。GraalVM 社区版不受影响，因为特性版本就是它现在发布的全部（[#110](https://github.com/version-fox/vfox-java/issues/110)）。
- `VFOX_JAVA_GITHUB_MIRROR` 让从 GitHub 下载的 JDK 经过镜像，例如 `export VFOX_JAVA_GITHUB_MIRROR=https://gh-proxy.org/`。Foojay 把大多数发行版的 JDK 链接到 GitHub Releases（Temurin、Liberica 和 GraalVM 社区版都在其中）。有些地区访问 github.com 很慢，甚至连不上。值是放在 GitHub 地址前面的前缀，其他主机上的下载不变。见 [mirror.md](mirror.md)。

## 0.6.2（2026-10-18）

- `.sdkmanrc` 在 vfox 1.x 下重新可用。0.6.1 在 vfox 1.x 下会报 `expected 0 arguments for func() []string, got 1`（测试过 1.0.12 和 1.0.13），但 vfox 不会把这个错误显示出来（[#65](https://github.com/version-fox/vfox-java/pull/65)）。
- 只写大版本号的 `vfox use java@21` 在 vfox 1.0.13 下可用。0.6.1 在那里会报 `cannot unmarshal string into plugin.PreUseHookResult`（[#65](https://github.com/version-fox/vfox-java/pull/65)）。
- `.sdkmanrc` 能匹配 SDKMAN 的 `jbr` 和 JavaFX 标识符（[#78](https://github.com/version-fox/vfox-java/pull/78)）、补零的版本（[#85](https://github.com/version-fox/vfox-java/pull/85)）和 EA 标识符（[#88](https://github.com/version-fox/vfox-java/pull/88)、[#96](https://github.com/version-fox/vfox-java/pull/96)）。同一大版本装了多个 JDK 时，会选中文件里指明的那个（[#84](https://github.com/version-fox/vfox-java/pull/84)）。见 [sdkmanrc.md](sdkmanrc.md)。
- 只写大版本号时，安装最新的版本。`java@21-tem` 装的是 `21.0.12.1+1-tem`，不再是 `21+35-tem`（[#74](https://github.com/version-fox/vfox-java/pull/74)）。`java@25-graal` 装的是 25.0 系列的最新构建 `25.0.4.1-graal`，0.6.1 装的是 `25-graal`（[#101](https://github.com/version-fox/vfox-java/pull/101)）。
- `vfox use java@21.0.8-tem` 能找到已安装的 `21.0.8+9-tem`（[#76](https://github.com/version-fox/vfox-java/pull/76)）。带 `-open` 或 `openjdk-` 的 OpenJDK 名字（[#77](https://github.com/version-fox/vfox-java/pull/77)）和补零的版本（[#92](https://github.com/version-fox/vfox-java/pull/92)）同样如此。
- `java@21.0.5+63130-jb` 和 `java@28.ea.15-open` 装的是它们指明的那个构建，不再是这个版本的最新构建（[#83](https://github.com/version-fox/vfox-java/pull/83)）。
- Windows 上的 `vfox search` 会列出只提供 tar.gz 的版本（[#81](https://github.com/version-fox/vfox-java/pull/81)）。
- 插件不再设置 `GRAALVM_HOME`（[#93](https://github.com/version-fox/vfox-java/pull/93)）。
- `java@tem`、`java@-tem` 这种只写发行版的写法会提示补上版本。0.6.1 对前者报 `attempt to index a non-table object(nil) with key 'match'`，对后者则装上最新版本（[#99](https://github.com/version-fox/vfox-java/pull/99)）。
- `vfox search` 不再把 GraalVM 每月发布的特性版本标成 LTS（[#100](https://github.com/version-fox/vfox-java/pull/100)）。
- 仓库有了覆盖 Linux 和 Windows 的容器 e2e 套件，见 [e2e.md](e2e.md)（[#65](https://github.com/version-fox/vfox-java/pull/65)、[#82](https://github.com/version-fox/vfox-java/pull/82)）。

## 0.6.1（2026-09-12）

- macOS 上通过 `bin/java` 的位置来确定 Java home，所以带厂商命名目录或 `Contents/Home` 的压缩包也能用（[#63](https://github.com/version-fox/vfox-java/pull/63)）。

## 0.6.0（2026-09-12）

- 支持在 Linux loong64 上从 Loongnix 归档安装 JDK，见 [loongnix.md](loongnix.md)（[#62](https://github.com/version-fox/vfox-java/pull/62)）。
- `vfox use` 切换 JavaFX 构建时保留 `-fx` 后缀（[#60](https://github.com/version-fox/vfox-java/pull/60)）。
- JetBrains Runtime 可以在 Windows 11 上安装（[#58](https://github.com/version-fox/vfox-java/pull/58)）。

## 0.5.4（2026-06-01）

- EA 构建可以这样安装：`java@26.ea.1-graal`（[#57](https://github.com/version-fox/vfox-java/pull/57)）。

## 0.5.3（2026-01-19）

- 支持用 `-fx` 后缀安装带 JavaFX 的构建（[#48](https://github.com/version-fox/vfox-java/pull/48)），见 [javafx.md](javafx.md)。
- Alpine 等 musl 系统现在装的是 musl 构建（[#50](https://github.com/version-fox/vfox-java/pull/50)）。
- Windows x64 上重新向 Foojay 请求 `x64`，0.5.2 在那里发的是 `amd64`（[#52](https://github.com/version-fox/vfox-java/pull/52)）。

## 0.5.2（2026-01-18）

- arm64 向 Foojay 请求 `aarch64`，这才是它认的名字（[#46](https://github.com/version-fox/vfox-java/pull/46)、[#47](https://github.com/version-fox/vfox-java/pull/47)）。

## 0.5.1（2026-01-02）

- `vfox use java@21` 交给 vfox 处理，由它在已安装的版本里匹配只写了大版本号的输入。

## 0.5.0（2025-09-29）

- 支持 asdf 风格的写法（发行版在前，版本在后），例如 `java@temurin-21`（[#17](https://github.com/version-fox/vfox-java/pull/17)）。

## 0.4.x（2024-04）

- 0.4.0 开始读取 `.sdkmanrc`。
- 0.4.3 在 Linux 上向 Foojay 请求 glibc 构建（[#14](https://github.com/version-fox/vfox-java/pull/14)）。

## 0.1.x 和 0.2.x（2024-04）

- 0.1.0 是第一个发布版，支持 17 个发行版。
- 0.1.2 增加了 `vfox search java all`（[#5](https://github.com/version-fox/vfox-java/pull/5)），并把 `open` 设为默认发行版（[#6](https://github.com/version-fox/vfox-java/pull/6)）。
- 0.2.1 增加了 Liberica Native Image Kit（[#10](https://github.com/version-fox/vfox-java/pull/10)）。
