import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'扉页'**
  String get appName;

  /// No description provided for @appNameLatin.
  ///
  /// In zh, this message translates to:
  /// **'PageLog'**
  String get appNameLatin;

  /// No description provided for @navToday.
  ///
  /// In zh, this message translates to:
  /// **'日记'**
  String get navToday;

  /// No description provided for @navCalendar.
  ///
  /// In zh, this message translates to:
  /// **'日历'**
  String get navCalendar;

  /// No description provided for @actionCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get actionDelete;

  /// No description provided for @actionRestore.
  ///
  /// In zh, this message translates to:
  /// **'恢复'**
  String get actionRestore;

  /// No description provided for @actionRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get actionRetry;

  /// No description provided for @actionClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get actionClear;

  /// No description provided for @actionBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get actionBack;

  /// No description provided for @actionEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get actionEdit;

  /// No description provided for @entryCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 篇'**
  String entryCount(int count);

  /// No description provided for @charCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 字'**
  String charCount(int count);

  /// No description provided for @imageCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张图片'**
  String imageCount(int count);

  /// No description provided for @untitled.
  ///
  /// In zh, this message translates to:
  /// **'无题'**
  String get untitled;

  /// No description provided for @todayEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'今天还没有记录'**
  String get todayEmptyTitle;

  /// No description provided for @todayNewEntry.
  ///
  /// In zh, this message translates to:
  /// **'写今天'**
  String get todayNewEntry;

  /// No description provided for @todayHeaderDay.
  ///
  /// In zh, this message translates to:
  /// **'{month}月{day}日 {weekday}'**
  String todayHeaderDay(int month, int day, String weekday);

  /// No description provided for @editorTitleHint.
  ///
  /// In zh, this message translates to:
  /// **'标题（可选）'**
  String get editorTitleHint;

  /// No description provided for @editorBodyHint.
  ///
  /// In zh, this message translates to:
  /// **'写点什么…'**
  String get editorBodyHint;

  /// No description provided for @editorSaving.
  ///
  /// In zh, this message translates to:
  /// **'保存中…'**
  String get editorSaving;

  /// No description provided for @editorSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存'**
  String get editorSaved;

  /// No description provided for @editorSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败'**
  String get editorSaveFailed;

  /// No description provided for @editorInsertImage.
  ///
  /// In zh, this message translates to:
  /// **'插入图片'**
  String get editorInsertImage;

  /// No description provided for @editorBold.
  ///
  /// In zh, this message translates to:
  /// **'粗体'**
  String get editorBold;

  /// No description provided for @editorItalic.
  ///
  /// In zh, this message translates to:
  /// **'斜体'**
  String get editorItalic;

  /// No description provided for @editorUnderline.
  ///
  /// In zh, this message translates to:
  /// **'下划线'**
  String get editorUnderline;

  /// No description provided for @editorBulletList.
  ///
  /// In zh, this message translates to:
  /// **'无序列表'**
  String get editorBulletList;

  /// No description provided for @editorOrderedList.
  ///
  /// In zh, this message translates to:
  /// **'有序列表'**
  String get editorOrderedList;

  /// No description provided for @editorQuote.
  ///
  /// In zh, this message translates to:
  /// **'引用'**
  String get editorQuote;

  /// No description provided for @editorUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get editorUndo;

  /// No description provided for @editorRedo.
  ///
  /// In zh, this message translates to:
  /// **'重做'**
  String get editorRedo;

  /// No description provided for @editorMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get editorMore;

  /// No description provided for @editorDateMenu.
  ///
  /// In zh, this message translates to:
  /// **'归属日期'**
  String get editorDateMenu;

  /// No description provided for @draftFoundTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现未保存的内容'**
  String get draftFoundTitle;

  /// No description provided for @draftFoundBody.
  ///
  /// In zh, this message translates to:
  /// **'上次退出时这篇日记有内容没有写入。要恢复它吗？'**
  String get draftFoundBody;

  /// No description provided for @draftRecover.
  ///
  /// In zh, this message translates to:
  /// **'恢复'**
  String get draftRecover;

  /// No description provided for @draftDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃'**
  String get draftDiscard;

  /// No description provided for @deleteEntryTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除这篇日记？'**
  String get deleteEntryTitle;

  /// No description provided for @deleteEntryBody.
  ///
  /// In zh, this message translates to:
  /// **'会移到「最近删除」，30 天内可以恢复。'**
  String get deleteEntryBody;

  /// No description provided for @readerCreatedAt.
  ///
  /// In zh, this message translates to:
  /// **'创建于 {time}'**
  String readerCreatedAt(String time);

  /// No description provided for @readerUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'最后修改 {time}'**
  String readerUpdatedAt(String time);

  /// No description provided for @readerMissingImage.
  ///
  /// In zh, this message translates to:
  /// **'图片缺失'**
  String get readerMissingImage;

  /// No description provided for @readerEmptyBody.
  ///
  /// In zh, this message translates to:
  /// **'这篇日记还没有正文。'**
  String get readerEmptyBody;

  /// No description provided for @calendarWriteForDay.
  ///
  /// In zh, this message translates to:
  /// **'补写这一天'**
  String get calendarWriteForDay;

  /// No description provided for @calendarNoEntries.
  ///
  /// In zh, this message translates to:
  /// **'这一天还没有日记'**
  String get calendarNoEntries;

  /// No description provided for @calendarToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get calendarToday;

  /// No description provided for @calendarPreviousMonth.
  ///
  /// In zh, this message translates to:
  /// **'上个月'**
  String get calendarPreviousMonth;

  /// No description provided for @calendarNextMonth.
  ///
  /// In zh, this message translates to:
  /// **'下个月'**
  String get calendarNextMonth;

  /// No description provided for @monthTitle.
  ///
  /// In zh, this message translates to:
  /// **'{year}年{month}月'**
  String monthTitle(int year, int month);

  /// No description provided for @archiveTitle.
  ///
  /// In zh, this message translates to:
  /// **'时间轴'**
  String get archiveTitle;

  /// No description provided for @archiveEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有历史记录'**
  String get archiveEmptyTitle;

  /// No description provided for @archiveMonthHeader.
  ///
  /// In zh, this message translates to:
  /// **'{year}年{month}月'**
  String archiveMonthHeader(int year, int month);

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索日记'**
  String get searchHint;

  /// No description provided for @searchResults.
  ///
  /// In zh, this message translates to:
  /// **'找到 {count} 篇'**
  String searchResults(int count);

  /// No description provided for @searchFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'搜索出错了'**
  String get searchFailedTitle;

  /// No description provided for @trashTitle.
  ///
  /// In zh, this message translates to:
  /// **'最近删除'**
  String get trashTitle;

  /// No description provided for @trashHint.
  ///
  /// In zh, this message translates to:
  /// **'保留 30 天。到期后连同图片一起清除，无法恢复。'**
  String get trashHint;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有删除的日记'**
  String get trashEmptyTitle;

  /// No description provided for @trashRemainingDays.
  ///
  /// In zh, this message translates to:
  /// **'还剩 {days} 天'**
  String trashRemainingDays(int days);

  /// No description provided for @trashDeletedAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 删除'**
  String trashDeletedAt(String time);

  /// No description provided for @trashEmptyAll.
  ///
  /// In zh, this message translates to:
  /// **'清空回收站'**
  String get trashEmptyAll;

  /// No description provided for @trashEmptyAllBody.
  ///
  /// In zh, this message translates to:
  /// **'回收站里的日记与图片会被永久删除，无法恢复。'**
  String get trashEmptyAllBody;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearance;

  /// No description provided for @settingsTheme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @settingsBodySize.
  ///
  /// In zh, this message translates to:
  /// **'正文字号'**
  String get settingsBodySize;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In zh, this message translates to:
  /// **'减少动态效果'**
  String get settingsReduceMotion;

  /// No description provided for @settingsEditor.
  ///
  /// In zh, this message translates to:
  /// **'编辑器'**
  String get settingsEditor;

  /// No description provided for @settingsWriting.
  ///
  /// In zh, this message translates to:
  /// **'写作'**
  String get settingsWriting;

  /// No description provided for @settingsDefaultDate.
  ///
  /// In zh, this message translates to:
  /// **'新建时默认日期'**
  String get settingsDefaultDate;

  /// No description provided for @settingsDefaultDateToday.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get settingsDefaultDateToday;

  /// No description provided for @settingsAutosave.
  ///
  /// In zh, this message translates to:
  /// **'自动保存间隔'**
  String get settingsAutosave;

  /// No description provided for @settingsAutosaveValue.
  ///
  /// In zh, this message translates to:
  /// **'{seconds} 秒'**
  String settingsAutosaveValue(String seconds);

  /// No description provided for @settingsData.
  ///
  /// In zh, this message translates to:
  /// **'数据管理'**
  String get settingsData;

  /// No description provided for @settingsBackup.
  ///
  /// In zh, this message translates to:
  /// **'备份'**
  String get settingsBackup;

  /// No description provided for @settingsRestore.
  ///
  /// In zh, this message translates to:
  /// **'恢复'**
  String get settingsRestore;

  /// No description provided for @settingsExport.
  ///
  /// In zh, this message translates to:
  /// **'导出'**
  String get settingsExport;

  /// No description provided for @settingsImport.
  ///
  /// In zh, this message translates to:
  /// **'导入'**
  String get settingsImport;

  /// No description provided for @settingsTrash.
  ///
  /// In zh, this message translates to:
  /// **'回收站'**
  String get settingsTrash;

  /// No description provided for @settingsStorage.
  ///
  /// In zh, this message translates to:
  /// **'数据位置与占用'**
  String get settingsStorage;

  /// No description provided for @settingsPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'隐私'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In zh, this message translates to:
  /// **'只保存在这台设备上，不默认上传。建议定期导出备份。'**
  String get settingsPrivacyBody;

  /// No description provided for @settingsAbout.
  ///
  /// In zh, this message translates to:
  /// **'应用信息'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本 {version}'**
  String settingsVersion(String version);

  /// No description provided for @backupNever.
  ///
  /// In zh, this message translates to:
  /// **'还没有备份'**
  String get backupNever;

  /// No description provided for @backupLast.
  ///
  /// In zh, this message translates to:
  /// **'{time} 备份'**
  String backupLast(String time);

  /// No description provided for @storageSummary.
  ///
  /// In zh, this message translates to:
  /// **'{size} · 共 {count} 篇'**
  String storageSummary(String size, int count);

  /// No description provided for @storageLocation.
  ///
  /// In zh, this message translates to:
  /// **'卸载应用会一并删除。'**
  String get storageLocation;

  /// No description provided for @backupSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'备份与恢复'**
  String get backupSheetTitle;

  /// No description provided for @backupCreate.
  ///
  /// In zh, this message translates to:
  /// **'创建备份'**
  String get backupCreate;

  /// No description provided for @backupCreating.
  ///
  /// In zh, this message translates to:
  /// **'正在打包…'**
  String get backupCreating;

  /// No description provided for @backupCreated.
  ///
  /// In zh, this message translates to:
  /// **'备份已生成'**
  String get backupCreated;

  /// No description provided for @backupCreatedBody.
  ///
  /// In zh, this message translates to:
  /// **'建议保存到手机以外的地方。'**
  String get backupCreatedBody;

  /// No description provided for @backupShare.
  ///
  /// In zh, this message translates to:
  /// **'分享备份文件'**
  String get backupShare;

  /// No description provided for @backupRestore.
  ///
  /// In zh, this message translates to:
  /// **'从备份恢复'**
  String get backupRestore;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In zh, this message translates to:
  /// **'覆盖当前数据？'**
  String get backupRestoreTitle;

  /// No description provided for @backupRestoreBody.
  ///
  /// In zh, this message translates to:
  /// **'会用备份替换当前日记，无法撤销。'**
  String get backupRestoreBody;

  /// No description provided for @backupRestoreDone.
  ///
  /// In zh, this message translates to:
  /// **'恢复完成，共 {count} 篇'**
  String backupRestoreDone(int count);

  /// No description provided for @exportMarkdown.
  ///
  /// In zh, this message translates to:
  /// **'导出 Markdown'**
  String get exportMarkdown;

  /// No description provided for @exportJson.
  ///
  /// In zh, this message translates to:
  /// **'导出 JSON'**
  String get exportJson;

  /// No description provided for @importPickFiles.
  ///
  /// In zh, this message translates to:
  /// **'选择 Markdown 或 JSON 文件'**
  String get importPickFiles;

  /// No description provided for @importDone.
  ///
  /// In zh, this message translates to:
  /// **'导入完成，共 {count} 篇'**
  String importDone(int count);

  /// No description provided for @errorPersist.
  ///
  /// In zh, this message translates to:
  /// **'写入本地数据库失败'**
  String get errorPersist;

  /// No description provided for @errorAttachment.
  ///
  /// In zh, this message translates to:
  /// **'图片处理失败'**
  String get errorAttachment;

  /// No description provided for @errorBackup.
  ///
  /// In zh, this message translates to:
  /// **'备份文件损坏或版本不兼容'**
  String get errorBackup;

  /// No description provided for @errorImport.
  ///
  /// In zh, this message translates to:
  /// **'导入失败'**
  String get errorImport;

  /// No description provided for @errorNotFound.
  ///
  /// In zh, this message translates to:
  /// **'这篇日记不存在了'**
  String get errorNotFound;

  /// No description provided for @errorUnknown.
  ///
  /// In zh, this message translates to:
  /// **'出了点问题'**
  String get errorUnknown;

  /// No description provided for @undoDeleted.
  ///
  /// In zh, this message translates to:
  /// **'已移到最近删除'**
  String get undoDeleted;

  /// No description provided for @undoAction.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get undoAction;

  /// No description provided for @weekdayMon.
  ///
  /// In zh, this message translates to:
  /// **'星期一'**
  String get weekdayMon;

  /// No description provided for @weekdayTue.
  ///
  /// In zh, this message translates to:
  /// **'星期二'**
  String get weekdayTue;

  /// No description provided for @weekdayWed.
  ///
  /// In zh, this message translates to:
  /// **'星期三'**
  String get weekdayWed;

  /// No description provided for @weekdayThu.
  ///
  /// In zh, this message translates to:
  /// **'星期四'**
  String get weekdayThu;

  /// No description provided for @weekdayFri.
  ///
  /// In zh, this message translates to:
  /// **'星期五'**
  String get weekdayFri;

  /// No description provided for @weekdaySat.
  ///
  /// In zh, this message translates to:
  /// **'星期六'**
  String get weekdaySat;

  /// No description provided for @weekdaySun.
  ///
  /// In zh, this message translates to:
  /// **'星期日'**
  String get weekdaySun;

  /// No description provided for @weekdayShortMon.
  ///
  /// In zh, this message translates to:
  /// **'一'**
  String get weekdayShortMon;

  /// No description provided for @weekdayShortTue.
  ///
  /// In zh, this message translates to:
  /// **'二'**
  String get weekdayShortTue;

  /// No description provided for @weekdayShortWed.
  ///
  /// In zh, this message translates to:
  /// **'三'**
  String get weekdayShortWed;

  /// No description provided for @weekdayShortThu.
  ///
  /// In zh, this message translates to:
  /// **'四'**
  String get weekdayShortThu;

  /// No description provided for @weekdayShortFri.
  ///
  /// In zh, this message translates to:
  /// **'五'**
  String get weekdayShortFri;

  /// No description provided for @weekdayShortSat.
  ///
  /// In zh, this message translates to:
  /// **'六'**
  String get weekdayShortSat;

  /// No description provided for @weekdayShortSun.
  ///
  /// In zh, this message translates to:
  /// **'日'**
  String get weekdayShortSun;

  /// No description provided for @onThisDay.
  ///
  /// In zh, this message translates to:
  /// **'往年的今天'**
  String get onThisDay;

  /// No description provided for @readerPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一篇'**
  String get readerPrevious;

  /// No description provided for @readerNext.
  ///
  /// In zh, this message translates to:
  /// **'下一篇'**
  String get readerNext;

  /// No description provided for @profileTitle.
  ///
  /// In zh, this message translates to:
  /// **'个人中心'**
  String get profileTitle;

  /// No description provided for @profileDays.
  ///
  /// In zh, this message translates to:
  /// **'{count} 天有记录'**
  String profileDays(int count);

  /// No description provided for @profileLocalOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅保存在本机'**
  String get profileLocalOnly;

  /// No description provided for @profileRecords.
  ///
  /// In zh, this message translates to:
  /// **'我的记录'**
  String get profileRecords;

  /// No description provided for @profileData.
  ///
  /// In zh, this message translates to:
  /// **'数据与备份'**
  String get profileData;

  /// No description provided for @reduceMotionAlways.
  ///
  /// In zh, this message translates to:
  /// **'始终减少'**
  String get reduceMotionAlways;

  /// No description provided for @openMenu.
  ///
  /// In zh, this message translates to:
  /// **'打开菜单'**
  String get openMenu;

  /// No description provided for @heatmapTitle.
  ///
  /// In zh, this message translates to:
  /// **'写作热力图'**
  String get heatmapTitle;

  /// No description provided for @heatmapLess.
  ///
  /// In zh, this message translates to:
  /// **'少'**
  String get heatmapLess;

  /// No description provided for @heatmapMore.
  ///
  /// In zh, this message translates to:
  /// **'多'**
  String get heatmapMore;

  /// No description provided for @heatmapSemantics.
  ///
  /// In zh, this message translates to:
  /// **'写作热力图，最近 {weeks} 周有 {days} 天记录'**
  String heatmapSemantics(int weeks, int days);

  /// No description provided for @actionCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制内容'**
  String get actionCopy;

  /// No description provided for @actionCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get actionCopied;

  /// No description provided for @actionPin.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get actionPin;

  /// No description provided for @actionUnpin.
  ///
  /// In zh, this message translates to:
  /// **'取消置顶'**
  String get actionUnpin;

  /// No description provided for @actionMoveToTrash.
  ///
  /// In zh, this message translates to:
  /// **'移入回收站'**
  String get actionMoveToTrash;

  /// No description provided for @calendarLegendEntries.
  ///
  /// In zh, this message translates to:
  /// **'有记录'**
  String get calendarLegendEntries;

  /// No description provided for @calendarLegendHoliday.
  ///
  /// In zh, this message translates to:
  /// **'法定假日'**
  String get calendarLegendHoliday;

  /// No description provided for @feedTodayBadge.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get feedTodayBadge;

  /// No description provided for @dayOrdinal.
  ///
  /// In zh, this message translates to:
  /// **'第 {n} 天'**
  String dayOrdinal(int n);

  /// No description provided for @memoriesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条回忆'**
  String memoriesCount(int count);

  /// No description provided for @onThisDayDate.
  ///
  /// In zh, this message translates to:
  /// **'那年今日 · {date}'**
  String onThisDayDate(String date);

  /// No description provided for @imageCountShort.
  ///
  /// In zh, this message translates to:
  /// **'{count} 图'**
  String imageCountShort(int count);

  /// No description provided for @todayEmptyBody.
  ///
  /// In zh, this message translates to:
  /// **'写下的第一行，就是今天的第一页。'**
  String get todayEmptyBody;

  /// No description provided for @feedOlderEntriesHint.
  ///
  /// In zh, this message translates to:
  /// **'只看最近 200 篇，更早在时间轴'**
  String get feedOlderEntriesHint;

  /// No description provided for @commentsHint.
  ///
  /// In zh, this message translates to:
  /// **'写给自己的一句话…'**
  String get commentsHint;

  /// No description provided for @commentsSend.
  ///
  /// In zh, this message translates to:
  /// **'发送'**
  String get commentsSend;

  /// No description provided for @commentsToggle.
  ///
  /// In zh, this message translates to:
  /// **'评论 {count} 条'**
  String commentsToggle(int count);

  /// No description provided for @calendarStats.
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 条 · 坚持记录 {days} 天'**
  String calendarStats(int total, int days);

  /// No description provided for @searchRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近写过'**
  String get searchRecent;

  /// No description provided for @searchPrompts.
  ///
  /// In zh, this message translates to:
  /// **'试试这些'**
  String get searchPrompts;

  /// No description provided for @searchPrompt1.
  ///
  /// In zh, this message translates to:
  /// **'今天最普通的一件小事'**
  String get searchPrompt1;

  /// No description provided for @searchPrompt2.
  ///
  /// In zh, this message translates to:
  /// **'最近一次改变主意'**
  String get searchPrompt2;

  /// No description provided for @searchFilterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get searchFilterAll;

  /// No description provided for @searchFilterImages.
  ///
  /// In zh, this message translates to:
  /// **'有图片'**
  String get searchFilterImages;

  /// No description provided for @searchFilterComments.
  ///
  /// In zh, this message translates to:
  /// **'有留言'**
  String get searchFilterComments;

  /// No description provided for @searchNotFoundTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有找到「{query}」'**
  String searchNotFoundTitle(String query);

  /// No description provided for @searchNotFoundHint.
  ///
  /// In zh, this message translates to:
  /// **'换个词试试，或者只搜其中一个词。'**
  String get searchNotFoundHint;

  /// No description provided for @actionFavorite.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get actionFavorite;

  /// No description provided for @actionUnfavorite.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get actionUnfavorite;

  /// No description provided for @actionTags.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get actionTags;

  /// No description provided for @actionComments.
  ///
  /// In zh, this message translates to:
  /// **'写批注'**
  String get actionComments;

  /// No description provided for @actionExportEntry.
  ///
  /// In zh, this message translates to:
  /// **'导出这篇'**
  String get actionExportEntry;

  /// No description provided for @actionPreview.
  ///
  /// In zh, this message translates to:
  /// **'查看大图'**
  String get actionPreview;

  /// No description provided for @actionMoveImageUp.
  ///
  /// In zh, this message translates to:
  /// **'图片上移'**
  String get actionMoveImageUp;

  /// No description provided for @actionMoveImageDown.
  ///
  /// In zh, this message translates to:
  /// **'图片下移'**
  String get actionMoveImageDown;

  /// No description provided for @actionDeleteImage.
  ///
  /// In zh, this message translates to:
  /// **'删除图片'**
  String get actionDeleteImage;

  /// No description provided for @deleteImageTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除这张图片？'**
  String get deleteImageTitle;

  /// No description provided for @deleteImageBody.
  ///
  /// In zh, this message translates to:
  /// **'图片会从这篇日记中移除，无法撤销。'**
  String get deleteImageBody;

  /// No description provided for @imageMoveBoundary.
  ///
  /// In zh, this message translates to:
  /// **'已经到边界了'**
  String get imageMoveBoundary;

  /// No description provided for @actionInsert.
  ///
  /// In zh, this message translates to:
  /// **'插入'**
  String get actionInsert;

  /// No description provided for @actionSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get actionSave;

  /// No description provided for @actionClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get actionClose;

  /// No description provided for @actionSearchEntry.
  ///
  /// In zh, this message translates to:
  /// **'篇内搜索'**
  String get actionSearchEntry;

  /// No description provided for @editorHeading1.
  ///
  /// In zh, this message translates to:
  /// **'一级标题'**
  String get editorHeading1;

  /// No description provided for @editorHeading2.
  ///
  /// In zh, this message translates to:
  /// **'二级标题'**
  String get editorHeading2;

  /// No description provided for @editorHeading3.
  ///
  /// In zh, this message translates to:
  /// **'三级标题'**
  String get editorHeading3;

  /// No description provided for @editorDivider.
  ///
  /// In zh, this message translates to:
  /// **'分割线'**
  String get editorDivider;

  /// No description provided for @editorChecklist.
  ///
  /// In zh, this message translates to:
  /// **'待办'**
  String get editorChecklist;

  /// No description provided for @editorInsertLink.
  ///
  /// In zh, this message translates to:
  /// **'插入链接'**
  String get editorInsertLink;

  /// No description provided for @editorLinkHint.
  ///
  /// In zh, this message translates to:
  /// **'https://'**
  String get editorLinkHint;

  /// No description provided for @entrySearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索这篇日记'**
  String get entrySearchHint;

  /// No description provided for @searchPrevious.
  ///
  /// In zh, this message translates to:
  /// **'上一处'**
  String get searchPrevious;

  /// No description provided for @searchNext.
  ///
  /// In zh, this message translates to:
  /// **'下一处'**
  String get searchNext;

  /// No description provided for @favoritesTitle.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get favoritesTitle;

  /// No description provided for @favoritesEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有收藏的日记'**
  String get favoritesEmptyTitle;

  /// No description provided for @tagsTitle.
  ///
  /// In zh, this message translates to:
  /// **'标签'**
  String get tagsTitle;

  /// No description provided for @tagsSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'这篇日记的标签'**
  String get tagsSheetTitle;

  /// No description provided for @tagsCreateHint.
  ///
  /// In zh, this message translates to:
  /// **'新建标签'**
  String get tagsCreateHint;

  /// No description provided for @tagsCreate.
  ///
  /// In zh, this message translates to:
  /// **'创建'**
  String get tagsCreate;

  /// No description provided for @tagsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有标签'**
  String get tagsEmpty;

  /// No description provided for @tagsFilterTitle.
  ///
  /// In zh, this message translates to:
  /// **'按标签筛选'**
  String get tagsFilterTitle;

  /// No description provided for @tagsSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索标签'**
  String get tagsSearchHint;

  /// No description provided for @tagsManage.
  ///
  /// In zh, this message translates to:
  /// **'管理标签'**
  String get tagsManage;

  /// No description provided for @tagsRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名标签'**
  String get tagsRename;

  /// No description provided for @tagsDeleteTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除这个标签？'**
  String get tagsDeleteTitle;

  /// No description provided for @tagsDeleteBody.
  ///
  /// In zh, this message translates to:
  /// **'只会解除标签关联，不会删除任何日记。'**
  String get tagsDeleteBody;

  /// No description provided for @tagsEmptyEntries.
  ///
  /// In zh, this message translates to:
  /// **'这个标签下还没有日记'**
  String get tagsEmptyEntries;

  /// No description provided for @drawerCollections.
  ///
  /// In zh, this message translates to:
  /// **'内容'**
  String get drawerCollections;

  /// No description provided for @drawerJournal.
  ///
  /// In zh, this message translates to:
  /// **'记录'**
  String get drawerJournal;

  /// No description provided for @drawerOrganize.
  ///
  /// In zh, this message translates to:
  /// **'整理'**
  String get drawerOrganize;

  /// No description provided for @drawerEntries.
  ///
  /// In zh, this message translates to:
  /// **'笔记'**
  String get drawerEntries;

  /// No description provided for @drawerCharacters.
  ///
  /// In zh, this message translates to:
  /// **'字数'**
  String get drawerCharacters;

  /// No description provided for @helpTitle.
  ///
  /// In zh, this message translates to:
  /// **'帮助'**
  String get helpTitle;

  /// No description provided for @helpWritingTitle.
  ///
  /// In zh, this message translates to:
  /// **'记录与自动保存'**
  String get helpWritingTitle;

  /// No description provided for @helpWritingBody.
  ///
  /// In zh, this message translates to:
  /// **'打开一篇日记即可开始记录，停止输入后会自动保存。标题、正文、图片和标签都保存在这台设备上。'**
  String get helpWritingBody;

  /// No description provided for @helpShortcutsTitle.
  ///
  /// In zh, this message translates to:
  /// **'Markdown 快捷输入'**
  String get helpShortcutsTitle;

  /// No description provided for @helpShortcutsBody.
  ///
  /// In zh, this message translates to:
  /// **'在行首输入 #、##、###、-、1.、> 或 [ ] 后跟空格，即可快速创建标题、列表、引用和待办。输入 --- 后跟空格可插入分割线。'**
  String get helpShortcutsBody;

  /// No description provided for @helpImagesTitle.
  ///
  /// In zh, this message translates to:
  /// **'图片管理'**
  String get helpImagesTitle;

  /// No description provided for @helpImagesBody.
  ///
  /// In zh, this message translates to:
  /// **'点击图片查看大图；长按图片可以上移、下移或删除。'**
  String get helpImagesBody;

  /// No description provided for @helpBackupTitle.
  ///
  /// In zh, this message translates to:
  /// **'备份与迁移'**
  String get helpBackupTitle;

  /// No description provided for @helpBackupBody.
  ///
  /// In zh, this message translates to:
  /// **'可以在备份页导出 JSON 或 Markdown，也可以导入其他应用生成的 Markdown。导入前会显示日记、图片与冲突数量供你确认。'**
  String get helpBackupBody;

  /// No description provided for @importConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'确认导入'**
  String get importConfirmTitle;

  /// No description provided for @importConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'将导入 {entries} 篇日记、{images} 张图片；跳过 {conflicts} 篇重复日记和 {skipped} 个不支持的文件。'**
  String importConfirmBody(int entries, int images, int conflicts, int skipped);

  /// No description provided for @importNothingToImport.
  ///
  /// In zh, this message translates to:
  /// **'没有可导入的日记'**
  String get importNothingToImport;

  /// No description provided for @actionSaveTemplate.
  ///
  /// In zh, this message translates to:
  /// **'保存为模板'**
  String get actionSaveTemplate;

  /// No description provided for @actionInsertTemplate.
  ///
  /// In zh, this message translates to:
  /// **'插入模板'**
  String get actionInsertTemplate;

  /// No description provided for @actionRelations.
  ///
  /// In zh, this message translates to:
  /// **'关联日记'**
  String get actionRelations;

  /// No description provided for @actionProperties.
  ///
  /// In zh, this message translates to:
  /// **'添加属性'**
  String get actionProperties;

  /// No description provided for @actionAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get actionAdd;

  /// No description provided for @templateNameHint.
  ///
  /// In zh, this message translates to:
  /// **'模板名称'**
  String get templateNameHint;

  /// No description provided for @templateSaved.
  ///
  /// In zh, this message translates to:
  /// **'模板已保存'**
  String get templateSaved;

  /// No description provided for @templatesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'还没有模板'**
  String get templatesEmpty;

  /// No description provided for @propertyKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'属性名'**
  String get propertyKeyHint;

  /// No description provided for @propertyValueHint.
  ///
  /// In zh, this message translates to:
  /// **'属性值'**
  String get propertyValueHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
