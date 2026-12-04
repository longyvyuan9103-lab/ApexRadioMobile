# 数据库与迁移研究

当前状态：F1DB 固定附件桌面只读 POC 已通过；Flutter 数据库包与移动分发已有候选研究，Android POC 待执行  
最近整理：2026-12-03

## 1. 范围

研究 Android Flutter 场景下的 SQLite 使用方式、Schema 管理、迁移、回滚和测试。当前未把 SQLite 包添加为直接依赖，未创建 Apex Radio `DATABASE_SCHEMA`，未实现应用数据库或历年 UI。

F1DB 上游只读资料库与 Apex Radio 自有可写数据库必须分开：前者按 Release 整体替换和校验，后者才涉及用户数据、版本化迁移与回滚。不得用上游文件替换冒充 App 数据库迁移方案。

## 2. 已核验的 F1DB 基础

- 固定 `v2026.22.0` ZIP 与官方 SHA-256 一致，单独解压的 DB 为 74,235,904 字节。
- 桌面 Python SQLite 以 `mode=ro`、`query_only=ON` 打开，完整性 `ok`，31 张表可查询，覆盖 1950–2026 共 77 个赛季。
- F1DB 固定标签 LICENSE 为 CC BY 4.0；正式分享或改编需署名、许可证／免责声明引用、原始链接和修改说明。
- 官方按 `YYYY.RR.MICRO` 发布，尽可能在每场赛后更新。上游 JSON Schema 演进不等于 App 可写数据库 `version`／`onUpgrade`。
- `season_entrant_driver` 可包含测试车手，业务映射必须处理测试状态、参赛轮次和代打，不能直接显示全部关联记录。

证据：`docs/verification/f1db/POC_2026-12-03.md`、`docs/research/SOURCE_REGISTER.md` SR-026 至 SR-028。

## 3. Flutter 包与 Asset 资料

- 当前 `pubspec.lock` 间接锁定 `sqflite 2.4.6`、`sqflite_android 2.4.6`、`path 1.9.1` 和 `path_provider 2.1.6`；直接依赖尚未声明。
- sqflite 官方文档说明 Android 使用系统 SQLite，数据库操作在后台线程执行；实际 SQLite 版本和行为必须在设备上读取与验证。
- 官方 Asset 文档说明 Android 通常先复制到文件系统，再以只读方式打开；直接打开打包 Asset 的优化路径不能从 iOS 示例外推到 Android。
- sqflite 仓库 LICENSE 为 BSD 2-Clause。
- 若采用，只把现有锁定版本转为直接依赖，不执行全量升级；实际锁文件差异和新增构建影响仍需审查。

## 4. 移动分发候选

| 方案 | 当前结论 |
|---|---|
| 完整 DB 临时 Asset | 可用于最小 Android 技术 POC；不代表正式分发，需测包体、首次复制内存和二次启动 |
| 用户主动按需下载官方完整 ZIP | 正式分发优先候选；需另做流式解压、哈希、存储、原子替换和失败保留旧库 |
| 裁剪 SQLite／JSON 子集 | 暂缓；先取得完整库基线，裁剪需可复现、关联测试和修改说明 |
| 自建 API／远程 DB | 本轮不采用；当前无后端，且增加联网和运维依赖 |

完整比较与实施清单见 `docs/research/F1DB_MOBILE_POC.md`。

## 5. 契约与安全要求

- Apex Radio `DATABASE_SCHEMA` 的创建和变更需要正式记录；冻结后不得擅自修改。
- 外部 F1DB Row／DTO 经独立 Mapper 进入 Domain，UI 不直接读取外部表结构。
- 每次自有数据库迁移必须说明向前／向后兼容性、触发条件、失败行为和是否可回滚。
- 不用“数据库可打开”替代迁移正确性、业务映射或数据准确性验证。
- 自有数据库测试至少覆盖新库创建、逐版本升级、重复升级防护、迁移失败、数据保留、外键和事务回滚。
- F1DB 只读库则测试固定版本、哈希、临时文件、原子替换、旧库保留、只读连接和二次启动。
- 涉及用户数据时同步核验 Android 备份、删除和数据保护要求。

## 6. 实施前证据门槛

| 项目 | 当前状态 |
|---|---|
| F1DB 固定附件、许可证和版本机制 | `FACTS_VERIFIED` |
| F1DB 桌面 SQLite 指定 POC | `POC_PASSED` |
| sqflite 文档与现有锁文件 | `FACTS_VERIFIED`，尚未直接采用 |
| Apex Radio Schema 与迁移方案 | `RESEARCH_PENDING` |
| Flutter／Android 完整 F1DB POC | `POC_PENDING` |
| 按需下载与原子更新 | `RESEARCHED`，未实现 |
| 实现 | 尚未开始，不使用 `IMPLEMENTED` |
| 迁移、Android、设备与回滚测试 | 尚未执行，不使用 `TESTED` |

## 7. 当前结论

先按 `F1DB_MOBILE_POC.md` 做最小、隔离、完整库 Android 技术验证，再决定正式分发和历年模块实现。按需下载完整 ZIP是当前优先候选，但尚未冻结。不得把桌面可读、依赖间接存在或许可证已查阅描述为移动接入完成。
