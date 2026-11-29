# 页痕 · PageLog

个人日记应用。Android 首版，Flutter 实现，数据完全本地保存。

> 依据：`设计规范.md`（PRD v1.3）与 `PageLog-UI-v0.21.html`（UI 设计稿）。界面只用 PRD §7.3 的灰度 Token，无彩色、渐变、卡片墙与阴影；层级来自字号、字重、留白和 1px 细线。

## 构建

```powershell
flutter pub get
dart run build_runner build          # Drift 代码生成
flutter gen-l10n                     # ARB → AppLocalizations
flutter build apk --release          # 产物：build\app\outputs\flutter-apk\app-release.apk
```

安装到手机（或在手机浏览器打开 APK）：

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

> 当前 release 使用 **debug 签名**（`android/app/build.gradle.kts` 的默认配置），只适合自己安装测试。若要上架或长期升级，需要生成自己的 keystore 并替换 signingConfig，否则换机/重装时签名不一致会要求先卸载。

> **构建约定（用户要求）：** 只构建 APK，不启动 Android 模拟器、不 adb 安装、不跑真机截图。验证以 `dart analyze` + `flutter test` + `flutter build apk --release` 为准。

## 已实现（P0 闭环）

| 模块 | 状态 |
|---|---|
| Today 首页（今日全部日记、时间/字数/图片数、空状态） | ✅ |
| Editor 编辑器（Quill Delta、标题可选、段落/标题/列表/引用/粗斜下划线、撤销重做、插图） | ✅ |
| 自动保存（700ms 防抖 + 逐篇串行化 + 草稿影子表 + 崩溃恢复提示 + Saving/Saved/Failed 重试） | ✅ |
| Reader 阅读态（与编辑分离、最大 720px 阅读宽度、多图、缺失图片占位） | ✅ |
| Calendar（月历、有记录圆点、今天描边、选中反色、按日补写） | ✅ |
| Archive（按年/月分组） | ✅ |
| Search（规范化列 + LIKE、多词 AND、标题命中优先、高亮、空/错/加载态） | ✅ |
| Trash（软删除、30 天保留、恢复、永久删除、清空） | ✅ |
| Settings（主题跟随系统/浅/深、正文字号、自动保存间隔、数据位置与占用、隐私说明） | ✅ |
| 备份 / 恢复（zip + manifest + entries.json 校验和、恢复前校验、单事务覆盖） | ✅ |
| 导出（JSON / Markdown）与导入（Markdown、自有 JSON） | ✅ |

## v1.0.1 这一轮改了什么

按「参考 Day One / Apple Journal / Diarium」的建议，先做性价比最高的四件：

- **往年的今天**（今天页顶部横滑卡片）：同日、往年、未删除的日记，只读流，没有往昔时整块不出现。
- **按下即反馈**：按钮/图标/条目/底栏/设置行在指针按下的一帧内缩放+变暗，不等 tap 完成；时长跟随系统「减少动态效果」。
- **阅读页首尾导航**：正文结尾给出「‹ 上一篇 / 下一篇 ›」，按 (归属日期, 创建时间) 顺序直接换篇。
- **编辑器顶栏实时字数**：`已保存 · 386 字`，用 ValueNotifier 只重建那一小段，不重建 Quill。
- **字号字距配对**：大标题负字距（-0.5 ~ -0.8）、正文 0、caption +0.2，随正文字号一起缩放。

仍未做：吸顶日期行、日历半屏抽屉、新建三选一、搜索筛选片、三视图切换。

## 组件库：Forui

- 依赖 `forui: ^0.28.0`；根节点 `FTheme` 使用 Forui 的 neutral 灰阶主题（浅/深），与 PRD 的灰度方向一致。
- `AppButton` 已改为 `FButton` 的薄封装：primary / secondary(outline) / ghost；**destructive 故意映射成 outline**，因为本应用不用颜色表达危险，只用文案 + 线重。
- `AppIconButton` 仍自绘（Forui 没有等价 icon-only 按钮，需要保持 44pt 命中区与安静按下态）。
- 抽屉 →「组件库预览」(`/forui`) 里有按钮变体/尺寸、FDivider、与自绘按钮的对照，用来判断观感。
- 待迁移：对话框（FDialog）、底部弹层（FSheet）、设置行（FTileGroup）、搜索输入框（FTextField）。
- 注意：forui 依赖 Flutter 3.50 新的 `material_ui` 包，而应用其余部分仍用 `flutter/material`；编译通过，但两套 Material 共存需要真机确认视觉与本地化。

## 未完成 / 已知差异

- **手绘线稿插画库（PRD §7.8 硬性前置）未交付**：空状态目前是排版式（标题 + 一句说明 + 一个动作），没有用 Material 图标冒充插画。需要真母版线稿后再补。
- **Quill Editor Spike（PRD §8.5）未在真机逐条验收**：中文 IME 组合态、粘贴白名单收敛、桌面快捷键、拖放、大文档性能尚未出结论。
- **深色主题**按 §7.3 的灰阶建议实现，未做完 §7.3 要求的对比度复核与截图 QA。
- 标签（P1）、往年今日（P1）、On This Day、云同步（P2）未做。
- 未接入自定义字体（Noto Sans SC / Inter），当前使用系统中文字体。
- 未做启动图标（仍是 Flutter 默认图标）。

## 架构

```
lib/
├── app/             # MaterialApp.router、GoRouter、Shell
├── core/
│   ├── design_system/   # 颜色/字号/间距/圆角/断点/动效/Quill 样式（唯一允许写色值的目录）
│   ├── database/        # Drift schema（journal_entries / attachments / drafts / app_preferences）
│   ├── storage/         # 附件目录、备份服务
│   ├── errors/          # sealed Result / Failure
│   ├── utils/           # Clock、LocalDate、文本规范化、日期文案
│   └── di.dart          # 组合根 provider
├── features/        # today / editor / reader / calendar / archive / search / trash / settings / backup
├── shared/          # 设计系统之上的通用组件（按钮、空态、底栏、页面骨架、弹层）
└── l10n/            # zh / en ARB + 生成物
```

约定：

- 写入只有一条路径：`JournalRepository`（先落库、事务内完成、再由 Drift 流重新发布）。
- 时间列统一为 UTC 毫秒整数；归属日期是独立的 `YYYY-MM-DD` 字符串，二者不混用。
- 图片以附件 UUID 存储，正文 Delta 里只放 `journal_image` 自定义 embed + attachmentId，不存机器路径。
- 用户可见文案全部走 ARB（zh 为模板，en 同步维护）。

## 数据位置

- 数据库与附件：应用私有目录 `application_support/journal/`（`journal.sqlite`、`attachments/`、`thumbnails/`、`temp/`、`backups/`）。
- 备份 zip：`.../journal/backups/pagelog-backup-YYYYMMDD-HHmm.zip`，通过系统分享面板导出。
- 卸载应用会删除以上全部内容，所以需要定期导出备份。

## 测试

```powershell
flutter test
```

- `test/core_utils_test.dart`：LocalDate、月份算术、搜索规范化。
- `test/journal_repository_test.dart`：真 in-memory Drift 引擎上的创建 / 保存 / 搜索 / 软删除 / 恢复。

UI 级（widget）自动化测试尚未纳入：整棵 App 在 `flutter_test` 的 fake-async 下会挂起，尚未定位；真机验证以手动流程为准。这不代表应用本身有问题，但确实是当前测试覆盖的缺口。
