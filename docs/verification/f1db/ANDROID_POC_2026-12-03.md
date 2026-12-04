# F1DB 最小 Flutter／Android SQLite POC 验证记录

日期：2026-12-03  
结论：**ANDROID_SQLITE_POC_PASSED，仅限 API 25 x86_64 模拟器与本轮明确范围。**

## 1. 实施范围

- 使用固定 F1DB `v2026.22.0`，Commit `4e06358bab6493eec219e9479283cced5f40c8e3`。
- 独立入口：`lib/f1db_poc_main.dart`；技术结果页不是正式历年 UI。
- `tool/sync_f1db_asset.py` 在复制前验证官方 ZIP 校验值、ZIP CRC／成员、数据库长度和 SHA-256。
- 数据库 Asset 为未修改上游副本：74,235,904 字节，SHA-256 `1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`。
- 只把 `sqflite 2.4.6` 和 `path 1.9.1` 从 transitive 改为 direct，精确版本不变。`flutter pub get` 实际只报告这两个依赖类型变化。
- 锁文件哈希由 `1b23636fff0a9c0eca30572956ee3d987956dd8144b04f3a56281291d22269c0` 变为 `140f4d9032dff892a84ad63ca97c8691635c015b01613d807ce6e38bfe052e33`。
- 未修改正式首页、赛程、Jolpica／OpenF1、Domain、新闻或数据库契约；未实现正式下载器、迁移或历年 UI。

## 2. 复制与只读设计

- 目标文件名包含上游 Release：`f1db-v2026.22.0.db`。
- 已验证目标直接复用；需要复制时先检查父目录和至少 156,860,416 字节可用空间。
- `rootBundle` 载入后写唯一临时文件，检查长度和原生流式 SHA-256，再原子重命名；无效旧库先保留为带唯一后缀的备份。
- 损坏临时文件、哈希不符、写入中断和空间不足均有明确错误；有效旧库不被替换。
- sqflite 使用 `readOnly: true`、`singleInstance: true`，无 `onCreate`／`onUpgrade`；Repository 是连接唯一所有者，重复打开共享 Future，页面 `dispose` 调用关闭。
- Android MethodChannel 提供流式哈希、StatFs 可用空间和 `Debug.getPss()` 采样，未为哈希增加新的直接 Dart 依赖。

## 3. 自动化与构建

- `flutter analyze`：`No issues found!`。
- `flutter test -j 1 --timeout=30s`：81／81 通过。
- 新增 10 项测试：原子复制与复用、损坏临时文件、临时哈希错误、复制中断、空间不足、已有副本复用、无效旧库备份、Asset 长度错误、页面 dispose、错误与重试 UI。
- 故障路径使用小型测试夹具，不冒充 Android 上对完整 74 MB 数据库进行破坏性测试。
- 构建命令：`flutter build apk --debug --target lib/f1db_poc_main.dart`，成功。
- 最终 POC APK 在 `ApexRadio_API_25_x64`／`emulator-5554` 上 `adb install -r` 返回 `Success`。
- 共享设备环境检查为 `pass`；构建检查仍无法解析 Flutter 动态 SDK 配置，保持 `pending`，实际 Gradle 构建成功。

## 4. 包体变化

| 项目 | 字节数 | SHA-256 |
|---|---:|---|
| 品牌基线 Debug APK | 231,597,170 | `3ce9a17d7b4e3869e8e16c8525e0a62771353655f34eb81ee2e0575d3d5c395d` |
| F1DB POC Debug APK | 245,754,042 | `ca149de0aab1fc8c3467c4dca2032e697584ee3d1826b44e74cb29555418b414` |
| 增量 | **14,156,872** | — |

实测前阈值为不超过 80,000,000 字节，结果通过。未压缩数据库为 74,235,904 字节，但 APK 中 Asset 经压缩，因此 APK 增量不等于数据库原始大小。设备数据库副本仍约为 74 MB，Asset 与副本并存。

交付文件：`deliverables/ApexRadio-0.1.0-f1db-poc-debug.apk`。构建产物与交付副本大小和 SHA-256 一致；品牌基线 APK 未被覆盖。

## 5. 首次冷启动

- 强制停止后启动，日志与截图显示 `copied=true`。
- 复制及校验：2,434 ms，阈值 30,000 ms。
- 复制前可用空间：8,453,148,672 字节。
- `PRAGMA query_only`：1。
- Android SQLite：3.9.2。
- `PRAGMA integrity_check`：`ok`，1,056 ms，阈值 30,000 ms。
- 全部代表查询：71 ms，阈值 10,000 ms。
- 日志：`android-first-launch.log`；截图：`android-first-launch.png`；系统内存：`android-first-meminfo.txt`。

### 首次复制内存

| 采样点 | PSS |
|---|---:|
| 复制前 | 238,843 kB |
| `rootBundle` 载入后 | 328,843 kB |
| 临时文件写入后／最高采样 | 400,850 kB |
| 最高采样减复制前 | **162,007 kB** |
| 查询完成后 `dumpsys meminfo` 总 PSS | 268,651 kB |

实测前阈值为采样增量不超过 300,000 kB、采样峰值不超过 1,200,000 kB，均通过。`rootBundle` 载入本身对应约 90,000 kB 的采样增长，证明大 Asset 并非无内存成本。PSS 是离散采样，不冒充连续峰值监控；查询后数值下降不能用于删除复制阶段峰值记录。

## 6. 强制停止后的二次启动

- 日志与截图显示 `copied=false`，复用已验证副本，没有再次载入 Asset。
- 副本哈希验证：1,214 ms。
- 复用前后 PSS：238,066 → 240,681 kB。
- `integrity_check`：`ok`，1,039 ms。
- 代表查询：21 ms。
- 查询完成后系统总 PSS：264,831 kB。
- 日志：`android-second-launch.log`；顶部截图：`android-second-launch.png`；底部安全边界截图：`android-second-bottom.png`；系统内存：`android-second-meminfo.txt`。

## 7. 代表查询结果

两次启动均断言并通过：

- 赛季范围 1950–2026，共 77 个。
- 2024 年 24 场比赛。
- 车手冠军 Max Emilian Verstappen，437 分。
- 车队冠军 McLaren Racing，666 分。
- 2024 第 24 轮 Yas Marina Circuit：5.281 km、58 圈、306.183 km。
- 正赛第一 Lando Norris，1:26:33.291；第二 Carlos Sainz Vázquez de Castro，+5.832；第三 Charles Marc Hervé Perceval Leclerc，+31.928。
- McLaren 查询显式 `test_driver=0`，只返回 Lando Norris 与 Oscar Jack Piastri。

## 8. 只读安全边界

- 在只读连接上尝试 `CREATE TABLE apex_radio_poc_forbidden`，Android 返回 `attempt to write a readonly database`。
- `sqlite_master` 中该业务表数量为 0。
- 查询后再次流式计算数据库 SHA-256，与固定上游哈希一致。
- 两次启动均保存 SQLiteLog 和结果截图，不把“能打开”当作完整验证。

## 9. 结论与边界

本轮通过只表示：固定完整数据库在指定 API 25 模拟器上完成受控复制、只读完整性检查、代表查询、二次启动复用、拒绝写入和已记录的自动化故障路径，并且包体、耗时与 PSS 均在实测前阈值内。

不表示物理真机、现代 Android 多版本、Release、正式按需下载、生产更新、数据库迁移、Domain 映射、历年 UI、全库准确性或发布许可验收通过。完整 Asset 仍只是临时 POC 载体，正式分发方案保持未冻结。
