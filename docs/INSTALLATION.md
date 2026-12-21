# Apex Radio 安装与运行说明

更新时间：2026-12-07

本文件补齐 `AGENTS.md` 第 8 节引用的安装说明。所有路径与版本都来自本机实际环境，
未验证的环节已在对应小节明确标注。

## 1. 开发环境

| 项目 | 版本 / 路径 |
|---|---|
| Flutter SDK | 3.50.0 stable（Dart 3.14.0），位于 `<项目根目录>\.tooling\sdk\flutter` |
| JDK | `%JAVA_HOME%`（Android Gradle Plugin 9.3.1 / Kotlin 2.4.20 需要 JDK 17 以上） |
| Android SDK | `%LOCALAPPDATA%\Android\Sdk` |
| Gradle / AGP / Kotlin | 9.5.0 / 9.3.1 / 2.4.20 |
| minSdk / targetSdk / compileSdk | 24 / 36 / 36 |
| 包名 / 版本 | `dev.apexradio.apex_radio` / `0.1.0+1` |

环境变量（PowerShell）：

```powershell
$env:ANDROID_SDK_ROOT = '%LOCALAPPDATA%\Android\Sdk'
$env:JAVA_HOME = '%JAVA_HOME%'
$env:PATH = '<项目根目录>\.tooling\sdk\flutter\bin;' + $env:PATH
```

不要执行 `flutter upgrade`：工程锁定在上述 SDK 上，升级会改变依赖解析结果。

## 2. 依赖与静态检查

```powershell
Set-Location '<项目根目录>'
flutter pub get
flutter analyze
flutter test
```

当前基线（**2026-12-09 实跑**）：`flutter analyze` 无问题（`No issues found! (ran in 11.6s)`）；`flutter test` **356／356** 通过（`00:14 +356: All tests passed!`），其中日历与提醒专项 **103** 项（按 `test/` 下 **11** 个 `calendar_*.dart` 测试文件实测）、订阅与权限专项 **16** 项（按 `test/` 下 **3** 个 `subscribe_*.dart` 测试文件实测），两项均含在 356 之内，不重复相加。此前记录为 245／245（2026-12-08 13:5x 实跑）、238／238（2026-12-08 11:35 实跑）、231／231（09:0x）、222／222（2026-12-07）、217／217（第一阶段整改轮）——**均为更早时点值**，工程此后仍在并行改动，测试数以每次实跑输出为准。

## 3. 构建 Debug APK

> **2026-12-07 21:49 更正**：本节旧版本写「`flutter build apk --debug` 在本机**必然失败**」。
> 该结论已被**干净克隆**的对照实测证伪（详见第 8 节）：`flutter build apk --debug` 与
> `flutter build apk --release` 在干净克隆里**都成功**。真实原因是工作副本 `build/` 目录中
> 3.75 GB 的陈旧构建状态，不是源码缺陷，也不是 Flutter 或 Kotlin 2.4.20 的必然限制。
> `PROJECT_STATE.md` / `SESSION_HANDOFF.md` / `DECISIONS.md` / `REVIEW_2026_12_07\REMAINING_ISSUES.md`
> 里的同一措辞尚未同步更正，以本节为准。

原始错误输出（确实在工作副本上出现过，保留备查）：

```
Execution failed for task ':google_mlkit_commons:compileDebugKotlin'
   > java.lang.Exception: Could not close incremental caches in
     <项目根目录>\build\google_mlkit_commons\kotlin\compileDebugKotlin\cacheable\caches-jvm\jvm\kotlin:
     class-fq-name-to-source.tab, source-to-classes.tab, internal-name-to-source.tab
（同样失败于 ':url_launcher_android:compileDebugKotlin' 与 ':android_file_picker:compileDebugKotlin'）
BUILD FAILED in 1m 32s
```

对照实验证明：与 Flutter 无关（`gradlew assembleDebug --no-daemon` 同样失败）、
与 Gradle daemon 无关、`-Pkotlin.incremental.useClasspathSnapshot=false` **无效**；
关闭 Kotlin 增量编译（`-Pkotlin.incremental=false`）能绕过该报错。

绕开方式，按推荐顺序：

1. **用干净工作树**（干净克隆或新检出），一条命令即可：

```powershell
$env:ANDROID_SDK_ROOT = '%LOCALAPPDATA%\Android\Sdk'
$env:JAVA_HOME = '%JAVA_HOME%'
$env:PATH = '<项目根目录>\.tooling\sdk\flutter\bin;' + $env:PATH
Set-Location '<项目根目录>'
flutter pub get
flutter build apk --debug
```

2. **把工作副本整个 `build/` 目录移走后重建**：仅清空 `build\<模块>\kotlin` 增量缓存
   **无效**（2026-12-07 实测复发），必须清掉整个 `build/`。

3. **兜底：关闭 Kotlin 增量编译**（工作副本 `build/` 仍报错时使用）：

```powershell
Set-Location '<项目根目录>\android'
.\gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon
```

注意：`-Pkotlin.incremental=false` 必须整体加引号，否则 PowerShell 会把它解析成任务名
`.incremental=false` 而报任务不存在。

产物：`<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk`。

**单 ABI 产物不可对外交付**：Flutter 的 `--target-platform` 一次只覆盖一个 ABI，
但 `merged_native_libs` 里仍会保留全部 ABI 的目录，于是只有被指定的 ABI 带 `libflutter.so`。
2026-12-07 21:43 工作副本里的 `build\app\outputs\flutter-apk\app-debug.apk`
（219,133,643 B，535 个条目）就是这种只带 x86_64 引擎库的包：

| 产物 | 条目数 | `lib/arm64-v8a/libflutter.so` | `lib/armeabi-v7a/libflutter.so` |
|---|---|---|---|
| 工作副本 `app-debug.apk`（21:43） | 535 | **缺失** | **缺失** |
| 干净克隆 `app-debug.apk` | 538 | 38,075,368 B | 32,657,468 B |

缺 `libflutter.so` 的 APK 在 ARM 真机上**无法启动**（引擎库加载失败），只能跑在 x86_64 模拟器上。
交付前务必核对三个 ABI 的 `libflutter.so` 是否齐全，不要拿单 ABI 构建的产物对外分发。

## 4. 安装与启动

```powershell
$adb = '%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe'
& $adb install -r -t '<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk'
& $adb shell monkey -p dev.apexradio.apex_radio -c android.intent.category.LAUNCHER 1
& $adb exec-out screencap -p > shot.png
```

注意：`build\app\outputs\flutter-apk\app-debug.apk` 目前是只带 x86_64 引擎库的单 ABI 包
（见第 3 节），只能装在 x86_64 模拟器上；要装到 ARM 真机，请改用干净克隆产出的包
或交付包里的 `apk\ApexRadio-0.1.0-p0-1-debug.apk`。

日历写入需要系统里存在可写日历账户；模拟器上的 `ApexRadio_API_25_x64` 没有日历账户，
因此 API 25 只验证了不写日历的路径。

## 5. Release 打包

Release buildType 现在使用**独立的 release keystore**，签名参数从 `android/key.properties` 读取。
该文件已被 Git 忽略（`android/.gitignore` 的 `key.properties` 规则），仓库内只保留占位模板
`android/key.properties.example`。**Release 不会回退到调试签名**：`key.properties` 缺失时，
release 构建会直接失败并给出指引，不会产出未签名或调试签名的安装包。
debug buildType 的签名配置未改动，`flutter run --debug` 与 `gradlew assembleDebug` 仍然可用。

### 5.1 生成 release keystore

密钥必须生成在**仓库之外**，且不得进入仓库、交付包、日志或截图：

```powershell
$env:JAVA_HOME = '%JAVA_HOME%'
New-Item -ItemType Directory -Force -Path "$env:USERPROFILE\.apexradio\keystore" | Out-Null
& "$env:JAVA_HOME\bin\keytool.exe" -genkeypair -v `
  -keystore "$env:USERPROFILE\.apexradio\keystore\release.jks" `
  -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 `
  -alias apexradio `
  -dname "CN=Apex Radio, OU=Course Project, O=Apex Radio, L=Beijing, ST=Beijing, C=CN"
```

命令会交互式要求 store 密码与 key 密码。口令只写进本机的 `android/key.properties`，
不要贴进聊天、文档、交付包或截图。

### 5.2 填写 android/key.properties

复制模板并填入四个字段：

```powershell
Copy-Item '<项目根目录>\android\key.properties.example' '<项目根目录>\android\key.properties'
```

```properties
storeFile=C:/Users/<用户名>/.apexradio/keystore/release.jks
storePassword=<keystore 的 store 口令>
keyAlias=apexradio
keyPassword=<keystore 内 key 的口令>
```

`storeFile` 使用**绝对路径**并使用正斜杠；Properties 文件里反斜杠是转义符，写成 `C:\Users\...` 会出错。

### 5.3 构建 Release APK

**首选：干净工作树里一条命令搞定。** 第 3 节已更正——`flutter build apk --release` 并不必然失败，
在干净克隆中实测 **exit 0**，`Running Gradle task 'assembleRelease'... 225.6s`，
`√ Built build\app\outputs\flutter-apk\app-release.apk (100.3MB)`。
走 Flutter 官方入口还会对图标字体做 tree-shake（日志：
`tree-shaken, reducing it from 1645184 to 12648 bytes (99.2% reduction)`），
产物比下面的 gradlew 路线小 548,215 字节，**优先用它**。

本机网络还需要两个环境变量：`%USERPROFILE%\.gradle\gradle.properties` 里配置的代理
`127.0.0.1:7897` 当前不可用，Flutter 引擎产物从 `storage.googleapis.com` 拉取会 TLS 握手失败，
因此改用可达的镜像并绕过代理。

```powershell
$env:ANDROID_SDK_ROOT = '%LOCALAPPDATA%\Android\Sdk'
$env:JAVA_HOME = '%JAVA_HOME%'
$env:PATH = '<项目根目录>\.tooling\sdk\flutter\bin;' + $env:PATH
$env:FLUTTER_STORAGE_BASE_URL = 'https://mirrors.cloud.tencent.com/flutter'
$env:JAVA_TOOL_OPTIONS = '-Dhttp.nonProxyHosts=* -Dhttps.nonProxyHosts=*'

Set-Location '<干净克隆或已清空 build/ 的工程根目录>'
flutter pub get
flutter build apk --release
```

**兜底：工作副本 `build/` 陈旧导致 Kotlin 增量缓存报错时**，release 打包分两步。

```powershell
# 第 1 步：用 Flutter 官方入口生成 release 模式的插件注册表。
# 这一步写 android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java；
# release 模式下必须剔除 dev 依赖插件（integration_test），否则 release 变体编译时
# 报「程序包 dev.flutter.plugins.integration_test 不存在」——
# 因为 Flutter 只在非 release 变体把 dev 依赖插件加进 classpath（PluginHandler.kt）。
# 工作副本上这一步会在 Kotlin 增量缓存处失败，但注册表已经写好，可以继续第 2 步。
Set-Location '<项目根目录>'
flutter build apk --release

# 第 2 步：用 gradlew 真正打包，绕开 Kotlin 增量缓存。
Set-Location '<项目根目录>\android'
.\gradlew.bat assembleRelease '-Pkotlin.incremental=false' --no-daemon `
  '-Dhttp.nonProxyHosts=*' '-Dhttps.nonProxyHosts=*'
```

只执行第 2 步时，如果注册表还是 debug 模式（上次 `flutter build apk --debug` 或
`gradlew assembleDebug` 留下的），`compileReleaseJavaWithJavac` 会报
`程序包 dev.flutter.plugins.integration_test 不存在`。
这是 Flutter 的 dev 依赖插件在 release 变体不进 classpath 导致的（见 Flutter SDK 的
`packages/flutter_tools/gradle/.../PluginHandler.kt`：dev 依赖插件只加进非 release 变体），
与签名配置无关。

注册表是**共享的生成文件**（`android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`，
已被 `android/.gitignore` 忽略）：最后一次执行 `flutter build` / `flutter run` / `gradlew assembleDebug`
都会把它改写成对应模式的版本。**第 2 步必须紧跟在第 1 步之后**，中间不要跑 debug 构建。

2026-12-07 实测补充：把 `build\<模块>\kotlin` 增量缓存清空后重跑，
`flutter build apk --release` 仍在 `google_mlkit_commons:compileReleaseKotlin` 报同一个
`Could not close incremental caches`，所以只清 Kotlin 缓存**不能**绕开；
但这**不代表** release 打包只能走两步——在**干净克隆**里同一条命令一次通过（见第 8 节）。
工作副本若仍报错，请把整个 `build/` 目录移走后重建。

产物：

- `flutter build apk --release` 路线：`<工程根>\build\app\outputs\flutter-apk\app-release.apk`
  （干净克隆实测 105,222,895 B，SHA-256 `06E0C87FAC9F458A6353029F51E86158DA5CA89CC15D1B9FAD5AF42C18DC202B`）
- `gradlew assembleRelease` 路线：`<项目根目录>\build\app\outputs\apk\release\app-release.apk`
  （工作副本实测 105,771,107 B，SHA-256 `86752D745BF7BE69DC62E449C22698C309290F005852A9206E50B1DA228D6C43`）

两条路线产物的签名证书指纹完全一致（见第 5.4 节）。

### 5.4 校验签名

```powershell
& '%LOCALAPPDATA%\Android\Sdk\build-tools\36.0.0\apksigner.bat' verify --print-certs `
  '<项目根目录>\build\app\outputs\apk\release\app-release.apk'
```

本机 2026-12-07 实测输出（release 证书）：

```
Signer #1 certificate DN: CN=Apex Radio, OU=Course Project, O=Apex Radio, L=Beijing, ST=Beijing, C=CN
Signer #1 certificate SHA-256 digest: ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03
```

同一台机器上的 Debug APK 证书是 `CN=Android Debug`，指纹
`7b61b118d23ee857e39509e080ed6514242cbbb5b31142d6d994012885d2d89b`，两者**必须不同**。
证书指纹是公开信息，可以写进交付说明；**口令不行**。

**干净克隆的复核结果（2026-12-07，第 8 节）**：对干净克隆产出的 Release APK 再跑一次
`apksigner verify --print-certs`，退出码 0，输出的 SHA-256 摘要与上面记录的值**逐字符一致**：

```
Signer #1 certificate DN: CN=Apex Radio, OU=Course Project, O=Apex Radio, L=Beijing, ST=Beijing, C=CN
Signer #1 certificate SHA-256 digest: ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03
```

已核验的三份 Release APK（干净克隆 `flutter-apk` 路线、干净克隆 `apk/release` 路线、
工作副本 `apk/release` 路线）证书指纹集合唯一，全部为 `ca465bd0…`。

### 5.5 分发提醒

- **调试签名的 APK 不得对外分发**：debug keystore 是共享的，任何人都能拿到同一把密钥，
  既不能证明发布者身份，也无法与已安装的 debug 包区分。
- release keystore 一旦丢失，就再也无法为已发布应用发新版；keystore 与口令必须离线备份至少一份，
  并把证书的 SHA-256 指纹记录下来备查。
- `android/key.properties` 与 `*.jks` / `*.keystore` 已被 Git 忽略；打交付包前用
  `git status --short` 确认它们没有出现在待提交列表里，也不要把它们复制进交付包。

### 5.6 本机实测记录（2026-12-07）

| 步骤 | 真实结果 |
|---|---|
| `flutter analyze` | `No issues found! (ran in 50.7s)` |
| `flutter test` | `00:11 +222: All tests passed!`（本轮复核结束时工程仍在并行改动，计数以当时实际输出为准） |
| `gradlew assembleRelease` | `BUILD SUCCESSFUL in 1m 27s`（374 actionable tasks: 40 executed, 334 up-to-date） |
| 产物 | `build/app/outputs/apk/release/app-release.apk`，105,771,107 字节，SHA-256 `86752D745BF7BE69DC62E449C22698C309290F005852A9206E50B1DA228D6C43`；`build/app/outputs/flutter-apk/app-release.apk` 为同一文件的副本，哈希一致 |
| `apksigner verify --print-certs` | 退出码 0，证书为 `CN=Apex Radio`（`ca465bd0…`），与 Debug 证书（`7b61b118…`）不同 |
| release 包内容 | 339 个条目，**不含** `kernel_blob.bin`（release 走 AOT），ABI 为 arm64-v8a / armeabi-v7a / x86_64 |
| 缺少 `key.properties` 时构建 | 退出码 1，报「缺少 android/key.properties，无法进行 Release 签名构建……」 |
| `gradlew assembleDebug` | `BUILD SUCCESSFUL in 2m 38s`，debug 签名配置未受影响 |

**干净克隆复现（2026-12-07 21:43–21:49，明细见第 8 节）**：

| 检查 | 真实结果 |
|---|---|
| `flutter pub get` | `Got dependencies!`（pub.dev 直连可达，未设置 `PUB_HOSTED_URL`） |
| `flutter build apk --release` | exit 0，`Running Gradle task 'assembleRelease'... 225.6s`，`√ Built build\app\outputs\flutter-apk\app-release.apk (100.3MB)` |
| 干净克隆 release 产物 | 105,222,895 B，SHA-256 `06E0C87FAC9F458A6353029F51E86158DA5CA89CC15D1B9FAD5AF42C18DC202B` |
| `flutter build apk --debug` | exit 0，89.1 s，产物 219,160,027 B |
| `apksigner verify --print-certs`（干净克隆 release APK） | 退出码 0，证书 `CN=Apex Radio`，指纹 `ca465bd0…`，**与第 5.4 节记录值逐字符一致** |
| 干净克隆 `git status` | 仅 `?? android/key.properties.example`；`android/key.properties` 命中 `android/.gitignore:12` |

release 包不含 `kernel_blob.bin`（release 走 AOT 编译），体积约为 debug 包的一半。
**debug 包体积有三个不同数字，不要混用**：

| debug 产物 | 大小 | 说明 |
|---|---|---|
| 干净克隆 `flutter build apk --debug` | 219,160,027 B | 三个 ABI 的 `libflutter.so` 齐全，可交付 |
| 工作副本 `build\app\outputs\flutter-apk\app-debug.apk`（21:43） | 219,133,643 B | 单 ABI 包，缺 arm64-v8a / armeabi-v7a 的 `libflutter.so`，**不可交付**（见第 3 节） |
| 交付包 `DELIVERY_2026_12_07\apk\ApexRadio-0.1.0-p0-1-debug.apk` | **254,250,828 B**（`3214F002…`，2026-12-08 第十三轮重建并追平） | 三 ABI 齐全的正式交付件 |

（`03_Work\review_unzip` 里还留着一个 254,227,021 B 的旧副本，同样是 538 个条目、
`lib/arm64-v8a/libflutter.so` 38,075,368 B。）

## 6. Skills 安装映射

`AGENTS.md` 第 8 节要求安装前先检查目标状态，发现非预期文件时不得覆盖或删除。
当前正式 Skill 目录为 `<项目根目录>\.kimi-code\skills\`，已安装：

| 正式目录 | 用途 |
|---|---|
| `api-contract-guard` | API 契约一致性 |
| `architecture-governance` | 架构约束 |
| `audio-processing` | 音频处理 |
| `code-review` | 代码审查 |
| `context-management` | 上下文管理 |
| `flutter-delivery` | Flutter 交付 |
| `network-data` | 网络数据 |
| `offline-asr` | 离线语音识别 |
| `offline-translation` | 离线翻译 |
| `ui-acceptance` | UI 验收 |

文件复制成功只证明文件可读取，不证明客户端会自动发现或触发 Skill；运行时发现与触发
必须在实际客户端单独验证并记录。

## 7. 已知环境限制

- 本机未安装 LibreOffice，跨渲染器比对只能以 Windows PowerPoint 为准。
- Release 签名配置已与 Debug 彻底分离（见第 5 节）：`android/key.properties` 缺失时 Release 构建会显式失败，不再回退到调试签名。**Release APK 已在本机构建成功并通过签名校验**（实测记录见 5.6 节），并已在 **Android 真机与鸿蒙 4.2 真机**上完成安装、启动、主要页面浏览与 F1DB 离线历年数据查询（记录见 `docs/verification/real-device/`）；**未逐台登记机型与系统小版本**，不同 Android 版本与国产系统的其它分支仍未验证。
- 新闻翻译使用 ML Kit 设备端离线翻译，模型需首次联网下载；下载失败时译文不产出。
- 模拟器 API 36 已联网可用；API 25 无可写日历账户。
- **（2026-12-07 21:49 更正）** 旧版本写「`flutter build apk --release` 与 `--debug` 一样受 Kotlin 增量缓存影响必然失败」，
  该结论已被干净克隆实测证伪：干净克隆中 `flutter build apk --debug` 与 `--release` **都成功**。
  失败只发生在工作副本 `build/` 的陈旧状态上；清空 `build\<模块>\kotlin` 缓存无效，
  要绕开需清掉整个 `build/` 或改用干净工作树。构建流程见第 3 节与第 5.3 节。
- 本机 `%USERPROFILE%\.gradle\gradle.properties` 配置的代理 `127.0.0.1:7897` 当前不可用；
  拉取 Flutter 引擎产物需要 `FLUTTER_STORAGE_BASE_URL` 指向可达镜像，并用
  `-Dhttp.nonProxyHosts=*` / `-Dhttps.nonProxyHosts=*` 绕过该代理。

## 8. 干净克隆复现记录（2026-12-07）

为确认 Release 签名配置与产物可复现，在 `<项目根目录>` 之外另建了一份干净克隆并重跑构建。

### 8.1 克隆的构造

1. `git clone --no-hardlinks --local <项目根目录> <克隆目录>`（真克隆，保留 `.git` 历史）；
2. `git -C <源> diff HEAD --binary` 生成 66,455 B 补丁并 `git apply`；
3. 复制 40 个未跟踪且未被忽略的文件；
4. 补回被忽略但构建必需的文件：`android/gradlew`、`android/gradlew.bat`、
   `android/gradle/wrapper/gradle-wrapper.jar`、`android/gradle/wrapper/gradle-wrapper.properties`、
   `android/local.properties`、`android/key.properties`；
5. `git apply` 在 Windows 上触发 CRLF 规范化（268 个文件行尾差异），改为**逐字节覆盖** 649 个源文件。

逐文件 SHA-256 比对结果：**649 / 649 逐字节一致**（仅在工作副本 0、仅在克隆 0、内容不一致 0）。

### 8.2 构建与签名核验

| 步骤 | 真实结果 |
|---|---|
| `flutter pub get` | `Got dependencies!` |
| `flutter build apk --release` | exit 0，225.6 s，105,222,895 B |
| `flutter build apk --debug` | exit 0，89.1 s，219,160,027 B |
| `apksigner verify --print-certs`（干净克隆 flutter-apk 路线） | 退出码 0，SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03` |
| `apksigner verify --print-certs`（干净克隆 apk/release 路线） | 退出码 0，同一指纹 |
| 工作副本 release APK 的 `apksigner verify --print-certs` | 退出码 0，同一指纹 |

三份 Release APK 的证书指纹集合唯一，与第 5.4 节记录值**逐字符一致**：干净克隆能复现出
同一把 release keystore 签出的包，说明签名配置不依赖本机残留状态。

### 8.3 克隆暴露出的两个版本管理缺陷

1. **`android/gradlew`、`android/gradlew.bat`、`android/gradle/wrapper/gradle-wrapper.jar` 都没有被 Git 跟踪**
   （项目自己的 `android/.gitignore` 忽略了 `/gradlew`、`/gradlew.bat`），`android/local.properties` 同样未跟踪。
   裸 `git clone` 之后**不能直接构建**，必须手工补回上面 6 个文件。
   建议二选一：把 Gradle wrapper 纳入版本管理（改 `android/.gitignore`），
   或在安装说明里写清补回步骤（`flutter create .` 会重新生成 wrapper 相关文件，本机未实测）。
2. **工作副本的 `build/` 目录状态不可信**：它不仅触发 Kotlin 增量缓存报错，
   还会产出缺 `libflutter.so` 的单 ABI 包（第 3 节）。

### 8.4 凭证副本的清理与全量复查

复现完成后，为构建补回干净克隆的 `android/key.properties` 副本（含明文口令）已用**可恢复删除**
移入回收站，克隆目录不再保留明文口令。此后做过一次全量复查：

| 范围 | 方法 | 结果 |
|---|---|---|
| APP 仓库工作副本 | 以 `android/key.properties` 中的真实 `storePassword` / `keyPassword` 逐字节扫描全部文件 | 命中 **1**：`android/key.properties` 本体（凭证本体，被 `android/.gitignore:12` 忽略） |
| Git 全历史 / 全对象 | `git cat-file --batch-all-objects` 扫描所有 blob | 命中 **0**：口令从未进入任何提交 |
| PPT 工作区（含 `03_Work` 暂存区、交付目录、审查包） | 同法逐字节扫描 2,181 个文件 | 命中 **0** |
| 三个交付 ZIP（v1 / v2 / v3） | 解压后逐条目扫描（19 / 23 / 43 条目） | 命中 **0** |
| 全盘 keystore 文件分布 | 按 `*.jks` / `*.keystore` / `key.properties` 遍历 `%USERPROFILE%` 与 `D:\`（670,198 个文件，排除系统缓存目录） | release keystore **仅 1 份**（仓库之外）；另有 Android SDK 自带的 `~\.android\debug.keystore`（与本任务无关） |

同时核对：交付目录与三个交付 ZIP 内**均不含** `key.properties`、`*.jks`、`*.keystore`；
真实 release keystore 全盘只有一份，位于仓库之外的 `$env:USERPROFILE\.apexradio\keystore\release.jks`。

> 清理后，干净克隆若要再出 Release 包，需重新填一份 `android/key.properties`；
> 缺少它时构建会按第 5 节的要求显式失败，不会回退到调试签名。
