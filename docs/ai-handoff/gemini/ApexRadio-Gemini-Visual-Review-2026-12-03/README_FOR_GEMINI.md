# Apex Radio 视觉与产品设计审查资料包

生成日期：2026-12-03  
对应应用版本：`0.1.0+1`  
工程基准：2026-12-03 工作区快照；`main` 尚无提交，因此没有可提供的 Commit ID。

## 用途

本包只用于 Gemini 对 Apex Radio 当前正式 App 做独立视觉、UI／UX 和产品设计审查。它不是完整工程、可独立构建的源码包、发布包或验收证明。

Gemini 是账号方便使用时的临时外部视觉与产品设计顾问，不承担必须任务、代码修改、Git 操作、强制审批、正式架构决策或项目状态维护。Kimi Work 是唯一主工程负责人；ChatGPT 负责独立产品、技术和 UI／UX 审查与任务规划。任何建议经核查和正式采纳后，才写入项目 `DECISIONS.md` 等文档。

## 阅读顺序

1. `GEMINI_VISUAL_REVIEW_PROMPT.md`：任务、证据和输出要求。
2. `product/FEATURE_STATUS.md`：已实现、部分实现、演示与规划功能边界。
3. `product/APP_INFORMATION_ARCHITECTURE.md`：当前四栏和二级页面。
4. `design/VISUAL_IDENTITY.md` 与 `UI_UX_DESIGN_CONSTRAINTS.md`：品牌方向及不可破坏行为。
5. `screenshots/SCREENSHOT_INDEX.md`：18 张本轮真实运行截图及其局限。
6. `engineering/UI_IMPLEMENTATION_AUDIT.md` 与 `engineering/source/`：实际 UI 实现。

## 资料范围

- 产品、功能状态、信息架构、品牌与约束文档。
- 本轮从正式 App 重新采集的 18 张 API 25 模拟器截图。
- 与页面、Theme、公共组件和直接交互控制有关的精选 Dart 源码及 `pubspec.yaml`。
- 源码仅用于审查，依赖和关联数据层未完整提供，不应据此外推完整架构。

## 明确不包含

完整工程与 Android 工程、完整测试、数据库与业务数据文件、模型、APK、Git 历史、构建缓存、Python 环境、无关媒体、本机配置、个人账号信息、API Key、Token、密码、私钥和证书。

## 证据限制

- 截图真实来自 Android 7.1.1／API 25 x86_64、1080 × 2400、420 dpi 模拟器，不代表物理真机、现代 Android、iOS、Release 或独立 UI 验收。
- 截图中的赛程、排名、新闻和翻译只是采集时状态，不是永久数据。
- 既有最新完整回归记录为静态分析无问题、110／110 测试通过；本轮资料制作没有重新执行全量测试或重新构建 APK。
- 当前红色 Material 主题与既定青／橙品牌方向不一致，属于待设计统一的真实缺口。
- 新闻通用机翻质量未通过；TR 只有文件选择和静态演示，真实播放、音频提取、ASR 与 TR 翻译未完成。
- 历年模块当前只有正赛，历年练习赛、排位赛和冲刺赛未接入。

## 反馈方式

请只依据本包提出审查和建议。重要问题引用截图文件名、源码相对路径、组件和交互；无法确认的事项标为 `UNKNOWN`。不要索取完整工程、个人文件或任何凭据。概念图必须与真实截图分离并标注 `DESIGN_CONCEPT`。
