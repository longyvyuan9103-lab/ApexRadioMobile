# F1DB Flutter／Android 最小 POC 实施与实测前阈值

日期：2026-12-03

## 基线

- 品牌版 APK：231,597,170 字节。
- APK SHA-256：`3ce9a17d7b4e3869e8e16c8525e0a62771353655f34eb81ee2e0575d3d5c395d`。
- `pubspec.yaml` SHA-256：`0247d4e8fab25265fc3d1d532050da02a2d8a12936aee571967bd334490e9bc3`。
- `pubspec.lock` SHA-256：`1b23636fff0a9c0eca30572956ee3d987956dd8144b04f3a56281291d22269c0`。
- 固定数据库：74,235,904 字节。
- 数据库 SHA-256：`1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`。

## 实测前接受阈值

以下数值在任何 Flutter／Android POC 构建或设备测量前记录：

| 项目 | 本轮接受阈值 | 测量口径 |
|---|---:|---|
| APK 相对品牌版增量 | ≤ 80,000,000 字节 | POC Debug APK 减基线 Debug APK |
| 首次 Asset 复制 | ≤ 30,000 ms | 从安装器开始检查目标到原子复制返回 |
| `PRAGMA integrity_check` | ≤ 30,000 ms | Android 只读连接单独计时 |
| 全部代表查询 | ≤ 10,000 ms | 不含 Asset 复制和完整性检查 |
| 复制阶段采样 PSS 增量 | ≤ 300,000 kB | 复制阶段最高采样值减复制前采样值 |
| 复制阶段采样 PSS 峰值 | ≤ 1,200,000 kB | 复制前、Asset 载入后、写入后的进程采样 |
| 复制所需可用空间 | ≥ 156,860,416 字节 | 两倍数据库大小加 8 MiB，复制前检查 |

PSS 是采样值，不冒充连续峰值监控；另保存 `dumpsys meminfo` 作为系统侧证据。任一指标超限则保留 `POC_PENDING` 或记录失败，不进入正式历年 UI。

## 文件与运行边界

- 使用 `lib/f1db_poc_main.dart` 独立入口和 `lib/pages/f1db_poc_page.dart` 技术结果页；不是正式历年功能 UI。
- 正式首页、赛程、Jolpica／OpenF1、Domain 和新闻功能不修改。
- 只把锁文件中已有的 `sqflite 2.4.6`、`path 1.9.1` 转为精确版本直接依赖，不执行依赖升级。
- 数据库 Asset 由 `tool/sync_f1db_asset.py` 从已验证的 `poc/f1db/f1db.db` 同步；脚本先验证官方 ZIP、长度和哈希。
- Android 原生 MethodChannel 只提供流式 SHA-256、可用空间和 PSS 采样，避免为哈希新增直接 Dart 依赖。
- POC APK 与品牌基线 APK 分开交付，不覆盖品牌基线文件。
