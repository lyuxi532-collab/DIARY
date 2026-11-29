/// The one-time note written into a fresh install so the app explains itself.
///
/// It is ordinary user data (deletable, editable) rather than an onboarding
/// screen: it lives where the writing lives.
const String welcomeNoteText = '''
欢迎使用扉页。

这里是你自己的日记本。写下的文字和图片只保存在这台设备上，不会上传，也不需要账号。

可以这样用：
一天可以写很多篇：点右下角的 ＋，想写就写。
标题可以不填：只写正文也会好好保存。
往年的今天：今天页顶部会浮出往年同一天写过的内容。
搜索：右上角的放大镜能在所有日记里找字。
备份：抽屉 → 备份与恢复，导出的备份可以再导回来。

这条是示例，随时可以删掉。
''';

/// The note that shipped before the app was renamed; replaced in place so the
/// wrong brand name doesn't linger in someone's journal.
const String oldWelcomeNotePrefix = '欢迎使用页痕';
