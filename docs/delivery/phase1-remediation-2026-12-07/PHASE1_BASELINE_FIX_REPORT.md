# PHASE1_BASELINE_FIX_REPORT —— 第一阶段整改：交付基线修正报告

日期：2026-12-07  
范围：`<项目根目录>`（APP 侧）+ `<交付工作区>`（PPT 与交付包）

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
| 构建产物 | `<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk` |
| 交付副本 | `DELIVERY_2026_12_07\apk\ApexRadio-0.1.0-p0-1-debug.apk` |
| 大小 | **254,227,776 字节** |
| SHA-256 | **`6DB8BA870CB0C5D0ED1CF3E187D80EE110E7CEE59F4BE83F375A07978426DBDE`** |
| 一致性 | **打包时点**两个文件逐字节一致（同一 SHA-256）；**22:07 复核时 D 盘构建产物已被并发会话重建，与交付副本不再相同**（见 §9.6） |
| `deliverables/` 目录 | **不存在**（`Test-Path` = False），上一轮交付时已清理 |
| 基线沿革 | 本报告初稿（2026-12-07 18:52）记录的基线为 254,227,021 字节 / `3246A472…`；此后 APP-01 修复轮按修复后的源码重建了 Debug APK，当前产物随之变化，已由 `DECISIONS.md` **D-028** 记录，四份当前状态文档同步更新。**D-024 及既往条目保持原文不改写**，故 `DECISIONS.md` 中仍可查到 254,227,021 / `3246A472…` —— 那是 APP-01 **修复前**的产物，不代表当前基线 |
| 后续变更（登记） | **【已实际修改·更正登记】** 2026-12-07 21:43 起，`<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk` 被并发会话重建为 219,133,643 B（仅含 x86_64 `libflutter.so`，**ARM 真机无法启动，不可对外交付**）。**交付基线不变**：本包 `apk/ApexRadio-0.1.0-p0-1-debug.apk`（254,227,776 B / `6DB8BA87…`，三 ABI 齐全）仍是唯一有效交付 APK。详见 §9.6 |

### 2.2 全量引用清单与逐条处置

搜索范围：`<项目根目录>` 全部文件；检索词覆盖旧路径 `deliverables/ApexRadio*`、旧体积 `231,652,458 / 231,639,081 / 231,597,170 / 229,145,874 / 245,754,042 / 231,581,789 / 231,912,709`、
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
- `<项目根目录>\android\key.properties`（285 B，18:40:06）内含**明文口令**；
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
$env:ANDROID_SDK_ROOT = '%LOCALAPPDATA%\Android\Sdk'
$env:JAVA_HOME = '%JAVA_HOME%'
Set-Location '<项目根目录>\android'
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
| `<项目根目录>\PROJECT_STATE.md` | APK 基线、构建命令与失败原因、测试计数、历史 APK 标注 |
| `<项目根目录>\SESSION_HANDOFF.md` | 同上 |
| `<项目根目录>\README.md` | 安装包文件名与哈希、移除不可用的 flutter 构建命令、测试计数 |
| `<项目根目录>\docs\INSTALLATION.md` | §2 计数、§3 原始错误输出与对照实验、§7 删除不成立的「构建通过」表述 |
| `<项目根目录>\DECISIONS.md` | 追加 D-024 ～ D-029（其中 D-028 为 APP-01 修复轮后基线、D-029 为第三轮 PPT 口径统一）；另有 **D-030** 记录 v2 归档被并发会话重新打包的事实与口径修正 |
| `<项目根目录>\patches\pending_calendar_page_production_wiring.md` | **新建**（工程内副本）：补三处补正、补九个问题的行为约定、补验收标准 |
| `<项目根目录>\docs\delivery\phase1-remediation-2026-12-07\*` | **新建 7 份报告** |
| `DELIVERY_2026_12_07\source\*`（**10 个文件**） | 与工程工作副本同步（含卡片改动后的 `calendar_service.dart` 与新增测试；`DECISIONS.md` 随第三轮、D-030 同步） |
| `DELIVERY_2026_12_07\SHA256SUMS_revised_2026-12-07.txt`、`PDF_REEXPORT_AUDIT.md` | **新建** |
| `Readability_Optimized_V1\SHA256SUMS_revised_2026-12-07.txt`、`PDF_REEXPORT_AUDIT_2026-12-07.md` | **新建** |

**未修改**：**V2.1 基准**、`ApexRadio_DELIVERY_2026_12_07.zip`（v1 归档）、任何 `lib/**` 业务逻辑、任何 Kotlin 文件、任何数据库表结构。

> 本节为**第一阶段整改轮（任务书第一部分）出具时**的记录。后续第三轮按用户授权更新了 PPTX／PDF 并重算了清单，
> 归档也从 v1 增加到 v2、v3；这些变化**未改写本节**，而是登记在第九节。

## 八、仍待用户确认

1. **真实 keystore 的去留**（第四节）：保留（仅本机、已 Git ignore）还是清除 `android/key.properties` 与 `release.jks`；
2. ~~**是否重新发包**~~ —— **已闭合**：v1 归档保持不可变，v2～v6 已分别生成；**当前有效归档为 v6**（v1～v5 全部保留、未被覆盖，见 §9.3／§9.10）。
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
| `Readability_Optimized_V1\SHA256SUMS_revised_2026-12-07.txt` | 77 个文件、112,911,982 字节 | **0** |
| `DELIVERY_2026_12_07\SHA256SUMS_revised_2026-12-07.txt` | 42 个文件、323,481,700 字节 | **0** |

> 数值**已于 2026-12-08 03:0x 按磁盘重算刷新**（PPT 侧因 `PDF_REEXPORT_AUDIT_2026-12-07.md` 在 03:03:44 补入 v6 条目而重算，交付包侧为第六轮重建后的值）；并发会话仍在修改 PPT 目录与交付包，**本表是测量时点快照**，复核请以各目录内清单的实际内容为准。

两份历史清单 `SHA256SUMS.txt` 保持原样、未改写。

### 9.3 交付归档现状

| 归档 | 大小 | SHA-256 | 状态 |
|---|---|---|---|
| `ApexRadio_DELIVERY_2026_12_07.zip`（v1） | 112,971,164 | `3FA2281928115014…` | **未变**，修改时间仍为 18:08:33 |
| `ApexRadio_DELIVERY_2026_12_07_v2.zip`（v2） | 112,991,843 | `9208EF61D18D6BB5…` | 已被并发会话重新打包（23 条目，不含 `ppt/`）；原始哈希的字节不可恢复 |
| `ApexRadio_DELIVERY_2026_12_07_v3.zip`（v3） | 181,715,607 | `AA1784F8AB677230…` | **22:04:21 快照**：43 条目；构建后 15 秒并发会话即同步了 `ppt/` 第四轮导出件，故与当前交付目录有 2 个文件差异；**内含第三轮 PPT 副本**（PPTX `0A77C39D…`／PDF `53373BE6…`），因此**未被覆盖** |
| `ApexRadio_DELIVERY_2026_12_07_v4.zip`（v4） | 181,755,360 B | `A0A7796EC55FBB46…` | **22:21:04 快照**：43 条目；已被 22:52 的 v5 取代，**未被覆盖** |
| `ApexRadio_DELIVERY_2026_12_07_v4_superseded_221141.zip`（v4 保留件） | 181,754,626 B | `B110AEF5693640D4…` | 本报告早先构建的 v4，被并发会话重命名保留（**未删除、未覆盖**） |
| `ApexRadio_DELIVERY_2026_12_07_v5.zip`（v5） | 181,722,710 B | `BF5550E5A16F3B95…` | 2026-12-07 22:52:37 快照（43 条目，testzip() 通过）；已被第六轮的 v6 取代，**未被覆盖** |
| `ApexRadio_DELIVERY_2026_12_07_v6.zip`（v6） | 181,725,987 B | `EE2F91C53A7D82E6…` | **当前有效归档**（2026-12-08 03:03:13，43 条目，与交付目录逐文件零差异，testzip() 通过，包内有效清单 42/42 自校验通过）；第六轮「交付偏差修正轮」 |
| `ApexRadio_DELIVERY_2026_12_07_v6_superseded_2330.zip`（v6 保留件） | 181,724,593 B | `BED750513DA3D80D…` | 本轮内部更新阶段生成的中间产物（包内文档与最终版不同），按「不删除、只改名保留」的做法保留；**不是有效归档**，构建脚本不会将其认作当前有效归档 |
| `ApexRadio_DELIVERY_2026_12_07_v6_superseded_2335.zip`（v6 保留件） | 181,725,882 B | `58B0CCE7CA14D396…` | 本轮内部更新阶段生成的中间产物（包内文档与最终版不同），按「不删除、只改名保留」的做法保留；**不是有效归档**，构建脚本不会将其认作当前有效归档 |
| `ApexRadio_DELIVERY_2026_12_07_v6_superseded_0300.zip`（v6 保留件） | 181,725,962 B | `284FE7901A5D3D40…` | 本轮内部更新阶段生成的中间产物（包内文档与最终版不同），按「不删除、只改名保留」的做法保留；**不是有效归档**，构建脚本不会将其认作当前有效归档 |

D-029 中「v1、v2 归档保持原样、未被覆盖」一句已由 `DECISIONS.md` **D-030** 追加修正（D-029 条目本身不改写）。

### 9.4 状态文档与交付包副本同步（**快照语义**，见 D-031）

`DELIVERY_2026_12_07/source/` 下 **10 个文件**是**打包时点的快照副本**，与 `<项目根目录>` 当前工作副本
**存在 6 处有意分叉**（并发会话在本轮末段继续推进 Release 签名与「提醒已触发回报」功能所致）。

按 `DECISIONS.md` **D-031**，交付包的 `source/` **不追平**这些进行中改动 —— 否则本包的 APK、源码、清单、
测试报告与 PPT 数据卡将互相矛盾（源码 ≠ APK、文档 217／75 ≠ 源码 222／80）。

| 文件 | 交付包 `source/` 快照 | D 盘工作副本 |
|---|---|---|
| `DECISIONS.md` | 57,023 B / `018D0265BB38…` | 64,944 B / `94FA9F3FAD8C…`（**含 D-036**，2026-12-08 08:5x 实测） |
| `PROJECT_STATE.md` | 15,840 B / `F239F07B43E3…` | 16,620 B / `D7F4500D4A36…` |
| `SESSION_HANDOFF.md` | 10,998 B / `9BF045C7AE3A…` | 11,647 B / `3C90FEC76025…` |
| `docs/API_CONTRACT.md` | 14,475 B / `E1983CFCF15C…` | 17,040 B / `E25222D8CE1F…` |
| `docs/INSTALLATION.md` | 7,994 B / `4AA7A2AFD14A…` | 22,671 B / `5056E21E55CA…` |
| `lib/data/calendar_service.dart` | 58,152 B / `2BE8ADD992FD…` | 59,228 B / `25350070004A…` |

> 测量时点：2026-12-07 23:03（`DECISIONS.md` 一行已于 2026-12-08 08:5x 随 **D-036** 刷新）。并发会话仍在推进 D 盘，本表其余数值随之变动；**以交付包 `05-版本信息与校验.md` 第 6 节与 `source/DECISIONS.md` D-031 的口径为准**。

其余 4 个文件逐字节一致。交付包侧的 `05-版本信息与校验.md` 第 6 节与 `README.md` 已如实记录该分叉。
本报告第七节「与工程工作副本同步」的表述指**本轮第一阶段整改轮**当时的同步事实，不因后续分叉而失效。


### 9.5 D 盘工作副本在本轮末段的最新状态（并发会话推进后）

本节记录本报告出具**之后**、并发会话在 `<项目根目录>` 上继续推进后的**实测**状态。
这些改动**不在本轮第一阶段整改轮的授权范围内**，本轮既未参与、未回退，也未改写；
交付包快照按 D-031 保持不动。

**【已实际测试】** 2026-12-07 21:54 在 `<项目根目录>` 重新实跑：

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
- **【已实际修改】** 两份有效清单已按 22:11 磁盘状态重算：PPT 目录 **77 个文件／112,911,345 字节**，交付包 **42 个文件／323,472,265 字节**，与磁盘**零差异**（**该行为 22:11 时点历史快照；当前值见 §9.2**）。
- **【已实际修改】** 旧审查包 `REVIEW_2026_12_07/` 的清单因并发会话 22:04:13 修改 `REMINDER_FIRED_CARD_2026_12_07.md` 而失效，已按磁盘重算。

### 9.8 第五轮 v5 归档与任务卡复核（22:52，登记）

- 交付包在本轮末段被并发会话再打包为 **v5**：181,722,710 B / BF5550E5A16F3B95…（2026-12-07 22:52:37），43 条目。
  本轮**未覆盖任何既有 ZIP**：v1、v2、v3、v4 与 v4 保留件全部在盘且未变。
- v5 与交付目录逐文件比对：**43/43 零差异**，testzip() 通过；包内有效清单 42/42 自校验通过。
- 本轮早先构建的 v4 被并发会话**重命名保留**为 `ApexRadio_DELIVERY_2026_12_07_v4_superseded_221141.zip`，未删除。
- 侧边栏任务卡会话（修复 _build_delivery.py 覆盖历史清单问题）独立复核了 v5 的哈希、清单与包内 PPTX 备注，结论与本轮一致。

### 9.9 D 盘构建产物复核与复核包指针更正（23:0x，登记）

- D 盘 `build/app/outputs/flutter-apk/app-debug.apk` 已被并发会话于 **22:12:38** 再次重建为 254,229,966 B / `38D270118DE7…`。实测其 `lib/` 构成含 **arm64-v8a / armeabi-v7a / x86_64 三种 ABI**（各 4/3/3 个 so），**§9.6 登记的「仅 x86_64、ARM 真机不可用」风险已由本次重建消除**。交付包内 `apk/ApexRadio-0.1.0-p0-1-debug.apk`（254,227,776 B / `6DB8BA87…`，三 ABI 齐全）**未被改动，仍是唯一对外交付件**。
- 旧复核包 `REVIEW_2026_12_07/README.md` 的「当前有效值」指针原指向第四轮 PPTX/PDF 哈希，**本轮已更正为第五轮当前磁盘值**（65C4268F… / 4201816D…），并注明第四轮值已归档于 v4；该复核包清单已按磁盘重算。
- 交付包 `PDF_REEXPORT_AUDIT.md` 第 3 节表格存在**两行键名同为 `ApexRadio_DELIVERY_2026_12_07_v4.zip`** 的拆行残留。**本轮未擅自修改**：改动交付包内文件会使当前有效清单与 v5 归档（43 条目、与目录逐字节零差异）失配，属跨归档动作，留待你决定是否重打 v6。

### 9.10 第六轮：v6 归档与交付偏差修正（2026-12-08 03:03，已执行）

- 你已拍板「重打 v6 修偏差」，本轮因此实施三处修正并重打归档：
  1. **清单—归档顺序耦合**：实测确认 `_build_delivery.py` 默认只重建有效清单、**不**重打归档，重跑后目录与已发布归档静默失配且退出码仍为 0。已为脚本新增 `--rebuild-archive TAG`（**在清单重建之后**同步重打归档、已存在归档拒绝覆盖、打包后逐条目回验必须零差异）与**默认的归档一致性检测**（重建清单后立即与已发布归档逐条目比对，失配即显式列出差异并提示同步重打）。
  2. **`PDF_REEXPORT_AUDIT.md` 第 3 节表格重复键名**：删除两行键名同为 `ApexRadio_DELIVERY_2026_12_07_v4.zip` 的拆行残留，并补入 v6 归档行。
  3. **`05-版本信息与校验.md` 第 3 节表格**：原仍列第三轮 PPTX／PDF 哈希，现改为**第五轮当前值**（PPTX 13,097,046 B / `65C4268F…`、PDF 4,484,314 B / `4201816D…`），第三／四轮值改以历史说明保留。
- **本轮未改动** `ppt/`（PPTX `65C4268F…`、PDF `4201816D…`）与 `apk/`（`6DB8BA87…`）；未修改 D 盘任何 APP 源码；未重新构建 APK；未执行 Git 操作；未生成真实签名密钥。
- v6 归档实测：181,725,987 B / `EE2F91C53A7D82E6…`（2026-12-08 03:03:13），43 条目，`testzip()` 通过，包内条目与交付目录**逐文件零差异**，包内有效清单 42/42 自校验通过，历史清单在包内仍为原值。
- **历史归档均未被覆盖**：v1～v5 全部在盘且哈希未变；本轮内部更新阶段生成的 3 个中间产物按「不删除、只改名保留」分别改名为 `…_v6_superseded_2330.zip`（181,724,593 B / `BED750513DA3D80D…`）、`…_v6_superseded_2335.zip`（181,725,882 B / `58B0CCE7CA14D396…`）、`…_v6_superseded_0300.zip`（181,725,962 B / `284FE7901A5D3D40…`）保留（未删除），**三者都不是有效归档**，构建脚本按 `_superseded` 标记排除。
- 决策日志：`DECISIONS.md` 的 **D-035**（D 盘与交付包 `source/DECISIONS.md` 同步追加）。
- **文档登记同步（收口）**：本报告 §9.3／§9.10 的 v6 最终值已同步至 `REVIEW_2026_12_07_PHASE1/`（分文件副本与合并包）、`REVIEW_2026_12_07/README.md`；**交付包 `DELIVERY_2026_12_07/` 内文档未再改动**，故 v6 归档内容与哈希保持不变（`EE2F91C53A7D82E6…`）。

### 9.11 第七轮：Kotlin 过期闹钟重登记缺陷修复（2026-12-08 08:5x，已执行）

经你明确授权（「授权修复 `ReminderBridge.kt` 的过期闹钟重登记缺陷，并补充对应测试」），本轮修改 D 盘 Kotlin 原生层并补充单元测试。

- **缺陷（修复前实测）**：`ReminderBridge.rescheduleAll()` 只判断 `trigger <= 0`，**不与当前时间比较**。影子副本中触发时刻已过的条目会被重新登记；Android 对触发时刻已过的闹钟会**立即触发**，于是设备重启或时钟／时区变更后，用户会收到一条**已经过期**的提醒。Dart 侧 `calendar_service.dart` 的两条同步路径（`scheduleReminders` 与 `_reconcileReminders`）都已用 `trigger <= now` 把过期项标记为 `expired` 且不排期，**Kotlin 侧缺少同口径判断，两侧不一致**。
- **修复内容**（3 处）：
  1. 新增 `android/app/src/main/kotlin/dev/apexradio/apex_radio/ReminderRebuildPolicy.kt`：**不含任何 Android 类型**的纯决策层，负责「已过期／仍需排期／保持不动」的判定与 requestCode 计算，使该逻辑可被纯 JVM 单测覆盖；
  2. `ReminderBridge.rescheduleAll()` 改为按该策略分流：未过期 → 重新排期；**已过期 → 取消该 PendingIntent 并从影子副本移除**（不再重登记）；参数无效（无 id 或 `trigger <= 0`）→ 保持不动且不排期；
  3. `buildPendingIntent()` 的 requestCode 改由 `ReminderRebuildPolicy.requestCode()` 给出，与 `ApexNotificationReceiver` 使用的 `reminderId.hashCode()` 保持同一取值，同一 id 始终覆盖同一闹钟，不产生第二个闹钟。
- **测试**（**已实际测试**）：新增 `android/app/src/test/kotlin/dev/apexradio/apex_radio/ReminderRebuildPolicyTest.kt`（10 个纯 JVM 用例，覆盖未来／已过期／恰在当前时刻／无 id／无 trigger／负 trigger／分组计划／requestCode 稳定性）；`android/app/build.gradle.kts` 新增 `testImplementation("junit:junit:4.12")`。实测 `:app:testDebugUnitTest` → **10 tests / 0 skipped / 0 failures / 0 errors**（证据：`build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`）。
- **决策日志**：`DECISIONS.md` 的 **D-036**。
- **边界**：**未修改** `lib/pages/**`、未改核心日历与提醒业务逻辑、未改数据库表结构、未重建 APK、未执行任何 Git 操作、未生成真实签名密钥；**交付包 `DELIVERY_2026_12_07/` 内文件未改动**（含 `source/DECISIONS.md` 快照仍止于 D-035），故 v6 归档 `EE2F91C5…` 与四份清单保持不变。
- **仍待完成**：影子副本读写与「降级为非精确闹钟」分支**仍未**被单测覆盖（需 Robolectric 或设备级验证，本机 Gradle 缓存无 Robolectric）；`rescheduleAll()` 仍只读影子副本、不读数据库的三级自愈改造（批次 C）未实施；本轮**未在真机或模拟器上验证**系统闹钟的真实行为。


### 9.12 第八轮：Kotlin 排期入口拒绝过期触发时刻（2026-12-08 09:0x，已执行）

经你明确授权（「一并修复排期入口」），本轮继续修改 D 盘 Kotlin 原生层，并补齐集成测试的断言。

- **缺陷（修复前实测）**：`ReminderBridge.scheduleReminders()` 的入参校验只有 `reminderId.isEmpty() || trigger <= 0L`，**不与当前时间比较**。
  直接经平台通道传入已过去的触发时刻时，该请求会被写入影子副本并向 `AlarmManager` 注册；
  Android 对触发时刻已过的闹钟会**立即触发**，于是调用方会收到一条**已经过期**的提醒。
  §9.11 修复的是重建路径（`rescheduleAll()`），排期入口是另一条独立路径，缺口仍在。
- **修复内容**（2 处）：
  1. `ReminderRebuildPolicy` 新增 `ScheduleAction{INVALID, EXPIRED, SCHEDULE}` 与 `scheduleAction(reminderId, trigger, now)`，
     **复用已有的 `isExpired`**，边界与 Dart 侧一致（`trigger <= now` 即过期），仍不引入任何 Android 类型；
  2. `ReminderBridge.scheduleReminders()` 改为按该策略分流：过期 → 返回 `success=false / exact=false / scheduleId=null /
     error="触发时间已过，未安排提醒。"`，**不注册闹钟、不写影子副本**；参数无效 → 维持原语义；有效 → 走原有排期路径；
     整批请求**共用同一个 `now`**（与 `rescheduleAll()` 一致）。
- **测试**（**已实际测试**）：`ReminderRebuildPolicyTest.kt` 新增 6 个纯 JVM 用例（未来→SCHEDULE／已过期→EXPIRED／
  恰在当前时刻→EXPIRED／无 id→INVALID／无 trigger→INVALID／**排期入口与重建入口共用同一边界的交叉校验**），
  用例总数 10 → 16。实测 `:app:testDebugUnitTest --rerun` → **16 tests / 0 skipped / 0 failures / 0 errors**
  （证据：`build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`，2026-12-08 09:08:10）。
  另修改 `integration_test/reminder_native_test.dart`：第二个用例原先**只有 print、没有任何 expect**，
  名义上验证的「被拒绝」与「不影响其他提醒」两件事实际都未被断言；现改为同一批次内同时提交一个过期请求与一个未来请求，
  并断言过期项 `success=false / scheduleId=null / error 非空`、未来项 `success=true / scheduleId` 为自身 id。
  **该集成测试需真机或模拟器，本机未执行，仅完成代码修改。**
- **Dart 侧基线复跑**：`flutter analyze` → **No issues found!**（41.0s）；`flutter test` → **+231 All tests passed!**。
- **决策日志**：`DECISIONS.md` 的 **D-038**（D-037 为并发会话登记的 `syncSchedule` 生产接入）。
- **边界**：**未修改** `lib/**` 任何 Dart 代码（`lib/data` 属核心日历与提醒业务逻辑，本轮禁改）；**未修改** `lib/pages/**`；
  未改数据库表结构；未重建 APK；未执行任何 Git 操作；未生成真实签名密钥；
  **交付包 `DELIVERY_2026_12_07/` 内文件未改动**，故 v6 归档 `EE2F91C5…` 与四份清单保持不变。
- **如实披露的遗留**（仅登记不实施）：Dart 批量路径 `scheduleReminders()` 与 `_reconcileReminders()` 的过期分支
  **只更新数据库记录、不调用 `gateway.cancelReminders()`**（仅 `_reconcileWithIncoming()` 调用），
  因此此前已排期的同 id 闹钟在这些路径上不会被主动取消——该缺口位于 `lib/data`，本轮禁改；
  另若触发时刻恰好在 Dart 计算 `now` 之后、平台调用之前越过，平台层拒绝后 Dart 侧会记为 `failed` 而非 `expired`；
  影子副本读写与「降级为非精确闹钟」分支仍无单测覆盖（需 Robolectric 或设备级验证）；
  `rescheduleAll()` 读数据库的三级自愈改造（批次 C）未实施；**交付包内 APK 仍是修复前的构建产物**（`6DB8BA87…`）。


### 9.13 第九轮：口径统一、APK 重建与并发审查（2026-12-08 09:3x，已执行）

经你问卷拍板（仅重建 APK／keystore 保留／口径统一纳入本轮／多订阅规则照此执行），本轮完成文案口径统一、APK 重建，
并对侧边栏会话的并发改动做了逐项审查。

- **口径统一（已实际修改，D 盘 36 处）**：`lib/` **22 处**（`lib/pages/**` 20、`lib/domain/calendar.dart` 1、
  `lib/data/demo_data.dart` 1）、`test/` **13 处**（测试标题）、`integration_test/` **1 处**，全部改为「赛事环节」；
  复扫三个目录剩余「赛段」= **0**。**一处按语义处理**：`demo_data.dart` 的无线电示例译文对应英文
  “The car is sliding a lot in the final sector.”（**赛道分段**），改为「赛车在最后一个分段滑动得很厉害。」，
  不改为「赛事环节」以免混淆。**PPT 侧无需改动**：PPTX 内部 slide XML 实测「赛段」0 处、「赛事环节」6 处，
  PPT 早已是「赛事环节」，改完 APP 后**两侧口径一致**。
- **APK 重建（已实际测试）**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` →
  **BUILD SUCCESSFUL**；产物 `build/app/outputs/flutter-apk/app-debug.apk`（与 `outputs/apk/debug/app-debug.apk` 逐字节一致）
  **254,242,200 B / `8EB4D1E70E88119615B32FF9A1B92C32AEBA09806EE359772989A402C4CA8EDC`**（09:28:55）。
  该产物同时包含：§9.11／§9.12 的两轮 Kotlin 修复、本轮口径统一的 Dart 改动、以及并发会话 D-037 的 `lib/pages` 生产接入改动。
  复跑基线：`flutter analyze` → **No issues found!**（28.5s）；`flutter test` → **+231 All tests passed!**。
- **并发审查结论（对侧边栏会话 D-037／D-039）**：
  1. **无冲突** —— D-037 的关键符号在批量替换后全部健在（`main_shell.dart` 的 `scheduleSyncFingerprint`／
     `syncScheduleForProduction`／`ScheduleSyncOutcome`，`calendar_page.dart` 的 `_checkScheduleChanges`／
     `calendar-check-schedule`／`autoSyncError`／`_describeSync`，`schedule_page.dart` 的 `calendarService` 透传）；
     本轮批量替换只用精确字符串定点替换，未覆盖其任何改动。
  2. **一处哈希失配（已如实登记，不改写历史）** —— D-039 记录的 APK `254,241,556 B / 8D766BB0…`（09:21:49）
     已被本轮 09:28 的重建取代，磁盘现值为 `254,242,200 B / 8EB4D1E7…`；D-039 条目按「历史不改写」原则原样保留，
     **以 D-040 为准**。
  3. **复核包副本过期（已修）** —— 侧边栏 09:26:23 更新了 `patches/pending_calendar_page_production_wiring.md`，
     而 `REVIEW_2026_12_07_PHASE1/` 副本仍是 09:00:49 旧版，已用 `_rebuild_phase1_v6.py` 重新同步。
  4. **侧边栏的设备级证据（D-039）** —— 新增 `integration_test/calendar_production_wiring_e2e_test.dart`，
     在 Android 16（API 36.1）x86_64 模拟器上跑真实生产路径，**1/1 通过**
     （`E2E_SYNC_NOTE=新增 0，变更 3，待核实 0，提醒重排 3`）；该文件未被本轮改动。
     **本会话未复跑该设备测试**，此为侧边栏会话的实测记录。
  5. **交付包内 APK 仍是旧件**（`6DB8BA87…`）—— 按拍板「交付包与归档不动」+ D-031 快照语义未追平，
     v6 归档 `EE2F91C5…` 与四份清单保持不变；交付包 `source/test/*.dart` 快照内仍含「赛段」（9 处），属打包时点快照，非缺陷。
- **决策日志**：`DECISIONS.md` 的 **D-040**（D-039 为侧边栏会话登记）。
- **边界**：未修改 `lib/data` 的**业务逻辑**与数据库表结构（`demo_data.dart` 仅改示例译文措辞）；
  未改 Kotlin（除已授权的 §9.11／§9.12）；未覆盖任何既有 ZIP／PPTX／PDF；未执行 Git 写操作；未生成真实签名密钥；
  keystore 按拍板保留在本机。

### 9.14 第十轮：Dart 侧过期分支取消已排期闹钟（2026-12-08 09:57–10:04，已执行）

经你明确授权（**只做 cancel 语义补齐，不改 Dart 的 failed/expired 状态映射**），本轮补齐 Dart 侧过期分支
对**已排期**闹钟的取消。

- **定位更正（按事实登记，不改写历史条目）**：§9.12／§9.13 登记的遗留称缺口在「批量路径 `scheduleReminders()` 与
  `_reconcileReminders()` 的过期分支只更新数据库记录、不调用 `gateway.cancelReminders()`（仅 `_reconcileWithIncoming()` 调用）」。
  实读 `lib/data/calendar_service.dart`（1642 行）后确认两点：**代码中不存在 `_reconcileWithIncoming()` 这一方法**
  （该名称出自遗留项描述，不是真实符号）；**`_reconcileReminders()`（L1192 起）原本就有**
  `gateway.cancelReminders([reminderId])`（L1244，带 `CalendarPlatformException` 捕获），**不是缺口**。
  真正缺 cancel 的是**批量路径 `scheduleReminders()`（L1007-1023）**与 **`reschedulePendingReminders()`（L1116-1125）**。
  后者风险最高：它取的是 `store.reminders(state: scheduled)`，每条记录在平台上都有一个**已武装**的闹钟，
  触发时刻已过时若不取消，平台会立即补发一条过期提醒。
- **修复内容（已实际修改，`lib/data/calendar_service.dart`）**：
  1. **新增** `_cancelExpiredAlarm(String reminderId, {ReminderRecord? record})`：只在该 id 确有待取消的**已排期**提醒时
     （`record != null && record.state == ReminderState.scheduled`）才调用 `gateway.cancelReminders([reminderId])`；
     平台拒绝时捕获 `CalendarPlatformException`，记录仍报 expired，下次同步重试。
  2. 批量 `scheduleReminders()` 过期分支：**先读旧记录 → 取消 → 最后 upsert**（upsert 会把状态改成 expired，
     之后再读就看不到 scheduled，守卫会误判为「无需取消」，顺序不可颠倒）。
  3. `reschedulePendingReminders()` 过期分支：传入已知 record 直接取消（该路径的记录按定义即 scheduled）。
  4. `_reconcileReminders()` 过期分支：改调同一共用方法，**语义不变**（原本已有 cancel，仅做去重）。
- **更正（2026-12-08 11:27–11:38，见 §9.15／D-042）**：上句「平台拒绝时捕获 `CalendarPlatformException`，记录仍报 expired，下次同步重试」**与实现不符**——平台拒绝后记录被写为 `expired`，而取消守卫只对 `scheduled` 状态的记录生效，故下一轮同步**不会自动重试**，闹钟可能继续留在平台上。原文按历史不改写原则保留，**以 §9.15 为准**。
- **测试（已实际测试）**：
  - **新增** `test/calendar_reminder_expiry_cancel_test.dart`（**6 例**）：已排期→过期会取消；无已排期记录时**不**请求取消；
    已 failed／已 expired 的记录**不**重复取消；平台拒绝取消时记录仍标记 expired；重排路径过期会取消；
    未来时间的提醒不被取消而是被重新安排。
  - **修改** `test/support/fake_calendar_platform.dart`：新增 `failCancelReminders` 失败注入
    （既有替身只会成功，无法断言异常分支）。
  - `flutter analyze` → **No issues found!**（22.1s）；`flutter test` → **+237: All tests passed!**（231 → 237，本轮净增 6）；
    日历与提醒专项（文件名含 calendar 或 reminder 的 **10** 个测试文件）实测 **95 例**通过。
  - Kotlin 单测复跑（本轮未改 Kotlin）：**16 tests / 0 skipped / 0 failures / 0 errors**（10:04:12）。
- **APK 重建（已实际测试）**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` →
  **BUILD SUCCESSFUL**（30s）；产物 `build/app/outputs/flutter-apk/app-debug.apk`（与 `outputs/apk/debug/app-debug.apk` 逐字节一致）
  **254,239,684 B / `D01753C2371C03D5E61B58FE28D693788E7E4816DF8C3B56B7FAE9074F86E779`**（10:02:16），
  含两轮 Kotlin 修复 + 口径统一 + `lib/pages` 生产接入 + 本轮 cancel 补齐。
  **§9.13 记录的 `8EB4D1E7…` 已被本轮取代**，按历史不改写原则原样保留，**以本节为准**。
- **决策日志**：`DECISIONS.md` **D-041**。
- **边界**：未改数据库表结构；未改 Kotlin；未改 `lib/pages/**`；未覆盖任何既有 ZIP／PPTX／PDF；未执行 Git 写操作；
  未生成真实签名密钥；keystore 按拍板保留在本机；**交付包 `DELIVERY_2026_12_07/` 与 v6 归档未改动**
  （交付包内 APK 仍 `6DB8BA87…`；`source/` 快照按 D-031 语义不追平 D 盘）。
- **如实披露的遗留**：**Dart 的 failed/expired 状态映射未改**——若触发时刻恰好在 Dart 计算 `now` 之后、平台调用之前越过，
  平台层拒绝该请求而 Dart 侧仍记为 `failed`（而非 `expired`）；另 `reschedulePendingReminders()` 的过期分支沿用 `record.copyWith(...)`，会保留旧 `scheduleId`，而另两条过期分支写 `scheduleId: null`——本轮按授权只补 cancel 语义，未改该映射；影子副本读写与「降级为非精确闹钟」分支仍无单测覆盖
  （需 Robolectric 或设备级验证）；`rescheduleAll()` 读数据库的三级自愈改造（批次 C）未实施；交付包内 APK 仍是旧件。

### 9.15 第十一轮：过期分支 cancel 语义复核修正（2026-12-08 11:27–11:38，已执行）

对第十轮（D-041／§9.14）交付内容做复核，发现三处需要更正的问题。本节为**更正登记**，**不改写 §9.14 原文**，只在其后追加更正说明。

- **更正一（表述与实现不符，最重要）**：§9.14 写「平台拒绝时捕获 `CalendarPlatformException`，记录仍报 expired，下次同步重试」。实读 `lib/data/calendar_service.dart` 确认该表述**不成立**：
  1. 平台拒绝后，记录仍被 upsert 为 `expired`；
  2. 三条过期路径的取消守卫都只对 `state == scheduled` 的记录发起取消（`_cancelExpiredAlarm` 首行即判 `state != scheduled` 直接返回），`expired` 记录在下一轮同步**不会**再进入取消分支；
  3. 正确结论：**平台拒绝后不会自动重试，闹钟可能继续留在平台上**（Android 对过去时刻的闹钟会立即补发一条过期提醒）。
  已把代码注释改为如实表述，并**新增第 7 例单测**把该行为钉住（`test/calendar_reminder_expiry_cancel_test.dart`：「平台拒绝取消后后续同步不会再次尝试取消」）。
  边界：**失败的仍然是 cancel 语义，不是状态映射**——状态映射（平台拒绝 → Dart 记 `failed` 而非 `expired`）按授权未改；「拒绝后自动重试」需改状态映射或引入待取消标记，属另议事项，本轮**未**实施，已在验收标准与终审报告登记为已知限制。
- **更正二（错别字）**：`PHASE1_ACCEPTANCE_CRITERIA.md`、`docs/API_CONTRACT.md`、终审报告 §8.5 共 4 处「闹钣」改为「闹钟」。
- **更正三（占位时间）**：§9.14 标题与验收标准中的「10:0x」占位时间改为实测时刻（第十轮工作区间 2026-12-08 09:57–10:04）。
- **本轮实测（已实际测试）**：
  - `flutter analyze` → **No issues found! (ran in 12.1s)**（11:35:22–11:35:38）；
  - `flutter test` → **00:09 +238: All tests passed!**（11:35:38–11:35:57；第十轮为 237，本轮因新增第 7 例净增 1）；
  - 日历与提醒专项（`test/` 下文件名含 calendar 或 reminder 的 **10** 个测试文件）实测 **96 例**通过（第十轮为 95）；
  - Kotlin 纯 JVM 单测复跑：**16 tests / 0 skipped / 0 failures / 0 errors**（11:31:38）。
- **APK 重建（已实际测试）**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` → BUILD SUCCESSFUL；产物 `build/app/outputs/flutter-apk/app-debug.apk`（与 `outputs/apk/debug/app-debug.apk` 逐字节一致）**254,239,359 B / `C0161FE3141EE24364487C9E1C91790327504D0D7C24DD389A7B82091EBE3FDF`**（11:37:42）。**§9.14 记录的 `D01753C2…` 已被本轮取代**，§9.14 按历史不改写原则原样保留，**以本节为准**。
- **本轮实际修改的文件**：`lib/data/calendar_service.dart`（**仅注释**，60,465 → 60,619 B / `EA4BE26F87473606BF5479E65902E959D55D8F927840225ADC24C0E20EF7F5FE`）、`test/calendar_reminder_expiry_cancel_test.dart`（新增第 7 例，6,966 B / `697D2639C1753EF999E327636ED116843340DB377DB4C8B860274747F9863714`）、`DECISIONS.md`（D-042）、本报告、验收标准、`docs/INSTALLATION.md`、`docs/API_CONTRACT.md`。
- **边界**：未改业务逻辑与状态映射；未改数据库表结构；未改 Kotlin；未改 `lib/pages/**`；未覆盖任何既有 ZIP／PPTX／PDF；未执行 Git 写操作；未生成真实签名密钥；**交付包 `DELIVERY_2026_12_07/` 与 v6 归档仍未改动**（交付包内 APK 仍为 `6DB8BA87…` 旧件；`source/` 快照按 D-031 语义不追平 D 盘）。
- **决策日志**：`DECISIONS.md` **D-042**。
### 9.16 第十二轮：PPT 侧口径同步与 v7 归档（2026-12-08，已执行）

用户核查 PPT 后指出「ppt 呢，内容形式是否更新修复了」。实测确认 **PPT 形式早已修好**（`_geocheck.py` → `TOTAL ISSUES: 0`；8 页共 250 个可编辑文本框 / 120 形状 / 23 图片对象，1920×1080，PPTX 完全可编辑；PDF 逐页 PNG 与交付副本 8/8 哈希相同），但**内容仍是 2026-12-07 22:31 的第五轮状态**，存在 3 处被 D-037／D-039 推翻的实质失准。本节为**新增登记**，不改写 §9.15 及以前任何原文。

- **用户拍板（ask_user）**：① PPT 本轮**只修口径并重导出 PDF／PNG**，数字保持 **217／75**，顺带把 P6「Kotlin 原生模块文件（5 个）」改为 6 个；② 交付包与归档**一并刷新并另存 v7 归档**，v6 原样保留。
- **3 处页面失准与改正**：
  1. P6 工程边界通栏原写「…已有实现和测试，但尚未接入生产流程；开机恢复是另一条路径。」→ 改为「…已接入赛程页与启动流程，模拟器端到端验证通过；开机恢复是独立路径。」
  2. P6「Kotlin 原生模块文件（5 个）」→（6 个），新增 `ReminderRebuildPolicy.kt`（D-036 纯决策层；目录现有 6 个 .kt）。
  3. P7「当前限制」第三张卡原写「服务层已实现差异比对、日历更新与提醒触发时间重算，但未接入生产流程」→ 改为「已接入赛程页与启动流程并通过端到端验证；取消被平台拒绝时闹钟可能残留」。
- **6 处演讲备注同步改正**（否则讲稿仍会讲出被推翻的事实）：P6 口播「五个核心文件」→「六个核心文件」并补讲 `ReminderRebuildPolicy` 职责；P6 提示「五个 Kotlin 文件名」→「六个」；P6 提示「赛程变更后的提醒重排尚未接入生产流程」→ 已接入；P6 口播工程边界句；P7 口播第三条限制；P7 提示第三条限制。
- **一处如实登记**：上一版备注替换串漏了基线里的粗体标记 `**`，该条替换**静默失效**、备注一直保留被推翻的说法且无报错；本轮改为可命中的串，并补做**替换命中断言**（逐条校验 `NOTES_FIX` 的 old 串是否真出现在 `PPT_FINAL_SPEECH.md` 中）。
- **改动落在生成脚本上**：`build_scripts/pages_r3.py`、`pages_r4.py`、`build_ro.py`（`NOTES_FIX`），未直接编辑 PPTX；`Static_Version_V2_1/PPT_FINAL_SPEECH.md` 基线未改写。
- **本轮实测（已实际测试）**：
  - PPTX **13,097,182 B / `48F128328EB121706515DF70748ACAC9CE42F0D5C23C68A27F117AA46DA28327`**；PDF **4,483,359 B / `A5AB71097B069FCE9F97261576805E9ADBE817A11B55CCAECD1CD52EE4B9404C`**；`_geocheck.py` → **TOTAL ISSUES: 0**。
  - **逐页等价性**：8 页 PNG 中仅 P06／P07 变化，其余 6 页与上一版**逐字节完全相同**。
  - 交付包有效清单 42 条、PPT 目录有效清单 77 条，各 **0 不一致、0 孤儿文件**；**v7 归档 43 条目、`testzip()` 通过、包内清单 42/42 自校验、与交付目录逐文件零差异**；**v6 哈希未变**（`EE2F91C5…`）。
- **P7 第三张卡残余限制如实写明**：「取消被平台拒绝时闹钟可能残留」对应 D-042 更正后的已知限制（拒绝后不自动重试）；该子句为避免与「当前限制」小节自相矛盾而补，登记于此以便复核。
- **边界**：未改 D 盘任何 Dart／Kotlin 代码；未重建 APK；未改交付包 `source/` 与 `apk/`（D-031 快照语义，P7 数据卡保持 217／75）；未覆盖 v1～v6 任一归档；未改写备注基线；未执行 Git 写操作；未生成真实签名密钥。
- **决策日志**：`DECISIONS.md` **D-043**。

### 9.17 第十三轮：订阅重复添加防护、订阅结果反馈、已结束赛事拦截与交付包追平（2026-12-08 13:40–14:40，已执行）

用户提出三个产品缺陷：① 整个赛季加入日历后仍可重复多次添加，无防护；② 添加后没有任何反馈与提示，不知道是否真的加入了日历；③ 大奖赛都结束了还要能加入日历。本节为**新增登记**，不改写 §9.16 及以前任何原文。

#### 9.17.1 用户本轮拍板的四项

| 项 | 决定 | 执行结果 |
|---|---|---|
| P7 第三张限制卡的残余子句 | **保留** | 「取消被平台拒绝时闹钟可能残留」原样保留（D-042 已知限制） |
| 交付包 `source/` 与 APK | **现在追平** | 刷新快照 + 换入新 APK `3214F002…` + 文档改「第八轮」 |
| 物理真机验证清单 | **本轮出** | `REMINDER_PHYSICAL_DEVICE_CHECKLIST.md`（批次 E），见 9.17.7 |
| `build_ro.py` 命中断言 | **现在加** | 已落地并做正/负向验证，见 9.17.5 |

#### 9.17.2 服务层改动（`lib/data/calendar_service.dart`）

| 项 | 内容 |
|---|---|
| 结果结构 | `SubscriptionOutcome` 新增 `wasExisting`、`skippedPastTitles`、`failedCalendarTitles`、`failedReminderTitles` |
| 新异常 | `SubscriptionScopeFinishedException(scopeLabel, skippedTitles)`，文案「所选范围的赛事环节都已开始或已结束，无需订阅。」 |
| 已结束过滤 | `subscribe()` 在 `upsertSubscription` **之前**按 `_now()` 过滤已开始的环节；全空 → 抛异常，**不留空订阅** |
| 范围快照 | `_scopeSnapshots()` 改为返回 record `({kept, skipped})` |
| 结果文案 | `_outcomeMessage()` 补上 `calendar.failed` / `reminders.failed` 的计数与环节名（原实现完全不汇报 failed，全失败时看起来像成功） |
| 公开 API | `activeSubscriptionIds({required String season})`、`subscriptionIdFor({scope, season, race, session})`、`_scopeLabel(scope, race, session)` |
| 「已订阅」语义 | `existing != null && existing.cancelledAtMillis == null` —— **已取消的不算已有订阅** |

#### 9.17.3 页面层改动（`lib/pages/calendar_subscribe_sheet.dart`、`lib/pages/calendar_page.dart`）

- 订阅面板：新增 `_activeSubscriptionIds` 状态、`_loadActiveSubscriptions()`、`_isSubscribed()`、`_scopeTile()`；`_buildScope()` 改用 `_scopeTile`；**已订阅范围显示「已订阅」徽标、不可点**，副标题「已订阅：如需修改请到「管理订阅」页。」；`_ChoiceTile` 的 `onTap` 改为可空，新增 `badge` 字段与锁定图标。
- 日历页：`_openFlow` 增加 `SubscriptionScopeFinishedException` 分支；新增 `_showSubscribeResult()`（「订阅结果」对话框：系统日历写入数／新增更新／跳过／冲突／失败点名，本地提醒安排数／过期数／失败点名，已跳过已开始或已结束的环节数，按钮「知道了」+「管理订阅」）与 `_showFinishedScopeDialog()`（「无需订阅」对话框）。

#### 9.17.4 设计决定与口径边界（重要）

- **重复订阅的拦截放在「服务层提供判定 + 页面层执行阻断」**，`subscribe()` 本身**保持幂等/可重试**——既有 3 个用例依赖「失败项可重试」「权限恢复后可再次写入」。**未采用服务层硬抛异常**，以免打断既有恢复链路；服务层抛异常的只有「范围全部已结束」这一种全新语义。
- **已结束赛事的过滤只作用于订阅入口**：`syncSchedule` 走 `buildSnapshots`，不受影响；「过期提醒」路径仍由赛程同步与开机重排产生。
- **本轮未做 UI/UX 改造**，只做缺陷修复与必要的状态反馈。

#### 9.17.5 PPT 生成链路的断言化（已实际测试）

- `build_ro.py` 新增 **NOTES_FIX 命中断言**：逐条校验 old 串是否真命中基线备注，**区分链式替换**（链式产物由前序 new 生成，同样计入命中），未命中即 `sys.exit(2)` 中止构建；另加**陈旧措辞守卫**（第 6／7 页不得再出现「尚未接入生产流程」）与 `old == new` 无效替换检测。写入路径改为复用**已校验的** `prepared` 文本，保证「校验过的」与「写进 PPT 的」是同一份。
- **正负向验证均已实跑**：正常构建通过（`saved ... 13097355`）；故意把一条 old 串改成不存在的串后，构建以**退出码 1** 中止并打印「NOTES_FIX 命中校验失败，构建中止。」，改回后恢复正常。
- `pages_r4.py` P7 数据卡由 217／75／0／8-10 改为 **245／103／0／10-12**；`NOTES_FIX[7]` 计数替换同步。
- 重建产物：PPTX **13,097,355 B / `3ED704E7A5A080CB0525FD0E0ECDE017479373A0EF0956C85CCE4F39DBDF467D`**；PDF **4,484,111 B / `84C583DD7DB25B22000B3D351AB2813EE67CA490BD4991B6A7E881D98939FBB4`**；`_geocheck.py` → **TOTAL ISSUES: 0**。
- **逐页等价性**：与 v7 对应件 91 个 OOXML 条目中 **89 个逐字节一致**，唯一差异为 `ppt/slides/slide7.xml` 与 `ppt/notesSlides/notesSlide7.xml`——**只有第 7 页变化**。

#### 9.17.6 集成用例口径的查实（本轮实测核对，重要）

`integration_test/` 现为 **5 个文件共 10 条用例**。逐条核对设备执行记录后的**可证口径**：

| 分档 | 条数 | 依据 |
|---|---|---|
| 上一轮记录的 8 条 | calendar_native 3 + calendar_lifecycle_native 3 + reminder_native 2 | API 36 执行 8 条；API 25 因**无可写日历账户**只复跑 2 条 |
| 提醒触发 | reminder_fired_native **1 条** | Android 16（API 36）模拟器实跑，连续 5 次结果一致，`scheduled → fired` 且重复回报幂等（`REVIEW_2026_12_07/REMINDER_FIRED_CARD_2026_12_07.md` §5） |
| 生产链路端到端 | calendar_production_wiring_e2e **1 条** | D-039 在 Android 16（API 36.1）模拟器跑通 1/1，`E2E_SYNC_NOTE=新增 0，变更 3，待核实 0，提醒重排 3` |
| **合计** | **用例 10 条 / 累计执行 12 次**（API 36 执行 10 条 + API 25 复跑 2 条） | **全部在模拟器执行，无任何一条在物理真机上跑过** |

另有一处如实登记：`reminder_native_test.dart` 第二条在 2026-12-08 补强断言后**未在设备上复跑**（D-036）。PPT P7 与交付文档按上述口径书写，**不沿用旧的「8 条 / 10 次」**。

#### 9.17.7 交付包追平与 v8 归档

- `source/` 快照刷新为「已交付 APK 所对应的 D 盘源码状态」：新增 `lib/pages/calendar_page.dart`、`lib/pages/calendar_subscribe_sheet.dart`、`test/calendar_subscription_guard_test.dart`，并更新 `lib/data/calendar_service.dart`、`test/calendar_service_test.dart`、`DECISIONS.md`（含 D-044）、`docs/INSTALLATION.md`、`docs/API_CONTRACT.md`。
- `apk/` 换入本轮重建产物 **254,250,828 B / `3214F002…`**；`ppt/` 副本同步为上述新 PPTX／PDF 与 8 页 PNG。
- 两份文档改「第八轮」，两份清单重算；**另打 `ApexRadio_DELIVERY_2026_12_07_v8.zip`**，v1～v7 一律不覆盖。

#### 9.17.8 本轮实测汇总

| 项 | 值 |
|---|---|
| `flutter analyze` | **No issues found!**（11.6s） |
| `flutter test` | **245／245 通过**（238 → 245，净增 7） |
| 日历与提醒专项 | 11 个测试文件 / **103 例**通过 |
| Kotlin 单测 | 本轮**未复跑**（未改 Kotlin） |
| Debug APK | **254,250,828 B / `3214F002…`**（14:36:33） |
| PPTX | **13,097,355 B / `3ED704E7…`** |
| PDF | **4,484,111 B / `84C583DD…`** |
| PPT 几何自检 | **TOTAL ISSUES: 0** |

#### 9.17.9 本轮边界

- 未改数据库表结构；未改 Kotlin；未改 `lib/domain/**`；未做 UI/UX 改造。
- 未执行 Git 写操作；未生成真实签名密钥；未删除任何历史文件或归档。
- 未覆盖原始 PPTX／V2.1 基准／v1～v7 任一归档；`Static_Version_V2_1/PPT_FINAL_SPEECH.md` 基线未改写。
- **物理真机仍未验证**：本轮只出清单（批次 E），由用户在自己的手机上逐条执行。
- `integration_test/` 本轮**未在设备复跑**（本机无可写日历账户的模拟器），沿用历史记录并已查实口径。

- **决策日志**：`DECISIONS.md` **D-044**。
