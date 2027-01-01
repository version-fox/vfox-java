# 开发

[中文](development.md) | [English](../development.md)

## 目录结构

```
metadata.lua                    插件名、版本，以及把 .sdkmanrc 注册为兼容版本文件
hooks/available.lua             vfox search
hooks/pre_install.lua           vfox install：选择包并给安装后的版本命名
hooks/post_install.lua          macOS：把 Java home 移到安装根目录
hooks/env_keys.lua              JAVA_HOME 和 PATH
hooks/pre_use.lua               vfox use：把输入映射到已安装的版本名
hooks/parse_legacy_file.lua     .sdkmanrc
hooks/detect.lua                vfox link --detect：找出本机已有的 JDK
hooks/pre_uninstall.lua         vfox uninstall：删掉安装时建的 IDEA 链接
lib/jdk_checksum.lua            下载文件的校验和，取自 Foojay 里这个包的记录
lib/distribution_version.lua    发行版名称、版本写法的解析、GraalVM 特性版本的识别
lib/foojay.lua                  向 Foojay 发出的请求，以及对返回结果的修正
lib/github_mirror.lua           从 GitHub 下载时用的镜像
lib/installed_version.lua       与已安装的版本名做匹配
lib/loongnix.lua                Loongnix 归档
lib/detect_jdk.lua              按 release 文件找出已安装的 JDK
lib/idea_links.lua              安装时在 IDEA 目录里建链接（可选）
tests/*_test.lua                离线的钩子测试，由 vfox plugin test 运行
tests/post_install_layouts.lua  PostInstall 处理的 macOS 目录结构，会真实执行它的 shell 脚本
tests/fixtures/loongnix/        Loongnix 归档目录页的一份快照
tests/e2e/                      容器测试，见 e2e.md
Injection.lua                   vfox 注入对象的类型提示，不会被加载
README.md, docs/                文档；README_CN.md 和 docs/zh-CN/ 是中文版
opencode.jsonc                  让本仓库里的 OpenCode 智能体会话不必确认就能执行 git push、gh pr create 和 gh pr comment
```

vfox 加载 `metadata.lua`，命令需要时调用相应的钩子，并向钩子提供全局变量 `PLUGIN` 和 `RUNTIME`（`osType`、`archType`、`version`）。`osType` 和 `archType` 就是 vfox 二进制的 Go `GOOS` 和 `GOARCH`。

## 一条命令会执行什么

| 你执行 | 调用的钩子 |
| --- | --- |
| `vfox search java tem` | `Available` |
| `vfox install java@21-tem` | `PreInstall` 返回 URL 和版本名。vfox 下载并解压，然后调用 `PostInstall` |
| `vfox use java@21-tem` | `PreUse` 返回要选中的已安装版本名，`EnvKeys` 提供环境变量 |
| 已挂载到 Shell，`cd` 进有 `.sdkmanrc` 的目录 | `ParseLegacyFile` |
| `vfox link --detect java` | `Detect` 返回本机已有的 JDK（`lib/detect_jdk.lua`） |
| `vfox uninstall java@21.0.8+9-tem` | `PreUninstall` 删掉安装时建的 IDEA 链接；名字必须精确 |

几条容易踩坑的约定：

- `PreInstall` 返回 `url`、`version` 和 `note`；Foojay 给了校验和时再加上它，键是算法的名字：`sha256`、`sha512`、`sha1` 或 `md5`（见 [foojay.md](foojay.md#校验和)）。`version` 会成为安装后的版本名，所以它带着构建号。
- vfox 用这个键对应的算法计算下载文件的摘要，再把十六进制的结果和这个值原样比较：必须是小写，前后不能有别的东西，否则安装会以 `Checksum error` 失败。所以 `lib/jdk_checksum.lua` 会把摘要从厂商的文件里取出来（`<摘要>  <文件名>`、`MD5 (<文件名>) = <摘要>`）并转成小写，拿不准的摘要宁可不返回。没有校验和时，vfox 打印 `WARNING: Checksum is not provided, skip verify...` 后继续。Foojay 给了校验和却用不上时（比如存放它的文件打不开）也是这样：它不该拦下本来能成功的安装，所以插件只打印原因（`Cannot verify the download: ...`），其余交给 vfox。
- Foojay 的包，`url` 就是它的 `direct_download_uri`；它在 GitHub 上时，前面会加上 `$VFOX_JAVA_GITHUB_MIRROR`（`lib/github_mirror.lua`，见 [mirror.md](mirror.md)）。vfox 只从 `http://` 和 `https://` 开头的地址下载，别的写法它会当成磁盘上的文件。它用 URL 路径的最后一段给下载的文件命名，再按这个名字的扩展名解压，在 URL 前面加个前缀不会影响这一点。
- `PreUse` 返回 Lua 表或 `nil`。只写大版本号时返回 `nil`，让 vfox 自己去匹配。vfox 1.0.13 及以后会拒绝裸字符串，比如 `""`。
- `ParseLegacyFile` 调用 `ctx.getInstalledVersions()` 时不能带参数。vfox 1.x 把它绑定成 Go 的 `func() []string`，会拒绝 `ctx:getInstalledVersions()` 多传的那个参数。vfox 会忽略这个钩子的错误，所以出错时没有任何提示。
- 在 mise 2026.12.22 中，[`ctx.getInstalledVersions()` 调用的是 `Available`](https://github.com/jdx/mise/blob/v2026.12.22/crates/vfox/src/hooks/parse_legacy_file.rs)，会联网列出 OpenJDK 的构建。所以当 `ctx` 有 `args` 而没有 `strategy` 时，`ParseLegacyFile` 跳过这一步，按插件的写法返回文件指定的版本名。vfox 0.4.0 也没有 `strategy`，但它连 `args` 也没有，仍按已安装的版本来匹配。
- vfox 把已安装的版本按字符串降序传给钩子，例如 `21.0.8+9-tem`、`21.0.12+8-tem`、`21.0.1+12-tem`。按前缀匹配时，第一个命中的不一定是最新的，所以 `lib/installed_version.lua` 逐段比较数字。
- `EnvKeys` 不设置 `GRAALVM_HOME`，需要的话由用户自己把它指向某个 GraalVM。

## 命名

安装后的版本名是 `<java_version>[-<简称>][-fx]`，OpenJDK 没有简称，Mandrel 和 Liberica NIK 用 Foojay 的 `distribution_version` 代替 `java_version`，`graal` 和 `graalce` 用 GraalVM 自己的版本号（[versions.md](versions.md#安装后的版本名)）。`lib/distribution_version.lua` 把一个写法解析成版本、发行版和 JavaFX 标志，两种顺序都接受（`21-tem`、`tem-21`）。`lib/installed_version.lua` 把用户输入的版本变成已安装的版本名：先看这个名字本身。只写大版本号时，取这个大版本里已安装的最新版本；其他写法则取这个版本本身，或它的最新构建。`PreUse` 到此为止。`ParseLegacyFile` 还会再退一步，取同一大版本里已安装的最新版本。这两处取一个大版本里的最新版本时，都会跳过 Oracle GraalVM 的特性版本，除非这个大版本里没有装别的版本（`bare_major_skips`，见下文）。

SDKMAN 有些写法不同（`jbr`、`21.0.12.fx-zulu`、`21.0.12-fx+1.1-librca`、`28.0.0+ea.19-open`），`hooks/parse_legacy_file.lua` 里的 `plugin_spelling` 会在解析之前把它们改写成插件自己的写法。对 SDKMAN 已经不再提供的发行版，同一文件里的 `sdkman_flavours` 把 SDKMAN 写在版本号里的虚拟机或 JDK 版本换成简称（`22.3.3.r17-grl` 就是 `22.3.3-grl17`）。对 `sdkman_jdks` 里的 Mandrel 和 Liberica NIK，则是去掉 JDK 版本（`25.0.4.r25-nik` 就是 `25.0.4-nik`）。一个版本同时为两个 JDK 发布时，写了较旧 JDK（由 `older_jdk` 给出）的标识符什么都不选中（`22.1.r11-mandrel`）。SDKMAN 给版本补的零由 `installed_version.unpad` 去掉（`27.0.0+36` 就是 `27+36`）。Oracle GraalVM 和 GraalVM 社区版的标识符（`sdkman_graalvm`）里，`+` 后面的数字是 GraalVM 版本号的第五位，不是构建号，所以 `ParseLegacyFile` 先找用点号写的已安装版本名（`25.0.5.0+3-graal` 就是 `25.0.5.0.3-graal`），再找其他的。简称与 SDKMAN 不同的地方见 [distributions.md](distributions.md#简称与-sdkman-的不同)。

## Foojay

- 查询里的 `+` 必须做百分号编码。Foojay 会把没编码的 `+` 当成空格并丢掉构建号，`21.0.5+63130` 就会匹配 21.0.5 的所有构建。
- `version=21` 只是 GA 构建 `21+35`，所以只写大版本号时和 `vfox search` 发同一个请求，查出全部的包，再由 `lib/foojay.lua` 留下这个大版本的包，顺序沿用 Foojay 的从新到旧。不用 `latest=available` 挑最新的 21.x，因为 Foojay 的结果按请求分别缓存，新版本发布后的半小时里，那个请求的结果里可能有搜索还没列出的构建（见 [foojay.md](foojay.md#插件发出的请求)）。
- Windows 在同一次请求里同时要 `zip` 和 `tar.gz`。JetBrains Runtime 只为较新的构建提供 Windows 的 zip。同一版本两种都有时，`PreInstall` 取 zip。
- 在其他系统上，有几个发行版的部分或全部版本没有 tar.gz，`lib/foojay.lua` 里的 `other_archive_type` 会为它们多要一种格式：Red Hat 要 `tar.xz`，OJDKBuild、OpenLogic 和 Gluon GraalVM 要 `zip`。这两种 vfox 都能解压，这些 zip 包也带着 Unix 权限，所以 `bin/java` 仍然可以执行。
- `lib/foojay.lua` 里的 `own_numbers` 列的是 Mandrel 和 Liberica NIK，它们沿用所基于的 GraalVM 的版本号。Foojay 把这个版本号放在 `distribution_version` 里，把 Java 的版本号放在 `java_version` 里（Mandrel 的 `java_version` 只有大版本号），所以查这两个发行版时和搜索一样查出全部的包，再按 `distribution_version` 挑：写得更具体的版本，只保留与它完全相同的那个；只写大版本号时挑这个大版本里最新的，因为 `latest=available` 对它们会挑出旧版本。结果按版本从新到旧排；同一版本有几个 Java 版本的构建时，Java 最新的在前；为同一个 Java 构建了两次时，BellSoft 后一次的构建在前，两次构建只能从文件名区分。之后 `distribution_version` 写进 `java_version`，钩子就能像对其他发行版一样给它们命名、列出它们。
- Oracle GraalVM 和 GraalVM 社区版按 GraalVM 自己的版本号命名和查找。从 2026 年 10 月起，Foojay 把它放在 `distribution_version` 里，`java_version` 则是 JDK 的版本号。`lib/foojay.lua` 里的 `graalvm_packages` 和 `vfox search` 发同一个请求，查出全部的包，这样安装时看到的构建和搜索列出的一致（见 [foojay.md](foojay.md#插件发出的请求)）。它把每个包改用 GraalVM 的版本号命名（`graalvm_version`：取 `java_version` 和 `distribution_version` 中较新的那个，因为 GraalVM 社区版的特性版本还有一份按老办法列的记录），按从新到旧排序；只写大版本号时留下这个大版本的全部包，更具体的版本则只留下它指的那一个，补的零不算。给 `vfox search` 用时，同一个下载只留一条，用两个名字中较新的那个（`25.4.4.1.1`，不是 `25.4.4.1`）。`latest=available` 在这里也会漏掉版本：2026-10-20 在 Windows 上查 25，结果里有 GraalVM `25.0.4.1`，却没有 `25.0.4.1.1`，两者的 Java 版本都是 25.0.4.1。EA 构建仍按 `version` 查。
- `lib/foojay.lua` 里的 `fixes` 会在钩子拿到结果之前去掉一些包：Foojay 列在 OJDKBuild 的 Windows JDK 里的 JRE、installer bundle 包和 RHEL 6 构建，以及 Gluon GraalVM 22.x 的 JDK 11 构建，它们和 JDK 17 构建共用一个版本号。只写大版本号时，从去掉之后剩下的包里挑。
- 包的记录（`links.pkg_info_uri`）里有 `checksum_type`，以及 `checksum` 或 `checksum_uri`。`lib/jdk_checksum.lua` 里的 `checksum.lookup` 优先取记录自带的摘要，这也不用再发请求，只有记录里没有摘要时才去取那个文件。取文件的函数由 `PreInstall` 传给它，GitHub 上的地址会经过 `$VFOX_JAVA_GITHUB_MIRROR`，所以这个库不需要 `http`，测试也不用为它模拟 `http`。只列了别的包的文件不给出摘要，因为别的文件的摘要会让本来没问题的安装失败：Microsoft 为 macOS 上 11.0.14 的 EA 构建发布的文件，里面写的是 GA 构建。
- Foojay 里同一个名字有两条记录时，`Available` 只列一次。
- GraalVM 社区版每月发布的特性版本（`25.1.3` 起），Foojay 按老办法列的那些标成了 LTS，以前 Oracle GraalVM 的也是这样。`lib/distribution_version.lua` 里的 `is_feature_release` 按次版本号识别它们，`Available` 去掉它们的备注。它只适用于 `graal` 和 `graalce`：Mandrel 和 Liberica NIK 在 24 及以前沿用 GraalVM 的旧版本号，次版本号并不表示特性版本（`mandrel` 的 `23.1.12` 就是 LTS），从 25 起和 JDK 的版本号一致。
- 只有 Oracle GraalVM（`graal`）在只写大版本号时，`PreInstall` 才会跳过特性版本，所以装的是 25.0 系列。一个大版本里只有特性版本时，则保留它们。GraalVM 社区版不做这个过滤，因为特性版本就是它现在发布的全部。这条规则放在 `lib/distribution_version.lua` 的 `bare_major_skips` 里。`PreUse` 和 `ParseLegacyFile` 也用它过滤已安装的版本，这样 `vfox use` 和 `.sdkmanrc` 选中的就是 `PreInstall` 装的那个构建：这个大版本里已安装的、不是特性版本的最新版本，没有的话才取最新的特性版本。没装的版本在 `ParseLegacyFile` 里退到同一大版本的最新版本时，也适用这条规则，除非文件里写的本来就是特性版本（SDKMAN 写作 `25.4.4.1+1-graal`，或者 `25.4.4+1-graal`），这时仍然像以前一样取这个大版本里已安装的最新版本。
- CPU 名字：`arm64` 改成 `aarch64`，Windows 上 `amd64` 改成 `x64`；`darwin` 改成 `macos`。在 Linux 上，由 `ldd --version` 决定是 glibc 还是 musl。

## 测试

钩子测试在离线状态下用 `vfox plugin test` 运行，vfox 1.0.13 及以后版本才有这个命令。它会找出所有 `tests/**/*_test.lua`，每个文件在自己的虚拟机里运行，所以新增一个测试文件不需要在别处登记：

```bash
vfox plugin test .
vfox plugin test . --file tests/pre_use_test.lua
```

请在仓库根目录运行。Test Plugin 工作流安装的是 `.github/workflows/test.yml` 里固定的那个版本，开发容器里装的也是它。

测试文件调用一次 `vfox.test` 的 `test.load()`，再通过它返回的对象调用真实的钩子，比如 `plugin:PreInstall({ version = "21-tem" })`。`test.load` 接受平台（`os`、`arch`）、环境变量（`env`）和一个回答所有 HTTP 请求的函数（`http`）。`lib` 里的模块要在它之后才能 `require`，修改 `RUNTIME.osType` 和 `RUNTIME.archType` 可以换一个平台来试。详见 vfox 的[测试与调试插件](https://vfox.dev/zh-hans/plugins/create/testing.html)。钩子的上下文和返回值会经过 vfox 自己的编解码，所以钩子在 vfox 要表的地方返回一个裸字符串，测试就会失败；返回值里缺的字符串会变成 `""`，而不是 `nil`。

测试用的虚拟机默认禁用 `os.execute` 和 `io.popen`，所以 `tests/pre_install_test.lua` 自己回答判断 glibc 还是 musl 的 `ldd --version`。它把 Foojay 的返回结果放在文件开头的一张表里，键是 `<发行版> [<版本>]`，Windows 和 macOS 的前面再分别加 `windows` 和 `macos`，它的 `http` 函数把这些结果以 JSON 发出去。新增用例需要的返回结果就加在那里，并注明观察到的日期。

`tests/post_install_layouts.lua` 是唯一不叫 `*_test.lua` 的测试：它在自己创建的目录上运行 `PostInstall` 的 shell 脚本，而测试虚拟机不允许这样做。它用 `gopher-lua` 运行，也就是 vfox 内嵌的 Lua 解释器：

```bash
go run github.com/yuin/gopher-lua/cmd/glua@v1.1.1 tests/post_install_layouts.lua
```

Lint、许可证头和容器测试见 [e2e.md](e2e.md#本地检查)。

想对着真实的 Foojay 调用单个钩子，可以用 vfox 1.0.13 及以后版本的 `vfox plugin run`。它不会注册插件，`--os` 和 `--arch` 可以模拟其他平台：

```bash
vfox plugin run . Available --input '{"args":["tem"]}' --json
vfox plugin run . PreInstall --input '{"version":"21-tem"}' --os windows --arch arm64 --json
vfox plugin run . ParseLegacyFile --input '{"filename":".sdkmanrc","filepath":"/tmp/p/.sdkmanrc","installedVersions":["21.0.8+9-tem"]}' --json
```

`vfox --debug <命令>` 会显示 vfox 对钩子做了什么，vfox 吞掉的错误可以靠它找出来。

## 检测已安装的 JDK

`hooks/detect.lua` 为 `vfox link --detect java` 实现 `Detect`：扫描 Gradle 的目录、IntelliJ IDEA 的目录、系统目录（`/usr/lib/jvm`、macOS 上是 `/Library/Java/JavaVirtualMachines`、Windows 上是 `C:\Program Files\*`）、版本管理器 SDKMAN、asdf、mise 和 jabba、Homebrew keg（`/opt/homebrew/opt`、`/usr/local/opt`、Linuxbrew）、Scoop 应用（`~/scoop/apps`）、CI runner 的工具缓存和 `JAVA_HOME`，把找到的每个 JDK 目录以版本、路径和说明返回。winget、Chocolatey 和厂商安装包最终都装到 `Program Files`，所以同一组 Windows 目录就能覆盖；nvm 只管 Node.js，里面没有 Java 可找。

`lib/detect_jdk.lua` 读每个候选目录的 `release` 文件。版本号取运行时的版本，没有则取 `JAVA_RUNTIME_VERSION` 开头的版本加构建号，GraalVM 系取自己的版本号，再加上 `IMPLEMENTOR` 对应的简称，有 JavaFX 的再加 `-fx`，OpenJDK 不加后缀。系统自带的 OpenJDK 映射到无后缀；路径里没有 oracle 的 Oracle Corporation 仍视为 OpenJDK，否则为 `oracle`。Mandrel 的文件就是它基于的 Temurin JDK，没有 Mandrel 自己的版本号，所以会报成 Temurin；没有自己版本号的 Liberica NIK 会报成 Liberica；两种情况下 JDK 本身都能正常使用。认不出的厂商不编造后缀，直接用无后缀的版本号。

未发布：只有在同一个 JDK 主目录里同时找到 `release` 和 `bin/javac`（Windows 上为 `bin\javac.exe`）才会报告该目录。JRE 也可能带有 `release` 文件，而且不一定有 `IMAGE_TYPE` 字段。

`tests/detect_test.lua`（另有 `detect_env_test.lua`、`detect_darwin_test.lua` 和 `detect_windows_test.lua` 分别覆盖环境变量、macOS 和 Windows 的目录）通过 `test.load` 传入平台和环境（`os`、`arch`、`env`），伪造目录列表和 `release` 文件（`io.popen`、`io.open`）而不碰真实的 JDK，覆盖命名规则、macOS 的 bundle 和 Homebrew keg、asdf/mise/jabba/Linuxbrew、Windows 上的 Scoop 嵌套目录和 mise、重复版本和绝不能上报的 `.vfox` 目录。

## 添加发行版

1. 在 Foojay 里找到它的 id（见 [foojay.md](foojay.md)），并确认它在你关心的平台上有包。
2. 在 `lib/distribution_version.lua` 的 `short_name` 里加一行 `["<简称>"] = "<foojay id>"`。SDKMAN 现在或以前有这个发行版的话，用 SDKMAN 的标识符；没有的话，照 SDKMAN 的习惯起一个：短的厂商名保持原样，长的要缩短，多半是去掉元音（`opnlgc`）。SDKMAN 写法不同的话，在 `hooks/parse_legacy_file.lua` 的 `plugin_spelling` 里做映射，并把这个差别补进 [distributions.md](distributions.md#简称与-sdkman-的不同)。
3. 如果它的版本号需要特殊处理，像 GraalVM 和 Mandrel 那样，就在 `lib/foojay.lua` 读 Foojay 返回结果的地方处理（`graalvm_packages`、`own_numbers`）；LTS 标记或只写大版本号时选哪个，在 `hooks/available.lua` 和 `hooks/pre_install.lua` 里处理。如果它在 Windows 以外的系统上没有 tar.gz，就把它的格式加进 `lib/foojay.lua` 的 `other_archive_type`；如果 Foojay 给它列的包有的不能照原样安装，就在同一文件的 `fixes` 里加一条修正。
4. 在 `tests/pre_install_test.lua` 里加一个用例。
5. 更新 `README.md`、[distributions.md](distributions.md) 和 [platforms.md](platforms.md) 里的表，以及 `README.md` 和 distributions.md 里写的发行版数量，再同步对应的中文版（`README_CN.md` 和 `docs/zh-CN/` 下的同名页面）。
6. 如果引入了新的代码路径，也要加进 e2e 矩阵（[e2e.md](e2e.md)）。矩阵之外的发行版仍会运行所有检查，只是跳过 `java.vendor` 断言和 asdf 风格的 `PreUse` 写法。只新增名字、没有新代码路径的发行版，则改加进 `tests/e2e/common/common.go` 的 `nameOnly`，并写上 Foojay 有它的那些 runner 平台。

## 更新平台表

[platforms.md](platforms.md) 的数据取自 Foojay。下面的命令用 14 次请求，按平台打印有构建的发行版。在 Windows 以外的平台上，每个平台的第二次请求和插件一样，查 Red Hat、OJDKBuild、OpenLogic 和 Gluon GraalVM 在那里除 tar.gz 以外提供的格式：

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

id 是 Foojay 的（`oracle_open_jdk` 对应 `open`）。这段命令在 Linux arm64 和 Windows x64 上也会打印 `redhat`，但这些下载都返回 404，所以表里没有算进去。“只有部分版本”一节里的说明，需要对每个发行版、每个平台单独查询，不带 `latest`，再按 `major_version` 分组。

## 已知限制

- 只有 Foojay 给了校验和的包才会校验下载的文件，见 [foojay.md](foojay.md#校验和)。Loongnix 的归档里，每个 tar 包旁边都有一个 `.md5sum` 文件，插件还没有读它。
- `vfox search` 只列 GA 版本。EA 构建要自己写出名字来安装。
- 插件不提供 JRE 包，也不提供 Gluon GraalVM 22.x 的 JDK 11 构建。Mandrel 和 Liberica NIK 的一个版本只能装 Java 最新的那个构建，所以基于 Java 11 的 Mandrel 21.3.6 装不了。
- 只有 Linux loong64 有 Foojay 以外的来源。

## 发布

维护者在默认分支上执行 **Actions → Plugin → Run workflow**，填入不带 `v` 前缀的稳定版插件版本号即可发布。共享工作流 [plugin-manifest-action](https://github.com/version-fox/plugin-manifest-action) 会更新 `metadata.lua`，创建版本提交和标签，并把 ZIP 包和 manifest 发布到本仓库；不需要在本地打标签，也不需要额外的发布令牌。PR 只运行检查。

直接推送版本标签也可以发布，前提是 `PLUGIN.version` 已经与标签一致。发布失败时，重新运行失败的那个作业即可接着发布。工作流引用的是共享的 `@v1` 发布工具，升级这个工具不会发布本插件。包的约定和首次接入的要求，见共享工作流的文档。发布之后，[vfox-plugins](https://github.com/version-fox/vfox-plugins) 里的 `plugins/java.json` 会显示 `vfox add java` 提供的是哪个版本。

### 发布之后

文档里用“未发布”（英文是“Unreleased”）标记比最新发布版更新的内容。发布完成后：

1. 把 [changes.md](changes.md) 里的这些条目移到新版本下面，写上发布日期，并去掉这些标注，两种语言都要处理：`grep -rn -i -e unreleased -e 未发布 docs README*`。
2. 上一个发布版的版本号也要搜一遍：有几句话是拿它做对比的，没有写“未发布”。
3. 引用 Foojay 数据的页面会写明数据取自哪一天。把那些写着“某个东西的最新版本”的引用（2026-11-10 的 `21.0.13+9-tem`）更新一遍，并重新对照 Foojay 检查各张表，见[更新平台表](#更新平台表)。

## 编写文档

英文页面在 `docs/`，中文页面在 `docs/zh-CN/`，文件名相同；README 的中文版是根目录的 `README_CN.md`。每页开头有指向另一种语言的链接。新增的页面要加进两份 README 的“文档”列表。`vfox add java` 打印的 Notes 链接到 `README.md`（`metadata.lua` 里的 `PLUGIN.notes`，e2e 套件会检查），所以 README 要一直保留简称列表和搜索某个发行版的写法。引用 Foojay 数据的页面会写明数据取自哪一天。CI 不检查这些文档，所以你加的命令请自己跑一遍。
