# Apex Radio 品牌图标与启动页验证记录

日期：2026-12-03

## 范围与来源

- 正式工程：`D:\ApexRadio`。
- 用户确认的概念图：`docs/reference/design/apex-radio-icon-concept.png`，1,563,487 字节，1254 × 1254，RGB；原图未修改。
- 本轮依据实际查看的概念图实现深海军蓝背景、速度感方格旗、青色光带和 `APEX RADIO` 字标。未读取到单独的设计说明文本，因此不声称掌握该文本中的精确色值或字体规范。
- 实现选择的背景色为 `#020D13`，不是对缺失文本规范的引用。
- `tool/generate_branding_assets.py` 使用 Pillow 从概念图派生资源，可重复生成 Flutter 启动图、Android 原生启动图、五个密度的普通／圆形图标和自适应图标前景。

## 实现内容

- `pubspec.yaml` 注册 `assets/branding/`。
- `lib/pages/brand_splash_page.dart` 显示完整品牌图，约 1500 ms 后以 300 ms 淡入切换到 `MainShell`；窄屏缩小图片，Timer 在 `dispose` 取消，回调前检查 `mounted`。
- `lib/app.dart` 新增 `showBrandSplash`，默认开启；测试支持代码显式关闭，既有四栏主页、Repository 注入和红色全局主题不变。
- Android 旧版启动背景改为深色并居中品牌图；NormalTheme 避免白色过渡背景。
- Android 12 及以上增加系统 SplashScreen 配置；完整字标仍由 Flutter 品牌页展示。
- Manifest 注册普通和圆形图标；API 26 及以上使用自适应图标，旧版使用五密度 PNG。
- 未修改业务页面、数据契约、Flutter 业务功能或全局 UI 配色；未升级依赖，未执行 Git 提交或推送。

## 自审发现与修复

1. 新测试最初引用已弃用的 `flutter/material.dart`，改为项目统一的 `material_ui` 后静态分析通过。
2. 动画测试最初在离场帧尚未移除时断言，`pumpAndSettle` 又受页面持续动画影响；改为明确的分帧推进后，正常切换、提前 dispose 和窄屏三项测试通过。
3. 首次 API 25 应用列表实测显示绿色 Android 默认图标。定位为 Manifest 的 `roundIcon` 在旧系统缺少对应 PNG；已在五个密度补齐 `ic_launcher_round.png` 并更新生成脚本。重新构建安装后，应用列表实际显示 Apex Radio 方格旗图标。

## 自动化与构建证据

- `dart format lib/app.dart lib/pages/brand_splash_page.dart test/support/test_app.dart test/brand_splash_page_test.dart`：4 个文件检查，0 个需要改动。
- `flutter analyze`：`No issues found!`。
- `flutter test -j 1 --timeout=30s`：71／71 通过，最终输出 `00:20 +71: All tests passed!`。
- 新增测试：`test/brand_splash_page_test.dart`，覆盖首屏品牌 Key、进入 MainShell、提前 dispose 无 Timer 异常、360 × 640 无溢出。
- `flutter build apk --debug`：最终构建成功。
- 最终构建 APK：`build/app/outputs/flutter-apk/app-debug.apk`。
- 交付 APK：`deliverables/ApexRadio-0.1.0-debug.apk`。
- 两者大小均为 231,597,170 字节，SHA-256 均为 `3ce9a17d7b4e3869e8e16c8525e0a62771353655f34eb81ee2e0575d3d5c395d`。
- 最终 APK 在 `ApexRadio_API_25_x64`／`emulator-5554` 上通过 `adb install -r` 安装，返回 `Success`。

## 实际设备画面

- `branding-preview.png`：资源总览，已实际查看。
- `device-splash.png`：最终 APK 冷启动约 0.6 秒后的品牌首屏，完整方格旗、光带和字标可见，无裁切或白屏，已实际查看。
- `brand-runtime.png`：继续等待后进入首页，已实际查看。
- `device-app-drawer.png`：最终修正版在 API 25 应用列表中显示真实 Apex Radio 图标，已实际查看。
- `device-launcher.png`：桌面首页截图；该页原本没有 Apex Radio 快捷方式，因此图标验收以应用列表为准。

设备选择通过任务所有权检查，复用现有模拟器，没有重复启动。`apk-verify.py` 已完成安装、启动和截图，但后续进程查询在 API 25 上返回 `bad pid '-A'`；这是验证脚本兼容性问题，不能据此认定 App 失败。随后使用 ADB 对同一 APK 继续完成冷启动、应用列表和首页实测。

## 环境检查边界

共享环境检查的设备用途结果为 `pass`，ADB 为 `ready`。构建用途检查无法解析 Flutter 动态 `compileSdk`／`minSdk` 配置，JDK、SDK 与 Build Tools 项保持 `pending`；没有把该报告描述为构建环境全部 ready。实际 Gradle Debug 构建已成功，这是本轮真实编译证据。

## 未验证事项

- 仅验收 Android 7.1.1／API 25 x86_64 模拟器；未验证物理真机、其他屏幕、现代 Android 多版本或厂商 Launcher。
- Android 12 及以上的系统 SplashScreen 和自适应图标已写入资源，但未在对应系统版本实际运行验收。
- 未执行 Release 构建、正式签名或发布验收。
- 品牌任务完成不表示 F1DB 移动 POC、实时赛会状态、天气、新闻通用翻译质量或 TR 核心链路完成。
- 本记录是内部自审和客观测试结果，不替代重要阶段独立审查。
