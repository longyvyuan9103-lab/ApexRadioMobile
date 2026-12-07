# PHASE1_BASELINE_FIX_REPORT —— 第一阶段整改：交付基线修正报告

日期：2026-12-07  
范围：`D:\ApexRadio`（APP 侧）+ `C:\Users\Lenovo\Desktop\ApexRadio_PPT_Project`（PPT 与交付包）

## 〇、本报告的状态标记约定

全文每一条结论都带以下五种标记之一，不混用：

| 标记 | 含义 |
|---|---|
| **【已实际修改】** | 本轮真的改了文件，并已复算哈希或复跑命令验证 |
| **【已实际测试】** | 本轮真的执行了命令并有真实输出 |
| **【已设计未实施】** | 只写了设计与验收标准，代码未动 |
| **【待用户确认】** | 需要你拍板，我没有替你决定 |
| **【尚无法验证】** | 当前环境无法验证，已写明原因 |

## 一、执行边界（任务书第九节）与实际执行情况

| 任务书禁止项 | 本轮实际情况 |
|---|---|
| 修改 `lib/pages/**` | **未修改**。`git status` 显示 `lib/pages/schedule_page.dart` 是上一轮遗留的修改，本轮未再触碰任何 `lib/pages/**` 文件 |
| 修改核心日历和提醒业务逻辑 | **本轮未修改**。但需披露：你启动的两张任务卡在本轮任务书到达前已改动 `lib/data/calendar_service.dart`（孤儿闹钟修复），本轮**保留**该改动并如实记录，未回滚、未扩大 |
| 修改数据库表结构 | **未修改**。schema v3 → v4 只写在设计文档里 |
| 修改 Android Kotlin 提醒实现 | **未修改**。但需披露：「Release 独立签名」卡片在本轮任务书到达前已修改 `android/app/build.gradle.kts`（签名配置，非提醒实现），本轮保留并核验 |
| 大规模重构 | 未做 |
| 删除现有数据或历史文件 | 未做。`deliverables/` 目录的缺失是**上一轮交付时就已发生**的事实，本轮只更正文档引用，未删除任何现存文件 |
| 覆盖原始交付版本 | 未做。PPTX、V2.1 基准、`ApexRadio_DELIVERY_2026_12_07.zip` 均未被覆盖；**唯一例外是 PDF**，原因见第三节（发生在上一轮复核任务书的强制动作中） |
| 生成真实签名密钥 | **需披露的冲突**：你启动的「Release 独立签名」卡片在本轮任务书到达前**已生成**真实 keystore 与 `android/key.properties`（含明文口令）。本轮**没有再生成任何密钥**，也没有删除它（删除属超授权操作）。详见第四节 |
| Git commit / push / reset / 改写历史 | **未执行任何 Git 写操作** |
| 擅自开始 UI/UX 改造 | 未做 |

## 二、APK 信息修正（任务书 2.1）

### 2.1 当前实际交付 APK

| 项 | 值 |
|---|---|
| 构建产物 | `D:\ApexRadio\build\app\outputs\flutter-apk\app-debug.apk` |
| 交付副本 | `DELIVERY_2026_12_07\apk\ApexRadio-0.1.0-p0-1-debug.apk` |
| 大小 | **254,227,776 字节** |
| SHA-256 | **`6DB8BA870CB0C5D0ED1CF3E187D80EE110E7CEE59F4BE83F375A07978426DBDE`** |
| 一致性 | **打包时点**两个文件逐字节一致（同一 SHA-256）；**22:07 复核时 D 盘构建产物已被并发会话重建，与交付副本不再相同**（见 §9.6） |
| `deliverables/` 目录 | **不存在**（`Test-Path` = False），上一轮交付时已清理 |
| 基线沿革 | 本报告初稿（2026-12-07 18:52）记录的基线为 254,227,021 字节 / `3246A472…`；此后 APP-01 修复轮按修复后的源码重建了 Debug APK，当前产物随之变化，已由 `DECISIONS.md` **D-028** 记录，四份当前状态文档同步更新。**D-024 及既往条目保持原文不改写**，故 `DECISIONS.md` 中仍可查到 254,227,021 / `3246A472…` —— 那是 APP-01 **修复前**的产物，不代表当前基线 |
| 后续变更（登记） | **【已实际修改·更正登记】** 2026-12-07 21:43 起，`D:\ApexRadio\build\app\outputs\flutter-apk\app-debug.apk` 被并发会话重建为 219,133,643 B（仅含 x86_64 `libflutter.so`，**ARM 真机无法启动，不可对外交付**）。**交付基线不变**：本包 `apk/ApexRadio-0.1.0-p0-1-debug.apk`（254,227,776 B / `6DB8BA87…`，三 ABI 齐全）仍是唯一有效交付 APK。详见 §9.6 |

### 2.2 全量引用清单与逐条处置

搜索范围：`D:\ApexRadio` 全部文件；检索词覆盖旧路径 `deliverables/ApexRadio*`、旧体积 `231,652,458 / 231,639,081 / 231,597,170 / 229,145,874 / 245,754,042 / 231,581,789 / 231,912,709`、
旧哈希 `8671b3ab / 3ce9a17d / 661d88ca / 0e3f4952 / ca149de0`。

**处置原则**：当前状态文档直接更正；**历史记录保持原文不改写**（改写历史等于伪造记录），逐条登记在下方清单。

| # | 文件:行 | 旧引用 | 性质 | 处置 |
|---|---|---|---|---|
| 1 | `PROJECT_STATE.md:100-109` | 「当前 APK」= `deliverables/…archive-ui-debug.apk`、231,652,458、`8671b3ab…` | **当前状态** | **【已实际修改】** 改为当前实际产物；历史 APK 保留体积并标注「文件已不在磁盘，仅供追溯」 |
| 2 | `SESSION_HANDOFF.md:76-78` | 同上 | **当前状态** | **【已实际修改】** 同上 |
| 3 | `README.md:71` | 安装说明指向 `ApexRadio-0.1.0-archive-ui-debug.apk` | **当前状态** | **【已实际修改】** 改为 `ApexRadio-0.1.0-p0-1-debug.apk` + 大小 + SHA-256 + 两处安装过的模拟器版本 |
| 4 | `README.md:78` | `adb install … archive-ui-debug.apk` | **当前状态** | **【已实际修改】** 同步改文件名 |
| 5 | `README.md:105` | 交接包脚本生成 `deliverables/ApexRadio-handoff-2026-12-03.zip` | **当前状态（产物路径，非 APK 基线）** | **保留**：这是脚本的输出路径说明，`deliverables/` 由脚本按需创建；已确认该目录当前不存在 |
| 6 | `DECISIONS.md:192, 206, 220, 236` | 四个历史决策条目中的 APK 体积与哈希 | 历史记录 | **保留原文**，不篡改历史 |
| 7 | `docs/verification/branding/VERIFICATION_2026-12-03.md:37-38` | 品牌基线 APK | 历史验证记录 | **保留原文** |
| 8 | `docs/verification/f1db/ANDROID_POC_PLAN_2026-12-03.md:7-8` | 品牌版 APK | 历史 | **保留原文** |
| 9 | `docs/verification/f1db/ANDROID_POC_2026-12-03.md:39-40, 45` | 品牌基线 / POC APK | 历史 | **保留原文** |
| 10 | `docs/verification/f1db/ARCHIVE_2026-12-03.md:79-81` | 归档 APK | 历史 | **保留原文** |
| 11 | `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md:72-74, 76` | 归档 UI APK（231,652,458） | 历史 | **保留原文** |
| 12 | `docs/verification/f1db/DOWNLOAD_POC_2026-12-03.md:126-128` | 三个历史 APK | 历史 | **保留原文** |
| 13 | `docs/verification/f1db/DOWNLOAD_POC_2026-12-03.json:23, 25, 104, 106` | 机读 JSON 中的历史哈希 | 历史 | **保留原文**（该文件是历史证据的结构化快照，改动会破坏其证据链） |
| 14 | `docs/verification/real-data/VERIFICATION_2026-12-03.md:22-23` | 231,581,789 | 历史 | **保留原文** |
| 15 | `docs/research/F1DB_MOBILE_POC.md:154` | 下载 POC 体积 | 历史研究记录 | **保留原文** |
| 16 | `docs/delivery/calendar-reminder-v2/01-项目说明.md:25`、`03-测试报告.md:91`、`07-技术路线说明.md:97` | 231,912,709 | **上一阶段交付快照** | **保留原文** |
| 17 | `docs/ai-handoff/codex/README.md:22`、`PROJECT_CHANGES_2026-12-04.md:221, 301, 370, 434` | 历史交接包内的 APK 记录 | 外部顾问快照 | **保留原文** |
| 18 | `docs/ai-handoff/gemini/…/ENGINEERING_BASELINE.md:36` | `8671b3ab…` | 外部顾问快照 | **保留原文** |

**共 18 处引用，逐条核对完毕；4 处当前状态文档已更正，14 处历史记录保留并登记。**

### 2.3 新增的基线文档

**【已实际修改】** `DECISIONS.md` 追加 D-024（交付基线以当前实际产物为准 + 处置原则）、D-025（Release 签名分离）、
D-026（闹钟归属判定）、D-027（多订阅规则与自愈的设计结论）。

## 三、构建命令说明修正（任务书 2.2）

### 3.1 真实失败原因（**【已实际测试】**，含对照实验）

`flutter build apk --debug` 的真实失败输出（本轮实跑）：

```
Execution failed for task ':google_mlkit_commons:compileDebugKotlin' (registered by plugin 'kotlin-android').
   > java.lang.Exception: Could not close incremental caches in
     D:ApexRadiouildgoogle_mlkit_commonskotlincompileDebugKotlincacheablecaches-jvmjvmkotlin:
     class-fq-name-to-source.tab, source-to-classes.tab, internal-name-to-source.tab
（同样失败于 ':url_launcher_android:compileDebugKotlin' 与 ':android_file_picker:compileDebugKotlin'）
BUILD FAILED in 1m 32s
```

**对照实验（本轮实跑，用来定位原因）**：

| 实验 | 命令 | 结果 |
|---|---|---|
| A | `flutter build apk --debug` | **失败**，三个插件模块 `compileDebugKotlin` 报同一错误 |
| B | `gradlew.bat assembleDebug --no-daemon`（**不加** `-P`，Kotlin 增量默认开启） | **失败**，同一错误 → **与 Flutter 无关** |
| C | `gradlew.bat assembleDebug -Pkotlin.incremental.useClasspathSnapshot=false --no-daemon` | **失败**，同一错误 → 该开关**无效** |
| D | `gradlew.bat assembleDebug -Pkotlin.incremental=false --no-daemon`（上一轮已验证） | **成功**（`BUILD SUCCESSFUL in 1m 2s`） |

**结论**：失败来自 **Kotlin 2.4.20 增量编译（Build Tools API）的 `caches-jvm/jvm/kotlin/*.tab` 缓存无法关闭**，
发生在三个插件子模块；**与 Flutter 无关**（实验 B）、**与 Gradle daemon 无关**（B、C 同样用 `--no-daemon`）、
**不是 classpath snapshot 问题**（实验 C）；唯一有效绕过是**完全关闭 Kotlin 增量编译**。
这属于本机构建环境问题，不是源码缺陷，换机器可能复现。

**【已实际修改·更正登记】** 本节结论描述的是**本机工作副本**的 Kotlin 增量缓存状态。2026-12-07 21:43 起，在**干净克隆**上实测 `flutter build apk --debug` **exit 0**（89.1 s）、`flutter build apk --release` **exit 0**（225.6 s）。即：**本节失败并非必然**，而是工作副本缓存污染所致；下节「唯一有效命令」仍是在本工作副本上可用的绕过方式。详见 §9.6。

### 3.2 文档更正内容

**【已实际修改】**
- `PROJECT_STATE.md`：删除「`flutter build apk --debug --target lib/main.dart`：成功」，改为失败原因 + 唯一可用命令 + 对照实验结论；
- `SESSION_HANDOFF.md`：同处更正；
- `README.md` 第 4 节：把 `flutter build apk --debug --target lib/main.dart` 从「已验证命令」列表中**移除**，另起一段给出 Gradle 直连命令；
- `docs/INSTALLATION.md` 第 3 节：把「原因是 Kotlin 增量编译缓存无法关闭」这一句扩写为**原始错误输出 + 三个对照实验 + 明确结论**。

## 四、Release 签名（任务书 2.4）

### 4.1 当前状态（**【已实际修改】**，由你启动的卡片在本轮任务书到达前完成）

- `android/app/build.gradle.kts` 已新增 `signingConfigs.create("release")`，全部取值来自仓库外的 `android/key.properties`；
- `buildTypes.release.signingConfig` 已从 `signingsConfigs.getByName("debug")` 改为 `signingsConfigs.getByName("release")`；
- 新增 `gradle.taskGraph.whenReady` 守卫：`key.properties` 缺失时**显式失败**并给出指引，**不回退到调试签名**；
- 仓库只保留占位模板 `android/key.properties.example`（无任何真实值）；
- 根 `.gitignore` 已加入 `/android/key.properties`、`*.jks`、`*.keystore`；`android/.gitignore` 原本已忽略 `key.properties`；
- `docs/INSTALLATION.md` 第 5 节已写明：密钥生成（`keytool`，在仓库外）、填写 `key.properties`、构建命令、`apksigner verify` 校验、密钥丢失后果与离线备份要求。

### 4.2 ⚠ 必须披露的冲突

**你启动的「Release 独立签名」卡片在本轮任务书到达之前，已经生成了一份真实密钥**：

- 真实 keystore：`$env:USERPROFILE\.apexradio\keystore\release.jks`（2,268 B，2026-12-07 18:40:06），**在仓库之外**；
- `D:\ApexRadio\android\key.properties`（285 B，18:40:06）内含**明文口令**；
- 该文件已被 Git 忽略（未进入任何提交）；**未进入交付包**（交付包在 18:07 打包，早于 18:40）；**未写入任何文档或日志**（本轮全部文档均不含口令）。

这与本轮任务书「不得生成真实签名密钥」「不把密钥写入源码」的要求冲突。
本轮的处置：**不删除**（删除 keystore 属不可逆且超出授权范围的操作），**不新增**任何密钥，
并在交付包与报告中如实登记，等待你决定保留或清除。**【待用户确认】**

### 4.3 本轮未做

- **未构建任何 Release 包**（任务书禁止擅自构建正式发布包）；因此 `build/app/outputs/apk/release/` 下**不存在**产物；
- **未生成新的密钥**；
- `docs/INSTALLATION.md` 第 7 节原先写着「Release 签名……并在本机构建通过」——该表述**不成立**（无 Release 产物），已改为
「配置已完成，**本轮未构建正式发布包**，Release 产物的构建与安装验证**尚无法验证**」。**【已实际修改】**

### 4.4 后续如何构建正式 Release APK（方案，未执行）

```powershell
$env:ANDROID_SDK_ROOT = 'C:\Users\Lenovo\AppData\Local\Android\Sdk'
$env:JAVA_HOME = 'D:\jdk21'
Set-Location 'D:\ApexRadio\android'
.\gradlew.bat assembleRelease '-Pkotlin.incremental=false' --no-daemon
# 产物：build/app/outputs/apk/release/app-release.apk
# 校验：apksigner verify --print-certs <apk>  → 证书 SHA-256 必须与 debug 证书不同
```

## 五、PDF 哈希与校验清单（任务书 2.3）

**【已实际修改】**
- `Readability_Optimized_V1\SHA256SUMS_revised_2026-12-07.txt` —— **新建**，覆盖当前目录 **77 个文件、112,935,275 字节**（第三轮 PPT 重新导出后重算；第四轮并发会话修正第 6 页演讲备注并再次导出后按磁盘状态重算，与磁盘零差异）；
- `DELIVERY_2026_12_07\SHA256SUMS_revised_2026-12-07.txt` —— **新建**，覆盖当前目录 **42 个文件、323,495,986 字节**（含第三轮加入的 `ppt/` 交付件副本；按磁盘状态重算，与磁盘零差异）；
- `PDF_REEXPORT_AUDIT_2026-12-07.md` / `PDF_REEXPORT_AUDIT.md` —— **新建**：记录原哈希、新哈希、替换原因、
  **逐页 PNG 哈希 8/8 相同**的内容等价性证明、以及「哪份清单对应哪份交付文件」的明确对应表。

## 六、测试计数口径同步

**【已实际测试】** 本轮实跑：`flutter analyze` → `No issues found! (ran in 71.4s)`；`flutter test` → `00:16 +217: All tests passed!`。

| 口径 | 上一轮 | 本轮 | 说明 |
|---|---|---|---|
| 全量测试 | 213 | **217** | 「孤儿闹钟」卡片新增 `test/calendar_reminder_ownership_test.dart`（4 项） |
| 日历与提醒专项 | 71 | **75** | 71 + 4；**包含在 217 之内，不重复相加** |

**【已实际修改】** 已把 `PROJECT_STATE.md`、`SESSION_HANDOFF.md`、`README.md`、`docs/INSTALLATION.md` 的计数统一为 217／75。

**【已闭合 — 第三轮】** 本节初稿记录的「**PPT 第 7 页仍写 213 / 71，待用户确认是否同步**」已不再成立：
第三轮（2026-12-07 21:08）经用户授权，把 PPT 第 7 页数据卡由 213／71 更新为 **217／75**（第 7 页演讲备注同步修正），
PPTX 13,096,806 字节 / `0A77C39D…`、PDF 4,485,491 字节 / `53373BE6…`，8 页 PNG 与逐页对比图已刷新，P01–P06、P08 逐字节未变；
决策见 `DECISIONS.md` **D-029**。本条按既有原则**不改写初稿判断**，仅在此登记状态变化（详见本文第九节）。

## 七、本轮实际修改的文件清单

| 文件 | 改动 |
|---|---|
| `D:\ApexRadio\PROJECT_STATE.md` | APK 基线、构建命令与失败原因、测试计数、历史 APK 标注 |
| `D:\ApexRadio\SESSION_HANDOFF.md` | 同上 |
| `D:\ApexRadio\README.md` | 安装包文件名与哈希、移除不可用的 flutter 构建命令、测试计数 |
| `D:\ApexRadio\docs\INSTALLATION.md` | §2 计数、§3 原始错误输出与对照实验、§7 删除不成立的「构建通过」表述 |
| `D:\ApexRadio\DECISIONS.md` | 追加 D-024 ～ D-029（其中 D-028 为 APP-01 修复轮后基线、D-029 为第三轮 PPT 口径统一）；另有 **D-030** 记录 v2 归档被并发会话重新打包的事实与口径修正 |
| `D:\ApexRadio\patches\pending_calendar_page_production_wiring.md` | **新建**（工程内副本）：补三处补正、补九个问题的行为约定、补验收标准 |
| `D:\ApexRadio\docs\delivery\phase1-remediation-2026-12-07\*` | **新建 7 份报告** |
| `DELIVERY_2026_12_07\source\*`（**10 个文件**） | 与工程工作副本同步（含卡片改动后的 `calendar_service.dart` 与新增测试；`DECISIONS.md` 随第三轮、D-030 同步） |
| `DELIVERY_2026_12_07\SHA256SUMS_revised_2026-12-07.txt`、`PDF_REEXPORT_AUDIT.md` | **新建** |
| `Readability_Optimized_V1\SHA256SUMS_revised_2026-12-07.txt`、`PDF_REEXPORT_AUDIT_2026-12-07.md` | **新建** |

**未修改**：**V2.1 基准**、`ApexRadio_DELIVERY_2026_12_07.zip`（v1 归档）、任何 `lib/**` 业务逻辑、任何 Kotlin 文件、任何数据库表结构。

> 本节为**第一阶段整改轮（任务书第一部分）出具时**的记录。后续第三轮按用户授权更新了 PPTX／PDF 并重算了清单，
> 归档也从 v1 增加到 v2、v3；这些变化**未改写本节**，而是登记在第九节。

## 八、仍待用户确认

1. **真实 keystore 的去留**（第四节）：保留（仅本机、已 Git ignore）还是清除 `android/key.properties` 与 `release.jks`；
2. ~~**是否重新发包**~~ —— **已闭合**：v1 归档保持不可变，v2、v3、v4 已分别生成；**当前有效归档为 v4**（v3 保留为 22:04:21 快照，见 §9.3／§9.7）。
3. ~~**PPT 的 213/71 → 217/75**~~ —— **已闭合**：第三轮已同步为 217／75（`DECISIONS.md` D-029）。
4. **多订阅规则的最终口径**（`REMINDER_PRODUCT_RULES.md` §4 的三点）—— **仍待确认**，是下一批次开工的前置条件。


---

## 九、报告出具后的追加变更登记（第三轮及并发写入）

本节只登记**在本报告初稿出具之后**发生的、与本文结论相关的事实变化。初稿中的判断一律不改写，
以便审查方看到「当时知道什么、现在知道什么」的完整对照。

### 9.1 第三轮：PPT 第 7 页口径统一（已闭合）

| 项 | 变更后 | 证据 |
|---|---|---|
| PPT 第 7 页数据卡 | 213／71 → **217／75** | `DECISIONS.md` D-029 |
| PPTX | 13,096,806 字节 / `0A77C39D110AAE03…` | `05-版本信息与校验.md` §3 |
| PDF | 4,485,491 字节 / `53373BE68EBC72A4…` | `PDF_REEXPORT_AUDIT.md` |
| P01–P06、P08 | **逐字节未变**（PNG SHA-256 比对 7/7 一致） | `PPT_IMPACT_CHECK.md` §四 |
| 交付包 | 新增 `ppt/` 交付件副本（PPTX、PDF、8 页预览图、逐页对比图） | `DELIVERY_2026_12_07/ppt/` |

### 9.2 校验清单重算（本文第五节数字的现值）

| 清单 | 覆盖 | 与磁盘差异 |
|---|---|---|
| `Readability_Optimized_V1\SHA256SUMS_revised_2026-12-07.txt` | 77 个文件、112,935,275 字节 | **0** |
| `DELIVERY_2026_12_07\SHA256SUMS_revised_2026-12-07.txt` | 42 个文件、323,495,986 字节 | **0** |

> 数值按磁盘重算（2026-12-07 22:11）；并发会话仍在修改 PPT 目录与交付包，**本表是测量时点快照**，复核请以各目录内 `SHA256SUMS_revised_2026-12-07.txt` 的实际内容为准。

两份历史清单 `SHA256SUMS.txt` 保持原样、未改写。

### 9.3 交付归档现状

| 归档 | 大小 | SHA-256 | 状态 |
|---|---|---|---|
| `ApexRadio_DELIVERY_2026_12_07.zip`（v1） | 112,971,164 | `3FA2281928115014…` | **未变**，修改时间仍为 18:08:33 |
| `ApexRadio_DELIVERY_2026_12_07_v2.zip`（v2） | 112,991,843 | `9208EF61D18D6BB5…` | 已被并发会话重新打包（23 条目，不含 `ppt/`）；原始哈希的字节不可恢复 |
| `ApexRadio_DELIVERY_2026_12_07_v3.zip`（v3） | 181,715,607 | `AA1784F8AB677230…` | **22:04:21 快照**：43 条目；构建后 15 秒并发会话即同步了 `ppt/` 第四轮导出件，故与当前交付目录有 2 个文件差异；**内含第三轮 PPT 副本**（PPTX `0A77C39D…`／PDF `53373BE6…`），因此**未被覆盖** |
| `ApexRadio_DELIVERY_2026_12_07_v4.zip`（v4） | 181,754,626 | `B110AEF5693640D4…` | **当前有效归档**：43 条目，按 2026-12-07 22:11 交付目录重建、与目录逐字节一致；v1／v2／v3 **均未被覆盖** |

D-029 中「v1、v2 归档保持原样、未被覆盖」一句已由 `DECISIONS.md` **D-030** 追加修正（D-029 条目本身不改写）。

### 9.4 状态文档与交付包副本同步（**快照语义**，见 D-031）

`DELIVERY_2026_12_07/source/` 下 **10 个文件**是**打包时点的快照副本**，与 `D:\ApexRadio` 当前工作副本
**存在 6 处有意分叉**（并发会话在本轮末段继续推进 Release 签名与「提醒已触发回报」功能所致）。

按 `DECISIONS.md` **D-031**，交付包的 `source/` **不追平**这些进行中改动 —— 否则本包的 APK、源码、清单、
测试报告与 PPT 数据卡将互相矛盾（源码 ≠ APK、文档 217／75 ≠ 源码 222／80）。

| 文件 | 交付包 `source/` 快照 | D 盘工作副本 |
|---|---|---|
| `DECISIONS.md` | 53,518 B / `92BC94C4634F…` | 56,266 B / `61EF6A070407…` |
| `PROJECT_STATE.md` | 15,840 B / `F239F07B43E3…` | 16,620 B / `D7F4500D4A36…` |
| `SESSION_HANDOFF.md` | 10,998 B / `9BF045C7AE3A…` | 11,647 B / `3C90FEC76025…` |
| `docs/API_CONTRACT.md` | 14,475 B / `E1983CFCF15C…` | 17,040 B / `E25222D8CE1F…` |
| `docs/INSTALLATION.md` | 7,994 B / `4AA7A2AFD14A…` | 21,037 B / `CD19C0543E1C…` |
| `lib/data/calendar_service.dart` | 58,152 B / `2BE8ADD992FD…` | 59,228 B / `25350070004A…` |

> 测量时点：2026-12-07 22:11。并发会话仍在推进 D 盘，本表数值随之变动；**以交付包 `05-版本信息与校验.md` 第 6 节与 `source/DECISIONS.md` D-031 的口径为准**。

其余 4 个文件逐字节一致。交付包侧的 `05-版本信息与校验.md` 第 6 节与 `README.md` 已如实记录该分叉。
本报告第七节「与工程工作副本同步」的表述指**本轮第一阶段整改轮**当时的同步事实，不因后续分叉而失效。


### 9.5 D 盘工作副本在本轮末段的最新状态（并发会话推进后）

本节记录本报告出具**之后**、并发会话在 `D:\ApexRadio` 上继续推进后的**实测**状态。
这些改动**不在本轮第一阶段整改轮的授权范围内**，本轮既未参与、未回退，也未改写；
交付包快照按 D-031 保持不动。

**【已实际测试】** 2026-12-07 21:54 在 `D:\ApexRadio` 重新实跑：

| 命令 | 实测输出 | 说明 |
|---|---|---|
| `flutter analyze` | `1 issue found. (ran in 46.8s)` | 唯一问题是 **warning**（非 error）：`integration_test\reminder_fired_native_test.dart:45:24` 的局部变量 `service` 未使用 —— 该文件是并发会话新增的集成测试，不属本轮交付物 |
| `flutter test` | `00:13 +222: All tests passed!` | 全量 **222** 项通过（并发会话在 217 基础上新增 5 项「提醒已触发回报」用例） |

因此**当前 D 盘基线为 222／222**，不再是本报告第六节记录的 217／217；
日历与提醒专项计数亦随并发会话新增用例而变化。
交付包 `source/` 快照与文档口径**保持 217／75 不动**（D-031 快照语义），
分叉明细见 §9.4 与 `DELIVERY_2026_12_07/05-版本信息与校验.md` 第 6 节。

### 9.6 「flutter build apk 必然失败」口径的更正登记（2026-12-07 21:43–22:10）

本节登记**本报告第 2.2 节与 `DECISIONS.md` D-024** 所依据的「`flutter build apk --debug` 在本机必然失败」
结论，在干净克隆对照实测后被证伪，以及随之产生的文档更正与交付风险。

| 项 | 旧口径 | 实测现值（干净克隆，2026-12-07 21:43–21:49） |
|---|---|---|
| `flutter build apk --debug` | 必然失败（Kotlin 增量缓存） | **exit 0**，89.1 s，219,160,027 B |
| `flutter build apk --release` | 必然失败 | **exit 0**，225.6 s，105,222,895 B，SHA-256 `06E0C87F…18DC202B` |
| Release 签名 | 未在干净树复现 | `apksigner verify --print-certs` 退出码 0，SHA-256 `ca465bd0…`，与 `docs/INSTALLATION.md` §5.4 记录值逐字符一致 |

已直接更正的当前状态文档：`docs/INSTALLATION.md`（§2、§3、§4、§5.3、§5.4、§5.6、§7，并新增 §8）、
`PROJECT_STATE.md`、`SESSION_HANDOFF.md`。按本文第 2.2 节的处置原则，`DECISIONS.md` 既往条目（含 D-024）
与本报告初稿**保持原文不改写**，更正以 `DECISIONS.md` **D-032** 登记。

新增交付风险：工作副本 21:43 重建的 `build/app/outputs/flutter-apk/app-debug.apk`（219,133,643 B）
只带 x86_64 `libflutter.so`，缺 arm64-v8a / armeabi-v7a 的 `libflutter.so`，ARM 真机无法启动，
**不可对外交付**；交付包内 `apk/ApexRadio-0.1.0-p0-1-debug.apk`（254,227,776 B / `6DB8BA87…`，三 ABI 齐全）不受影响。

### 9.7 22:00–22:10 的并发写入、v4 归档与清单终值（已执行）

- **【已实际修改／已实际测试】** **22:00:53** 并发会话修改了交付包内的 `_build_delivery.py`；**22:01:27／22:01:57** 重新导出 PPT 目录内的 PPTX 与 PDF；**22:02** 重新生成预览图（SHA-256 与第三轮逐字节一致）。逐条目比对：两份 PPTX 各 91 个 OOXML 条目，**90 个逐字节一致**，唯一差异为 `ppt/notesSlides/notesSlide6.xml`（第 6 页演讲备注），`ppt/slides/slide1.xml`～`slide8.xml` **8/8 逐字节一致**（可见页面内容未变）；本机无 LibreOffice，**新版 PDF 未做逐页渲染比对**。
- **【已实际修改】** **22:04:36** 并发会话把第四轮 PPT 导出件（PPTX 13,096,862 B / `2BABCB76…`、PDF 4,521,122 B / `48515B4E…`）复制进交付包 `ppt/`，
  并于 22:05:15–22:05:16 重写了 `05-版本信息与校验.md`、`PDF_REEXPORT_AUDIT.md`、`README.md`。
  **本报告此前登记的「交付包 `ppt/` 内仍保留第三轮 21:24 快照」这一表述（仅在 22:03–22:04:36 期间成立）至此失效** ——
  之后被并发会话的同步动作取代（PPT 侧两份审计文件亦已由并发会话按第四轮口径重写）。
- **【已实际修改】** 为遵守「**不得覆盖既有 ZIP**」，本轮**未改写 v1／v2／v3**，而是**新建 v4**：181,754,626 B / `B110AEF5693640D4…`，43 条目，与交付目录逐字节一致（2026-12-07 22:11 重建）。
  v3（22:04:21 快照）**内含第三轮 PPT 副本**（PPTX `0A77C39D…`／PDF `53373BE6…`），因此被完整保留。
- **【已实际修改】** 两份有效清单已按 22:11 磁盘状态重算：PPT 目录 **77 个文件／112,935,275 字节**，交付包 **42 个文件／323,495,986 字节**，与磁盘**零差异**。
- **【已实际修改】** 旧审查包 `REVIEW_2026_12_07/` 的清单因并发会话 22:04:13 修改 `REMINDER_FIRED_CARD_2026_12_07.md` 而失效，已按磁盘重算。
