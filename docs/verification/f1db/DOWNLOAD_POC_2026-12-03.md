# F1DB 按需下载、流式解压与原子更新 POC 验证

日期：2026-12-03  
状态：`POC_PASSED`（仅限固定 Release、API 25 x86_64 模拟器和本文范围）

## 1. 范围与固定来源

本轮实现独立技术入口 `lib/f1db_download_poc_main.dart`。页面启动时不自动访问 F1DB；只有用户点击“检查本地副本／按需下载”或“强制重新下载固定版本”后才执行更新。

- 官方 ZIP：`https://github.com/f1db/f1db/releases/download/v2026.22.0/f1db-sqlite.zip`
- Release：`v2026.22.0`
- Commit：`4e06358bab6493eec219e9479283cced5f40c8e3`
- ZIP：15,746,951 字节；SHA-256 `63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7`
- DB：74,235,904 字节；SHA-256 `1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`
- 技术页显示 F1DB 作者、固定 Release、项目链接、CC BY 4.0 链接和“数据库内容未修改”说明。

本轮不把技术页描述为正式历年 UI，不实现自动后台更新、断点续传、生产备份清理、Domain 映射或数据库迁移。

## 2. 实现与自审修正

- Dart `HttpClient` 流式写入 ZIP，保持正常 HTTPS 证书校验，限制重定向、响应大小和流读取空闲超时；失败传播真实异常。
- Android `ZipFile` 要求唯一非目录成员名为 `f1db.db`，使用 1 MiB 缓冲区流式解压，同时计算 SHA-256，并执行 `fd.sync()`。
- ZIP 与 DB 均检查固定长度和 SHA-256；下载前及解压前分别检查空间。
- 新 DB 校验通过后才把旧库重命名为备份，再把新库原子重命名为正式文件。
- 更新前关闭旧 sqflite 连接；更新后复用上一轮只读完整性、代表查询、拒绝写入和查询后哈希验证。
- 自审修复了原生解压 Map 与 Dart `F1dbExtractionResult` 的类型不一致。
- 自审补强替换后复核失败路径：无效新库改名为 `.failed-<suffix>` 保留现场，存在旧库备份时自动恢复正式路径。
- 交付前生命周期复查发现“下载期间页面销毁后可能重新打开验证器”，已增加 mounted 防护：关闭旧连接或下载完成后若页面已销毁，不再继续打开验证器；验证期间销毁则再次关闭。
- `pubspec.yaml` 不再注册 `assets/f1db/`；本地大型 DB 保留但不进入当前 APK 或源码 ZIP。APK 条目检查未发现 `*f1db*.db`。

## 3. 自动化验证

实际命令：

```bash
flutter analyze
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter test -j 1 --timeout=30s
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter build apk --debug --target lib/f1db_download_poc_main.dart
```

结果：

- 静态分析：`No issues found!`
- 全量测试：95／95 通过，其中本轮新增 14 项。
- 小型假 ZIP／DB 夹具覆盖：首次成功、本地复用、ZIP 哈希错误、DB 哈希错误、下载中断、空间不足、强制更新备份、无效旧库替换、替换后复核失败恢复。
- Widget 测试覆盖：初始不自动下载、点击后更新、更新前关闭验证器、强制参数、dispose 关闭、下载期间 dispose 后不重新打开验证器、真实异常展示。
- Debug APK 构建成功。主机小型夹具不冒充完整库破坏性设备测试。

## 4. 设备与实测前阈值

设备：`ApexRadio_API_25_x64`／`emulator-5554`，Android 7.1.1、API 25、x86_64。复用已运行的模拟器，没有重复启动。

实测前阈值记录在 `DOWNLOAD_POC_PLAN_2026-12-03.md`：成功下载不超过 180,000 ms，解压不超过 60,000 ms，下载／解压采样 PSS 增量不超过 150,000 kB，最高采样 PSS 不超过 500,000 kB。

## 5. 最终 APK 设备结果

### 5.1 初始页面

安装和启动后未出现 `F1DB_DOWNLOAD_REPORT` 或 `F1DB_DOWNLOAD_ERROR`，页面只有两个主动操作按钮。截图已实际查看，无布局溢出。

证据：`download-poc-initial-logcat.txt`、`download-poc-initial.png`。

### 5.2 本地有效副本复用

点击“检查本地副本／按需下载”后，已有完整库被复用，没有执行网络下载或解压。

| 指标 | 实测 |
|---|---:|
| `updated` | `false` |
| 下载／解压 | 0／0 ms |
| 总复用检查 | 688 ms |
| 可用空间 | 8,307,785,728 字节 |
| PSS 采样 | 252,454 → 257,144 kB |
| 完整性 | `ok`，1,043 ms |
| 代表查询 | 33 ms |
| 只读写入拒绝／查询后哈希不变 | 是／是 |

证据：`download-poc-reuse-logcat.txt`、`download-poc-reuse.png`、`download-poc-reuse-meminfo.txt`。

### 5.3 一次真实网络超时与旧库保护

最终 APK 的一次强制下载在网络流 30 秒无新数据后返回：

```text
TimeoutException after 0:00:30.000000: No stream event
```

- 本次只保留 10,600,253 字节诊断分片，没有产生成功下载报告，不声称本次下载通过 180,000 ms 阈值。
- 正式 DB 保持原文件，既有旧库备份未受影响；页面显示真实异常，没有伪造成功。
- 保留证据后，根据用户“继续”指示进行了一次非连续重试；没有紧密循环重试、关闭证书校验或修改哈希。

证据：`download-poc-force-timeout-logcat.txt`、`download-poc-force-timeout.png`、`download-poc-force-timeout-files.txt`、`download-poc-force-timeout-meminfo.txt`。失败截图已实际查看。

### 5.4 非连续重试成功与只读复核

同一最终 APK 的重试实际完成固定官方 ZIP 下载、原生解压、哈希校验和替换。

| 指标 | 实测 | 阈值结论 |
|---|---:|---|
| `updated` | `true` | 必须实际更新 |
| 下载与流式写入 | 11,307 ms | ≤ 180,000 ms，通过 |
| 原生解压与哈希 | 933 ms | ≤ 60,000 ms，通过 |
| 总更新流程 | 12,832 ms | 记录项 |
| 可用空间（下载前） | 8,526,270,464 字节 | ≥ 172,607,367 字节，通过 |
| 旧库备份 | 已创建并保留 | 通过 |
| PSS：更新前 | 268,933 kB | — |
| PSS：下载后 | 273,733 kB | — |
| PSS：解压后 | 275,185 kB | — |
| PSS：更新后 | 275,647 kB | 最高采样值 |
| 最大采样 PSS 增量 | 6,714 kB | ≤ 150,000 kB，通过 |
| 最高采样 PSS | 275,647 kB | ≤ 500,000 kB，通过 |
| 完整性 | `ok`，1,050 ms | 通过 |
| 代表查询 | 29 ms | 通过 |
| 只读写入拒绝／查询后哈希不变 | 是／是 | 通过 |

最终设备清单包含 74,235,904 字节正式 DB；多次验证还保留两份旧库备份、两份完整诊断 ZIP 和上述失败分片。临时解压文件已原子重命名为正式 DB。保留这些文件是 POC 诊断与回滚设计，不代表生产清理策略已完成。

成功证据：`download-poc-force-logcat.txt`、`download-poc-force.png`、`download-poc-force-before-meminfo.txt`、`download-poc-force-after-meminfo.txt`、`download-poc-force-files.txt`。成功截图已实际查看。

PSS 为离散采样，不是连续峰值监控。

## 6. APK 包体

| 文件 | 字节 | SHA-256 |
|---|---:|---|
| 品牌基线 `ApexRadio-0.1.0-debug.apk` | 231,597,170 | `3ce9a17d7b4e3869e8e16c8525e0a62771353655f34eb81ee2e0575d3d5c395d` |
| Asset POC `ApexRadio-0.1.0-f1db-poc-debug.apk` | 245,754,042 | `ca149de0aab1fc8c3467c4dca2032e697584ee3d1826b44e74cb29555418b414` |
| 下载 POC `ApexRadio-0.1.0-f1db-download-poc-debug.apk` | 229,145,874 | `0e3f495297c71ddad72584ea2615bc6fbdc44ebb0c93420fd43f191f1fa3c8ad` |

下载 POC 比 Asset POC 小 16,608,168 字节；比品牌基线小 2,451,296 字节。不同入口和构建内容不适合作为性能对照，以上只报告实际包体，不推断业务模块体积。构建产物与交付副本大小和 SHA-256 完全一致。

## 7. 结论与未验证事项

本轮“用户主动触发、固定官方 ZIP 下载、流式解压、固定哈希、原子替换、旧库备份、替换失败恢复和更新后只读复核”技术 POC 在指定模拟器通过。最终 APK 同时具有真实网络超时保护证据和一次非连续重试成功证据。

仍未完成或未验证：

- 正式历年赛季 UI、Domain 映射、全库关联与准确性审计。
- 生产自动更新、断点续传、备份／ZIP 清理策略、版本目录和设置页集成。
- 物理真机、现代 Android 多版本、Release、正式签名和完整独立验收。
- 最新附件原始路径不可读，未据此声称审查或实现附件中的额外要求。
- 重要阶段独立复核仍未完成；本次内部自审不替代独立审查。
