# Apex Radio 双语名称与固定车手列验证记录

日期：2026-12-03  
范围：正式 `lib/main.dart`、历年 F1DB 成绩页、当前 Jolpica／OpenF1 共用成绩表  
结论：本轮 UI 修改已完成内部自审、110 项自动化回归、Debug 构建和 API 25 x86_64 模拟器实测；不是物理真机、Release、全历史译名库或独立验收。

## 1. 实现范围

- 车手、车队、比赛和赛道以英文为主文本，下方显示小字中文。
- 中文来自明确展示目录；没有已核对译名的历史条目保留英文，不机器猜翻。
- 车手与车队目录统一兼容 Jolpica 连字符 ID 和 F1DB 下划线 ID。
- 成绩表左侧车手列固定，宽 192 逻辑像素；其余列横向滚动。
- 表头高 40、数据行高 64 逻辑像素，左右表格使用相同行高和斑马纹。
- 缩小数字列宽、单元格 padding 和表头字距；保留 Q1／Q2／Q3、练习赛、正赛原有排序和差距计算。
- 页面纵向仍使用原 `AppScrollView`，没有嵌套第二个纵向成绩滚动区。

## 2. 自审发现与修复

### 赛道参数恢复

新增赛道中文映射时覆盖了 `circuit_catalog.dart` 原有 `CircuitFacts` 和 `circuitFactsFor`，首次静态分析发现 6 个问题。已从项目备份恢复原 23 条赛道参数，与中文映射合并；再次分析为 `No issues found!`，原赛道参数测试重新通过。

### 真实 F1DB 别名

第一次 Android 实测发现测试夹具未覆盖的真实 ID：`kimi-antonelli`、`carlos-sainz-jr`。使用只读 SQLite 查询核对 2024／2026 车手和车队 ID 后，补充现役别名，包括 `gabriel-bortoleto`、`guanyu-zhou`、`isack-hadjar`、`jack-doohan`、`ryo-hirakawa` 和 `kick-sauber`。最终 APK 实测安东内利和塞恩斯中文副标题均显示。

## 3. 自动化与构建

实际执行：

```bash
flutter analyze
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter test -j 1 --timeout=30s
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter build apk --debug --target lib/main.dart
```

最终结果：

- 静态分析：`No issues found!`。
- 自动化测试：110／110 通过。
- 新增名称目录测试覆盖连字符／下划线 normalization、真实别名和未知名称不猜翻。
- 390 × 844 窄屏成绩页测试执行真实横向 drag：固定车手列 x 坐标不变，车队列 x 坐标移动超过 60 逻辑像素，无布局异常。
- 390 × 844 历年页测试覆盖中文冠军、比赛、赛道和窄屏布局。
- 最终 Debug APK 构建成功。

## 4. Android 实测

设备：`ApexRadio_API_25_x64`，Android 7.1.1／API 25 x86_64，1080 × 2400。

- 最终包第一次流式 `adb install -r` 超过五分钟无进展，已取消；这不被记为 App 成功或失败证据。
- 改用 `adb install --no-streaming -r`，实际返回 `Success`。
- 2026 冠军 Andrea Kimi Antonelli 下方显示“安德烈亚·基米·安东内利”。
- 2024 第 24 轮 Abu Dhabi Grand Prix／阿布扎比大奖赛、Yas Marina Circuit／亚斯码头赛道显示正常。
- 正赛真实返回 20 条记录；Lando Norris、Carlos Sainz Vázquez de Castro、Charles Leclerc 等显示中文副标题。
- Carlos Sainz 行显示 `SAI · 卡洛斯·塞恩斯`，车队显示中文。
- 横滑前可见 DRIVER、POS、NO、TEAM；横滑后右侧切换到 TIME / STATUS，左侧 DRIVER 保持原位，逐行对齐。
- 横滑后第一名 1:26:33.291、第二名 1:26:39.123、第三名 1:27:05.219，与既有 F1DB 记录一致。
- 最终 `adb logcat -d -s flutter:V` 只有 main／system／crash 缓冲区标头，没有 Flutter 异常输出；未据此外推所有 Android 版本。

## 5. 证据文件

- `archive-ui-current-champion.png`：最终包真实冠军 ID 的中文别名。
- `archive-ui-2024-round24.png`：2024 第 24 轮赛事和赛道中文。
- `archive-ui-race-detail.png`：分站详情英文＋中文及官方参数。
- `archive-ui-final-results.png`：最终包横滑前的 20 条真实成绩与双语名称。
- `archive-ui-final-horizontal.png`：最终包横滑后的固定车手列与总时间。
- `archive-ui-logcat.txt`：最终 Flutter 日志过滤结果。
- `archive-ui-home.png`、`archive-ui-schedule.png`、`archive-ui-entry.png`、`archive-ui-2024.png`、`archive-ui-results-before.png`、`archive-ui-results-after-horizontal.png`：导航及第一轮实测过程证据。

## 6. 交付文件

- APK：`deliverables/ApexRadio-0.1.0-archive-ui-debug.apk`。
- 大小：231,652,458 字节。
- SHA-256：`8671b3ab787493cc5aff555f1b50bff5793672344100a6c89215f33fd3894fc2`。
- 构建产物与交付副本大小和 SHA-256 完全一致。
- 旧 `ApexRadio-0.1.0-archive-debug.apk` 保留作基线，不冒充当前源码构建。

## 7. 未验证与边界

- 中文目录不是全历史车手、车队、赛事和赛道翻译库；未登记名称继续显示英文。
- 未执行物理真机、现代 Android 多版本、不同真实屏幕、Release、正式签名或 iOS 验证。
- 历年练习赛、排位赛、冲刺赛仍未接入；本轮没有改变该边界。
- 重要阶段独立复核尚未完成，内部自审和模拟器实测不替代独立验收。
