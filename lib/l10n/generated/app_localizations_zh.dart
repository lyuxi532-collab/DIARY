// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => '扉页';

  @override
  String get appNameLatin => 'PageLog';

  @override
  String get navToday => '日记';

  @override
  String get navCalendar => '日历';

  @override
  String get actionCancel => '取消';

  @override
  String get actionDelete => '删除';

  @override
  String get actionRestore => '恢复';

  @override
  String get actionRetry => '重试';

  @override
  String get actionClear => '清空';

  @override
  String get actionBack => '返回';

  @override
  String get actionEdit => '编辑';

  @override
  String entryCount(int count) {
    return '$count 篇';
  }

  @override
  String charCount(int count) {
    return '$count 字';
  }

  @override
  String imageCount(int count) {
    return '$count 张图片';
  }

  @override
  String get untitled => '无题';

  @override
  String get todayEmptyTitle => '今天还没有记录';

  @override
  String get todayNewEntry => '写今天';

  @override
  String todayHeaderDay(int month, int day, String weekday) {
    return '$month月$day日 $weekday';
  }

  @override
  String get editorTitleHint => '标题（可选）';

  @override
  String get editorBodyHint => '写点什么…';

  @override
  String get editorSaving => '保存中…';

  @override
  String get editorSaved => '已保存';

  @override
  String get editorSaveFailed => '保存失败';

  @override
  String get editorInsertImage => '插入图片';

  @override
  String get editorBold => '粗体';

  @override
  String get editorItalic => '斜体';

  @override
  String get editorUnderline => '下划线';

  @override
  String get editorBulletList => '无序列表';

  @override
  String get editorOrderedList => '有序列表';

  @override
  String get editorQuote => '引用';

  @override
  String get editorUndo => '撤销';

  @override
  String get editorRedo => '重做';

  @override
  String get editorMore => '更多';

  @override
  String get editorDateMenu => '归属日期';

  @override
  String get draftFoundTitle => '发现未保存的内容';

  @override
  String get draftFoundBody => '上次退出时这篇日记有内容没有写入。要恢复它吗？';

  @override
  String get draftRecover => '恢复';

  @override
  String get draftDiscard => '放弃';

  @override
  String get deleteEntryTitle => '删除这篇日记？';

  @override
  String get deleteEntryBody => '会移到「最近删除」，30 天内可以恢复。';

  @override
  String readerCreatedAt(String time) {
    return '创建于 $time';
  }

  @override
  String readerUpdatedAt(String time) {
    return '最后修改 $time';
  }

  @override
  String get readerMissingImage => '图片缺失';

  @override
  String get readerEmptyBody => '这篇日记还没有正文。';

  @override
  String get calendarWriteForDay => '补写这一天';

  @override
  String get calendarNoEntries => '这一天还没有日记';

  @override
  String get calendarToday => '今天';

  @override
  String get calendarPreviousMonth => '上个月';

  @override
  String get calendarNextMonth => '下个月';

  @override
  String monthTitle(int year, int month) {
    return '$year年$month月';
  }

  @override
  String get archiveTitle => '时间轴';

  @override
  String get archiveEmptyTitle => '还没有历史记录';

  @override
  String archiveMonthHeader(int year, int month) {
    return '$year年$month月';
  }

  @override
  String get searchHint => '搜索日记';

  @override
  String searchResults(int count) {
    return '找到 $count 篇';
  }

  @override
  String get searchFailedTitle => '搜索出错了';

  @override
  String get trashTitle => '最近删除';

  @override
  String get trashHint => '保留 30 天。到期后连同图片一起清除，无法恢复。';

  @override
  String get trashEmptyTitle => '没有删除的日记';

  @override
  String trashRemainingDays(int days) {
    return '还剩 $days 天';
  }

  @override
  String trashDeletedAt(String time) {
    return '$time 删除';
  }

  @override
  String get trashEmptyAll => '清空回收站';

  @override
  String get trashEmptyAllBody => '回收站里的日记与图片会被永久删除，无法恢复。';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsAppearance => '外观';

  @override
  String get settingsTheme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get settingsBodySize => '正文字号';

  @override
  String get settingsReduceMotion => '减少动态效果';

  @override
  String get settingsEditor => '编辑器';

  @override
  String get settingsWriting => '写作';

  @override
  String get settingsDefaultDate => '新建时默认日期';

  @override
  String get settingsDefaultDateToday => '今天';

  @override
  String get settingsAutosave => '自动保存间隔';

  @override
  String settingsAutosaveValue(String seconds) {
    return '$seconds 秒';
  }

  @override
  String get settingsData => '数据管理';

  @override
  String get settingsBackup => '备份';

  @override
  String get settingsRestore => '恢复';

  @override
  String get settingsExport => '导出';

  @override
  String get settingsImport => '导入';

  @override
  String get settingsTrash => '回收站';

  @override
  String get settingsStorage => '数据位置与占用';

  @override
  String get settingsPrivacy => '隐私';

  @override
  String get settingsPrivacyBody => '只保存在这台设备上，不默认上传。建议定期导出备份。';

  @override
  String get settingsAbout => '应用信息';

  @override
  String settingsVersion(String version) {
    return '版本 $version';
  }

  @override
  String get backupNever => '还没有备份';

  @override
  String backupLast(String time) {
    return '$time 备份';
  }

  @override
  String storageSummary(String size, int count) {
    return '$size · 共 $count 篇';
  }

  @override
  String get storageLocation => '卸载应用会一并删除。';

  @override
  String get backupSheetTitle => '备份与恢复';

  @override
  String get backupCreate => '创建备份';

  @override
  String get backupCreating => '正在打包…';

  @override
  String get backupCreated => '备份已生成';

  @override
  String get backupCreatedBody => '建议保存到手机以外的地方。';

  @override
  String get backupShare => '分享备份文件';

  @override
  String get backupRestore => '从备份恢复';

  @override
  String get backupRestoreTitle => '覆盖当前数据？';

  @override
  String get backupRestoreBody => '会用备份替换当前日记，无法撤销。';

  @override
  String backupRestoreDone(int count) {
    return '恢复完成，共 $count 篇';
  }

  @override
  String get exportMarkdown => '导出 Markdown';

  @override
  String get exportJson => '导出 JSON';

  @override
  String get importPickFiles => '选择 Markdown 或 JSON 文件';

  @override
  String importDone(int count) {
    return '导入完成，共 $count 篇';
  }

  @override
  String get errorPersist => '写入本地数据库失败';

  @override
  String get errorAttachment => '图片处理失败';

  @override
  String get errorBackup => '备份文件损坏或版本不兼容';

  @override
  String get errorImport => '导入失败';

  @override
  String get errorNotFound => '这篇日记不存在了';

  @override
  String get errorUnknown => '出了点问题';

  @override
  String get undoDeleted => '已移到最近删除';

  @override
  String get undoAction => '撤销';

  @override
  String get weekdayMon => '星期一';

  @override
  String get weekdayTue => '星期二';

  @override
  String get weekdayWed => '星期三';

  @override
  String get weekdayThu => '星期四';

  @override
  String get weekdayFri => '星期五';

  @override
  String get weekdaySat => '星期六';

  @override
  String get weekdaySun => '星期日';

  @override
  String get weekdayShortMon => '一';

  @override
  String get weekdayShortTue => '二';

  @override
  String get weekdayShortWed => '三';

  @override
  String get weekdayShortThu => '四';

  @override
  String get weekdayShortFri => '五';

  @override
  String get weekdayShortSat => '六';

  @override
  String get weekdayShortSun => '日';

  @override
  String get onThisDay => '往年的今天';

  @override
  String get readerPrevious => '上一篇';

  @override
  String get readerNext => '下一篇';

  @override
  String get profileTitle => '个人中心';

  @override
  String profileDays(int count) {
    return '$count 天有记录';
  }

  @override
  String get profileLocalOnly => '仅保存在本机';

  @override
  String get profileRecords => '我的记录';

  @override
  String get profileData => '数据与备份';

  @override
  String get reduceMotionAlways => '始终减少';

  @override
  String get openMenu => '打开菜单';

  @override
  String get heatmapTitle => '写作热力图';

  @override
  String get heatmapLess => '少';

  @override
  String get heatmapMore => '多';

  @override
  String heatmapSemantics(int weeks, int days) {
    return '写作热力图，最近 $weeks 周有 $days 天记录';
  }

  @override
  String get actionCopy => '复制内容';

  @override
  String get actionCopied => '已复制';

  @override
  String get actionPin => '置顶';

  @override
  String get actionUnpin => '取消置顶';

  @override
  String get actionMoveToTrash => '移入回收站';

  @override
  String get calendarLegendEntries => '有记录';

  @override
  String get calendarLegendHoliday => '法定假日';

  @override
  String get feedTodayBadge => '今天';

  @override
  String dayOrdinal(int n) {
    return '第 $n 天';
  }

  @override
  String memoriesCount(int count) {
    return '$count 条回忆';
  }

  @override
  String onThisDayDate(String date) {
    return '那年今日 · $date';
  }

  @override
  String imageCountShort(int count) {
    return '$count 图';
  }

  @override
  String get todayEmptyBody => '写下的第一行，就是今天的第一页。';

  @override
  String get feedOlderEntriesHint => '只看最近 200 篇，更早在时间轴';

  @override
  String get commentsHint => '写给自己的一句话…';

  @override
  String get commentsSend => '发送';

  @override
  String commentsToggle(int count) {
    return '评论 $count 条';
  }

  @override
  String calendarStats(int total, int days) {
    return '共 $total 条 · 坚持记录 $days 天';
  }

  @override
  String get searchRecent => '最近写过';

  @override
  String get searchPrompts => '试试这些';

  @override
  String get searchPrompt1 => '今天最普通的一件小事';

  @override
  String get searchPrompt2 => '最近一次改变主意';

  @override
  String get searchFilterAll => '全部';

  @override
  String get searchFilterImages => '有图片';

  @override
  String get searchFilterComments => '有留言';

  @override
  String searchNotFoundTitle(String query) {
    return '没有找到「$query」';
  }

  @override
  String get searchNotFoundHint => '换个词试试，或者只搜其中一个词。';

  @override
  String get actionFavorite => '收藏';

  @override
  String get actionUnfavorite => '取消收藏';

  @override
  String get actionTags => '标签';

  @override
  String get actionComments => '写批注';

  @override
  String get actionExportEntry => '导出这篇';

  @override
  String get actionPreview => '查看大图';

  @override
  String get actionMoveImageUp => '图片上移';

  @override
  String get actionMoveImageDown => '图片下移';

  @override
  String get actionDeleteImage => '删除图片';

  @override
  String get deleteImageTitle => '删除这张图片？';

  @override
  String get deleteImageBody => '图片会从这篇日记中移除，无法撤销。';

  @override
  String get imageMoveBoundary => '已经到边界了';

  @override
  String get actionInsert => '插入';

  @override
  String get actionSave => '保存';

  @override
  String get actionClose => '关闭';

  @override
  String get actionSearchEntry => '篇内搜索';

  @override
  String get editorHeading1 => '一级标题';

  @override
  String get editorHeading2 => '二级标题';

  @override
  String get editorHeading3 => '三级标题';

  @override
  String get editorDivider => '分割线';

  @override
  String get editorChecklist => '待办';

  @override
  String get editorInsertLink => '插入链接';

  @override
  String get editorLinkHint => 'https://';

  @override
  String get entrySearchHint => '搜索这篇日记';

  @override
  String get searchPrevious => '上一处';

  @override
  String get searchNext => '下一处';

  @override
  String get favoritesTitle => '收藏';

  @override
  String get favoritesEmptyTitle => '还没有收藏的日记';

  @override
  String get tagsTitle => '标签';

  @override
  String get tagsSheetTitle => '这篇日记的标签';

  @override
  String get tagsCreateHint => '新建标签';

  @override
  String get tagsCreate => '创建';

  @override
  String get tagsEmpty => '还没有标签';

  @override
  String get tagsFilterTitle => '按标签筛选';

  @override
  String get tagsSearchHint => '搜索标签';

  @override
  String get tagsManage => '管理标签';

  @override
  String get tagsRename => '重命名标签';

  @override
  String get tagsDeleteTitle => '删除这个标签？';

  @override
  String get tagsDeleteBody => '只会解除标签关联，不会删除任何日记。';

  @override
  String get tagsEmptyEntries => '这个标签下还没有日记';

  @override
  String get drawerCollections => '内容';

  @override
  String get drawerJournal => '记录';

  @override
  String get drawerOrganize => '整理';

  @override
  String get drawerEntries => '笔记';

  @override
  String get drawerCharacters => '字数';

  @override
  String get helpTitle => '帮助';

  @override
  String get helpWritingTitle => '记录与自动保存';

  @override
  String get helpWritingBody => '打开一篇日记即可开始记录，停止输入后会自动保存。标题、正文、图片和标签都保存在这台设备上。';

  @override
  String get helpShortcutsTitle => 'Markdown 快捷输入';

  @override
  String get helpShortcutsBody =>
      '在行首输入 #、##、###、-、1.、> 或 [ ] 后跟空格，即可快速创建标题、列表、引用和待办。输入 --- 后跟空格可插入分割线。';

  @override
  String get helpImagesTitle => '图片管理';

  @override
  String get helpImagesBody => '点击图片查看大图；长按图片可以上移、下移或删除。';

  @override
  String get helpBackupTitle => '备份与迁移';

  @override
  String get helpBackupBody =>
      '可以在备份页导出 JSON 或 Markdown，也可以导入其他应用生成的 Markdown。导入前会显示日记、图片与冲突数量供你确认。';

  @override
  String get importConfirmTitle => '确认导入';

  @override
  String importConfirmBody(
    int entries,
    int images,
    int conflicts,
    int skipped,
  ) {
    return '将导入 $entries 篇日记、$images 张图片；跳过 $conflicts 篇重复日记和 $skipped 个不支持的文件。';
  }

  @override
  String get importNothingToImport => '没有可导入的日记';

  @override
  String get actionSaveTemplate => '保存为模板';

  @override
  String get actionInsertTemplate => '插入模板';

  @override
  String get actionRelations => '关联日记';

  @override
  String get actionProperties => '添加属性';

  @override
  String get actionAdd => '添加';

  @override
  String get templateNameHint => '模板名称';

  @override
  String get templateSaved => '模板已保存';

  @override
  String get templatesEmpty => '还没有模板';

  @override
  String get propertyKeyHint => '属性名';

  @override
  String get propertyValueHint => '属性值';
}
