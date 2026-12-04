# 安全检查与脱敏报告

检查日期：2026-12-03  
结果：未发现高置信敏感内容命中。

## 范围与方法

- 只复制脚本明确列出的 UI 页面、Theme、公共组件、直接交互 Controller、`pubspec.yaml` 和一张品牌资源。
- 对全部 Markdown、Dart、YAML、JSON 和 TXT 逐文件读取内容，而非只按文件名过滤。
- 检查私钥／证书块、常见云 API Key、GitHub Token、常见 Bearer Secret、JWT、凭据赋值、本机 Windows／Unix 用户路径，以及本机回环／私有服务地址。
- 检查文件类型和目录，排除完整工程、Android、测试、数据库、APK、ZIP、Git、构建缓存、Python 环境和无关媒体。
- 对 18 张 PNG 逐一解码，核对格式和 1080 × 2400 尺寸；未检查或改写像素内容。
- 报告只记录规则类别与命中总数，不输出任何敏感原文。

## 命中统计

| 类别 | 命中数 |
|---|---:|
| `private_key_or_certificate` | 0 |
| `common_cloud_api_key` | 0 |
| `github_token` | 0 |
| `common_bearer_secret` | 0 |
| `jwt` | 0 |
| `credential_assignment` | 0 |
| `windows_local_path` | 0 |
| `unix_user_path` | 0 |
| `local_or_private_address` | 0 |

## 脱敏处理

本包采用“最小 Allowlist＋不包含敏感配置”的方式，没有对源码做删行或改写；33 个 Dart 文件、`pubspec.yaml` 和品牌 PNG 均与当前正式工作区对应文件逐字节一致。未纳入本机配置、个人目录、账号信息或凭据文件，因此不需要伪造替换值来保持 UI 上下文。

## 尚存限制

自动规则不能证明绝对不存在所有业务秘密或个人信息，也不能判断远程新闻和人物图片的再分发许可。截图保留真实新闻、车手和车队公开内容，未包含用户私人文件。外部顾问仍只能将资料用于本次视觉审查，不应二次上传无关内容。
