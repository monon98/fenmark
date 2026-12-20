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
    Locale('zh'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In zh, this message translates to:
  /// **'Fenmark'**
  String get appName;

  /// No description provided for @navMarket.
  ///
  /// In zh, this message translates to:
  /// **'市场'**
  String get navMarket;

  /// No description provided for @navWatchlist.
  ///
  /// In zh, this message translates to:
  /// **'自选'**
  String get navWatchlist;

  /// No description provided for @navNews.
  ///
  /// In zh, this message translates to:
  /// **'资讯'**
  String get navNews;

  /// No description provided for @navSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navSettings;

  /// No description provided for @commonSearchThscode.
  ///
  /// In zh, this message translates to:
  /// **'搜索 thscode'**
  String get commonSearchThscode;

  /// No description provided for @commonRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get commonRetry;

  /// No description provided for @commonCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get commonCancel;

  /// No description provided for @commonConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get commonConfirm;

  /// No description provided for @commonDone.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get commonDone;

  /// No description provided for @commonClose.
  ///
  /// In zh, this message translates to:
  /// **'关闭'**
  String get commonClose;

  /// No description provided for @commonDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get commonDelete;

  /// No description provided for @commonSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get commonSave;

  /// No description provided for @commonSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get commonSearch;

  /// No description provided for @commonSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get commonSettings;

  /// No description provided for @commonLoading.
  ///
  /// In zh, this message translates to:
  /// **'加载中…'**
  String get commonLoading;

  /// No description provided for @commonLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败'**
  String get commonLoadFailed;

  /// No description provided for @commonNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无数据'**
  String get commonNoData;

  /// No description provided for @commonMore.
  ///
  /// In zh, this message translates to:
  /// **'更多'**
  String get commonMore;

  /// No description provided for @commonViewAll.
  ///
  /// In zh, this message translates to:
  /// **'查看全部'**
  String get commonViewAll;

  /// No description provided for @commonAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get commonAll;

  /// No description provided for @commonRefresh.
  ///
  /// In zh, this message translates to:
  /// **'刷新'**
  String get commonRefresh;

  /// No description provided for @commonBack.
  ///
  /// In zh, this message translates to:
  /// **'返回'**
  String get commonBack;

  /// No description provided for @commonEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get commonAdd;

  /// No description provided for @commonNetworkError.
  ///
  /// In zh, this message translates to:
  /// **'网络异常，请稍后重试'**
  String get commonNetworkError;

  /// No description provided for @commonUnknownError.
  ///
  /// In zh, this message translates to:
  /// **'未知错误'**
  String get commonUnknownError;

  /// No description provided for @commonCopied.
  ///
  /// In zh, this message translates to:
  /// **'已复制'**
  String get commonCopied;

  /// No description provided for @commonOpen.
  ///
  /// In zh, this message translates to:
  /// **'打开'**
  String get commonOpen;

  /// No description provided for @commonCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get commonCopy;

  /// No description provided for @commonRetryLater.
  ///
  /// In zh, this message translates to:
  /// **'请稍后重试'**
  String get commonRetryLater;

  /// No description provided for @commonDataDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'数据仅供参考，不构成投资建议'**
  String get commonDataDisclaimer;

  /// No description provided for @settingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In zh, this message translates to:
  /// **'应用语言'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageZh.
  ///
  /// In zh, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageZh;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageHint.
  ///
  /// In zh, this message translates to:
  /// **'只影响界面文案；行情、公司名称等上游数据保持原文。'**
  String get settingsLanguageHint;

  /// No description provided for @settingsLanguageSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'语言保存失败，请重试'**
  String get settingsLanguageSaveFailed;

  /// No description provided for @settingsAccountSection.
  ///
  /// In zh, this message translates to:
  /// **'账户与连接'**
  String get settingsAccountSection;

  /// No description provided for @settingsGoConfigure.
  ///
  /// In zh, this message translates to:
  /// **'去配置'**
  String get settingsGoConfigure;

  /// No description provided for @settingsReplace.
  ///
  /// In zh, this message translates to:
  /// **'更换'**
  String get settingsReplace;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In zh, this message translates to:
  /// **'显示与外观'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsNetworkSection.
  ///
  /// In zh, this message translates to:
  /// **'网络与刷新'**
  String get settingsNetworkSection;

  /// No description provided for @settingsCacheSection.
  ///
  /// In zh, this message translates to:
  /// **'本地缓存'**
  String get settingsCacheSection;

  /// No description provided for @settingsIndexSection.
  ///
  /// In zh, this message translates to:
  /// **'本地全量 thscode 索引'**
  String get settingsIndexSection;

  /// No description provided for @settingsDataSection.
  ///
  /// In zh, this message translates to:
  /// **'数据管理'**
  String get settingsDataSection;

  /// No description provided for @settingsResetSection.
  ///
  /// In zh, this message translates to:
  /// **'清空与重置'**
  String get settingsResetSection;

  /// No description provided for @settingsAboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAboutSection;

  /// No description provided for @settingsReading.
  ///
  /// In zh, this message translates to:
  /// **'读取中…'**
  String get settingsReading;

  /// No description provided for @settingsNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'未配置'**
  String get settingsNotConfigured;

  /// No description provided for @settingsLastTested.
  ///
  /// In zh, this message translates to:
  /// **'最近测试时间'**
  String get settingsLastTested;

  /// No description provided for @settingsNoRecord.
  ///
  /// In zh, this message translates to:
  /// **'暂无记录'**
  String get settingsNoRecord;

  /// No description provided for @settingsTesting.
  ///
  /// In zh, this message translates to:
  /// **'正在测试…'**
  String get settingsTesting;

  /// No description provided for @settingsTestConnection.
  ///
  /// In zh, this message translates to:
  /// **'测试连接'**
  String get settingsTestConnection;

  /// No description provided for @settingsProbeOk.
  ///
  /// In zh, this message translates to:
  /// **'接口正常 · {ms} ms'**
  String settingsProbeOk(int ms);

  /// No description provided for @settingsKeyStorageHint.
  ///
  /// In zh, this message translates to:
  /// **'仅存本机加密存储，请求时通过 X-api-key 头透传，不写日志、不上传。'**
  String get settingsKeyStorageHint;

  /// No description provided for @settingsProvider.
  ///
  /// In zh, this message translates to:
  /// **'提供方'**
  String get settingsProvider;

  /// No description provided for @settingsProviderValue.
  ///
  /// In zh, this message translates to:
  /// **'同花顺金融数据接口'**
  String get settingsProviderValue;

  /// No description provided for @settingsApp.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get settingsApp;

  /// No description provided for @settingsVersion.
  ///
  /// In zh, this message translates to:
  /// **'版本'**
  String get settingsVersion;

  /// No description provided for @settingsDataDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'数据免责'**
  String get settingsDataDisclaimer;

  /// No description provided for @settingsDataDisclaimerValue.
  ///
  /// In zh, this message translates to:
  /// **'仅供参考，不构成投资建议；Fenmark 为独立产品，非官方'**
  String get settingsDataDisclaimerValue;

  /// No description provided for @settingsDeveloperInfo.
  ///
  /// In zh, this message translates to:
  /// **'开发者信息与缓存口径'**
  String get settingsDeveloperInfo;

  /// No description provided for @settingsApiBaseUrl.
  ///
  /// In zh, this message translates to:
  /// **'接口地址'**
  String get settingsApiBaseUrl;

  /// No description provided for @settingsQuoteCache.
  ///
  /// In zh, this message translates to:
  /// **'行情缓存'**
  String get settingsQuoteCache;

  /// No description provided for @settingsQuoteCacheValue.
  ///
  /// In zh, this message translates to:
  /// **'盘中 30s / 盘后 5min'**
  String get settingsQuoteCacheValue;

  /// No description provided for @settingsKlineCache.
  ///
  /// In zh, this message translates to:
  /// **'K 线缓存'**
  String get settingsKlineCache;

  /// No description provided for @settingsKlineCacheValue.
  ///
  /// In zh, this message translates to:
  /// **'1 天'**
  String get settingsKlineCacheValue;

  /// No description provided for @settingsTechStack.
  ///
  /// In zh, this message translates to:
  /// **'技术栈'**
  String get settingsTechStack;

  /// No description provided for @settingsPrivacy.
  ///
  /// In zh, this message translates to:
  /// **'隐私'**
  String get settingsPrivacy;

  /// No description provided for @settingsPrivacyValue.
  ///
  /// In zh, this message translates to:
  /// **'API Key 仅存本机，不采集个人数据'**
  String get settingsPrivacyValue;

  /// No description provided for @settingsThemeMode.
  ///
  /// In zh, this message translates to:
  /// **'主题模式'**
  String get settingsThemeMode;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get settingsThemeDark;

  /// No description provided for @settingsThemeHint.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统会随系统深色模式切换；浅色 / 深色只影响本应用。'**
  String get settingsThemeHint;

  /// No description provided for @settingsAccentTitle.
  ///
  /// In zh, this message translates to:
  /// **'主题色'**
  String get settingsAccentTitle;

  /// No description provided for @settingsAccentHint.
  ///
  /// In zh, this message translates to:
  /// **'只替换品牌色（按钮 / 选中态 / 链接），涨跌色与图表色不随主题色变化。'**
  String get settingsAccentHint;

  /// No description provided for @settingsRiseFallTitle.
  ///
  /// In zh, this message translates to:
  /// **'国际配色（绿涨红跌）'**
  String get settingsRiseFallTitle;

  /// No description provided for @settingsRiseFallHint.
  ///
  /// In zh, this message translates to:
  /// **'默认 A 股惯例「红涨绿跌」；打开后上涨为绿色、下跌为红色，只影响本机显示。'**
  String get settingsRiseFallHint;

  /// No description provided for @settingsColorSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'配色保存失败，请重试'**
  String get settingsColorSaveFailed;

  /// No description provided for @settingsAccentSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'主题色保存失败，请重试'**
  String get settingsAccentSaveFailed;

  /// No description provided for @settingsThemeSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'主题保存失败，请重试'**
  String get settingsThemeSaveFailed;

  /// No description provided for @settingsWifiOnlyTitle.
  ///
  /// In zh, this message translates to:
  /// **'仅 Wi-Fi 刷新'**
  String get settingsWifiOnlyTitle;

  /// No description provided for @settingsWifiOnlyHint.
  ///
  /// In zh, this message translates to:
  /// **'打开后，下拉刷新与市场页手动刷新在移动网络下跳过（Wi-Fi / 以太网不受影响）；交易时段自动刷新不受此开关限制。'**
  String get settingsWifiOnlyHint;

  /// No description provided for @settingsThrottleTitle.
  ///
  /// In zh, this message translates to:
  /// **'节流模式（默认关闭）'**
  String get settingsThrottleTitle;

  /// No description provided for @settingsThrottleHint.
  ///
  /// In zh, this message translates to:
  /// **'开启后：资讯/自选列表封面与配图不自动下载（点按单张才加载），网页文章不再在 App 内打开。行情与 K 线不受影响。'**
  String get settingsThrottleHint;

  /// No description provided for @settingsAutoRefreshHint.
  ///
  /// In zh, this message translates to:
  /// **'自动刷新：市场页、指数总览、指数成分股与自选页在交易时段每 10 秒刷新一次行情（指数总览仅刷新当前板块；自选仅刷新有行情接口的类型）；盘后不发请求。'**
  String get settingsAutoRefreshHint;

  /// No description provided for @settingsSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请稍后重试'**
  String get settingsSaveFailed;

  /// No description provided for @settingsIndexReading.
  ///
  /// In zh, this message translates to:
  /// **'读取状态…'**
  String get settingsIndexReading;

  /// No description provided for @settingsIndexBuilding.
  ///
  /// In zh, this message translates to:
  /// **'构建中 {progress}% · {count} 条'**
  String settingsIndexBuilding(int progress, int count);

  /// No description provided for @settingsIndexBuilt.
  ///
  /// In zh, this message translates to:
  /// **'已建立 {count} 条 · {date}'**
  String settingsIndexBuilt(int count, String date);

  /// No description provided for @settingsIndexNotBuilt.
  ///
  /// In zh, this message translates to:
  /// **'未建立（搜索仍走接口）'**
  String get settingsIndexNotBuilt;

  /// No description provided for @settingsIndexHint.
  ///
  /// In zh, this message translates to:
  /// **'把全部 ~79072 个 thscode（股票/指数/基金…）缓存到本机，搜索时优先本地模糊匹配：离线可用、不受接口限流影响。构建约需 1–2 分钟，期间搜索仍走接口，完成后自动生效。'**
  String get settingsIndexHint;

  /// No description provided for @settingsIndexAutoTitle.
  ///
  /// In zh, this message translates to:
  /// **'闲时自动构建（7 天刷新一次）'**
  String get settingsIndexAutoTitle;

  /// No description provided for @settingsIndexBuildingLabel.
  ///
  /// In zh, this message translates to:
  /// **'构建中…'**
  String get settingsIndexBuildingLabel;

  /// No description provided for @settingsIndexBuild.
  ///
  /// In zh, this message translates to:
  /// **'立即构建'**
  String get settingsIndexBuild;

  /// No description provided for @settingsIndexRebuild.
  ///
  /// In zh, this message translates to:
  /// **'重新构建'**
  String get settingsIndexRebuild;

  /// No description provided for @settingsDataHint.
  ///
  /// In zh, this message translates to:
  /// **'导出 CSV / 数据库时会弹出系统保存框，可自选保存位置；CSV 含 BOM，Excel 直接打开不乱码；导入 CSV 只读取「代码」列（名称列可选），会加入当前自选分组；导出数据库为整库备份（自选、行情缓存与设置，不含 API Key），导入数据库会覆盖本机全部数据。'**
  String get settingsDataHint;

  /// No description provided for @settingsExporting.
  ///
  /// In zh, this message translates to:
  /// **'导出中…'**
  String get settingsExporting;

  /// No description provided for @settingsExportCsv.
  ///
  /// In zh, this message translates to:
  /// **'导出 CSV'**
  String get settingsExportCsv;

  /// No description provided for @settingsImporting.
  ///
  /// In zh, this message translates to:
  /// **'导入中…'**
  String get settingsImporting;

  /// No description provided for @settingsImportCsv.
  ///
  /// In zh, this message translates to:
  /// **'导入 CSV'**
  String get settingsImportCsv;

  /// No description provided for @settingsExportDb.
  ///
  /// In zh, this message translates to:
  /// **'导出数据库'**
  String get settingsExportDb;

  /// No description provided for @settingsImportDb.
  ///
  /// In zh, this message translates to:
  /// **'导入数据库'**
  String get settingsImportDb;

  /// No description provided for @settingsExportCsvEmptyTooltip.
  ///
  /// In zh, this message translates to:
  /// **'自选为空，暂无导出的数据'**
  String get settingsExportCsvEmptyTooltip;

  /// No description provided for @settingsExportCsvTooltip.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置并导出自选股行情'**
  String get settingsExportCsvTooltip;

  /// No description provided for @settingsImportCsvTooltip.
  ///
  /// In zh, this message translates to:
  /// **'从 CSV 导入自选代码到当前分组'**
  String get settingsImportCsvTooltip;

  /// No description provided for @settingsExportDbTooltip.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置并导出整库（自选/行情缓存/settings）'**
  String get settingsExportDbTooltip;

  /// No description provided for @settingsImportDbTooltip.
  ///
  /// In zh, this message translates to:
  /// **'用本应用导出的数据库备份覆盖本机数据'**
  String get settingsImportDbTooltip;

  /// No description provided for @settingsResetHint.
  ///
  /// In zh, this message translates to:
  /// **'清空自选会删除本机全部自选记录（不影响行情缓存与设置），需二次确认。'**
  String get settingsResetHint;

  /// No description provided for @settingsClearWatchlist.
  ///
  /// In zh, this message translates to:
  /// **'清空自选'**
  String get settingsClearWatchlist;

  /// No description provided for @settingsNoWatchlist.
  ///
  /// In zh, this message translates to:
  /// **'暂无自选股'**
  String get settingsNoWatchlist;

  /// No description provided for @settingsDeleteAllWatchlist.
  ///
  /// In zh, this message translates to:
  /// **'删除全部自选'**
  String get settingsDeleteAllWatchlist;

  /// No description provided for @settingsDbExported.
  ///
  /// In zh, this message translates to:
  /// **'数据库已导出到{location}\n{path}'**
  String settingsDbExported(String location, String path);

  /// No description provided for @settingsDbExportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导出数据库失败，请稍后重试'**
  String get settingsDbExportFailed;

  /// No description provided for @settingsWatchlistEmptyExport.
  ///
  /// In zh, this message translates to:
  /// **'自选列表已为空，没有需要导出的内容'**
  String get settingsWatchlistEmptyExport;

  /// No description provided for @settingsCsvExported.
  ///
  /// In zh, this message translates to:
  /// **'已导出 {count} 只自选股到{location}\n{path}'**
  String settingsCsvExported(int count, String location, String path);

  /// No description provided for @settingsCsvExportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导出失败，请稍后重试'**
  String get settingsCsvExportFailed;

  /// No description provided for @settingsCsvNoRows.
  ///
  /// In zh, this message translates to:
  /// **'CSV 中没有可导入的自选代码'**
  String get settingsCsvNoRows;

  /// No description provided for @settingsCsvNoRowsInvalid.
  ///
  /// In zh, this message translates to:
  /// **'CSV 中没有可导入的自选代码（{count} 行代码格式无效）'**
  String settingsCsvNoRowsInvalid(int count);

  /// No description provided for @settingsCsvAdded.
  ///
  /// In zh, this message translates to:
  /// **'已导入 {count} 只自选'**
  String settingsCsvAdded(int count);

  /// No description provided for @settingsCsvSkipped.
  ///
  /// In zh, this message translates to:
  /// **'跳过已存在 {count} 只'**
  String settingsCsvSkipped(int count);

  /// No description provided for @settingsCsvDuplicates.
  ///
  /// In zh, this message translates to:
  /// **'文件内重复 {count} 行'**
  String settingsCsvDuplicates(int count);

  /// No description provided for @settingsCsvInvalid.
  ///
  /// In zh, this message translates to:
  /// **'无效 {count} 行'**
  String settingsCsvInvalid(int count);

  /// No description provided for @settingsCsvSeparator.
  ///
  /// In zh, this message translates to:
  /// **'，'**
  String get settingsCsvSeparator;

  /// No description provided for @settingsCsvImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入 CSV 失败，请确认文件格式'**
  String get settingsCsvImportFailed;

  /// No description provided for @settingsImportDbTitle.
  ///
  /// In zh, this message translates to:
  /// **'导入数据库'**
  String get settingsImportDbTitle;

  /// No description provided for @settingsImportDbConfirm.
  ///
  /// In zh, this message translates to:
  /// **'将用「{name}」覆盖本机全部数据（自选、行情缓存与设置，不含 API Key），无法撤销。导入前建议先导出当前数据库。'**
  String settingsImportDbConfirm(String name);

  /// No description provided for @settingsOverwriteImport.
  ///
  /// In zh, this message translates to:
  /// **'覆盖导入'**
  String get settingsOverwriteImport;

  /// No description provided for @settingsDbImported.
  ///
  /// In zh, this message translates to:
  /// **'数据库导入成功'**
  String get settingsDbImported;

  /// No description provided for @settingsDbImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入数据库失败，请确认文件是本应用的数据库备份'**
  String get settingsDbImportFailed;

  /// No description provided for @settingsApiKeyMissing.
  ///
  /// In zh, this message translates to:
  /// **'未配置 API Key，请先保存后再测试'**
  String get settingsApiKeyMissing;

  /// No description provided for @settingsTestFailed.
  ///
  /// In zh, this message translates to:
  /// **'测试失败，请稍后重试'**
  String get settingsTestFailed;

  /// No description provided for @settingsCacheHint.
  ///
  /// In zh, this message translates to:
  /// **'行情快照、K 线等缓存保留 {days} 天；清除后再次打开会重新请求接口。'**
  String settingsCacheHint(int days);

  /// No description provided for @settingsQuoteSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'行情快照'**
  String get settingsQuoteSnapshot;

  /// No description provided for @settingsQuoteCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条'**
  String settingsQuoteCount(int count);

  /// No description provided for @settingsKline.
  ///
  /// In zh, this message translates to:
  /// **'K 线'**
  String get settingsKline;

  /// No description provided for @settingsBarCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 根'**
  String settingsBarCount(int count);

  /// No description provided for @settingsDbSize.
  ///
  /// In zh, this message translates to:
  /// **'数据库占用'**
  String get settingsDbSize;

  /// No description provided for @settingsLastWrite.
  ///
  /// In zh, this message translates to:
  /// **'最近写入'**
  String get settingsLastWrite;

  /// No description provided for @settingsCacheStatsFailed.
  ///
  /// In zh, this message translates to:
  /// **'缓存统计失败'**
  String get settingsCacheStatsFailed;

  /// No description provided for @settingsCacheStatsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在统计…'**
  String get settingsCacheStatsLoading;

  /// No description provided for @settingsClearCache.
  ///
  /// In zh, this message translates to:
  /// **'清除缓存'**
  String get settingsClearCache;

  /// No description provided for @settingsClearQuotesOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅清行情'**
  String get settingsClearQuotesOnly;

  /// No description provided for @settingsNoQuoteSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'暂无行情快照'**
  String get settingsNoQuoteSnapshot;

  /// No description provided for @settingsClearBarsOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅清 K 线'**
  String get settingsClearBarsOnly;

  /// No description provided for @settingsNoBarCache.
  ///
  /// In zh, this message translates to:
  /// **'暂无 K 线缓存'**
  String get settingsNoBarCache;

  /// No description provided for @settingsCacheCleared.
  ///
  /// In zh, this message translates to:
  /// **'缓存已清除'**
  String get settingsCacheCleared;

  /// No description provided for @settingsClearFailed.
  ///
  /// In zh, this message translates to:
  /// **'清除失败，请重试'**
  String get settingsClearFailed;

  /// No description provided for @settingsQuotesCleared.
  ///
  /// In zh, this message translates to:
  /// **'行情快照已清除'**
  String get settingsQuotesCleared;

  /// No description provided for @settingsBarsCleared.
  ///
  /// In zh, this message translates to:
  /// **'K 线缓存已清除'**
  String get settingsBarsCleared;

  /// No description provided for @settingsWatchlistAlreadyEmpty.
  ///
  /// In zh, this message translates to:
  /// **'自选列表已为空'**
  String get settingsWatchlistAlreadyEmpty;

  /// No description provided for @settingsClearWatchlistMessage.
  ///
  /// In zh, this message translates to:
  /// **'将删除全部 {count} 只自选股，不可撤销。'**
  String settingsClearWatchlistMessage(int count);

  /// No description provided for @settingsClearConfirm.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get settingsClearConfirm;

  /// No description provided for @settingsWatchlistCleared.
  ///
  /// In zh, this message translates to:
  /// **'已清空自选'**
  String get settingsWatchlistCleared;

  /// No description provided for @settingsClearWatchlistFailed.
  ///
  /// In zh, this message translates to:
  /// **'清空失败，请重试'**
  String get settingsClearWatchlistFailed;

  /// No description provided for @settingsAccentSemantics.
  ///
  /// In zh, this message translates to:
  /// **'主题色 {label}'**
  String settingsAccentSemantics(String label);

  /// No description provided for @settingsExportUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台不支持导出文件'**
  String get settingsExportUnsupported;

  /// No description provided for @settingsExportDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择保存位置'**
  String get settingsExportDialogTitle;

  /// No description provided for @settingsExportChosenLocation.
  ///
  /// In zh, this message translates to:
  /// **'你选择的位置'**
  String get settingsExportChosenLocation;

  /// No description provided for @settingsImportUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台不支持导入文件'**
  String get settingsImportUnsupported;

  /// No description provided for @settingsImportNoLocalPath.
  ///
  /// In zh, this message translates to:
  /// **'无法获取所选文件的本地路径'**
  String get settingsImportNoLocalPath;

  /// No description provided for @settingsCsvEmpty.
  ///
  /// In zh, this message translates to:
  /// **'CSV 为空或缺少表头'**
  String get settingsCsvEmpty;

  /// No description provided for @settingsCsvMissingCodeColumn.
  ///
  /// In zh, this message translates to:
  /// **'CSV 缺少「代码」列'**
  String get settingsCsvMissingCodeColumn;

  /// No description provided for @settingsIndexBuildFailed.
  ///
  /// In zh, this message translates to:
  /// **'构建失败：{error}'**
  String settingsIndexBuildFailed(String error);

  /// No description provided for @settingsTokenPasteFirst.
  ///
  /// In zh, this message translates to:
  /// **'请粘贴 API Key'**
  String get settingsTokenPasteFirst;

  /// No description provided for @settingsTokenTooShort.
  ///
  /// In zh, this message translates to:
  /// **'API Key 至少 8 位，请粘贴完整内容'**
  String get settingsTokenTooShort;

  /// No description provided for @settingsTokenUnchanged.
  ///
  /// In zh, this message translates to:
  /// **'未发生变化'**
  String get settingsTokenUnchanged;

  /// No description provided for @settingsTokenClipboardEmpty.
  ///
  /// In zh, this message translates to:
  /// **'剪贴板中没有可用文本'**
  String get settingsTokenClipboardEmpty;

  /// No description provided for @settingsTokenReplaceTitle.
  ///
  /// In zh, this message translates to:
  /// **'更换 API Key'**
  String get settingsTokenReplaceTitle;

  /// No description provided for @settingsTokenReplaceHint.
  ///
  /// In zh, this message translates to:
  /// **'Key 更新后立即生效；验证失败会回滚到原 Key（未配置时保持未配置），不会残留无效 Key。'**
  String get settingsTokenReplaceHint;

  /// No description provided for @settingsTokenNotConfigured.
  ///
  /// In zh, this message translates to:
  /// **'当前未配置 Key'**
  String get settingsTokenNotConfigured;

  /// No description provided for @settingsTokenCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前 Key：{masked}'**
  String settingsTokenCurrent(String masked);

  /// No description provided for @settingsTokenNewLabel.
  ///
  /// In zh, this message translates to:
  /// **'新的 API Key'**
  String get settingsTokenNewLabel;

  /// No description provided for @settingsTokenPaste.
  ///
  /// In zh, this message translates to:
  /// **'粘贴'**
  String get settingsTokenPaste;

  /// No description provided for @settingsTokenValidateSave.
  ///
  /// In zh, this message translates to:
  /// **'验证并保存'**
  String get settingsTokenValidateSave;

  /// No description provided for @coreReportFirstQuarter.
  ///
  /// In zh, this message translates to:
  /// **'一季报'**
  String get coreReportFirstQuarter;

  /// No description provided for @coreReportInterim.
  ///
  /// In zh, this message translates to:
  /// **'中报'**
  String get coreReportInterim;

  /// No description provided for @coreReportThirdQuarter.
  ///
  /// In zh, this message translates to:
  /// **'三季报'**
  String get coreReportThirdQuarter;

  /// No description provided for @coreReportAnnual.
  ///
  /// In zh, this message translates to:
  /// **'年报'**
  String get coreReportAnnual;

  /// No description provided for @coreReportQuarterly.
  ///
  /// In zh, this message translates to:
  /// **'季报'**
  String get coreReportQuarterly;

  /// No description provided for @coreStatementOperatingIncome.
  ///
  /// In zh, this message translates to:
  /// **'营业总收入'**
  String get coreStatementOperatingIncome;

  /// No description provided for @coreStatementOperatingCosts.
  ///
  /// In zh, this message translates to:
  /// **'营业成本'**
  String get coreStatementOperatingCosts;

  /// No description provided for @coreStatementOperatingExpenses.
  ///
  /// In zh, this message translates to:
  /// **'营业费用'**
  String get coreStatementOperatingExpenses;

  /// No description provided for @coreStatementSellingExpenses.
  ///
  /// In zh, this message translates to:
  /// **'销售费用'**
  String get coreStatementSellingExpenses;

  /// No description provided for @coreStatementAdminExpenses.
  ///
  /// In zh, this message translates to:
  /// **'管理费用'**
  String get coreStatementAdminExpenses;

  /// No description provided for @coreStatementRndExpenses.
  ///
  /// In zh, this message translates to:
  /// **'研发费用'**
  String get coreStatementRndExpenses;

  /// No description provided for @coreStatementOperatingProfit.
  ///
  /// In zh, this message translates to:
  /// **'营业利润'**
  String get coreStatementOperatingProfit;

  /// No description provided for @coreStatementInterestExpense.
  ///
  /// In zh, this message translates to:
  /// **'利息费用'**
  String get coreStatementInterestExpense;

  /// No description provided for @coreStatementProfitTotal.
  ///
  /// In zh, this message translates to:
  /// **'利润总额'**
  String get coreStatementProfitTotal;

  /// No description provided for @coreStatementIncomeTaxExpense.
  ///
  /// In zh, this message translates to:
  /// **'所得税费用'**
  String get coreStatementIncomeTaxExpense;

  /// No description provided for @coreStatementNetProfit.
  ///
  /// In zh, this message translates to:
  /// **'净利润'**
  String get coreStatementNetProfit;

  /// No description provided for @coreStatementParentNetProfit.
  ///
  /// In zh, this message translates to:
  /// **'归母净利润'**
  String get coreStatementParentNetProfit;

  /// No description provided for @coreStatementBasicEps.
  ///
  /// In zh, this message translates to:
  /// **'基本每股收益'**
  String get coreStatementBasicEps;

  /// No description provided for @coreStatementTotalAssets.
  ///
  /// In zh, this message translates to:
  /// **'资产总计'**
  String get coreStatementTotalAssets;

  /// No description provided for @coreStatementTotalCurrentAssets.
  ///
  /// In zh, this message translates to:
  /// **'流动资产合计'**
  String get coreStatementTotalCurrentAssets;

  /// No description provided for @coreStatementTotalNonCurrentAssets.
  ///
  /// In zh, this message translates to:
  /// **'非流动资产合计'**
  String get coreStatementTotalNonCurrentAssets;

  /// No description provided for @coreStatementCash.
  ///
  /// In zh, this message translates to:
  /// **'货币资金'**
  String get coreStatementCash;

  /// No description provided for @coreStatementAccountsReceivable.
  ///
  /// In zh, this message translates to:
  /// **'应收账款'**
  String get coreStatementAccountsReceivable;

  /// No description provided for @coreStatementTotalDebt.
  ///
  /// In zh, this message translates to:
  /// **'负债合计'**
  String get coreStatementTotalDebt;

  /// No description provided for @coreStatementTotalEquity.
  ///
  /// In zh, this message translates to:
  /// **'股东权益合计'**
  String get coreStatementTotalEquity;

  /// No description provided for @coreStatementOperatingCashFlow.
  ///
  /// In zh, this message translates to:
  /// **'经营活动现金流净额'**
  String get coreStatementOperatingCashFlow;

  /// No description provided for @coreStatementInvestingCashFlow.
  ///
  /// In zh, this message translates to:
  /// **'投资活动现金流净额'**
  String get coreStatementInvestingCashFlow;

  /// No description provided for @coreStatementFinancingCashFlow.
  ///
  /// In zh, this message translates to:
  /// **'筹资活动现金流净额'**
  String get coreStatementFinancingCashFlow;

  /// No description provided for @coreStatementPayFixedAssets.
  ///
  /// In zh, this message translates to:
  /// **'购建资产等支付'**
  String get coreStatementPayFixedAssets;

  /// No description provided for @coreStatementPayDividends.
  ///
  /// In zh, this message translates to:
  /// **'分配股利等支付'**
  String get coreStatementPayDividends;

  /// No description provided for @coreStatementCashNetIncrease.
  ///
  /// In zh, this message translates to:
  /// **'现金及等价物净增加'**
  String get coreStatementCashNetIncrease;

  /// No description provided for @coreFundPeriod1Week.
  ///
  /// In zh, this message translates to:
  /// **'近1周'**
  String get coreFundPeriod1Week;

  /// No description provided for @coreFundPeriod1Month.
  ///
  /// In zh, this message translates to:
  /// **'近1月'**
  String get coreFundPeriod1Month;

  /// No description provided for @coreFundPeriod3Months.
  ///
  /// In zh, this message translates to:
  /// **'近3月'**
  String get coreFundPeriod3Months;

  /// No description provided for @coreFundPeriod6Months.
  ///
  /// In zh, this message translates to:
  /// **'近半年'**
  String get coreFundPeriod6Months;

  /// No description provided for @coreFundPeriod1Year.
  ///
  /// In zh, this message translates to:
  /// **'近1年'**
  String get coreFundPeriod1Year;

  /// No description provided for @coreFundPeriod2Years.
  ///
  /// In zh, this message translates to:
  /// **'近2年'**
  String get coreFundPeriod2Years;

  /// No description provided for @coreFundPeriod3Years.
  ///
  /// In zh, this message translates to:
  /// **'近3年'**
  String get coreFundPeriod3Years;

  /// No description provided for @coreFundPeriod5Years.
  ///
  /// In zh, this message translates to:
  /// **'近5年'**
  String get coreFundPeriod5Years;

  /// No description provided for @coreFundPeriodYtd.
  ///
  /// In zh, this message translates to:
  /// **'今年以来'**
  String get coreFundPeriodYtd;

  /// No description provided for @coreFundPeriodSinceInception.
  ///
  /// In zh, this message translates to:
  /// **'成立以来'**
  String get coreFundPeriodSinceInception;

  /// No description provided for @coreHolderScopeMerged.
  ///
  /// In zh, this message translates to:
  /// **'合并份额'**
  String get coreHolderScopeMerged;

  /// No description provided for @coreHolderScopeSeparate.
  ///
  /// In zh, this message translates to:
  /// **'独立份额'**
  String get coreHolderScopeSeparate;

  /// No description provided for @coreHolderScopeDisclosure.
  ///
  /// In zh, this message translates to:
  /// **'披露口径'**
  String get coreHolderScopeDisclosure;

  /// No description provided for @coreFundOfferingActive.
  ///
  /// In zh, this message translates to:
  /// **'当前募集'**
  String get coreFundOfferingActive;

  /// No description provided for @coreFundOfferingUpcoming.
  ///
  /// In zh, this message translates to:
  /// **'即将募集'**
  String get coreFundOfferingUpcoming;

  /// No description provided for @coreFundIncome.
  ///
  /// In zh, this message translates to:
  /// **'收入'**
  String get coreFundIncome;

  /// No description provided for @coreFundIncomeTotal.
  ///
  /// In zh, this message translates to:
  /// **'收入合计'**
  String get coreFundIncomeTotal;

  /// No description provided for @coreFundIncomeInvestment.
  ///
  /// In zh, this message translates to:
  /// **'投资收益'**
  String get coreFundIncomeInvestment;

  /// No description provided for @coreFundIncomeStockInvestment.
  ///
  /// In zh, this message translates to:
  /// **'股票投资收益'**
  String get coreFundIncomeStockInvestment;

  /// No description provided for @coreFundIncomeBondInvestment.
  ///
  /// In zh, this message translates to:
  /// **'债券投资收益'**
  String get coreFundIncomeBondInvestment;

  /// No description provided for @coreFundIncomeFundInvestment.
  ///
  /// In zh, this message translates to:
  /// **'基金投资收益'**
  String get coreFundIncomeFundInvestment;

  /// No description provided for @coreFundIncomeDividend.
  ///
  /// In zh, this message translates to:
  /// **'股利收入'**
  String get coreFundIncomeDividend;

  /// No description provided for @coreFundIncomeInterest.
  ///
  /// In zh, this message translates to:
  /// **'利息收入'**
  String get coreFundIncomeInterest;

  /// No description provided for @coreFundIncomeFairValue.
  ///
  /// In zh, this message translates to:
  /// **'公允价值变动收益'**
  String get coreFundIncomeFairValue;

  /// No description provided for @coreFundIncomeExchange.
  ///
  /// In zh, this message translates to:
  /// **'汇兑收益'**
  String get coreFundIncomeExchange;

  /// No description provided for @coreFundIncomeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他收入'**
  String get coreFundIncomeOther;

  /// No description provided for @coreFundIncomeFee.
  ///
  /// In zh, this message translates to:
  /// **'费用'**
  String get coreFundIncomeFee;

  /// No description provided for @coreFundIncomeTotalFee.
  ///
  /// In zh, this message translates to:
  /// **'费用合计'**
  String get coreFundIncomeTotalFee;

  /// No description provided for @coreFundIncomeManagerReward.
  ///
  /// In zh, this message translates to:
  /// **'管理人报酬'**
  String get coreFundIncomeManagerReward;

  /// No description provided for @coreFundIncomeCustodianFee.
  ///
  /// In zh, this message translates to:
  /// **'托管费'**
  String get coreFundIncomeCustodianFee;

  /// No description provided for @coreFundIncomeTransactionCost.
  ///
  /// In zh, this message translates to:
  /// **'交易成本'**
  String get coreFundIncomeTransactionCost;

  /// No description provided for @coreFundIncomeTaxSurcharge.
  ///
  /// In zh, this message translates to:
  /// **'税费'**
  String get coreFundIncomeTaxSurcharge;

  /// No description provided for @coreFundIncomeProfitTotal.
  ///
  /// In zh, this message translates to:
  /// **'利润总额'**
  String get coreFundIncomeProfitTotal;

  /// No description provided for @coreFundIncomeNetProfit.
  ///
  /// In zh, this message translates to:
  /// **'净利润'**
  String get coreFundIncomeNetProfit;

  /// No description provided for @coreFundBalanceTotalAssets.
  ///
  /// In zh, this message translates to:
  /// **'资产总计'**
  String get coreFundBalanceTotalAssets;

  /// No description provided for @coreFundBalanceBankDeposit.
  ///
  /// In zh, this message translates to:
  /// **'银行存款'**
  String get coreFundBalanceBankDeposit;

  /// No description provided for @coreFundBalanceFundInvestment.
  ///
  /// In zh, this message translates to:
  /// **'基金投资'**
  String get coreFundBalanceFundInvestment;

  /// No description provided for @coreFundBalanceStockInvestment.
  ///
  /// In zh, this message translates to:
  /// **'股票投资'**
  String get coreFundBalanceStockInvestment;

  /// No description provided for @coreFundBalanceBondInvestment.
  ///
  /// In zh, this message translates to:
  /// **'债券投资'**
  String get coreFundBalanceBondInvestment;

  /// No description provided for @coreFundBalanceTransactionalFinancialAssets.
  ///
  /// In zh, this message translates to:
  /// **'交易性金融资产'**
  String get coreFundBalanceTransactionalFinancialAssets;

  /// No description provided for @coreFundBalanceOtherAssets.
  ///
  /// In zh, this message translates to:
  /// **'其他资产'**
  String get coreFundBalanceOtherAssets;

  /// No description provided for @coreFundBalanceTotalLiability.
  ///
  /// In zh, this message translates to:
  /// **'负债合计'**
  String get coreFundBalanceTotalLiability;

  /// No description provided for @coreFundBalanceOtherLiability.
  ///
  /// In zh, this message translates to:
  /// **'其他负债'**
  String get coreFundBalanceOtherLiability;

  /// No description provided for @coreFundBalanceOwnerTotalEquity.
  ///
  /// In zh, this message translates to:
  /// **'所有者权益合计'**
  String get coreFundBalanceOwnerTotalEquity;

  /// No description provided for @coreFundBalanceUndistributedProfit.
  ///
  /// In zh, this message translates to:
  /// **'未分配利润'**
  String get coreFundBalanceUndistributedProfit;

  /// No description provided for @coreFundBalanceLiabilityAndOwnerEquity.
  ///
  /// In zh, this message translates to:
  /// **'负债和所有者权益总计'**
  String get coreFundBalanceLiabilityAndOwnerEquity;

  /// No description provided for @coreQdiiQuotaNazhi100.
  ///
  /// In zh, this message translates to:
  /// **'纳指100'**
  String get coreQdiiQuotaNazhi100;

  /// No description provided for @coreQdiiQuotaMeigukeji.
  ///
  /// In zh, this message translates to:
  /// **'美股科技'**
  String get coreQdiiQuotaMeigukeji;

  /// No description provided for @coreQdiiQuotaBiaopu.
  ///
  /// In zh, this message translates to:
  /// **'标普'**
  String get coreQdiiQuotaBiaopu;

  /// No description provided for @coreQdiiQuotaYatai.
  ///
  /// In zh, this message translates to:
  /// **'亚太'**
  String get coreQdiiQuotaYatai;

  /// No description provided for @coreQdiiQuotaOuzhou.
  ///
  /// In zh, this message translates to:
  /// **'欧洲'**
  String get coreQdiiQuotaOuzhou;

  /// No description provided for @coreQdiiQuotaUncategorized.
  ///
  /// In zh, this message translates to:
  /// **'未分类'**
  String get coreQdiiQuotaUncategorized;

  /// No description provided for @coreQdiiTabHot.
  ///
  /// In zh, this message translates to:
  /// **'热门'**
  String get coreQdiiTabHot;

  /// No description provided for @coreQdiiTabUs.
  ///
  /// In zh, this message translates to:
  /// **'美国'**
  String get coreQdiiTabUs;

  /// No description provided for @coreIndexTypeIndustry.
  ///
  /// In zh, this message translates to:
  /// **'行业'**
  String get coreIndexTypeIndustry;

  /// No description provided for @coreIndexTypeRegion.
  ///
  /// In zh, this message translates to:
  /// **'地域'**
  String get coreIndexTypeRegion;

  /// No description provided for @coreIndexTypeConcept.
  ///
  /// In zh, this message translates to:
  /// **'概念'**
  String get coreIndexTypeConcept;

  /// No description provided for @coreIndexTypeIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数'**
  String get coreIndexTypeIndex;

  /// No description provided for @coreIndexTypeBoard.
  ///
  /// In zh, this message translates to:
  /// **'板块'**
  String get coreIndexTypeBoard;

  /// No description provided for @coreAssetTypeAStock.
  ///
  /// In zh, this message translates to:
  /// **'A股'**
  String get coreAssetTypeAStock;

  /// No description provided for @coreAssetTypeIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数'**
  String get coreAssetTypeIndex;

  /// No description provided for @coreAssetTypeFund.
  ///
  /// In zh, this message translates to:
  /// **'基金'**
  String get coreAssetTypeFund;

  /// No description provided for @coreAssetTypeBond.
  ///
  /// In zh, this message translates to:
  /// **'债券'**
  String get coreAssetTypeBond;

  /// No description provided for @coreAssetTypeFutures.
  ///
  /// In zh, this message translates to:
  /// **'期货'**
  String get coreAssetTypeFutures;

  /// No description provided for @coreAssetTypeOption.
  ///
  /// In zh, this message translates to:
  /// **'期权'**
  String get coreAssetTypeOption;

  /// No description provided for @coreAssetTypeForex.
  ///
  /// In zh, this message translates to:
  /// **'外汇'**
  String get coreAssetTypeForex;

  /// No description provided for @coreAssetTypeOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get coreAssetTypeOther;

  /// No description provided for @coreAssetTypeOtcFund.
  ///
  /// In zh, this message translates to:
  /// **'场外基金'**
  String get coreAssetTypeOtcFund;

  /// No description provided for @coreAssetTypeCommodityIndex.
  ///
  /// In zh, this message translates to:
  /// **'商品指数'**
  String get coreAssetTypeCommodityIndex;

  /// No description provided for @coreKlineIntervalDay.
  ///
  /// In zh, this message translates to:
  /// **'日K'**
  String get coreKlineIntervalDay;

  /// No description provided for @coreKlineIntervalWeek.
  ///
  /// In zh, this message translates to:
  /// **'周K'**
  String get coreKlineIntervalWeek;

  /// No description provided for @coreKlineIntervalMonth.
  ///
  /// In zh, this message translates to:
  /// **'月K'**
  String get coreKlineIntervalMonth;

  /// No description provided for @coreKlineRange1Month.
  ///
  /// In zh, this message translates to:
  /// **'近1月'**
  String get coreKlineRange1Month;

  /// No description provided for @coreKlineRange3Months.
  ///
  /// In zh, this message translates to:
  /// **'近3月'**
  String get coreKlineRange3Months;

  /// No description provided for @coreKlineRange6Months.
  ///
  /// In zh, this message translates to:
  /// **'近半年'**
  String get coreKlineRange6Months;

  /// No description provided for @coreKlineRange1Year.
  ///
  /// In zh, this message translates to:
  /// **'近1年'**
  String get coreKlineRange1Year;

  /// No description provided for @coreKlineRange3Years.
  ///
  /// In zh, this message translates to:
  /// **'近3年'**
  String get coreKlineRange3Years;

  /// No description provided for @coreKlineRange5Years.
  ///
  /// In zh, this message translates to:
  /// **'近5年'**
  String get coreKlineRange5Years;

  /// No description provided for @coreKlineRange10Years.
  ///
  /// In zh, this message translates to:
  /// **'近10年'**
  String get coreKlineRange10Years;

  /// No description provided for @coreAdjustNone.
  ///
  /// In zh, this message translates to:
  /// **'不复权'**
  String get coreAdjustNone;

  /// No description provided for @coreAdjustForward.
  ///
  /// In zh, this message translates to:
  /// **'前复权'**
  String get coreAdjustForward;

  /// No description provided for @coreAdjustBackward.
  ///
  /// In zh, this message translates to:
  /// **'后复权'**
  String get coreAdjustBackward;

  /// No description provided for @coreBoardLevelFirst.
  ///
  /// In zh, this message translates to:
  /// **'首板'**
  String get coreBoardLevelFirst;

  /// No description provided for @coreBoardLevelTwo.
  ///
  /// In zh, this message translates to:
  /// **'二板'**
  String get coreBoardLevelTwo;

  /// No description provided for @coreBoardLevelThree.
  ///
  /// In zh, this message translates to:
  /// **'三板'**
  String get coreBoardLevelThree;

  /// No description provided for @coreBoardLevelFour.
  ///
  /// In zh, this message translates to:
  /// **'四板'**
  String get coreBoardLevelFour;

  /// No description provided for @coreBoardLevelFivePlus.
  ///
  /// In zh, this message translates to:
  /// **'五板+'**
  String get coreBoardLevelFivePlus;

  /// No description provided for @coreHotListPeriodDay.
  ///
  /// In zh, this message translates to:
  /// **'日榜'**
  String get coreHotListPeriodDay;

  /// No description provided for @coreHotListPeriodHour.
  ///
  /// In zh, this message translates to:
  /// **'小时榜'**
  String get coreHotListPeriodHour;

  /// No description provided for @coreAbnMonitorCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前'**
  String get coreAbnMonitorCurrent;

  /// No description provided for @coreAbnMonitorHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史'**
  String get coreAbnMonitorHistory;

  /// No description provided for @coreBacktestRuleRange.
  ///
  /// In zh, this message translates to:
  /// **'{name}：{min} {minOp} 值 {maxOp} {max}'**
  String coreBacktestRuleRange(
    String name,
    String min,
    String minOp,
    String maxOp,
    String max,
  );

  /// No description provided for @coreBacktestRuleMin.
  ///
  /// In zh, this message translates to:
  /// **'{name}：值 {op} {min}'**
  String coreBacktestRuleMin(String name, String op, String min);

  /// No description provided for @coreBacktestRuleMax.
  ///
  /// In zh, this message translates to:
  /// **'{name}：值 {op} {max}'**
  String coreBacktestRuleMax(String name, String op, String max);

  /// No description provided for @coreBacktestRuleAny.
  ///
  /// In zh, this message translates to:
  /// **'{name}：任意值'**
  String coreBacktestRuleAny(String name);

  /// No description provided for @sharedShareStockHeader.
  ///
  /// In zh, this message translates to:
  /// **'股票｜{name}（{code}）'**
  String sharedShareStockHeader(String name, String code);

  /// No description provided for @sharedShareIndexHeader.
  ///
  /// In zh, this message translates to:
  /// **'指数｜{name}（{code}）'**
  String sharedShareIndexHeader(String name, String code);

  /// No description provided for @sharedShareFundHeader.
  ///
  /// In zh, this message translates to:
  /// **'基金｜{name}（{code}）'**
  String sharedShareFundHeader(String name, String code);

  /// No description provided for @sharedShareLatestUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'最新 --'**
  String get sharedShareLatestUnavailable;

  /// No description provided for @sharedShareLatestQuote.
  ///
  /// In zh, this message translates to:
  /// **'最新 {price}  {change}  {pct}'**
  String sharedShareLatestQuote(String price, String change, String pct);

  /// No description provided for @sharedShareDataTime.
  ///
  /// In zh, this message translates to:
  /// **'数据时间 {time}'**
  String sharedShareDataTime(String time);

  /// No description provided for @sharedShareSourceFenmark.
  ///
  /// In zh, this message translates to:
  /// **'来源：Fenmark'**
  String get sharedShareSourceFenmark;

  /// No description provided for @sharedShareUnitNav.
  ///
  /// In zh, this message translates to:
  /// **'单位净值 {nav}'**
  String sharedShareUnitNav(String nav);

  /// No description provided for @sharedShareNavDate.
  ///
  /// In zh, this message translates to:
  /// **'净值日期 {date}'**
  String sharedShareNavDate(String date);

  /// No description provided for @sharedShareNavDateStale.
  ///
  /// In zh, this message translates to:
  /// **'净值日期 {date}（超过 3 个月，仅参考）'**
  String sharedShareNavDateStale(String date);

  /// No description provided for @sharedShareOtcNoRealtime.
  ///
  /// In zh, this message translates to:
  /// **'场外基金无实时行情'**
  String get sharedShareOtcNoRealtime;

  /// No description provided for @sharedShareDataUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'数据暂不可用'**
  String get sharedShareDataUnavailable;

  /// No description provided for @sharedShareDefaultLabel.
  ///
  /// In zh, this message translates to:
  /// **'摘要'**
  String get sharedShareDefaultLabel;

  /// No description provided for @sharedShareTitle.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get sharedShareTitle;

  /// No description provided for @sharedShareCopyLabel.
  ///
  /// In zh, this message translates to:
  /// **'复制{label}'**
  String sharedShareCopyLabel(String label);

  /// No description provided for @sharedSaveScreenshot.
  ///
  /// In zh, this message translates to:
  /// **'保存截图…'**
  String get sharedSaveScreenshot;

  /// No description provided for @sharedShareCopiedNotice.
  ///
  /// In zh, this message translates to:
  /// **'已复制{label}，可粘贴分享'**
  String sharedShareCopiedNotice(String label);

  /// No description provided for @sharedScreenshotSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'截图保存失败，请重试'**
  String get sharedScreenshotSaveFailed;

  /// No description provided for @sharedScreenshotSavedTo.
  ///
  /// In zh, this message translates to:
  /// **'截图已保存到{location}'**
  String sharedScreenshotSavedTo(String location);

  /// No description provided for @sharedGroupNameHint.
  ///
  /// In zh, this message translates to:
  /// **'分组名称'**
  String get sharedGroupNameHint;

  /// No description provided for @sharedCheckApiKey.
  ///
  /// In zh, this message translates to:
  /// **'检查 API Key'**
  String get sharedCheckApiKey;

  /// No description provided for @sharedClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get sharedClear;

  /// No description provided for @sharedTapToLoad.
  ///
  /// In zh, this message translates to:
  /// **'点按加载'**
  String get sharedTapToLoad;

  /// No description provided for @sharedThrottleWebBlocked.
  ///
  /// In zh, this message translates to:
  /// **'网络节流已开启，未加载网页；可在「设置 → 网络节流」关闭'**
  String get sharedThrottleWebBlocked;

  /// No description provided for @sharedAccentBlue.
  ///
  /// In zh, this message translates to:
  /// **'金融蓝'**
  String get sharedAccentBlue;

  /// No description provided for @sharedAccentTeal.
  ///
  /// In zh, this message translates to:
  /// **'深海青'**
  String get sharedAccentTeal;

  /// No description provided for @sharedAccentViolet.
  ///
  /// In zh, this message translates to:
  /// **'稳健紫'**
  String get sharedAccentViolet;

  /// No description provided for @sharedAccentAmber.
  ///
  /// In zh, this message translates to:
  /// **'暖金'**
  String get sharedAccentAmber;

  /// No description provided for @sharedAccentSlate.
  ///
  /// In zh, this message translates to:
  /// **'石墨'**
  String get sharedAccentSlate;

  /// No description provided for @sharedAccentRose.
  ///
  /// In zh, this message translates to:
  /// **'玫红'**
  String get sharedAccentRose;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 Fenmark'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'A 股行情 · 自选股 · K 线，数据来自同花顺金融数据接口'**
  String get onboardingWelcomeSubtitle;

  /// No description provided for @onboardingStep1Title.
  ///
  /// In zh, this message translates to:
  /// **'注册同花顺金融数据平台'**
  String get onboardingStep1Title;

  /// No description provided for @onboardingStep1Description.
  ///
  /// In zh, this message translates to:
  /// **'打开 {url}，使用手机号注册并登录。'**
  String onboardingStep1Description(String url);

  /// No description provided for @onboardingStep2Title.
  ///
  /// In zh, this message translates to:
  /// **'创建应用并获取 API Key'**
  String get onboardingStep2Title;

  /// No description provided for @onboardingStep2Description.
  ///
  /// In zh, this message translates to:
  /// **'在控制台创建应用，进入「API Key」页复制 X-api-key 的完整内容。'**
  String get onboardingStep2Description;

  /// No description provided for @onboardingStep3Title.
  ///
  /// In zh, this message translates to:
  /// **'粘贴到下方并验证'**
  String get onboardingStep3Title;

  /// No description provided for @onboardingStep3Description.
  ///
  /// In zh, this message translates to:
  /// **'Key 只保存在本机加密存储，不会上传到任何第三方服务器。'**
  String get onboardingStep3Description;

  /// No description provided for @onboardingCopyApplyUrl.
  ///
  /// In zh, this message translates to:
  /// **'复制申请地址'**
  String get onboardingCopyApplyUrl;

  /// No description provided for @onboardingKeyEmptyError.
  ///
  /// In zh, this message translates to:
  /// **'请粘贴从控制台复制的 API Key'**
  String get onboardingKeyEmptyError;

  /// No description provided for @onboardingKeyIncompleteError.
  ///
  /// In zh, this message translates to:
  /// **'API Key 不完整（至少 8 位），请回到控制台重新复制完整内容'**
  String get onboardingKeyIncompleteError;

  /// No description provided for @onboardingApplyUrlCopied.
  ///
  /// In zh, this message translates to:
  /// **'申请地址已复制'**
  String get onboardingApplyUrlCopied;

  /// No description provided for @onboardingKeyHint.
  ///
  /// In zh, this message translates to:
  /// **'粘贴 X-api-key 内容'**
  String get onboardingKeyHint;

  /// No description provided for @onboardingVerifyButton.
  ///
  /// In zh, this message translates to:
  /// **'验证并进入'**
  String get onboardingVerifyButton;

  /// No description provided for @onboardingFooterNote.
  ///
  /// In zh, this message translates to:
  /// **'服务端状态码非 0 时会给出中文提示；Key 校验失败将自动清除，不会残留。'**
  String get onboardingFooterNote;

  /// No description provided for @stockQuoteLoadingRetry.
  ///
  /// In zh, this message translates to:
  /// **'行情加载中，请稍后重试'**
  String get stockQuoteLoadingRetry;

  /// No description provided for @stockShareLabel.
  ///
  /// In zh, this message translates to:
  /// **'行情摘要'**
  String get stockShareLabel;

  /// No description provided for @stockShare.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get stockShare;

  /// No description provided for @stockTabQuote.
  ///
  /// In zh, this message translates to:
  /// **'行情'**
  String get stockTabQuote;

  /// No description provided for @stockTabNews.
  ///
  /// In zh, this message translates to:
  /// **'资讯'**
  String get stockTabNews;

  /// No description provided for @stockTabFundamentals.
  ///
  /// In zh, this message translates to:
  /// **'基本面'**
  String get stockTabFundamentals;

  /// No description provided for @stockInstrumentNameMissing.
  ///
  /// In zh, this message translates to:
  /// **'未匹配到名称，可能是代码有误，或搜索接口暂时不可用。'**
  String get stockInstrumentNameMissing;

  /// No description provided for @stockNewsNoticeDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'公告与新闻来自公开接口；解读仅供参考。'**
  String get stockNewsNoticeDisclaimer;

  /// No description provided for @stockValuationUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'估值数据暂不可用，稍后下拉刷新重试。'**
  String get stockValuationUnavailable;

  /// No description provided for @stockFundamentalsDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'概览与财务数据来自公开接口；缺失项显示「--」，不代表为 0。'**
  String get stockFundamentalsDisclaimer;

  /// No description provided for @stockAShareFallback.
  ///
  /// In zh, this message translates to:
  /// **'A 股'**
  String get stockAShareFallback;

  /// No description provided for @stockProfileTitle.
  ///
  /// In zh, this message translates to:
  /// **'公司概览'**
  String get stockProfileTitle;

  /// No description provided for @stockFieldName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get stockFieldName;

  /// No description provided for @stockFieldCode.
  ///
  /// In zh, this message translates to:
  /// **'代码'**
  String get stockFieldCode;

  /// No description provided for @stockFieldExchange.
  ///
  /// In zh, this message translates to:
  /// **'交易所'**
  String get stockFieldExchange;

  /// No description provided for @stockFieldType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get stockFieldType;

  /// No description provided for @stockFieldCurrency.
  ///
  /// In zh, this message translates to:
  /// **'币种'**
  String get stockFieldCurrency;

  /// No description provided for @stockFieldListDate.
  ///
  /// In zh, this message translates to:
  /// **'上市日期'**
  String get stockFieldListDate;

  /// No description provided for @stockIndexClosedNote.
  ///
  /// In zh, this message translates to:
  /// **'休市 · 指数行情为最近交易日收盘'**
  String get stockIndexClosedNote;

  /// No description provided for @stockIndexDelayedNote.
  ///
  /// In zh, this message translates to:
  /// **'最近交易日收盘 · 指数行情可能延迟 1 个交易日'**
  String get stockIndexDelayedNote;

  /// No description provided for @stockOrderBookTitle.
  ///
  /// In zh, this message translates to:
  /// **'盘口'**
  String get stockOrderBookTitle;

  /// No description provided for @stockOpen.
  ///
  /// In zh, this message translates to:
  /// **'今开'**
  String get stockOpen;

  /// No description provided for @stockHigh.
  ///
  /// In zh, this message translates to:
  /// **'最高'**
  String get stockHigh;

  /// No description provided for @stockLow.
  ///
  /// In zh, this message translates to:
  /// **'最低'**
  String get stockLow;

  /// No description provided for @stockPrevClose.
  ///
  /// In zh, this message translates to:
  /// **'昨收'**
  String get stockPrevClose;

  /// No description provided for @stockVolume.
  ///
  /// In zh, this message translates to:
  /// **'成交量'**
  String get stockVolume;

  /// No description provided for @stockTurnover.
  ///
  /// In zh, this message translates to:
  /// **'成交额'**
  String get stockTurnover;

  /// No description provided for @stockSectorLinksTitle.
  ///
  /// In zh, this message translates to:
  /// **'所属板块'**
  String get stockSectorLinksTitle;

  /// No description provided for @stockSectorLinksNote.
  ///
  /// In zh, this message translates to:
  /// **'点击查看对应指数行情；数据来自同花顺指数成分接口。'**
  String get stockSectorLinksNote;

  /// No description provided for @stockValuationTitle.
  ///
  /// In zh, this message translates to:
  /// **'估值'**
  String get stockValuationTitle;

  /// No description provided for @stockPeTtm.
  ///
  /// In zh, this message translates to:
  /// **'市盈率(TTM)'**
  String get stockPeTtm;

  /// No description provided for @stockPeMrq.
  ///
  /// In zh, this message translates to:
  /// **'市盈率(MRQ)'**
  String get stockPeMrq;

  /// No description provided for @stockPbMrq.
  ///
  /// In zh, this message translates to:
  /// **'市净率(MRQ)'**
  String get stockPbMrq;

  /// No description provided for @stockPsTtm.
  ///
  /// In zh, this message translates to:
  /// **'市销率(TTM)'**
  String get stockPsTtm;

  /// No description provided for @stockPcfTtm.
  ///
  /// In zh, this message translates to:
  /// **'市现率(TTM)'**
  String get stockPcfTtm;

  /// No description provided for @stockConstituentsTitle.
  ///
  /// In zh, this message translates to:
  /// **'成分股'**
  String get stockConstituentsTitle;

  /// No description provided for @stockConstituentsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在获取成分股…'**
  String get stockConstituentsLoading;

  /// No description provided for @stockConstituentsLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'成分股暂时获取失败，可稍后重试'**
  String get stockConstituentsLoadFailed;

  /// No description provided for @stockConstituentsSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 只成分股，点击查看并搜索'**
  String stockConstituentsSummary(int count);

  /// No description provided for @stockFinancialsTitle.
  ///
  /// In zh, this message translates to:
  /// **'财务指标'**
  String get stockFinancialsTitle;

  /// No description provided for @stockFinancialsTitleWithReport.
  ///
  /// In zh, this message translates to:
  /// **'财务指标 · {report}'**
  String stockFinancialsTitleWithReport(String report);

  /// No description provided for @stockFinancialsFullReport.
  ///
  /// In zh, this message translates to:
  /// **'查看完整报表'**
  String get stockFinancialsFullReport;

  /// No description provided for @stockFinGroupGrowth.
  ///
  /// In zh, this message translates to:
  /// **'成长性'**
  String get stockFinGroupGrowth;

  /// No description provided for @stockFinGroupProfitability.
  ///
  /// In zh, this message translates to:
  /// **'盈利能力'**
  String get stockFinGroupProfitability;

  /// No description provided for @stockFinGroupSolvency.
  ///
  /// In zh, this message translates to:
  /// **'偿债能力'**
  String get stockFinGroupSolvency;

  /// No description provided for @stockFinGroupOperation.
  ///
  /// In zh, this message translates to:
  /// **'营运能力'**
  String get stockFinGroupOperation;

  /// No description provided for @stockFinGroupCashFlow.
  ///
  /// In zh, this message translates to:
  /// **'现金流'**
  String get stockFinGroupCashFlow;

  /// No description provided for @stockFinRevenueYoy.
  ///
  /// In zh, this message translates to:
  /// **'营收同比'**
  String get stockFinRevenueYoy;

  /// No description provided for @stockFinOperatingProfitYoy.
  ///
  /// In zh, this message translates to:
  /// **'营业利润同比'**
  String get stockFinOperatingProfitYoy;

  /// No description provided for @stockFinTotalAssetsGrowth.
  ///
  /// In zh, this message translates to:
  /// **'总资产增速'**
  String get stockFinTotalAssetsGrowth;

  /// No description provided for @stockFinParentNetProfitYoy.
  ///
  /// In zh, this message translates to:
  /// **'归母净利同比'**
  String get stockFinParentNetProfitYoy;

  /// No description provided for @stockFinTotalAssetsNetMargin.
  ///
  /// In zh, this message translates to:
  /// **'总资产净利率'**
  String get stockFinTotalAssetsNetMargin;

  /// No description provided for @stockFinDeductedWeightedRoe.
  ///
  /// In zh, this message translates to:
  /// **'扣非加权 ROE'**
  String get stockFinDeductedWeightedRoe;

  /// No description provided for @stockFinGrossMargin.
  ///
  /// In zh, this message translates to:
  /// **'毛利率'**
  String get stockFinGrossMargin;

  /// No description provided for @stockFinNetMargin.
  ///
  /// In zh, this message translates to:
  /// **'净利率'**
  String get stockFinNetMargin;

  /// No description provided for @stockFinWeightedRoe.
  ///
  /// In zh, this message translates to:
  /// **'加权 ROE'**
  String get stockFinWeightedRoe;

  /// No description provided for @stockFinCurrentRatio.
  ///
  /// In zh, this message translates to:
  /// **'流动比率'**
  String get stockFinCurrentRatio;

  /// No description provided for @stockFinCashRatio.
  ///
  /// In zh, this message translates to:
  /// **'现金比率'**
  String get stockFinCashRatio;

  /// No description provided for @stockFinQuickRatio.
  ///
  /// In zh, this message translates to:
  /// **'速动比率'**
  String get stockFinQuickRatio;

  /// No description provided for @stockFinInterestCoverage.
  ///
  /// In zh, this message translates to:
  /// **'已获利息倍数'**
  String get stockFinInterestCoverage;

  /// No description provided for @stockFinDebtRatio.
  ///
  /// In zh, this message translates to:
  /// **'资产负债率'**
  String get stockFinDebtRatio;

  /// No description provided for @stockFinTotalAssetsTurnover.
  ///
  /// In zh, this message translates to:
  /// **'总资产周转率'**
  String get stockFinTotalAssetsTurnover;

  /// No description provided for @stockFinInventoryTurnover.
  ///
  /// In zh, this message translates to:
  /// **'存货周转率'**
  String get stockFinInventoryTurnover;

  /// No description provided for @stockFinLongTermDebtEquity.
  ///
  /// In zh, this message translates to:
  /// **'长期负债权益比'**
  String get stockFinLongTermDebtEquity;

  /// No description provided for @stockFinCurrentAssetsTurnover.
  ///
  /// In zh, this message translates to:
  /// **'流动资产周转率'**
  String get stockFinCurrentAssetsTurnover;

  /// No description provided for @stockFinReceivablesTurnover.
  ///
  /// In zh, this message translates to:
  /// **'应收账款周转率'**
  String get stockFinReceivablesTurnover;

  /// No description provided for @stockFinNetProfitCashContent.
  ///
  /// In zh, this message translates to:
  /// **'净利润现金含量'**
  String get stockFinNetProfitCashContent;

  /// No description provided for @stockFinCashOperatingIndex.
  ///
  /// In zh, this message translates to:
  /// **'现金营运指数'**
  String get stockFinCashOperatingIndex;

  /// No description provided for @stockFinOcfToRevenue.
  ///
  /// In zh, this message translates to:
  /// **'经营现金流/营收'**
  String get stockFinOcfToRevenue;

  /// No description provided for @stockFinCashMeetsInvestment.
  ///
  /// In zh, this message translates to:
  /// **'现金满足投资比'**
  String get stockFinCashMeetsInvestment;

  /// No description provided for @stockKlineChartTitle.
  ///
  /// In zh, this message translates to:
  /// **'K 线图'**
  String get stockKlineChartTitle;

  /// No description provided for @stockKlineBarCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 根'**
  String stockKlineBarCount(int count);

  /// No description provided for @stockKlineFullscreenTooltip.
  ///
  /// In zh, this message translates to:
  /// **'全屏分析'**
  String get stockKlineFullscreenTooltip;

  /// No description provided for @stockKlinePeriodRange.
  ///
  /// In zh, this message translates to:
  /// **'周期范围'**
  String get stockKlinePeriodRange;

  /// No description provided for @stockKlineViewMode.
  ///
  /// In zh, this message translates to:
  /// **'图形'**
  String get stockKlineViewMode;

  /// No description provided for @stockKlineIndicator.
  ///
  /// In zh, this message translates to:
  /// **'指标'**
  String get stockKlineIndicator;

  /// No description provided for @stockPleaseRetryLater.
  ///
  /// In zh, this message translates to:
  /// **'请稍后重试'**
  String get stockPleaseRetryLater;

  /// No description provided for @stockKlineLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'K 线加载失败'**
  String get stockKlineLoadFailed;

  /// No description provided for @stockKlineNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无 K 线数据'**
  String get stockKlineNoData;

  /// No description provided for @stockKlineNoDataInRange.
  ///
  /// In zh, this message translates to:
  /// **'{range}内没有可用行情'**
  String stockKlineNoDataInRange(String range);

  /// No description provided for @stockKlineViewCandle.
  ///
  /// In zh, this message translates to:
  /// **'蜡烛图'**
  String get stockKlineViewCandle;

  /// No description provided for @stockKlineViewCompare.
  ///
  /// In zh, this message translates to:
  /// **'趋势图'**
  String get stockKlineViewCompare;

  /// No description provided for @stockKlineFreeZoom.
  ///
  /// In zh, this message translates to:
  /// **'自由缩放'**
  String get stockKlineFreeZoom;

  /// No description provided for @stockKlineAdjust.
  ///
  /// In zh, this message translates to:
  /// **'复权'**
  String get stockKlineAdjust;

  /// No description provided for @stockKlineInterval.
  ///
  /// In zh, this message translates to:
  /// **'周期'**
  String get stockKlineInterval;

  /// No description provided for @stockKlineRange.
  ///
  /// In zh, this message translates to:
  /// **'周期范围'**
  String get stockKlineRange;

  /// No description provided for @stockKlineRangeShort.
  ///
  /// In zh, this message translates to:
  /// **'范围'**
  String get stockKlineRangeShort;

  /// No description provided for @stockKlineSubchart.
  ///
  /// In zh, this message translates to:
  /// **'副图'**
  String get stockKlineSubchart;

  /// No description provided for @stockKlineMovingAverage.
  ///
  /// In zh, this message translates to:
  /// **'均线'**
  String get stockKlineMovingAverage;

  /// No description provided for @stockKlineMacd.
  ///
  /// In zh, this message translates to:
  /// **'MACD'**
  String get stockKlineMacd;

  /// No description provided for @stockKlineCurrentOptionHint.
  ///
  /// In zh, this message translates to:
  /// **'当前选项高亮显示'**
  String get stockKlineCurrentOptionHint;

  /// No description provided for @stockExitFullscreen.
  ///
  /// In zh, this message translates to:
  /// **'退出全屏'**
  String get stockExitFullscreen;

  /// No description provided for @stockKlineConfigTitle.
  ///
  /// In zh, this message translates to:
  /// **'配置'**
  String get stockKlineConfigTitle;

  /// No description provided for @stockCompareBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'对比基准'**
  String get stockCompareBenchmark;

  /// No description provided for @stockCompareBenchmarkTitle.
  ///
  /// In zh, this message translates to:
  /// **'对比基准'**
  String get stockCompareBenchmarkTitle;

  /// No description provided for @stockCompareBenchmarkSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'最多选 {max} 个；不选则只显示个股走势。选择会全局保存。'**
  String stockCompareBenchmarkSubtitle(int max);

  /// No description provided for @stockCompareBenchmarkLimit.
  ///
  /// In zh, this message translates to:
  /// **'已达上限，取消一个后再添加。'**
  String get stockCompareBenchmarkLimit;

  /// No description provided for @stockClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get stockClear;

  /// No description provided for @stockSaving.
  ///
  /// In zh, this message translates to:
  /// **'保存中…'**
  String get stockSaving;

  /// No description provided for @stockBenchmarkSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get stockBenchmarkSaveFailed;

  /// No description provided for @stockCompareLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'对比指数加载失败'**
  String get stockCompareLoadFailed;

  /// No description provided for @stockCompareRetryHint.
  ///
  /// In zh, this message translates to:
  /// **'可切回单图或稍后重试'**
  String get stockCompareRetryHint;

  /// No description provided for @stockCompareNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无对比数据'**
  String get stockCompareNoData;

  /// No description provided for @stockCompareNoDataMessage.
  ///
  /// In zh, this message translates to:
  /// **'窗口内没有可用行情'**
  String get stockCompareNoDataMessage;

  /// No description provided for @stockCompareMoreCount.
  ///
  /// In zh, this message translates to:
  /// **'+{count} 条'**
  String stockCompareMoreCount(int count);

  /// No description provided for @stockCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get stockCollapse;

  /// No description provided for @stockCompareSemantics.
  ///
  /// In zh, this message translates to:
  /// **'对比走势图，{lines} 条序列，可见 {visible} 根 K 线'**
  String stockCompareSemantics(int lines, int visible);

  /// No description provided for @stockBenchmarkCsi300.
  ///
  /// In zh, this message translates to:
  /// **'沪深300'**
  String get stockBenchmarkCsi300;

  /// No description provided for @stockBenchmarkSseComposite.
  ///
  /// In zh, this message translates to:
  /// **'上证指数'**
  String get stockBenchmarkSseComposite;

  /// No description provided for @stockBenchmarkSzseComponent.
  ///
  /// In zh, this message translates to:
  /// **'深证成指'**
  String get stockBenchmarkSzseComponent;

  /// No description provided for @stockBenchmarkChiNext.
  ///
  /// In zh, this message translates to:
  /// **'创业板指'**
  String get stockBenchmarkChiNext;

  /// No description provided for @stockBenchmarkStar50.
  ///
  /// In zh, this message translates to:
  /// **'科创50'**
  String get stockBenchmarkStar50;

  /// No description provided for @stockBenchmarkCsi500.
  ///
  /// In zh, this message translates to:
  /// **'中证500'**
  String get stockBenchmarkCsi500;

  /// No description provided for @stockBenchmarkCsi1000.
  ///
  /// In zh, this message translates to:
  /// **'中证1000'**
  String get stockBenchmarkCsi1000;

  /// No description provided for @stockBenchmarkSse50.
  ///
  /// In zh, this message translates to:
  /// **'上证50'**
  String get stockBenchmarkSse50;

  /// No description provided for @stockAdjustDividendPerShare.
  ///
  /// In zh, this message translates to:
  /// **'每股派息 {price} 元'**
  String stockAdjustDividendPerShare(String price);

  /// No description provided for @stockAdjustBonusPerShare.
  ///
  /// In zh, this message translates to:
  /// **'每股送转 {price} 股'**
  String stockAdjustBonusPerShare(String price);

  /// No description provided for @stockAdjustEventLabel.
  ///
  /// In zh, this message translates to:
  /// **'除权除息'**
  String get stockAdjustEventLabel;

  /// No description provided for @stockListSeparator.
  ///
  /// In zh, this message translates to:
  /// **'，'**
  String get stockListSeparator;

  /// No description provided for @stockSemicolonSeparator.
  ///
  /// In zh, this message translates to:
  /// **'；'**
  String get stockSemicolonSeparator;

  /// No description provided for @stockTooltipChange.
  ///
  /// In zh, this message translates to:
  /// **'  涨跌 {pct}'**
  String stockTooltipChange(String pct);

  /// No description provided for @stockTooltipVolume.
  ///
  /// In zh, this message translates to:
  /// **'  量 {volume}'**
  String stockTooltipVolume(String volume);

  /// No description provided for @stockTooltipAmount.
  ///
  /// In zh, this message translates to:
  /// **'  额 {amount}'**
  String stockTooltipAmount(String amount);

  /// No description provided for @stockTooltipAdjustEvents.
  ///
  /// In zh, this message translates to:
  /// **'\n除权除息：{text}'**
  String stockTooltipAdjustEvents(String text);

  /// No description provided for @stockTooltipOhlc.
  ///
  /// In zh, this message translates to:
  /// **'开 {open}  高 {high}\n低 {low}  收 {close}\n'**
  String stockTooltipOhlc(String open, String high, String low, String close);

  /// No description provided for @stockKlineSemanticsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'K 线图，暂无数据'**
  String get stockKlineSemanticsEmpty;

  /// No description provided for @stockKlineSemantics.
  ///
  /// In zh, this message translates to:
  /// **'K 线图，共 {count} 根，最新收盘 {close}'**
  String stockKlineSemantics(int count, String close);

  /// No description provided for @stockKlineSemanticsEvents.
  ///
  /// In zh, this message translates to:
  /// **'{base}，含 {count} 个除权除息日'**
  String stockKlineSemanticsEvents(String base, int count);

  /// No description provided for @stockKlineSemanticsIndicators.
  ///
  /// In zh, this message translates to:
  /// **'{base}；主图 {overlay}，副图 {panes}'**
  String stockKlineSemanticsIndicators(
    String base,
    String overlay,
    String panes,
  );

  /// No description provided for @stockKlineExMarker.
  ///
  /// In zh, this message translates to:
  /// **'除'**
  String get stockKlineExMarker;

  /// No description provided for @stockStatRangeChange.
  ///
  /// In zh, this message translates to:
  /// **'区间涨跌'**
  String get stockStatRangeChange;

  /// No description provided for @stockStatAmplitude.
  ///
  /// In zh, this message translates to:
  /// **'振幅'**
  String get stockStatAmplitude;

  /// No description provided for @stockStatBarCount.
  ///
  /// In zh, this message translates to:
  /// **'根数'**
  String get stockStatBarCount;

  /// No description provided for @stockWeeklyOverviewSemantics.
  ///
  /// In zh, this message translates to:
  /// **'周线概览，共 {count} 周，点选或拖动定位主图窗口'**
  String stockWeeklyOverviewSemantics(int count);

  /// No description provided for @stockIndicatorMaInteger.
  ///
  /// In zh, this message translates to:
  /// **'MA 周期必须是整数'**
  String get stockIndicatorMaInteger;

  /// No description provided for @stockIndicatorMaDuplicate.
  ///
  /// In zh, this message translates to:
  /// **'MA 周期不能重复'**
  String get stockIndicatorMaDuplicate;

  /// No description provided for @stockIndicatorMaRequired.
  ///
  /// In zh, this message translates to:
  /// **'至少保留一条 MA 周期'**
  String get stockIndicatorMaRequired;

  /// No description provided for @stockIndicatorMacdInteger.
  ///
  /// In zh, this message translates to:
  /// **'MACD 参数必须是整数'**
  String get stockIndicatorMacdInteger;

  /// No description provided for @stockIndicatorRangeInvalid.
  ///
  /// In zh, this message translates to:
  /// **'范围：MA 2–250；MACD 快线 2–100、慢线需大于快线且 ≤200、信号 1–100'**
  String get stockIndicatorRangeInvalid;

  /// No description provided for @stockSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存失败，请重试'**
  String get stockSaveFailed;

  /// No description provided for @stockIndicatorSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'指标参数'**
  String get stockIndicatorSheetTitle;

  /// No description provided for @stockIndicatorSheetSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'全局生效：保存后详情页与全屏 K 线共用；留空的 MA 槽位不显示。'**
  String get stockIndicatorSheetSubtitle;

  /// No description provided for @stockIndicatorMaLabel.
  ///
  /// In zh, this message translates to:
  /// **'均线周期（MA）'**
  String get stockIndicatorMaLabel;

  /// No description provided for @stockIndicatorMacdLabel.
  ///
  /// In zh, this message translates to:
  /// **'MACD 参数'**
  String get stockIndicatorMacdLabel;

  /// No description provided for @stockIndicatorMacdFast.
  ///
  /// In zh, this message translates to:
  /// **'快线'**
  String get stockIndicatorMacdFast;

  /// No description provided for @stockIndicatorMacdSlow.
  ///
  /// In zh, this message translates to:
  /// **'慢线'**
  String get stockIndicatorMacdSlow;

  /// No description provided for @stockIndicatorMacdSignal.
  ///
  /// In zh, this message translates to:
  /// **'信号'**
  String get stockIndicatorMacdSignal;

  /// No description provided for @stockIndicatorRestoreDefaults.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get stockIndicatorRestoreDefaults;

  /// No description provided for @stockIndicatorMainOverlay.
  ///
  /// In zh, this message translates to:
  /// **'主图指标'**
  String get stockIndicatorMainOverlay;

  /// No description provided for @stockIndicatorSubPanes.
  ///
  /// In zh, this message translates to:
  /// **'副图指标'**
  String get stockIndicatorSubPanes;

  /// No description provided for @stockIndicatorAdd.
  ///
  /// In zh, this message translates to:
  /// **'指标'**
  String get stockIndicatorAdd;

  /// No description provided for @stockIndicatorManageTitle.
  ///
  /// In zh, this message translates to:
  /// **'指标管理'**
  String get stockIndicatorManageTitle;

  /// No description provided for @stockIndicatorNone.
  ///
  /// In zh, this message translates to:
  /// **'无'**
  String get stockIndicatorNone;

  /// No description provided for @stockIndicatorOverlayHint.
  ///
  /// In zh, this message translates to:
  /// **'同一时间只显示一个主图叠加指标'**
  String get stockIndicatorOverlayHint;

  /// No description provided for @stockIndicatorPanesHint.
  ///
  /// In zh, this message translates to:
  /// **'最多同时显示 2 个，按选择顺序从上到下排列'**
  String get stockIndicatorPanesHint;

  /// No description provided for @stockIndicatorManageSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'主图选一个；副图最多选两个。修改立即生效。'**
  String get stockIndicatorManageSubtitle;

  /// No description provided for @stockIndicatorNameMa.
  ///
  /// In zh, this message translates to:
  /// **'MA'**
  String get stockIndicatorNameMa;

  /// No description provided for @stockIndicatorNameEma.
  ///
  /// In zh, this message translates to:
  /// **'EMA'**
  String get stockIndicatorNameEma;

  /// No description provided for @stockIndicatorNameBoll.
  ///
  /// In zh, this message translates to:
  /// **'BOLL'**
  String get stockIndicatorNameBoll;

  /// No description provided for @stockIndicatorNameMacd.
  ///
  /// In zh, this message translates to:
  /// **'MACD'**
  String get stockIndicatorNameMacd;

  /// No description provided for @stockIndicatorNameKdj.
  ///
  /// In zh, this message translates to:
  /// **'KDJ'**
  String get stockIndicatorNameKdj;

  /// No description provided for @stockIndicatorNameRsi.
  ///
  /// In zh, this message translates to:
  /// **'RSI'**
  String get stockIndicatorNameRsi;

  /// No description provided for @stockIndicatorNameWr.
  ///
  /// In zh, this message translates to:
  /// **'WR'**
  String get stockIndicatorNameWr;

  /// No description provided for @stockIndicatorNameAtr.
  ///
  /// In zh, this message translates to:
  /// **'ATR'**
  String get stockIndicatorNameAtr;

  /// No description provided for @stockIndicatorNameObv.
  ///
  /// In zh, this message translates to:
  /// **'OBV'**
  String get stockIndicatorNameObv;

  /// No description provided for @stockIndicatorNameDmi.
  ///
  /// In zh, this message translates to:
  /// **'DMI'**
  String get stockIndicatorNameDmi;

  /// No description provided for @stockIndicatorNameCci.
  ///
  /// In zh, this message translates to:
  /// **'CCI'**
  String get stockIndicatorNameCci;

  /// No description provided for @stockIndicatorNameBias.
  ///
  /// In zh, this message translates to:
  /// **'BIAS'**
  String get stockIndicatorNameBias;

  /// No description provided for @stockIndicatorNameRoc.
  ///
  /// In zh, this message translates to:
  /// **'ROC'**
  String get stockIndicatorNameRoc;

  /// No description provided for @stockIndicatorNameTrix.
  ///
  /// In zh, this message translates to:
  /// **'TRIX'**
  String get stockIndicatorNameTrix;

  /// No description provided for @stockIndicatorNamePsy.
  ///
  /// In zh, this message translates to:
  /// **'PSY'**
  String get stockIndicatorNamePsy;

  /// No description provided for @stockIndicatorDescMa.
  ///
  /// In zh, this message translates to:
  /// **'简单移动平均线，显示所选周期的平均价格。'**
  String get stockIndicatorDescMa;

  /// No description provided for @stockIndicatorDescEma.
  ///
  /// In zh, this message translates to:
  /// **'指数移动平均线，近期价格的权重更高。'**
  String get stockIndicatorDescEma;

  /// No description provided for @stockIndicatorDescBoll.
  ///
  /// In zh, this message translates to:
  /// **'布林带，以移动平均线为中轨，上下轨为加减若干倍标准差。'**
  String get stockIndicatorDescBoll;

  /// No description provided for @stockIndicatorDescVol.
  ///
  /// In zh, this message translates to:
  /// **'成交量，以柱状图展示每个周期的成交量，并可用均线观察量能变化。'**
  String get stockIndicatorDescVol;

  /// No description provided for @stockIndicatorDescMacd.
  ///
  /// In zh, this message translates to:
  /// **'指数平滑异同移动平均线，比较快线 DIF 与信号线 DEA 来判断动能。'**
  String get stockIndicatorDescMacd;

  /// No description provided for @stockIndicatorDescKdj.
  ///
  /// In zh, this message translates to:
  /// **'随机指标，根据收盘价在 N 日高低区间中的位置判断超买超卖。'**
  String get stockIndicatorDescKdj;

  /// No description provided for @stockIndicatorDescRsi.
  ///
  /// In zh, this message translates to:
  /// **'相对强弱指标，衡量所选周期内上涨与下跌力量的对比。'**
  String get stockIndicatorDescRsi;

  /// No description provided for @stockIndicatorDescWr.
  ///
  /// In zh, this message translates to:
  /// **'威廉指标，衡量收盘价在 N 日高低区间中的位置，数值越小越接近高位。'**
  String get stockIndicatorDescWr;

  /// No description provided for @stockIndicatorDescAtr.
  ///
  /// In zh, this message translates to:
  /// **'真实波幅均值，衡量价格的平均波动幅度。'**
  String get stockIndicatorDescAtr;

  /// No description provided for @stockIndicatorDescObv.
  ///
  /// In zh, this message translates to:
  /// **'能量潮，按收盘涨跌方向累计成交量，并以均线观察趋势。'**
  String get stockIndicatorDescObv;

  /// No description provided for @stockIndicatorDescDmi.
  ///
  /// In zh, this message translates to:
  /// **'动向指标，通过 PDI、MDI 与 ADX 观察趋势方向和强度。'**
  String get stockIndicatorDescDmi;

  /// No description provided for @stockIndicatorDescCci.
  ///
  /// In zh, this message translates to:
  /// **'顺势指标，衡量价格偏离统计平均值的程度。'**
  String get stockIndicatorDescCci;

  /// No description provided for @stockIndicatorDescBias.
  ///
  /// In zh, this message translates to:
  /// **'乖离率，衡量收盘价偏离移动平均线的百分比。'**
  String get stockIndicatorDescBias;

  /// No description provided for @stockIndicatorDescRoc.
  ///
  /// In zh, this message translates to:
  /// **'变动率，衡量价格相对若干周期前的涨跌百分比，并附均线。'**
  String get stockIndicatorDescRoc;

  /// No description provided for @stockIndicatorDescTrix.
  ///
  /// In zh, this message translates to:
  /// **'三重指数平滑均线的变动率，用于观察过滤短期波动后的趋势。'**
  String get stockIndicatorDescTrix;

  /// No description provided for @stockIndicatorDescPsy.
  ///
  /// In zh, this message translates to:
  /// **'心理线，统计所选周期内上涨天数所占的比例。'**
  String get stockIndicatorDescPsy;

  /// No description provided for @stockIndicatorInsufficientBars.
  ///
  /// In zh, this message translates to:
  /// **'需至少 {count} 根'**
  String stockIndicatorInsufficientBars(int count);

  /// No description provided for @stockIndicatorNoValidData.
  ///
  /// In zh, this message translates to:
  /// **'暂无可计算数据'**
  String get stockIndicatorNoValidData;

  /// No description provided for @stockIndicatorInvalidRow.
  ///
  /// In zh, this message translates to:
  /// **'参数不合法，请检查范围'**
  String get stockIndicatorInvalidRow;

  /// No description provided for @stockIndicatorParamPeriods.
  ///
  /// In zh, this message translates to:
  /// **'周期（逗号分隔）'**
  String get stockIndicatorParamPeriods;

  /// No description provided for @stockIndicatorParamN.
  ///
  /// In zh, this message translates to:
  /// **'N'**
  String get stockIndicatorParamN;

  /// No description provided for @stockIndicatorParamM.
  ///
  /// In zh, this message translates to:
  /// **'M'**
  String get stockIndicatorParamM;

  /// No description provided for @stockIndicatorParamK.
  ///
  /// In zh, this message translates to:
  /// **'K 平滑'**
  String get stockIndicatorParamK;

  /// No description provided for @stockIndicatorParamD.
  ///
  /// In zh, this message translates to:
  /// **'D 平滑'**
  String get stockIndicatorParamD;

  /// No description provided for @stockIndicatorParamFast.
  ///
  /// In zh, this message translates to:
  /// **'快线'**
  String get stockIndicatorParamFast;

  /// No description provided for @stockIndicatorParamSlow.
  ///
  /// In zh, this message translates to:
  /// **'慢线'**
  String get stockIndicatorParamSlow;

  /// No description provided for @stockIndicatorParamSignal.
  ///
  /// In zh, this message translates to:
  /// **'信号'**
  String get stockIndicatorParamSignal;

  /// No description provided for @stockIndicatorParamPeriod.
  ///
  /// In zh, this message translates to:
  /// **'周期'**
  String get stockIndicatorParamPeriod;

  /// No description provided for @stockIndicatorParamMaPeriod.
  ///
  /// In zh, this message translates to:
  /// **'MA 周期'**
  String get stockIndicatorParamMaPeriod;

  /// No description provided for @stockIndicatorParamMultiplier.
  ///
  /// In zh, this message translates to:
  /// **'标准差倍数'**
  String get stockIndicatorParamMultiplier;

  /// No description provided for @stockIndicatorParamsHint.
  ///
  /// In zh, this message translates to:
  /// **'多个周期用逗号分隔（2–250）'**
  String get stockIndicatorParamsHint;

  /// No description provided for @stockIndicatorParamsTitle.
  ///
  /// In zh, this message translates to:
  /// **'参数'**
  String get stockIndicatorParamsTitle;

  /// No description provided for @stockIndicatorPaneLimit.
  ///
  /// In zh, this message translates to:
  /// **'副图最多同时显示 2 个'**
  String get stockIndicatorPaneLimit;

  /// No description provided for @stockRecentDataTitle.
  ///
  /// In zh, this message translates to:
  /// **'近期数据'**
  String get stockRecentDataTitle;

  /// No description provided for @stockDailyKlineLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'日K加载失败'**
  String get stockDailyKlineLoadFailed;

  /// No description provided for @stockDailyKlineNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无日K数据'**
  String get stockDailyKlineNoData;

  /// No description provided for @stockDailyKlineNoDataMessage.
  ///
  /// In zh, this message translates to:
  /// **'该区间没有可用的历史行情'**
  String get stockDailyKlineNoDataMessage;

  /// No description provided for @stockColDate.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get stockColDate;

  /// No description provided for @stockColClose.
  ///
  /// In zh, this message translates to:
  /// **'收盘'**
  String get stockColClose;

  /// No description provided for @stockColChange.
  ///
  /// In zh, this message translates to:
  /// **'涨跌'**
  String get stockColChange;

  /// No description provided for @stockDailyLoadFailedRetry.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，点此重试'**
  String get stockDailyLoadFailedRetry;

  /// No description provided for @stockDailyReachedEarliest.
  ///
  /// In zh, this message translates to:
  /// **'已经到最早一根日 K 了'**
  String get stockDailyReachedEarliest;

  /// No description provided for @stockDailyPullForEarlier.
  ///
  /// In zh, this message translates to:
  /// **'继续下拉加载更早'**
  String get stockDailyPullForEarlier;

  /// No description provided for @stockAdjustmentEventsTitle.
  ///
  /// In zh, this message translates to:
  /// **'复权事件（共 {count} 次）'**
  String stockAdjustmentEventsTitle(int count);

  /// No description provided for @stockDividendBonusLine.
  ///
  /// In zh, this message translates to:
  /// **'每股分红 {dividend} · 送股 {bonus}'**
  String stockDividendBonusLine(String dividend, String bonus);

  /// No description provided for @stockAdjustmentEventsNote.
  ///
  /// In zh, this message translates to:
  /// **'除权除息数据来自复权因子事件流；不含配股明细。'**
  String get stockAdjustmentEventsNote;

  /// No description provided for @stockFinancialStatementsTitle.
  ///
  /// In zh, this message translates to:
  /// **'财务报表'**
  String get stockFinancialStatementsTitle;

  /// No description provided for @stockFinancialsSourceNote.
  ///
  /// In zh, this message translates to:
  /// **'数据来自最近 20 期财报'**
  String get stockFinancialsSourceNote;

  /// No description provided for @stockStatementNoDataMessage.
  ///
  /// In zh, this message translates to:
  /// **'暂无该口径的报表数据'**
  String get stockStatementNoDataMessage;

  /// No description provided for @stockStatementMetricCol.
  ///
  /// In zh, this message translates to:
  /// **'指标'**
  String get stockStatementMetricCol;

  /// No description provided for @stockStatementIncome.
  ///
  /// In zh, this message translates to:
  /// **'利润表'**
  String get stockStatementIncome;

  /// No description provided for @stockStatementBalance.
  ///
  /// In zh, this message translates to:
  /// **'资产负债表'**
  String get stockStatementBalance;

  /// No description provided for @stockStatementCashFlow.
  ///
  /// In zh, this message translates to:
  /// **'现金流量表'**
  String get stockStatementCashFlow;

  /// No description provided for @stockInstitutionTitle.
  ///
  /// In zh, this message translates to:
  /// **'龙虎榜机构'**
  String get stockInstitutionTitle;

  /// No description provided for @stockInstitutionEmpty.
  ///
  /// In zh, this message translates to:
  /// **'近 60 个交易日无机构上榜记录'**
  String get stockInstitutionEmpty;

  /// No description provided for @stockInstitutionFullDetail.
  ///
  /// In zh, this message translates to:
  /// **'完整机构详情'**
  String get stockInstitutionFullDetail;

  /// No description provided for @stockInstitutionRangeDays.
  ///
  /// In zh, this message translates to:
  /// **'{days} 日'**
  String stockInstitutionRangeDays(int days);

  /// No description provided for @stockInstitutionNetBuy.
  ///
  /// In zh, this message translates to:
  /// **'机构净买 '**
  String get stockInstitutionNetBuy;

  /// No description provided for @stockInstitutionRangeStats.
  ///
  /// In zh, this message translates to:
  /// **'买入 {buy} · 卖出 {sell} · 家数 {buyNum} / {sellNum}'**
  String stockInstitutionRangeStats(
    String buy,
    String sell,
    String buyNum,
    String sellNum,
  );

  /// No description provided for @stockHotRankTitle.
  ///
  /// In zh, this message translates to:
  /// **'同花顺热榜'**
  String get stockHotRankTitle;

  /// No description provided for @stockHotRankEmpty.
  ///
  /// In zh, this message translates to:
  /// **'近 {window}内未进入热榜'**
  String stockHotRankEmpty(String window);

  /// No description provided for @stockHotRankLatest.
  ///
  /// In zh, this message translates to:
  /// **'最新排名'**
  String get stockHotRankLatest;

  /// No description provided for @stockHotRankRank.
  ///
  /// In zh, this message translates to:
  /// **'第 {rank} 名'**
  String stockHotRankRank(int rank);

  /// No description provided for @stockHotRankRange.
  ///
  /// In zh, this message translates to:
  /// **'区间第 {best}–{worst} 名'**
  String stockHotRankRange(int best, int worst);

  /// No description provided for @stockHotRankTrendNote.
  ///
  /// In zh, this message translates to:
  /// **'近 {window}日线排名走势，未入榜自然日不绘制。'**
  String stockHotRankTrendNote(String window);

  /// No description provided for @stockHotRankSemantics.
  ///
  /// In zh, this message translates to:
  /// **'排名走势，近 {days} 日，最新第 {rank} 名；点按或拖动查看单日排名'**
  String stockHotRankSemantics(int days, int rank);

  /// No description provided for @stockHotRankTooltip.
  ///
  /// In zh, this message translates to:
  /// **'{date} · 第 {rank} 名'**
  String stockHotRankTooltip(String date, int rank);

  /// No description provided for @stockAuctionTitle.
  ///
  /// In zh, this message translates to:
  /// **'集合竞价'**
  String get stockAuctionTitle;

  /// No description provided for @stockAuctionTurnoverAmount.
  ///
  /// In zh, this message translates to:
  /// **'竞价额'**
  String get stockAuctionTurnoverAmount;

  /// No description provided for @stockAuctionVolumeRatio.
  ///
  /// In zh, this message translates to:
  /// **'量比'**
  String get stockAuctionVolumeRatio;

  /// No description provided for @stockAuctionUnmatched.
  ///
  /// In zh, this message translates to:
  /// **'未匹配'**
  String get stockAuctionUnmatched;

  /// No description provided for @stockAuctionTurnoverRate.
  ///
  /// In zh, this message translates to:
  /// **'竞价换手'**
  String get stockAuctionTurnoverRate;

  /// No description provided for @stockAuctionYesterdayRatio.
  ///
  /// In zh, this message translates to:
  /// **'昨日成交比'**
  String get stockAuctionYesterdayRatio;

  /// No description provided for @stockAnomalyTitle.
  ///
  /// In zh, this message translates to:
  /// **'异动解读'**
  String get stockAnomalyTitle;

  /// No description provided for @stockAnomalyCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条'**
  String stockAnomalyCount(int count);

  /// No description provided for @stockNoticesTitle.
  ///
  /// In zh, this message translates to:
  /// **'公告'**
  String get stockNoticesTitle;

  /// No description provided for @stockNoticesLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'公告加载失败，稍后重试。'**
  String get stockNoticesLoadFailed;

  /// No description provided for @stockNoticesReload.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get stockNoticesReload;

  /// No description provided for @stockNoticesEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无公告'**
  String get stockNoticesEmpty;

  /// No description provided for @stockNoticesRead.
  ///
  /// In zh, this message translates to:
  /// **'已读'**
  String get stockNoticesRead;

  /// No description provided for @stockNoticesLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载公告…'**
  String get stockNoticesLoading;

  /// No description provided for @stockNoticesEmptyFilterHint.
  ///
  /// In zh, this message translates to:
  /// **'换个分类试试'**
  String get stockNoticesEmptyFilterHint;

  /// No description provided for @newsTitle.
  ///
  /// In zh, this message translates to:
  /// **'资讯'**
  String get newsTitle;

  /// No description provided for @newsTabFlash.
  ///
  /// In zh, this message translates to:
  /// **'快讯'**
  String get newsTabFlash;

  /// No description provided for @newsTabHot.
  ///
  /// In zh, this message translates to:
  /// **'热门深度专题'**
  String get newsTabHot;

  /// No description provided for @newsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载资讯…'**
  String get newsLoading;

  /// No description provided for @newsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无资讯'**
  String get newsEmptyTitle;

  /// No description provided for @newsEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'下拉刷新，或稍后再来看看'**
  String get newsEmptyMessage;

  /// No description provided for @newsNoFavoritesTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无收藏'**
  String get newsNoFavoritesTitle;

  /// No description provided for @newsNoFavoritesMessage.
  ///
  /// In zh, this message translates to:
  /// **'点击资讯卡片上的收藏图标，收藏后在这里查看'**
  String get newsNoFavoritesMessage;

  /// No description provided for @newsLoadMoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载更多失败'**
  String get newsLoadMoreFailed;

  /// No description provided for @newsNoMore.
  ///
  /// In zh, this message translates to:
  /// **'没有更多了'**
  String get newsNoMore;

  /// No description provided for @newsPinned.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get newsPinned;

  /// No description provided for @newsImportant.
  ///
  /// In zh, this message translates to:
  /// **'重要'**
  String get newsImportant;

  /// No description provided for @newsRead.
  ///
  /// In zh, this message translates to:
  /// **'已读'**
  String get newsRead;

  /// No description provided for @newsFavorite.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get newsFavorite;

  /// No description provided for @newsUnfavorite.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get newsUnfavorite;

  /// No description provided for @newsFlashEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无快讯'**
  String get newsFlashEmptyTitle;

  /// No description provided for @newsFlashEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'下拉刷新试试'**
  String get newsFlashEmptyMessage;

  /// No description provided for @newsFlashTagAShare.
  ///
  /// In zh, this message translates to:
  /// **'A股'**
  String get newsFlashTagAShare;

  /// No description provided for @newsFlashTagHk.
  ///
  /// In zh, this message translates to:
  /// **'港股'**
  String get newsFlashTagHk;

  /// No description provided for @newsFlashTagUs.
  ///
  /// In zh, this message translates to:
  /// **'美股'**
  String get newsFlashTagUs;

  /// No description provided for @newsFlashTagFutures.
  ///
  /// In zh, this message translates to:
  /// **'期货'**
  String get newsFlashTagFutures;

  /// No description provided for @newsFlashTagAnomaly.
  ///
  /// In zh, this message translates to:
  /// **'异动'**
  String get newsFlashTagAnomaly;

  /// No description provided for @newsFlashTagNotice.
  ///
  /// In zh, this message translates to:
  /// **'公告'**
  String get newsFlashTagNotice;

  /// No description provided for @newsImportantOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅重要'**
  String get newsImportantOnly;

  /// No description provided for @newsFavoritesOnly.
  ///
  /// In zh, this message translates to:
  /// **'只看收藏'**
  String get newsFavoritesOnly;

  /// No description provided for @newsDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'资讯详情'**
  String get newsDetailTitle;

  /// No description provided for @newsDetailTopicUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这条资讯是专题页（DEEP_TOPIC），接口不提供正文。'**
  String get newsDetailTopicUnavailable;

  /// No description provided for @newsDetailLegacyUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'这条资讯是旧版页面（数字 id），正文接口不支持。'**
  String get newsDetailLegacyUnavailable;

  /// No description provided for @newsDetailLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载正文…'**
  String get newsDetailLoading;

  /// No description provided for @newsDetailApiFailed.
  ///
  /// In zh, this message translates to:
  /// **'正文接口返回失败：code={code}，{message}'**
  String newsDetailApiFailed(int code, String message);

  /// No description provided for @newsDetailLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'正文加载失败：{detail}'**
  String newsDetailLoadFailed(String detail);

  /// No description provided for @newsShare.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get newsShare;

  /// No description provided for @newsOpenInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开'**
  String get newsOpenInBrowser;

  /// No description provided for @newsCopyOriginalLink.
  ///
  /// In zh, this message translates to:
  /// **'复制原文链接'**
  String get newsCopyOriginalLink;

  /// No description provided for @newsDetailDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'正文为第三方内容，观点仅供参考，不构成投资建议。'**
  String get newsDetailDisclaimer;

  /// No description provided for @newsEmptyBody.
  ///
  /// In zh, this message translates to:
  /// **'接口返回的正文为空。'**
  String get newsEmptyBody;

  /// No description provided for @newsSummaryOnly.
  ///
  /// In zh, this message translates to:
  /// **'以上为摘要，完整正文请查看原文。'**
  String get newsSummaryOnly;

  /// No description provided for @newsReadOriginalInApp.
  ///
  /// In zh, this message translates to:
  /// **'在 App 内阅读原文'**
  String get newsReadOriginalInApp;

  /// No description provided for @newsOpenOriginalInBrowser.
  ///
  /// In zh, this message translates to:
  /// **'在浏览器打开原文'**
  String get newsOpenOriginalInBrowser;

  /// No description provided for @newsCopyLink.
  ///
  /// In zh, this message translates to:
  /// **'复制链接'**
  String get newsCopyLink;

  /// No description provided for @newsReload.
  ///
  /// In zh, this message translates to:
  /// **'重新加载'**
  String get newsReload;

  /// No description provided for @newsInvalidLink.
  ///
  /// In zh, this message translates to:
  /// **'链接无效：{url}'**
  String newsInvalidLink(String url);

  /// No description provided for @newsNoBrowser.
  ///
  /// In zh, this message translates to:
  /// **'系统未找到可打开浏览器的应用'**
  String get newsNoBrowser;

  /// No description provided for @newsOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'打开失败：{error}'**
  String newsOpenFailed(String error);

  /// No description provided for @newsLinkCopied.
  ///
  /// In zh, this message translates to:
  /// **'原文链接已复制'**
  String get newsLinkCopied;

  /// No description provided for @newsShareSummaryLabel.
  ///
  /// In zh, this message translates to:
  /// **'资讯摘要'**
  String get newsShareSummaryLabel;

  /// No description provided for @newsStockNews.
  ///
  /// In zh, this message translates to:
  /// **'个股新闻'**
  String get newsStockNews;

  /// No description provided for @newsStockPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'{name} 个股新闻'**
  String newsStockPageTitle(String name);

  /// No description provided for @newsStockLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载个股新闻…'**
  String get newsStockLoading;

  /// No description provided for @newsStockEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂时没有新闻'**
  String get newsStockEmptyTitle;

  /// No description provided for @newsStockEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'稍后再来看看'**
  String get newsStockEmptyMessage;

  /// No description provided for @newsReadFullText.
  ///
  /// In zh, this message translates to:
  /// **'阅读正文 ›'**
  String get newsReadFullText;

  /// No description provided for @newsCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get newsCollapse;

  /// No description provided for @newsExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get newsExpand;

  /// No description provided for @newsNoticeTitle.
  ///
  /// In zh, this message translates to:
  /// **'公告解读'**
  String get newsNoticeTitle;

  /// No description provided for @newsNoticeSeq.
  ///
  /// In zh, this message translates to:
  /// **'序号 {seq}'**
  String newsNoticeSeq(String seq);

  /// No description provided for @newsNoticeKeyPoints.
  ///
  /// In zh, this message translates to:
  /// **'要点'**
  String get newsNoticeKeyPoints;

  /// No description provided for @newsNoticeFindings.
  ///
  /// In zh, this message translates to:
  /// **'解读发现'**
  String get newsNoticeFindings;

  /// No description provided for @newsNoticeSummary.
  ///
  /// In zh, this message translates to:
  /// **'小结'**
  String get newsNoticeSummary;

  /// No description provided for @newsNoticeEmpty.
  ///
  /// In zh, this message translates to:
  /// **'该公告暂无可展示的解读内容。'**
  String get newsNoticeEmpty;

  /// No description provided for @newsOriginalPage.
  ///
  /// In zh, this message translates to:
  /// **'原文'**
  String get newsOriginalPage;

  /// No description provided for @newsWebLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'页面加载失败，可能是网络或链接已失效'**
  String get newsWebLoadFailed;

  /// No description provided for @watchTitle.
  ///
  /// In zh, this message translates to:
  /// **'自选'**
  String get watchTitle;

  /// No description provided for @watchCloseSearch.
  ///
  /// In zh, this message translates to:
  /// **'关闭搜索'**
  String get watchCloseSearch;

  /// No description provided for @watchSearch.
  ///
  /// In zh, this message translates to:
  /// **'搜索自选'**
  String get watchSearch;

  /// No description provided for @watchDoneSorting.
  ///
  /// In zh, this message translates to:
  /// **'完成排序'**
  String get watchDoneSorting;

  /// No description provided for @watchReorderGroups.
  ///
  /// In zh, this message translates to:
  /// **'调整分组顺序'**
  String get watchReorderGroups;

  /// No description provided for @watchSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索名称或代码'**
  String get watchSearchHint;

  /// No description provided for @watchSelectTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择 thscode 查看详情'**
  String get watchSelectTitle;

  /// No description provided for @watchSelectMessage.
  ///
  /// In zh, this message translates to:
  /// **'点击左侧自选列表中的股票、指数或基金，详情会显示在这里。'**
  String get watchSelectMessage;

  /// No description provided for @watchRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，显示上次数据'**
  String get watchRefreshFailed;

  /// No description provided for @watchEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有自选股'**
  String get watchEmptyTitle;

  /// No description provided for @watchEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'搜索 thscode 后点击「加入自选」，就能在这里跟踪行情。'**
  String get watchEmptyMessage;

  /// No description provided for @watchGoSearch.
  ///
  /// In zh, this message translates to:
  /// **'去搜索 thscode'**
  String get watchGoSearch;

  /// No description provided for @watchPinFixed.
  ///
  /// In zh, this message translates to:
  /// **'置顶项固定在最前，不能拖入未置顶区域'**
  String get watchPinFixed;

  /// No description provided for @watchOrderSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'排序保存失败，请重试'**
  String get watchOrderSaveFailed;

  /// No description provided for @watchNoMatchTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的自选'**
  String get watchNoMatchTitle;

  /// No description provided for @watchNoMatchMessage.
  ///
  /// In zh, this message translates to:
  /// **'换个名称或代码关键词试试。'**
  String get watchNoMatchMessage;

  /// No description provided for @watchMatchCount.
  ///
  /// In zh, this message translates to:
  /// **'匹配 {matched} / 共 {total} 只'**
  String watchMatchCount(int matched, int total);

  /// No description provided for @watchTotalCount.
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 只'**
  String watchTotalCount(int total);

  /// No description provided for @watchStaleQuotes.
  ///
  /// In zh, this message translates to:
  /// **'部分行情可能不是最新，下拉可刷新。'**
  String get watchStaleQuotes;

  /// No description provided for @watchGroupEmpty.
  ///
  /// In zh, this message translates to:
  /// **'该分组暂无自选'**
  String get watchGroupEmpty;

  /// No description provided for @watchItemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只'**
  String watchItemCount(int count);

  /// No description provided for @watchGroupSortHint.
  ///
  /// In zh, this message translates to:
  /// **'拖动右侧手柄调整分组顺序，完成后点右上角「完成」'**
  String get watchGroupSortHint;

  /// No description provided for @watchGroupOrderSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'分组排序保存失败，请重试'**
  String get watchGroupOrderSaveFailed;

  /// No description provided for @watchGroupItemCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只自选'**
  String watchGroupItemCount(int count);

  /// No description provided for @watchLatestNav.
  ///
  /// In zh, this message translates to:
  /// **'最新净值'**
  String get watchLatestNav;

  /// No description provided for @watchUnpin.
  ///
  /// In zh, this message translates to:
  /// **'取消置顶'**
  String get watchUnpin;

  /// No description provided for @watchPin.
  ///
  /// In zh, this message translates to:
  /// **'置顶'**
  String get watchPin;

  /// No description provided for @watchPinSaveFailed.
  ///
  /// In zh, this message translates to:
  /// **'置顶保存失败，请重试'**
  String get watchPinSaveFailed;

  /// No description provided for @watchRemoveTitle.
  ///
  /// In zh, this message translates to:
  /// **'移出自选'**
  String get watchRemoveTitle;

  /// No description provided for @watchRemoveConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定把「{name}」移出当前分组吗？'**
  String watchRemoveConfirm(String name);

  /// No description provided for @watchRemove.
  ///
  /// In zh, this message translates to:
  /// **'移出'**
  String get watchRemove;

  /// No description provided for @watchRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移出自选：{name}'**
  String watchRemoved(String name);

  /// No description provided for @watchUndo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get watchUndo;

  /// No description provided for @watchUndoFailed.
  ///
  /// In zh, this message translates to:
  /// **'撤销失败，请稍后重试'**
  String get watchUndoFailed;

  /// No description provided for @watchDeleteFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除失败，请稍后重试'**
  String get watchDeleteFailed;

  /// No description provided for @watchManageGroups.
  ///
  /// In zh, this message translates to:
  /// **'管理分组'**
  String get watchManageGroups;

  /// No description provided for @watchNewGroup.
  ///
  /// In zh, this message translates to:
  /// **'新建分组'**
  String get watchNewGroup;

  /// No description provided for @watchSortGroups.
  ///
  /// In zh, this message translates to:
  /// **'排序分组'**
  String get watchSortGroups;

  /// No description provided for @watchRenameNamed.
  ///
  /// In zh, this message translates to:
  /// **'重命名「{name}」'**
  String watchRenameNamed(String name);

  /// No description provided for @watchDeleteNamed.
  ///
  /// In zh, this message translates to:
  /// **'删除「{name}」'**
  String watchDeleteNamed(String name);

  /// No description provided for @watchRename.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get watchRename;

  /// No description provided for @watchDeleteGroup.
  ///
  /// In zh, this message translates to:
  /// **'删除分组'**
  String get watchDeleteGroup;

  /// No description provided for @watchActionFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请重试'**
  String get watchActionFailed;

  /// No description provided for @watchNeedTwoGroups.
  ///
  /// In zh, this message translates to:
  /// **'至少两个分组才能排序'**
  String get watchNeedTwoGroups;

  /// No description provided for @watchNewNamedGroup.
  ///
  /// In zh, this message translates to:
  /// **'新建{category}分组'**
  String watchNewNamedGroup(String category);

  /// No description provided for @watchNameHintIndex.
  ///
  /// In zh, this message translates to:
  /// **'例如：宽基、行业指数'**
  String get watchNameHintIndex;

  /// No description provided for @watchNameHintFund.
  ///
  /// In zh, this message translates to:
  /// **'例如：ETF、主动基金'**
  String get watchNameHintFund;

  /// No description provided for @watchNameHintStock.
  ///
  /// In zh, this message translates to:
  /// **'例如：科技、红利、观察仓'**
  String get watchNameHintStock;

  /// No description provided for @watchCreateGroupFailed.
  ///
  /// In zh, this message translates to:
  /// **'新建分组失败，请重试'**
  String get watchCreateGroupFailed;

  /// No description provided for @watchCategoryStock.
  ///
  /// In zh, this message translates to:
  /// **'A 股'**
  String get watchCategoryStock;

  /// No description provided for @watchCategoryIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数'**
  String get watchCategoryIndex;

  /// No description provided for @watchCategoryFund.
  ///
  /// In zh, this message translates to:
  /// **'基金'**
  String get watchCategoryFund;

  /// No description provided for @watchPickCategory.
  ///
  /// In zh, this message translates to:
  /// **'选择分组类别'**
  String get watchPickCategory;

  /// No description provided for @watchCategoryStockDesc.
  ///
  /// In zh, this message translates to:
  /// **'A 股个股'**
  String get watchCategoryStockDesc;

  /// No description provided for @watchCategoryIndexDesc.
  ///
  /// In zh, this message translates to:
  /// **'大盘 / 行业指数'**
  String get watchCategoryIndexDesc;

  /// No description provided for @watchCategoryFundDesc.
  ///
  /// In zh, this message translates to:
  /// **'场内 / 场外基金'**
  String get watchCategoryFundDesc;

  /// No description provided for @watchRenameGroup.
  ///
  /// In zh, this message translates to:
  /// **'重命名分组'**
  String get watchRenameGroup;

  /// No description provided for @watchRenameFailed.
  ///
  /// In zh, this message translates to:
  /// **'重命名失败，请重试'**
  String get watchRenameFailed;

  /// No description provided for @watchDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除「{name}」？'**
  String watchDeleteConfirmTitle(String name);

  /// No description provided for @watchDeleteEmptyGroup.
  ///
  /// In zh, this message translates to:
  /// **'该分组下没有自选股。'**
  String get watchDeleteEmptyGroup;

  /// No description provided for @watchDeleteGroupMessage.
  ///
  /// In zh, this message translates to:
  /// **'分组内的 {count} 只自选会一并删除，行情缓存不受影响。'**
  String watchDeleteGroupMessage(int count);

  /// No description provided for @watchDeleteGroupFailed.
  ///
  /// In zh, this message translates to:
  /// **'删除失败，请重试'**
  String get watchDeleteGroupFailed;

  /// No description provided for @watchGroupNameHint.
  ///
  /// In zh, this message translates to:
  /// **'分组名称'**
  String get watchGroupNameHint;

  /// No description provided for @watchAssetStock.
  ///
  /// In zh, this message translates to:
  /// **'A股'**
  String get watchAssetStock;

  /// No description provided for @watchAssetBond.
  ///
  /// In zh, this message translates to:
  /// **'债券'**
  String get watchAssetBond;

  /// No description provided for @watchAssetFutures.
  ///
  /// In zh, this message translates to:
  /// **'期货'**
  String get watchAssetFutures;

  /// No description provided for @watchAssetOption.
  ///
  /// In zh, this message translates to:
  /// **'期权'**
  String get watchAssetOption;

  /// No description provided for @watchAssetForex.
  ///
  /// In zh, this message translates to:
  /// **'外汇'**
  String get watchAssetForex;

  /// No description provided for @watchAssetUnknown.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get watchAssetUnknown;

  /// No description provided for @watchAdd.
  ///
  /// In zh, this message translates to:
  /// **'加入自选'**
  String get watchAdd;

  /// No description provided for @watchAdded.
  ///
  /// In zh, this message translates to:
  /// **'已自选'**
  String get watchAdded;

  /// No description provided for @watchNoGroupAutoCreate.
  ///
  /// In zh, this message translates to:
  /// **'还没有「{category}」分组，将自动创建并加入。'**
  String watchNoGroupAutoCreate(String category);

  /// No description provided for @watchCreateCategoryGroup.
  ///
  /// In zh, this message translates to:
  /// **'创建「{category}」分组并加入'**
  String watchCreateCategoryGroup(String category);

  /// No description provided for @watchAddToCategoryGroup.
  ///
  /// In zh, this message translates to:
  /// **'加入「{category}」分组'**
  String watchAddToCategoryGroup(String category);

  /// No description provided for @watchNewGroupEllipsis.
  ///
  /// In zh, this message translates to:
  /// **'新建分组…'**
  String get watchNewGroupEllipsis;

  /// No description provided for @watchRemovedToast.
  ///
  /// In zh, this message translates to:
  /// **'已移出自选'**
  String get watchRemovedToast;

  /// No description provided for @watchAddedToast.
  ///
  /// In zh, this message translates to:
  /// **'已加入自选'**
  String get watchAddedToast;

  /// No description provided for @watchOperationFailed.
  ///
  /// In zh, this message translates to:
  /// **'操作失败，请稍后重试'**
  String get watchOperationFailed;

  /// No description provided for @watchAnomalyTitle.
  ///
  /// In zh, this message translates to:
  /// **'异动解读'**
  String get watchAnomalyTitle;

  /// No description provided for @watchEnterStockDetail.
  ///
  /// In zh, this message translates to:
  /// **'进入个股详情'**
  String get watchEnterStockDetail;

  /// No description provided for @searchHint.
  ///
  /// In zh, this message translates to:
  /// **'代码 / 名称，如 600519、茅台'**
  String get searchHint;

  /// No description provided for @searchLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在搜索…'**
  String get searchLoading;

  /// No description provided for @searchNoResultTitle.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配「{query}」的 thscode'**
  String searchNoResultTitle(String query);

  /// No description provided for @searchNoResultFiltered.
  ///
  /// In zh, this message translates to:
  /// **'当前交易所 / 类型筛选下无结果，可清空筛选或换个关键词。'**
  String get searchNoResultFiltered;

  /// No description provided for @searchNoResultHint.
  ///
  /// In zh, this message translates to:
  /// **'换个关键词试试，或确认代码是否带交易所后缀（如 600519.SH）。'**
  String get searchNoResultHint;

  /// No description provided for @searchClearFilters.
  ///
  /// In zh, this message translates to:
  /// **'清空筛选'**
  String get searchClearFilters;

  /// No description provided for @searchTryHot.
  ///
  /// In zh, this message translates to:
  /// **'试试这些热门 thscode'**
  String get searchTryHot;

  /// No description provided for @searchHotTitle.
  ///
  /// In zh, this message translates to:
  /// **'热门 thscode'**
  String get searchHotTitle;

  /// No description provided for @searchStartTitle.
  ///
  /// In zh, this message translates to:
  /// **'输入代码或名称开始搜索'**
  String get searchStartTitle;

  /// No description provided for @searchStartMessage.
  ///
  /// In zh, this message translates to:
  /// **'支持 A 股、指数、基金、期货等品种，例如 600519.SH、沪深300。'**
  String get searchStartMessage;

  /// No description provided for @searchRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近搜索'**
  String get searchRecent;

  /// No description provided for @searchClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get searchClear;

  /// No description provided for @searchExchangeSh.
  ///
  /// In zh, this message translates to:
  /// **'上交所'**
  String get searchExchangeSh;

  /// No description provided for @searchExchangeSz.
  ///
  /// In zh, this message translates to:
  /// **'深交所'**
  String get searchExchangeSz;

  /// No description provided for @searchExchangeBj.
  ///
  /// In zh, this message translates to:
  /// **'北交所'**
  String get searchExchangeBj;

  /// No description provided for @searchFilterExchange.
  ///
  /// In zh, this message translates to:
  /// **'交易所'**
  String get searchFilterExchange;

  /// No description provided for @searchFilterType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get searchFilterType;

  /// No description provided for @searchTypeAShare.
  ///
  /// In zh, this message translates to:
  /// **'A 股'**
  String get searchTypeAShare;

  /// No description provided for @searchTypeIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数'**
  String get searchTypeIndex;

  /// No description provided for @searchTypeEtf.
  ///
  /// In zh, this message translates to:
  /// **'ETF'**
  String get searchTypeEtf;

  /// No description provided for @searchTypeLof.
  ///
  /// In zh, this message translates to:
  /// **'LOF'**
  String get searchTypeLof;

  /// No description provided for @searchTypeOtcFund.
  ///
  /// In zh, this message translates to:
  /// **'场外基金'**
  String get searchTypeOtcFund;

  /// No description provided for @searchTypeReits.
  ///
  /// In zh, this message translates to:
  /// **'REITs'**
  String get searchTypeReits;

  /// No description provided for @searchTypeFutures.
  ///
  /// In zh, this message translates to:
  /// **'期货'**
  String get searchTypeFutures;

  /// No description provided for @searchTypeCommodityIndex.
  ///
  /// In zh, this message translates to:
  /// **'商品指数'**
  String get searchTypeCommodityIndex;

  /// No description provided for @searchTypeOptions.
  ///
  /// In zh, this message translates to:
  /// **'期权'**
  String get searchTypeOptions;

  /// No description provided for @searchTypeForex.
  ///
  /// In zh, this message translates to:
  /// **'外汇'**
  String get searchTypeForex;

  /// No description provided for @searchNoDetailPage.
  ///
  /// In zh, this message translates to:
  /// **'暂无详情页'**
  String get searchNoDetailPage;

  /// No description provided for @marketCompareTitle.
  ///
  /// In zh, this message translates to:
  /// **'批量对比'**
  String get marketCompareTitle;

  /// No description provided for @marketCompareCategoryStock.
  ///
  /// In zh, this message translates to:
  /// **'A 股'**
  String get marketCompareCategoryStock;

  /// No description provided for @marketCompareCategoryIndex.
  ///
  /// In zh, this message translates to:
  /// **'指数'**
  String get marketCompareCategoryIndex;

  /// No description provided for @marketCompareCategoryFund.
  ///
  /// In zh, this message translates to:
  /// **'场内基金'**
  String get marketCompareCategoryFund;

  /// No description provided for @marketRange1Month.
  ///
  /// In zh, this message translates to:
  /// **'1 月'**
  String get marketRange1Month;

  /// No description provided for @marketRange3Months.
  ///
  /// In zh, this message translates to:
  /// **'3 月'**
  String get marketRange3Months;

  /// No description provided for @marketRange1Year.
  ///
  /// In zh, this message translates to:
  /// **'1 年'**
  String get marketRange1Year;

  /// No description provided for @marketRange3Years.
  ///
  /// In zh, this message translates to:
  /// **'3 年'**
  String get marketRange3Years;

  /// No description provided for @marketRange5Years.
  ///
  /// In zh, this message translates to:
  /// **'5 年'**
  String get marketRange5Years;

  /// No description provided for @marketRange10Years.
  ///
  /// In zh, this message translates to:
  /// **'10 年'**
  String get marketRange10Years;

  /// No description provided for @marketRange30Days.
  ///
  /// In zh, this message translates to:
  /// **'30 天'**
  String get marketRange30Days;

  /// No description provided for @marketRangeCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get marketRangeCustom;

  /// No description provided for @marketCompareRangeHelp.
  ///
  /// In zh, this message translates to:
  /// **'选择{market}对比区间（≤{years} 年）'**
  String marketCompareRangeHelp(String market, int years);

  /// No description provided for @marketIntervalDay.
  ///
  /// In zh, this message translates to:
  /// **'日线'**
  String get marketIntervalDay;

  /// No description provided for @marketIntervalWeek.
  ///
  /// In zh, this message translates to:
  /// **'周线'**
  String get marketIntervalWeek;

  /// No description provided for @marketIntervalMonth.
  ///
  /// In zh, this message translates to:
  /// **'月线'**
  String get marketIntervalMonth;

  /// No description provided for @marketCompareNoSelection.
  ///
  /// In zh, this message translates to:
  /// **'尚未选择{market} thscode'**
  String marketCompareNoSelection(String market);

  /// No description provided for @marketCompareExpandAll.
  ///
  /// In zh, this message translates to:
  /// **'展开全部（{count}）'**
  String marketCompareExpandAll(int count);

  /// No description provided for @marketCompareCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get marketCompareCollapse;

  /// No description provided for @marketCompareFull.
  ///
  /// In zh, this message translates to:
  /// **'已满 {max}'**
  String marketCompareFull(int max);

  /// No description provided for @marketCompareAddThscode.
  ///
  /// In zh, this message translates to:
  /// **'添加{market} thscode'**
  String marketCompareAddThscode(String market);

  /// No description provided for @marketCompareEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'通过搜索或从自选池添加 {min}~{max} 只{market} thscode，即可对比区间走势。'**
  String marketCompareEmptyHint(int min, int max, String market);

  /// No description provided for @marketCompareAtLeastTwo.
  ///
  /// In zh, this message translates to:
  /// **'至少选择 2 个 thscode'**
  String get marketCompareAtLeastTwo;

  /// No description provided for @marketCompareAddMore.
  ///
  /// In zh, this message translates to:
  /// **'再添加 {count} 只{market} thscode即可开始对比。'**
  String marketCompareAddMore(int count, String market);

  /// No description provided for @marketCompareAddThscodeShort.
  ///
  /// In zh, this message translates to:
  /// **'添加 thscode'**
  String get marketCompareAddThscodeShort;

  /// No description provided for @marketCompareInsufficientTitle.
  ///
  /// In zh, this message translates to:
  /// **'对比数据不足'**
  String get marketCompareInsufficientTitle;

  /// No description provided for @marketCompareInsufficientMessage.
  ///
  /// In zh, this message translates to:
  /// **'所选区间内至少需要两条有效{interval}线；可切换区间、周期或更换 thscode 再试。'**
  String marketCompareInsufficientMessage(String interval);

  /// No description provided for @marketCompareMissing.
  ///
  /// In zh, this message translates to:
  /// **'以下 thscode 在所选区间内无行情：{names}'**
  String marketCompareMissing(String names);

  /// No description provided for @marketListSeparator.
  ///
  /// In zh, this message translates to:
  /// **'、'**
  String get marketListSeparator;

  /// No description provided for @marketCompareFootnote.
  ///
  /// In zh, this message translates to:
  /// **'按各{market}窗口首个交易日归一化展示区间涨跌幅；{interval}口径，拖动/捏合可缩放，点按查看当日对比。'**
  String marketCompareFootnote(String market, String interval);

  /// No description provided for @marketCompareMaxToast.
  ///
  /// In zh, this message translates to:
  /// **'最多对比 {max} 个 thscode'**
  String marketCompareMaxToast(int max);

  /// No description provided for @marketCompareFundHint.
  ///
  /// In zh, this message translates to:
  /// **'场内基金历史日线仅支持 ETF（LOF/REITs 无行情）；仅展示 .SH / .SZ 场内基金。'**
  String get marketCompareFundHint;

  /// No description provided for @marketCompareSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索代码或名称，如 600519 / 沪深300'**
  String get marketCompareSearchHint;

  /// No description provided for @marketCompareSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果'**
  String get marketCompareSearchResults;

  /// No description provided for @marketCompareNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的{market} thscode'**
  String marketCompareNoMatch(String market);

  /// No description provided for @marketCompareWatchlistPool.
  ///
  /// In zh, this message translates to:
  /// **'自选池（全部分组）'**
  String get marketCompareWatchlistPool;

  /// No description provided for @marketCompareWatchlistEmpty.
  ///
  /// In zh, this message translates to:
  /// **'自选里暂无{market} thscode，可用上方搜索添加。'**
  String marketCompareWatchlistEmpty(String market);

  /// No description provided for @marketCompareConfirmCount.
  ///
  /// In zh, this message translates to:
  /// **'确定（{selected}/{max}）'**
  String marketCompareConfirmCount(int selected, int max);

  /// No description provided for @marketBoardIndustry.
  ///
  /// In zh, this message translates to:
  /// **'行业板块'**
  String get marketBoardIndustry;

  /// No description provided for @marketBoardConcept.
  ///
  /// In zh, this message translates to:
  /// **'概念板块'**
  String get marketBoardConcept;

  /// No description provided for @marketBoardRegion.
  ///
  /// In zh, this message translates to:
  /// **'地域板块'**
  String get marketBoardRegion;

  /// No description provided for @marketBoardTszs.
  ///
  /// In zh, this message translates to:
  /// **'特色指数'**
  String get marketBoardTszs;

  /// No description provided for @marketIndexSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'大盘指数'**
  String get marketIndexSectionTitle;

  /// No description provided for @marketAllIndices.
  ///
  /// In zh, this message translates to:
  /// **'全部大盘指数'**
  String get marketAllIndices;

  /// No description provided for @marketIndexOverview.
  ///
  /// In zh, this message translates to:
  /// **'指数总览'**
  String get marketIndexOverview;

  /// No description provided for @marketDisplaySettings.
  ///
  /// In zh, this message translates to:
  /// **'展示设置'**
  String get marketDisplaySettings;

  /// No description provided for @marketPerRowLabel.
  ///
  /// In zh, this message translates to:
  /// **'每行展示'**
  String get marketPerRowLabel;

  /// No description provided for @marketPerRowCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 个'**
  String marketPerRowCount(int count);

  /// No description provided for @marketRestoreDefaults.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get marketRestoreDefaults;

  /// No description provided for @marketEditIndicesTooltip.
  ///
  /// In zh, this message translates to:
  /// **'编辑展示的指数'**
  String get marketEditIndicesTooltip;

  /// No description provided for @marketWifiOnlyRefreshSkipped.
  ///
  /// In zh, this message translates to:
  /// **'已开启「仅 Wi-Fi 刷新」，当前为移动网络，已跳过本次刷新'**
  String get marketWifiOnlyRefreshSkipped;

  /// No description provided for @marketDataTitle.
  ///
  /// In zh, this message translates to:
  /// **'市场数据'**
  String get marketDataTitle;

  /// No description provided for @marketMoreData.
  ///
  /// In zh, this message translates to:
  /// **'更多市场数据'**
  String get marketMoreData;

  /// No description provided for @marketAboutData.
  ///
  /// In zh, this message translates to:
  /// **'关于数据'**
  String get marketAboutData;

  /// No description provided for @marketAboutDataSummary.
  ///
  /// In zh, this message translates to:
  /// **'数据来源与缓存说明'**
  String get marketAboutDataSummary;

  /// No description provided for @marketAboutDataBody.
  ///
  /// In zh, this message translates to:
  /// **'点击指数卡片查看详情。行情快照来自同花顺金融数据接口，盘中缓存 30 秒、盘后 5 分钟；无网络时展示本地缓存并提示时效。'**
  String get marketAboutDataBody;

  /// No description provided for @marketEntryLimitUpTitle.
  ///
  /// In zh, this message translates to:
  /// **'涨跌停专题'**
  String get marketEntryLimitUpTitle;

  /// No description provided for @marketEntryLimitUpSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'涨停统计 · 连板天梯'**
  String get marketEntryLimitUpSubtitle;

  /// No description provided for @marketEntryHotStocksTitle.
  ///
  /// In zh, this message translates to:
  /// **'同花顺热榜'**
  String get marketEntryHotStocksTitle;

  /// No description provided for @marketEntryHotStocksSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'飙升榜 · 热股榜'**
  String get marketEntryHotStocksSubtitle;

  /// No description provided for @marketEntryDragonTigerTitle.
  ///
  /// In zh, this message translates to:
  /// **'龙虎榜'**
  String get marketEntryDragonTigerTitle;

  /// No description provided for @marketEntryDragonTigerSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'机构榜 · 游资榜'**
  String get marketEntryDragonTigerSubtitle;

  /// No description provided for @marketEntryAuctionTitle.
  ///
  /// In zh, this message translates to:
  /// **'集合竞价'**
  String get marketEntryAuctionTitle;

  /// No description provided for @marketEntryAuctionSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'基准 · 机会 · 快照'**
  String get marketEntryAuctionSubtitle;

  /// No description provided for @marketGroupCapitalAndSeats.
  ///
  /// In zh, this message translates to:
  /// **'资金与席位'**
  String get marketGroupCapitalAndSeats;

  /// No description provided for @marketEntryAnomalyTitle.
  ///
  /// In zh, this message translates to:
  /// **'异动'**
  String get marketEntryAnomalyTitle;

  /// No description provided for @marketEntryAnomalySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'监控 · 当日解读'**
  String get marketEntryAnomalySubtitle;

  /// No description provided for @marketEntryFuturesReceiptsTitle.
  ///
  /// In zh, this message translates to:
  /// **'期货仓单'**
  String get marketEntryFuturesReceiptsTitle;

  /// No description provided for @marketEntryFuturesReceiptsSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'按合约查仓单'**
  String get marketEntryFuturesReceiptsSubtitle;

  /// No description provided for @marketGroupIssuanceAndFunds.
  ///
  /// In zh, this message translates to:
  /// **'发行与基金'**
  String get marketGroupIssuanceAndFunds;

  /// No description provided for @marketEntryNewSharesTitle.
  ///
  /// In zh, this message translates to:
  /// **'新股与募资'**
  String get marketEntryNewSharesTitle;

  /// No description provided for @marketEntryNewSharesSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'A 股 · 港股 · 基金'**
  String get marketEntryNewSharesSubtitle;

  /// No description provided for @marketEntryQdiiTitle.
  ///
  /// In zh, this message translates to:
  /// **'QDII 额度'**
  String get marketEntryQdiiTitle;

  /// No description provided for @marketEntryQdiiSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'分类额度与限额'**
  String get marketEntryQdiiSubtitle;

  /// No description provided for @marketGroupTools.
  ///
  /// In zh, this message translates to:
  /// **'工具'**
  String get marketGroupTools;

  /// No description provided for @marketCompareEntrySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'区间走势对比'**
  String get marketCompareEntrySubtitle;

  /// No description provided for @marketEntryBacktestTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金回测'**
  String get marketEntryBacktestTitle;

  /// No description provided for @marketEntryBacktestSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'在线运行回测'**
  String get marketEntryBacktestSubtitle;

  /// No description provided for @marketTradeDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'交易日'**
  String get marketTradeDateLabel;

  /// No description provided for @marketLatestTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'最近交易日'**
  String get marketLatestTradeDate;

  /// No description provided for @marketReset.
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get marketReset;

  /// No description provided for @marketPickTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'选择交易日'**
  String get marketPickTradeDate;

  /// No description provided for @coreInfraMarketStatusTrading.
  ///
  /// In zh, this message translates to:
  /// **'交易中'**
  String get coreInfraMarketStatusTrading;

  /// No description provided for @coreInfraMarketStatusClosed.
  ///
  /// In zh, this message translates to:
  /// **'已收盘'**
  String get coreInfraMarketStatusClosed;

  /// No description provided for @coreInfraMarketStatusHoliday.
  ///
  /// In zh, this message translates to:
  /// **'休市'**
  String get coreInfraMarketStatusHoliday;

  /// No description provided for @coreInfraErrorTimeout.
  ///
  /// In zh, this message translates to:
  /// **'请求超时，请检查网络后重试'**
  String get coreInfraErrorTimeout;

  /// No description provided for @coreInfraErrorOffline.
  ///
  /// In zh, this message translates to:
  /// **'当前无网络连接，展示的是本地缓存数据'**
  String get coreInfraErrorOffline;

  /// No description provided for @coreInfraErrorAuth.
  ///
  /// In zh, this message translates to:
  /// **'API Key 无效或未配置，请到设置页重新填写'**
  String get coreInfraErrorAuth;

  /// No description provided for @coreInfraErrorRateLimit.
  ///
  /// In zh, this message translates to:
  /// **'请求过于频繁，请稍后再试'**
  String get coreInfraErrorRateLimit;

  /// No description provided for @coreInfraErrorDailyLimit.
  ///
  /// In zh, this message translates to:
  /// **'今日请求额度已用完，请明日再试'**
  String get coreInfraErrorDailyLimit;

  /// No description provided for @coreInfraErrorServer.
  ///
  /// In zh, this message translates to:
  /// **'服务返回异常（{code}）'**
  String coreInfraErrorServer(int code);

  /// No description provided for @coreInfraErrorStorage.
  ///
  /// In zh, this message translates to:
  /// **'本地数据读写失败：{message}'**
  String coreInfraErrorStorage(String message);

  /// No description provided for @coreInfraErrorUnknown.
  ///
  /// In zh, this message translates to:
  /// **'发生未知错误，请稍后重试'**
  String get coreInfraErrorUnknown;

  /// No description provided for @coreInfraDataParseFailed.
  ///
  /// In zh, this message translates to:
  /// **'数据解析失败'**
  String get coreInfraDataParseFailed;

  /// No description provided for @coreInfraDbImportOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入的数据库无法打开：{error}'**
  String coreInfraDbImportOpenFailed(String error);

  /// No description provided for @coreInfraDbImportFileNotFound.
  ///
  /// In zh, this message translates to:
  /// **'找不到要导入的数据库文件'**
  String get coreInfraDbImportFileNotFound;

  /// No description provided for @coreInfraDbImportNotSqlite.
  ///
  /// In zh, this message translates to:
  /// **'所选文件不是有效的 SQLite 数据库'**
  String get coreInfraDbImportNotSqlite;

  /// No description provided for @coreInfraDbImportCorrupt.
  ///
  /// In zh, this message translates to:
  /// **'数据库备份校验失败（文件可能已损坏）'**
  String get coreInfraDbImportCorrupt;

  /// No description provided for @coreInfraDbImportInvalidRelations.
  ///
  /// In zh, this message translates to:
  /// **'数据库备份存在无效的关联数据'**
  String get coreInfraDbImportInvalidRelations;

  /// No description provided for @coreInfraDbImportNotFenmark.
  ///
  /// In zh, this message translates to:
  /// **'所选文件不是 Fenmark 的数据库备份'**
  String get coreInfraDbImportNotFenmark;

  /// No description provided for @coreInfraDbImportVersionTooNew.
  ///
  /// In zh, this message translates to:
  /// **'备份来自更新版本的应用，无法导入'**
  String get coreInfraDbImportVersionTooNew;

  /// No description provided for @coreInfraDbImportMissingTables.
  ///
  /// In zh, this message translates to:
  /// **'数据库备份缺少必要的数据表'**
  String get coreInfraDbImportMissingTables;

  /// No description provided for @coreInfraDbImportReadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取数据库备份：{error}'**
  String coreInfraDbImportReadFailed(String error);

  /// No description provided for @coreInfraUnitYi.
  ///
  /// In zh, this message translates to:
  /// **'亿'**
  String get coreInfraUnitYi;

  /// No description provided for @coreInfraUnitWan.
  ///
  /// In zh, this message translates to:
  /// **'万'**
  String get coreInfraUnitWan;

  /// No description provided for @coreInfraExchangeSh.
  ///
  /// In zh, this message translates to:
  /// **'上交所'**
  String get coreInfraExchangeSh;

  /// No description provided for @coreInfraExchangeSz.
  ///
  /// In zh, this message translates to:
  /// **'深交所'**
  String get coreInfraExchangeSz;

  /// No description provided for @coreInfraExchangeBj.
  ///
  /// In zh, this message translates to:
  /// **'北交所'**
  String get coreInfraExchangeBj;

  /// No description provided for @coreInfraFreshnessUnknown.
  ///
  /// In zh, this message translates to:
  /// **'数据时间未知'**
  String get coreInfraFreshnessUnknown;

  /// No description provided for @coreInfraFreshnessJustNow.
  ///
  /// In zh, this message translates to:
  /// **'刚刚更新'**
  String get coreInfraFreshnessJustNow;

  /// No description provided for @coreInfraFreshnessMinutesAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 分钟前更新'**
  String coreInfraFreshnessMinutesAgo(int count);

  /// No description provided for @coreInfraFreshnessHoursAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 小时前更新'**
  String coreInfraFreshnessHoursAgo(int count);

  /// No description provided for @coreInfraFreshnessDaysAgo.
  ///
  /// In zh, this message translates to:
  /// **'{count} 天前更新'**
  String coreInfraFreshnessDaysAgo(int count);

  /// No description provided for @coreInfraProbeFailed.
  ///
  /// In zh, this message translates to:
  /// **'失败：{error}'**
  String coreInfraProbeFailed(String error);

  /// No description provided for @coreInfraProbeBusinessError.
  ///
  /// In zh, this message translates to:
  /// **'业务错误：code={code} {message}'**
  String coreInfraProbeBusinessError(String code, String message);

  /// No description provided for @coreInfraProbeEmptyData.
  ///
  /// In zh, this message translates to:
  /// **'空数据：{reason}'**
  String coreInfraProbeEmptyData(String reason);

  /// No description provided for @coreInfraProbeNoSample.
  ///
  /// In zh, this message translates to:
  /// **'无样本'**
  String get coreInfraProbeNoSample;

  /// No description provided for @coreInfraProbeOk.
  ///
  /// In zh, this message translates to:
  /// **'正常（样本 {count} 条）'**
  String coreInfraProbeOk(int count);

  /// No description provided for @coreInfraProbeNoData.
  ///
  /// In zh, this message translates to:
  /// **'无数据'**
  String get coreInfraProbeNoData;

  /// No description provided for @coreInfraRiskHttp400.
  ///
  /// In zh, this message translates to:
  /// **'HTTP 400（URL 过长或参数非法）'**
  String get coreInfraRiskHttp400;

  /// No description provided for @coreInfraRiskHttp403.
  ///
  /// In zh, this message translates to:
  /// **'HTTP 403（鉴权失败：X-api-key 无效或未授权）'**
  String get coreInfraRiskHttp403;

  /// No description provided for @coreInfraRiskHttp429.
  ///
  /// In zh, this message translates to:
  /// **'HTTP 429（限流）'**
  String get coreInfraRiskHttp429;

  /// No description provided for @coreInfraRiskHttp5xx.
  ///
  /// In zh, this message translates to:
  /// **'HTTP {status}（服务端异常）'**
  String coreInfraRiskHttp5xx(int status);

  /// No description provided for @coreInfraRiskCodeParam.
  ///
  /// In zh, this message translates to:
  /// **'业务码 {code}（参数错误：代码/字段/分页参数可能非法）'**
  String coreInfraRiskCodeParam(int code);

  /// No description provided for @coreInfraRiskCodeRateLimit.
  ///
  /// In zh, this message translates to:
  /// **'业务码 {code}（限流，批量过大或频率过高）'**
  String coreInfraRiskCodeRateLimit(int code);

  /// No description provided for @coreInfraRiskCodeInternal2004.
  ///
  /// In zh, this message translates to:
  /// **'业务码 2004（端内专用接口，服务端不可调用）'**
  String get coreInfraRiskCodeInternal2004;

  /// No description provided for @coreInfraRiskCode.
  ///
  /// In zh, this message translates to:
  /// **'业务码 {code}'**
  String coreInfraRiskCode(int code);

  /// No description provided for @coreInfraRiskCodeWithMessage.
  ///
  /// In zh, this message translates to:
  /// **'业务码 {code}（{message}）'**
  String coreInfraRiskCodeWithMessage(int code, String message);

  /// No description provided for @coreInfraProbeEmptyReason.
  ///
  /// In zh, this message translates to:
  /// **'返回 code=0，但样本里没有非空的 `{markerKey}`'**
  String coreInfraProbeEmptyReason(String markerKey);

  /// No description provided for @coreInfraProbeReportHeader.
  ///
  /// In zh, this message translates to:
  /// **'| 探针 | 结果 | 样本 | 耗时 | 风险 |'**
  String get coreInfraProbeReportHeader;

  /// No description provided for @coreInfraProbeReportSummary.
  ///
  /// In zh, this message translates to:
  /// **'通过 {passed} / {total}，异常 {warnings} 项。'**
  String coreInfraProbeReportSummary(int passed, int total, int warnings);

  /// No description provided for @coreInfraProbeQuoteSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'A 股实时快照（自选/详情/指数成分股共用）'**
  String get coreInfraProbeQuoteSnapshot;

  /// No description provided for @coreInfraProbeIndexSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'指数实时快照'**
  String get coreInfraProbeIndexSnapshot;

  /// No description provided for @coreInfraProbeKlineDaily.
  ///
  /// In zh, this message translates to:
  /// **'日 K 线（个股详情）'**
  String get coreInfraProbeKlineDaily;

  /// No description provided for @coreInfraProbeValuations.
  ///
  /// In zh, this message translates to:
  /// **'估值快照（个股详情估值卡）'**
  String get coreInfraProbeValuations;

  /// No description provided for @coreInfraProbeFinancials.
  ///
  /// In zh, this message translates to:
  /// **'财务指标（报告期/营收/利润）'**
  String get coreInfraProbeFinancials;

  /// No description provided for @coreInfraProbeIndexConstituents.
  ///
  /// In zh, this message translates to:
  /// **'指数成分股'**
  String get coreInfraProbeIndexConstituents;

  /// No description provided for @coreInfraProbeFundProfile.
  ///
  /// In zh, this message translates to:
  /// **'基金档案'**
  String get coreInfraProbeFundProfile;

  /// No description provided for @coreInfraProbeFundHoldings.
  ///
  /// In zh, this message translates to:
  /// **'基金持仓'**
  String get coreInfraProbeFundHoldings;

  /// No description provided for @coreInfraProbeFundSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'基金实时行情'**
  String get coreInfraProbeFundSnapshot;

  /// No description provided for @coreInfraProbeNewsHotList.
  ///
  /// In zh, this message translates to:
  /// **'热门话题（单流，上游已移除 tab_id）'**
  String get coreInfraProbeNewsHotList;

  /// No description provided for @coreInfraProbeNewsFlash.
  ///
  /// In zh, this message translates to:
  /// **'快讯列表'**
  String get coreInfraProbeNewsFlash;

  /// No description provided for @coreInfraProbeNewsStockTimeline.
  ///
  /// In zh, this message translates to:
  /// **'个股新闻'**
  String get coreInfraProbeNewsStockTimeline;

  /// No description provided for @coreInfraProbeTickerSearch.
  ///
  /// In zh, this message translates to:
  /// **'代码/名称搜索'**
  String get coreInfraProbeTickerSearch;

  /// No description provided for @fundAssetAllocationEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无资产配置数据'**
  String get fundAssetAllocationEmpty;

  /// No description provided for @fundAssetAllocationTitle.
  ///
  /// In zh, this message translates to:
  /// **'资产配置'**
  String get fundAssetAllocationTitle;

  /// No description provided for @fundAssetClassBond.
  ///
  /// In zh, this message translates to:
  /// **'债券'**
  String get fundAssetClassBond;

  /// No description provided for @fundAssetClassCash.
  ///
  /// In zh, this message translates to:
  /// **'现金'**
  String get fundAssetClassCash;

  /// No description provided for @fundAssetClassFund.
  ///
  /// In zh, this message translates to:
  /// **'基金'**
  String get fundAssetClassFund;

  /// No description provided for @fundAssetClassOther.
  ///
  /// In zh, this message translates to:
  /// **'其他'**
  String get fundAssetClassOther;

  /// No description provided for @fundAssetClassStock.
  ///
  /// In zh, this message translates to:
  /// **'股票'**
  String get fundAssetClassStock;

  /// No description provided for @fundAssetTypeBond.
  ///
  /// In zh, this message translates to:
  /// **'债券'**
  String get fundAssetTypeBond;

  /// No description provided for @fundAssetTypeFund.
  ///
  /// In zh, this message translates to:
  /// **'基金'**
  String get fundAssetTypeFund;

  /// No description provided for @fundAssetTypeStock.
  ///
  /// In zh, this message translates to:
  /// **'股票'**
  String get fundAssetTypeStock;

  /// No description provided for @fundBacktestAddCondition.
  ///
  /// In zh, this message translates to:
  /// **'添加条件'**
  String get fundBacktestAddCondition;

  /// No description provided for @fundBacktestArrayHint.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条条件将以 JSON 数组提交，需同时满足。'**
  String fundBacktestArrayHint(int count);

  /// No description provided for @fundBacktestBuyConditions.
  ///
  /// In zh, this message translates to:
  /// **'买入条件'**
  String get fundBacktestBuyConditions;

  /// No description provided for @fundBacktestClear.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get fundBacktestClear;

  /// No description provided for @fundBacktestConditionsDescription.
  ///
  /// In zh, this message translates to:
  /// **'买入与卖出条件都支持多条：单条按对象、多条按数组传给上游。频率支持 WEEKLY / MONTHLY。'**
  String get fundBacktestConditionsDescription;

  /// No description provided for @fundBacktestConditionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'回测条件'**
  String get fundBacktestConditionsTitle;

  /// No description provided for @fundBacktestCurveTitle.
  ///
  /// In zh, this message translates to:
  /// **'收益曲线（相对起始日）'**
  String get fundBacktestCurveTitle;

  /// No description provided for @fundBacktestDeleteCondition.
  ///
  /// In zh, this message translates to:
  /// **'删除该条件'**
  String get fundBacktestDeleteCondition;

  /// No description provided for @fundBacktestFrequency.
  ///
  /// In zh, this message translates to:
  /// **'买入频率'**
  String get fundBacktestFrequency;

  /// No description provided for @fundBacktestFrequencyMonthly.
  ///
  /// In zh, this message translates to:
  /// **'每月'**
  String get fundBacktestFrequencyMonthly;

  /// No description provided for @fundBacktestFrequencyWeekly.
  ///
  /// In zh, this message translates to:
  /// **'每周'**
  String get fundBacktestFrequencyWeekly;

  /// No description provided for @fundBacktestIndicatorDonchianChannel.
  ///
  /// In zh, this message translates to:
  /// **'趋势强弱'**
  String get fundBacktestIndicatorDonchianChannel;

  /// No description provided for @fundBacktestIndicatorFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'指标'**
  String get fundBacktestIndicatorFieldLabel;

  /// No description provided for @fundBacktestIndicatorLabel.
  ///
  /// In zh, this message translates to:
  /// **'{name}（{code}）'**
  String fundBacktestIndicatorLabel(String name, String code);

  /// No description provided for @fundBacktestIndicatorPositionGain.
  ///
  /// In zh, this message translates to:
  /// **'持仓收益率'**
  String get fundBacktestIndicatorPositionGain;

  /// No description provided for @fundBacktestIndicatorRsiPct.
  ///
  /// In zh, this message translates to:
  /// **'净值波动'**
  String get fundBacktestIndicatorRsiPct;

  /// No description provided for @fundBacktestIndicatorTrackIndexValuation.
  ///
  /// In zh, this message translates to:
  /// **'跟踪指数估值百分位'**
  String get fundBacktestIndicatorTrackIndexValuation;

  /// No description provided for @fundBacktestIndicatorsSheetDescription.
  ///
  /// In zh, this message translates to:
  /// **'type / value_kind 为上游定义值；状态型指标按 state_rules 的区间填写阈值，如「走强」对应 0 < 值 < 10。'**
  String get fundBacktestIndicatorsSheetDescription;

  /// No description provided for @fundBacktestIndicatorsSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'可用指标说明'**
  String get fundBacktestIndicatorsSheetTitle;

  /// No description provided for @fundBacktestIndicatorsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'指标说明'**
  String get fundBacktestIndicatorsTooltip;

  /// No description provided for @fundBacktestInvalidInput.
  ///
  /// In zh, this message translates to:
  /// **'请填写有效的阈值、买入次数与单次金额'**
  String get fundBacktestInvalidInput;

  /// No description provided for @fundBacktestMaxBuyCount.
  ///
  /// In zh, this message translates to:
  /// **'最大买入次数'**
  String get fundBacktestMaxBuyCount;

  /// No description provided for @fundBacktestMetaDescription.
  ///
  /// In zh, this message translates to:
  /// **'说明：{description}'**
  String fundBacktestMetaDescription(String description);

  /// No description provided for @fundBacktestMetaOperations.
  ///
  /// In zh, this message translates to:
  /// **'支持操作符：{operations}'**
  String fundBacktestMetaOperations(String operations);

  /// No description provided for @fundBacktestMetaType.
  ///
  /// In zh, this message translates to:
  /// **'类型：{type}（上游定义）'**
  String fundBacktestMetaType(String type);

  /// No description provided for @fundBacktestMetaUnit.
  ///
  /// In zh, this message translates to:
  /// **'单位：{unit}'**
  String fundBacktestMetaUnit(String unit);

  /// No description provided for @fundBacktestMetricExcessReturn.
  ///
  /// In zh, this message translates to:
  /// **'超额收益'**
  String get fundBacktestMetricExcessReturn;

  /// No description provided for @fundBacktestMetricFundReturn.
  ///
  /// In zh, this message translates to:
  /// **'基金收益'**
  String get fundBacktestMetricFundReturn;

  /// No description provided for @fundBacktestMetricStrategyReturn.
  ///
  /// In zh, this message translates to:
  /// **'策略收益'**
  String get fundBacktestMetricStrategyReturn;

  /// No description provided for @fundBacktestMetricWinRate.
  ///
  /// In zh, this message translates to:
  /// **'胜率'**
  String get fundBacktestMetricWinRate;

  /// No description provided for @fundBacktestNotRunMessage.
  ///
  /// In zh, this message translates to:
  /// **'设置条件后点「运行回测」，结果按上游口径展示。'**
  String get fundBacktestNotRunMessage;

  /// No description provided for @fundBacktestNotRunTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未运行回测'**
  String get fundBacktestNotRunTitle;

  /// No description provided for @fundBacktestPerBuyAmount.
  ///
  /// In zh, this message translates to:
  /// **'单次金额（元）'**
  String get fundBacktestPerBuyAmount;

  /// No description provided for @fundBacktestPickerDescription.
  ///
  /// In zh, this message translates to:
  /// **'选择一只基金后进入在线回测；回测条件与结果口径与基金详情页一致。'**
  String get fundBacktestPickerDescription;

  /// No description provided for @fundBacktestPickerNoMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的基金，试试代码或简称。'**
  String get fundBacktestPickerNoMatch;

  /// No description provided for @fundBacktestPickerSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索基金代码或名称，如 510300 / 沪深300ETF'**
  String get fundBacktestPickerSearchHint;

  /// No description provided for @fundBacktestPickerSearchResults.
  ///
  /// In zh, this message translates to:
  /// **'搜索结果'**
  String get fundBacktestPickerSearchResults;

  /// No description provided for @fundBacktestPickerWatchlist.
  ///
  /// In zh, this message translates to:
  /// **'自选基金（全部分组）'**
  String get fundBacktestPickerWatchlist;

  /// No description provided for @fundBacktestPickerWatchlistEmpty.
  ///
  /// In zh, this message translates to:
  /// **'自选里暂无基金，可用上方搜索选择。'**
  String get fundBacktestPickerWatchlistEmpty;

  /// No description provided for @fundBacktestResultTitle.
  ///
  /// In zh, this message translates to:
  /// **'回测结果'**
  String get fundBacktestResultTitle;

  /// No description provided for @fundBacktestRun.
  ///
  /// In zh, this message translates to:
  /// **'运行回测'**
  String get fundBacktestRun;

  /// No description provided for @fundBacktestSellConditions.
  ///
  /// In zh, this message translates to:
  /// **'卖出条件'**
  String get fundBacktestSellConditions;

  /// No description provided for @fundBacktestStateRuleSeparator.
  ///
  /// In zh, this message translates to:
  /// **'；'**
  String get fundBacktestStateRuleSeparator;

  /// No description provided for @fundBacktestStateRules.
  ///
  /// In zh, this message translates to:
  /// **'状态规则：{rules}'**
  String fundBacktestStateRules(String rules);

  /// No description provided for @fundBacktestSummary.
  ///
  /// In zh, this message translates to:
  /// **'{startDate} ~ {endDate} · {tradeCount} 笔交易'**
  String fundBacktestSummary(String startDate, String endDate, int tradeCount);

  /// No description provided for @fundBacktestThreshold.
  ///
  /// In zh, this message translates to:
  /// **'阈值'**
  String get fundBacktestThreshold;

  /// No description provided for @fundBacktestTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金回测'**
  String get fundBacktestTitle;

  /// No description provided for @fundBacktestTradeBuy.
  ///
  /// In zh, this message translates to:
  /// **'买入'**
  String get fundBacktestTradeBuy;

  /// No description provided for @fundBacktestTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get fundBacktestTradeDate;

  /// No description provided for @fundBacktestTradePriceSharesAmount.
  ///
  /// In zh, this message translates to:
  /// **'价格 / 份额 / 金额'**
  String get fundBacktestTradePriceSharesAmount;

  /// No description provided for @fundBacktestTradeProfit.
  ///
  /// In zh, this message translates to:
  /// **'交易收益'**
  String get fundBacktestTradeProfit;

  /// No description provided for @fundBacktestTradeSell.
  ///
  /// In zh, this message translates to:
  /// **'卖出'**
  String get fundBacktestTradeSell;

  /// No description provided for @fundBacktestTradeType.
  ///
  /// In zh, this message translates to:
  /// **'类型'**
  String get fundBacktestTradeType;

  /// No description provided for @fundBacktestTradesTitle.
  ///
  /// In zh, this message translates to:
  /// **'交易明细（前 20 笔）'**
  String get fundBacktestTradesTitle;

  /// No description provided for @fundBacktestValueKindNumeric.
  ///
  /// In zh, this message translates to:
  /// **'值类型：数值型'**
  String get fundBacktestValueKindNumeric;

  /// No description provided for @fundBacktestValueKindState.
  ///
  /// In zh, this message translates to:
  /// **'值类型：状态型（按下方区间填阈值）'**
  String get fundBacktestValueKindState;

  /// No description provided for @fundBalanceSheetEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无资产负债表数据'**
  String get fundBalanceSheetEmpty;

  /// No description provided for @fundBalanceSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'资产负债表'**
  String get fundBalanceSheetTitle;

  /// No description provided for @fundChargeBack.
  ///
  /// In zh, this message translates to:
  /// **'后端收费'**
  String get fundChargeBack;

  /// No description provided for @fundChargeFront.
  ///
  /// In zh, this message translates to:
  /// **'买入时收取'**
  String get fundChargeFront;

  /// No description provided for @fundCompanyEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无公司资料'**
  String get fundCompanyEmptyTitle;

  /// No description provided for @fundCompanyFundCount.
  ///
  /// In zh, this message translates to:
  /// **'基金数量'**
  String get fundCompanyFundCount;

  /// No description provided for @fundCompanyFundCountValue.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只'**
  String fundCompanyFundCountValue(int count);

  /// No description provided for @fundCompanyLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载基金公司…'**
  String get fundCompanyLoading;

  /// No description provided for @fundCompanyName.
  ///
  /// In zh, this message translates to:
  /// **'公司名称'**
  String get fundCompanyName;

  /// No description provided for @fundCompanyScale.
  ///
  /// In zh, this message translates to:
  /// **'管理规模'**
  String get fundCompanyScale;

  /// No description provided for @fundCompanyTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金公司'**
  String get fundCompanyTitle;

  /// No description provided for @fundCompanyType.
  ///
  /// In zh, this message translates to:
  /// **'公司类型'**
  String get fundCompanyType;

  /// No description provided for @fundDailyKlinesEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'该基金暂无场内日线行情（仅 ETF 支持）'**
  String get fundDailyKlinesEmptyMessage;

  /// No description provided for @fundDailyKlinesEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史日线'**
  String get fundDailyKlinesEmptyTitle;

  /// No description provided for @fundDailyKlinesErrorOnlyEtf.
  ///
  /// In zh, this message translates to:
  /// **'仅 ETF 支持场内日线行情'**
  String get fundDailyKlinesErrorOnlyEtf;

  /// No description provided for @fundDailyKlinesNoEtfData.
  ///
  /// In zh, this message translates to:
  /// **'该基金暂无场内日线行情'**
  String get fundDailyKlinesNoEtfData;

  /// No description provided for @fundDailyKlinesOnlyEtf.
  ///
  /// In zh, this message translates to:
  /// **'场内基金历史日线仅 ETF 支持'**
  String get fundDailyKlinesOnlyEtf;

  /// No description provided for @fundDailyKlinesReachedFloor.
  ///
  /// In zh, this message translates to:
  /// **'已到最早可查日期（近 {years} 年）'**
  String fundDailyKlinesReachedFloor(int years);

  /// No description provided for @fundDailyKlinesTitle.
  ///
  /// In zh, this message translates to:
  /// **'历史日线行情'**
  String get fundDailyKlinesTitle;

  /// No description provided for @fundDataTime.
  ///
  /// In zh, this message translates to:
  /// **'数据时间 {time}'**
  String fundDataTime(String time);

  /// No description provided for @fundDataTimeNone.
  ///
  /// In zh, this message translates to:
  /// **'数据时间 --'**
  String get fundDataTimeNone;

  /// No description provided for @fundDataTimeOffExchangeNoQuote.
  ///
  /// In zh, this message translates to:
  /// **'数据时间 -- · 场外基金无实时行情'**
  String get fundDataTimeOffExchangeNoQuote;

  /// No description provided for @fundDiagnosticsDimensions.
  ///
  /// In zh, this message translates to:
  /// **'基金诊断维度数据'**
  String get fundDiagnosticsDimensions;

  /// No description provided for @fundDiagnosticsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无诊断数据'**
  String get fundDiagnosticsEmpty;

  /// No description provided for @fundDiagnosticsPeerDimensions.
  ///
  /// In zh, this message translates to:
  /// **'同类基金诊断维度数据'**
  String get fundDiagnosticsPeerDimensions;

  /// No description provided for @fundDiagnosticsProfitRange.
  ///
  /// In zh, this message translates to:
  /// **'盈利区间'**
  String get fundDiagnosticsProfitRange;

  /// No description provided for @fundDiagnosticsResilience.
  ///
  /// In zh, this message translates to:
  /// **'韧性指标'**
  String get fundDiagnosticsResilience;

  /// No description provided for @fundDiagnosticsTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金诊断'**
  String get fundDiagnosticsTitle;

  /// No description provided for @fundDiagnosticsUpsideProbability.
  ///
  /// In zh, this message translates to:
  /// **'上涨概率'**
  String get fundDiagnosticsUpsideProbability;

  /// No description provided for @fundDividendDetailTitle.
  ///
  /// In zh, this message translates to:
  /// **'分红详情'**
  String get fundDividendDetailTitle;

  /// No description provided for @fundDividendExDate.
  ///
  /// In zh, this message translates to:
  /// **'除息 {date}'**
  String fundDividendExDate(String date);

  /// No description provided for @fundDividendExDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'除息日'**
  String get fundDividendExDateLabel;

  /// No description provided for @fundDividendPaymentDate.
  ///
  /// In zh, this message translates to:
  /// **'派息日'**
  String get fundDividendPaymentDate;

  /// No description provided for @fundDividendPerTenAfterTax.
  ///
  /// In zh, this message translates to:
  /// **'每 10 份（税后）'**
  String get fundDividendPerTenAfterTax;

  /// No description provided for @fundDividendPerTenBeforeTax.
  ///
  /// In zh, this message translates to:
  /// **'每 10 份（税前）'**
  String get fundDividendPerTenBeforeTax;

  /// No description provided for @fundDividendPerTenSummary.
  ///
  /// In zh, this message translates to:
  /// **'每 10 份 税前 {before} 元 · 税后 {after} 元'**
  String fundDividendPerTenSummary(String before, String after);

  /// No description provided for @fundDividendProfitBaseDate.
  ///
  /// In zh, this message translates to:
  /// **'收益基准日'**
  String get fundDividendProfitBaseDate;

  /// No description provided for @fundDividendProgress.
  ///
  /// In zh, this message translates to:
  /// **'进度'**
  String get fundDividendProgress;

  /// No description provided for @fundDividendPublishDate.
  ///
  /// In zh, this message translates to:
  /// **'发布日'**
  String get fundDividendPublishDate;

  /// No description provided for @fundDividendRecordDate.
  ///
  /// In zh, this message translates to:
  /// **'权益登记日'**
  String get fundDividendRecordDate;

  /// No description provided for @fundDividendReinvestDate.
  ///
  /// In zh, this message translates to:
  /// **'红利再投资日'**
  String get fundDividendReinvestDate;

  /// No description provided for @fundDividendRelatedDate.
  ///
  /// In zh, this message translates to:
  /// **'分红相关日'**
  String get fundDividendRelatedDate;

  /// No description provided for @fundDividendsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无分红记录'**
  String get fundDividendsEmpty;

  /// No description provided for @fundDividendsSummary.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 次 · 累计分红 {total}'**
  String fundDividendsSummary(int count, String total);

  /// No description provided for @fundDividendsTitle.
  ///
  /// In zh, this message translates to:
  /// **'分红记录'**
  String get fundDividendsTitle;

  /// No description provided for @fundEstablishedDate.
  ///
  /// In zh, this message translates to:
  /// **'成立日期'**
  String get fundEstablishedDate;

  /// No description provided for @fundFeeCustody.
  ///
  /// In zh, this message translates to:
  /// **'托管费'**
  String get fundFeeCustody;

  /// No description provided for @fundFeeManagement.
  ///
  /// In zh, this message translates to:
  /// **'管理费'**
  String get fundFeeManagement;

  /// No description provided for @fundFeePurchase.
  ///
  /// In zh, this message translates to:
  /// **'申购费'**
  String get fundFeePurchase;

  /// No description provided for @fundFeeRatesTitle.
  ///
  /// In zh, this message translates to:
  /// **'费率'**
  String get fundFeeRatesTitle;

  /// No description provided for @fundFeeRecurringInvestment.
  ///
  /// In zh, this message translates to:
  /// **'定投费'**
  String get fundFeeRecurringInvestment;

  /// No description provided for @fundFeeRedemption.
  ///
  /// In zh, this message translates to:
  /// **'赎回费'**
  String get fundFeeRedemption;

  /// No description provided for @fundFeeSalesService.
  ///
  /// In zh, this message translates to:
  /// **'销售服务费'**
  String get fundFeeSalesService;

  /// No description provided for @fundFinancialsAverageCurrentProfitPerUnit.
  ///
  /// In zh, this message translates to:
  /// **'平均每份本期利润'**
  String get fundFinancialsAverageCurrentProfitPerUnit;

  /// No description provided for @fundFinancialsAverageNavProfitMargin.
  ///
  /// In zh, this message translates to:
  /// **'平均净值利润率'**
  String get fundFinancialsAverageNavProfitMargin;

  /// No description provided for @fundFinancialsCumulativeNavGrowthRate.
  ///
  /// In zh, this message translates to:
  /// **'累计净值增长率'**
  String get fundFinancialsCumulativeNavGrowthRate;

  /// No description provided for @fundFinancialsCumulativeUnitNav.
  ///
  /// In zh, this message translates to:
  /// **'累计单位净值'**
  String get fundFinancialsCumulativeUnitNav;

  /// No description provided for @fundFinancialsCurrentIncome.
  ///
  /// In zh, this message translates to:
  /// **'本期收入'**
  String get fundFinancialsCurrentIncome;

  /// No description provided for @fundFinancialsCurrentProfit.
  ///
  /// In zh, this message translates to:
  /// **'本期利润'**
  String get fundFinancialsCurrentProfit;

  /// No description provided for @fundFinancialsDistributableProfit.
  ///
  /// In zh, this message translates to:
  /// **'可分配利润'**
  String get fundFinancialsDistributableProfit;

  /// No description provided for @fundFinancialsDistributableProfitPerUnit.
  ///
  /// In zh, this message translates to:
  /// **'每份可分配利润'**
  String get fundFinancialsDistributableProfitPerUnit;

  /// No description provided for @fundFinancialsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无财务指标'**
  String get fundFinancialsEmpty;

  /// No description provided for @fundFinancialsNavGrowthRate.
  ///
  /// In zh, this message translates to:
  /// **'净值增长率'**
  String get fundFinancialsNavGrowthRate;

  /// No description provided for @fundFinancialsNetAssetValue.
  ///
  /// In zh, this message translates to:
  /// **'基金资产净值'**
  String get fundFinancialsNetAssetValue;

  /// No description provided for @fundFinancialsPublishedOn.
  ///
  /// In zh, this message translates to:
  /// **'发布 {date}'**
  String fundFinancialsPublishedOn(String date);

  /// No description provided for @fundFinancialsTitle.
  ///
  /// In zh, this message translates to:
  /// **'财务指标'**
  String get fundFinancialsTitle;

  /// No description provided for @fundHolderAccountCount.
  ///
  /// In zh, this message translates to:
  /// **'基金份额持有人户数'**
  String get fundHolderAccountCount;

  /// No description provided for @fundHolderAccountCountValue.
  ///
  /// In zh, this message translates to:
  /// **'{count} 户'**
  String fundHolderAccountCountValue(int count);

  /// No description provided for @fundHolderAverageShares.
  ///
  /// In zh, this message translates to:
  /// **'平均每户持有基金份额'**
  String get fundHolderAverageShares;

  /// No description provided for @fundHolderIndividualRatio.
  ///
  /// In zh, this message translates to:
  /// **'个人投资者占比'**
  String get fundHolderIndividualRatio;

  /// No description provided for @fundHolderInstitutionRatio.
  ///
  /// In zh, this message translates to:
  /// **'机构投资者占比'**
  String get fundHolderInstitutionRatio;

  /// No description provided for @fundHolderScopeReportPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{scope} · 报告期 {date}'**
  String fundHolderScopeReportPeriod(String scope, String date);

  /// No description provided for @fundHolderSharesValue.
  ///
  /// In zh, this message translates to:
  /// **'{value} 份'**
  String fundHolderSharesValue(String value);

  /// No description provided for @fundHolderStaffRatio.
  ///
  /// In zh, this message translates to:
  /// **'管理人员工持有比例'**
  String get fundHolderStaffRatio;

  /// No description provided for @fundHolderTypeIndividual.
  ///
  /// In zh, this message translates to:
  /// **'个人'**
  String get fundHolderTypeIndividual;

  /// No description provided for @fundHolderTypeInstitution.
  ///
  /// In zh, this message translates to:
  /// **'机构'**
  String get fundHolderTypeInstitution;

  /// No description provided for @fundHoldersTitle.
  ///
  /// In zh, this message translates to:
  /// **'持有人结构'**
  String get fundHoldersTitle;

  /// No description provided for @fundHoldingAssetName.
  ///
  /// In zh, this message translates to:
  /// **'资产名称'**
  String get fundHoldingAssetName;

  /// No description provided for @fundHoldingAssetType.
  ///
  /// In zh, this message translates to:
  /// **'资产类型'**
  String get fundHoldingAssetType;

  /// No description provided for @fundHoldingCode.
  ///
  /// In zh, this message translates to:
  /// **'代码'**
  String get fundHoldingCode;

  /// No description provided for @fundHoldingGroupTitle.
  ///
  /// In zh, this message translates to:
  /// **'{group}（{count}）'**
  String fundHoldingGroupTitle(String group, int count);

  /// No description provided for @fundHoldingHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史持仓'**
  String get fundHoldingHistoryEmpty;

  /// No description provided for @fundHoldingHistoryPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{date} 报告期'**
  String fundHoldingHistoryPeriod(String date);

  /// No description provided for @fundHoldingHistoryTitle.
  ///
  /// In zh, this message translates to:
  /// **'历史持仓'**
  String get fundHoldingHistoryTitle;

  /// No description provided for @fundHoldingMarketValue.
  ///
  /// In zh, this message translates to:
  /// **'持仓市值 {value}'**
  String fundHoldingMarketValue(String value);

  /// No description provided for @fundHoldingNavRatio.
  ///
  /// In zh, this message translates to:
  /// **'占净值比'**
  String get fundHoldingNavRatio;

  /// No description provided for @fundHoldingPeriodChange.
  ///
  /// In zh, this message translates to:
  /// **'报告期增减'**
  String get fundHoldingPeriodChange;

  /// No description provided for @fundHoldingPositionCount.
  ///
  /// In zh, this message translates to:
  /// **'持仓数量'**
  String get fundHoldingPositionCount;

  /// No description provided for @fundHoldingRank.
  ///
  /// In zh, this message translates to:
  /// **'持仓排名'**
  String get fundHoldingRank;

  /// No description provided for @fundHoldingSecurityMarketValueRatio.
  ///
  /// In zh, this message translates to:
  /// **'证券市值占比'**
  String get fundHoldingSecurityMarketValueRatio;

  /// No description provided for @fundHoldingVsPrior.
  ///
  /// In zh, this message translates to:
  /// **'较上期'**
  String get fundHoldingVsPrior;

  /// No description provided for @fundHoldingsBondAssets.
  ///
  /// In zh, this message translates to:
  /// **'债券资产'**
  String get fundHoldingsBondAssets;

  /// No description provided for @fundHoldingsConcentration.
  ///
  /// In zh, this message translates to:
  /// **'集中度'**
  String get fundHoldingsConcentration;

  /// No description provided for @fundHoldingsEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无持仓数据'**
  String get fundHoldingsEmpty;

  /// No description provided for @fundHoldingsFundAssets.
  ///
  /// In zh, this message translates to:
  /// **'基金资产'**
  String get fundHoldingsFundAssets;

  /// No description provided for @fundHoldingsMainIndustry.
  ///
  /// In zh, this message translates to:
  /// **'主要持仓行业'**
  String get fundHoldingsMainIndustry;

  /// No description provided for @fundHoldingsMarketValueLabel.
  ///
  /// In zh, this message translates to:
  /// **'持仓市值'**
  String get fundHoldingsMarketValueLabel;

  /// No description provided for @fundHoldingsStockAssets.
  ///
  /// In zh, this message translates to:
  /// **'股票资产'**
  String get fundHoldingsStockAssets;

  /// No description provided for @fundHoldingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'重仓持仓'**
  String get fundHoldingsTitle;

  /// No description provided for @fundHoldingsTurnoverRate.
  ///
  /// In zh, this message translates to:
  /// **'换手率'**
  String get fundHoldingsTurnoverRate;

  /// No description provided for @fundIncomeStatementEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无利润表数据'**
  String get fundIncomeStatementEmpty;

  /// No description provided for @fundIncomeStatementTitle.
  ///
  /// In zh, this message translates to:
  /// **'利润表'**
  String get fundIncomeStatementTitle;

  /// No description provided for @fundIndicatorChartSemantics.
  ///
  /// In zh, this message translates to:
  /// **'基金指标走势，共 {tradingDays} 个交易日；最新 RSI {rsi}、唐奇安通道 {donchian}、估值百分位 {pePercentile}%'**
  String fundIndicatorChartSemantics(
    int tradingDays,
    String rsi,
    String donchian,
    String pePercentile,
  );

  /// No description provided for @fundIndicatorHistoryDescription.
  ///
  /// In zh, this message translates to:
  /// **'净值波动（RSI）为 0–100 指标；趋势强弱（唐奇安通道）为区间位置（可负）；估值百分位为跟踪指数 PE TTM 五年分位。三条曲线各自归一化展示。'**
  String get fundIndicatorHistoryDescription;

  /// No description provided for @fundIndicatorHistoryEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史业绩指标'**
  String get fundIndicatorHistoryEmpty;

  /// No description provided for @fundIndicatorHistoryTitle.
  ///
  /// In zh, this message translates to:
  /// **'历史业绩指标'**
  String get fundIndicatorHistoryTitle;

  /// No description provided for @fundIndicatorLatest.
  ///
  /// In zh, this message translates to:
  /// **'最新 {date}'**
  String fundIndicatorLatest(String date);

  /// No description provided for @fundIndicatorNavVolatility.
  ///
  /// In zh, this message translates to:
  /// **'净值波动（RSI）'**
  String get fundIndicatorNavVolatility;

  /// No description provided for @fundIndicatorTooltipDonchian.
  ///
  /// In zh, this message translates to:
  /// **'趋势强弱（唐奇安） {value}'**
  String fundIndicatorTooltipDonchian(String value);

  /// No description provided for @fundIndicatorTooltipRsi.
  ///
  /// In zh, this message translates to:
  /// **'净值波动（RSI） {value}'**
  String fundIndicatorTooltipRsi(String value);

  /// No description provided for @fundIndicatorTooltipValuation.
  ///
  /// In zh, this message translates to:
  /// **'估值百分位 {value}%'**
  String fundIndicatorTooltipValuation(String value);

  /// No description provided for @fundIndicatorTrendStrength.
  ///
  /// In zh, this message translates to:
  /// **'趋势强弱（唐奇安通道）'**
  String get fundIndicatorTrendStrength;

  /// No description provided for @fundIndicatorValuationPercentile.
  ///
  /// In zh, this message translates to:
  /// **'估值百分位（跟踪指数 PE TTM 五年分位）'**
  String get fundIndicatorValuationPercentile;

  /// No description provided for @fundIndustryAllocationEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无行业配置数据'**
  String get fundIndustryAllocationEmpty;

  /// No description provided for @fundIndustryAllocationTitle.
  ///
  /// In zh, this message translates to:
  /// **'行业配置'**
  String get fundIndustryAllocationTitle;

  /// No description provided for @fundKlineChange.
  ///
  /// In zh, this message translates to:
  /// **'涨跌'**
  String get fundKlineChange;

  /// No description provided for @fundKlineClose.
  ///
  /// In zh, this message translates to:
  /// **'收盘'**
  String get fundKlineClose;

  /// No description provided for @fundKlineDate.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get fundKlineDate;

  /// No description provided for @fundManagerAnnualizedReturn.
  ///
  /// In zh, this message translates to:
  /// **'年化收益率'**
  String get fundManagerAnnualizedReturn;

  /// No description provided for @fundManagerAwards.
  ///
  /// In zh, this message translates to:
  /// **'获奖经历'**
  String get fundManagerAwards;

  /// No description provided for @fundManagerCareerHistory.
  ///
  /// In zh, this message translates to:
  /// **'从业经历'**
  String get fundManagerCareerHistory;

  /// No description provided for @fundManagerCompany.
  ///
  /// In zh, this message translates to:
  /// **'所属公司'**
  String get fundManagerCompany;

  /// No description provided for @fundManagerDegree.
  ///
  /// In zh, this message translates to:
  /// **'学历'**
  String get fundManagerDegree;

  /// No description provided for @fundManagerEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无经理资料'**
  String get fundManagerEmptyTitle;

  /// No description provided for @fundManagerExperienceEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无从业经历'**
  String get fundManagerExperienceEmpty;

  /// No description provided for @fundManagerExperienceTitle.
  ///
  /// In zh, this message translates to:
  /// **'代表持仓'**
  String get fundManagerExperienceTitle;

  /// No description provided for @fundManagerIndustryPreference.
  ///
  /// In zh, this message translates to:
  /// **'行业偏好'**
  String get fundManagerIndustryPreference;

  /// No description provided for @fundManagerInvestmentPhilosophy.
  ///
  /// In zh, this message translates to:
  /// **'投资理念'**
  String get fundManagerInvestmentPhilosophy;

  /// No description provided for @fundManagerLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载经理数据…'**
  String get fundManagerLoading;

  /// No description provided for @fundManagerMaxReturn.
  ///
  /// In zh, this message translates to:
  /// **'最大收益率'**
  String get fundManagerMaxReturn;

  /// No description provided for @fundManagerName.
  ///
  /// In zh, this message translates to:
  /// **'姓名'**
  String get fundManagerName;

  /// No description provided for @fundManagerNoIndustryPreference.
  ///
  /// In zh, this message translates to:
  /// **'暂无行业偏好'**
  String get fundManagerNoIndustryPreference;

  /// No description provided for @fundManagerNoPhilosophy.
  ///
  /// In zh, this message translates to:
  /// **'暂无投资理念'**
  String get fundManagerNoPhilosophy;

  /// No description provided for @fundManagerOthersCount.
  ///
  /// In zh, this message translates to:
  /// **'等 {count} 人'**
  String fundManagerOthersCount(int count);

  /// No description provided for @fundManagerPerformanceNoData.
  ///
  /// In zh, this message translates to:
  /// **'暂无业绩数据'**
  String get fundManagerPerformanceNoData;

  /// No description provided for @fundManagerPerformanceTitle.
  ///
  /// In zh, this message translates to:
  /// **'业绩走势'**
  String get fundManagerPerformanceTitle;

  /// No description provided for @fundManagerPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择基金经理'**
  String get fundManagerPickerTitle;

  /// No description provided for @fundManagerRadarComparison.
  ///
  /// In zh, this message translates to:
  /// **'雷达图对比'**
  String get fundManagerRadarComparison;

  /// No description provided for @fundManagerRadarEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无雷达对比数据'**
  String get fundManagerRadarEmpty;

  /// No description provided for @fundManagerRepresentativeFund.
  ///
  /// In zh, this message translates to:
  /// **'代表基金'**
  String get fundManagerRepresentativeFund;

  /// No description provided for @fundManagerReturnBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'基准收益率'**
  String get fundManagerReturnBenchmark;

  /// No description provided for @fundManagerReturnManager.
  ///
  /// In zh, this message translates to:
  /// **'基金经理收益率'**
  String get fundManagerReturnManager;

  /// No description provided for @fundManagerReturnPeer.
  ///
  /// In zh, this message translates to:
  /// **'同类收益率'**
  String get fundManagerReturnPeer;

  /// No description provided for @fundManagerSex.
  ///
  /// In zh, this message translates to:
  /// **'性别'**
  String get fundManagerSex;

  /// No description provided for @fundManagerSexFemale.
  ///
  /// In zh, this message translates to:
  /// **'女'**
  String get fundManagerSexFemale;

  /// No description provided for @fundManagerSexMale.
  ///
  /// In zh, this message translates to:
  /// **'男'**
  String get fundManagerSexMale;

  /// No description provided for @fundManagerStyleTitle.
  ///
  /// In zh, this message translates to:
  /// **'投资风格'**
  String get fundManagerStyleTitle;

  /// No description provided for @fundManagerTenureDays.
  ///
  /// In zh, this message translates to:
  /// **'任职天数'**
  String get fundManagerTenureDays;

  /// No description provided for @fundManagerTenureDaysValue.
  ///
  /// In zh, this message translates to:
  /// **'{days} 天'**
  String fundManagerTenureDaysValue(int days);

  /// No description provided for @fundManagerTenureLabelValue.
  ///
  /// In zh, this message translates to:
  /// **'任职 {value}'**
  String fundManagerTenureLabelValue(String value);

  /// No description provided for @fundManagerTenurePeriod.
  ///
  /// In zh, this message translates to:
  /// **'任职起止'**
  String get fundManagerTenurePeriod;

  /// No description provided for @fundManagerTenurePresent.
  ///
  /// In zh, this message translates to:
  /// **'至今'**
  String get fundManagerTenurePresent;

  /// No description provided for @fundManagerTenureReturn.
  ///
  /// In zh, this message translates to:
  /// **'任职回报'**
  String get fundManagerTenureReturn;

  /// No description provided for @fundManagerTenureReturnValue.
  ///
  /// In zh, this message translates to:
  /// **'任职回报 {value}'**
  String fundManagerTenureReturnValue(String value);

  /// No description provided for @fundManagerTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金经理'**
  String get fundManagerTitle;

  /// No description provided for @fundManagerTopHoldings.
  ///
  /// In zh, this message translates to:
  /// **'重仓资产'**
  String get fundManagerTopHoldings;

  /// No description provided for @fundManagerTotalScale.
  ///
  /// In zh, this message translates to:
  /// **'管理基金总规模'**
  String get fundManagerTotalScale;

  /// No description provided for @fundManagerViewMore.
  ///
  /// In zh, this message translates to:
  /// **'查看更多经理'**
  String get fundManagerViewMore;

  /// No description provided for @fundMaxDrawdown.
  ///
  /// In zh, this message translates to:
  /// **'最大回撤'**
  String get fundMaxDrawdown;

  /// No description provided for @fundNavDateOffExchangeNoQuote.
  ///
  /// In zh, this message translates to:
  /// **'净值日期 {date} · 场外基金无实时行情'**
  String fundNavDateOffExchangeNoQuote(String date);

  /// No description provided for @fundNavEmpty.
  ///
  /// In zh, this message translates to:
  /// **'暂无走势数据'**
  String get fundNavEmpty;

  /// No description provided for @fundNavLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'走势加载失败，请稍后重试'**
  String get fundNavLoadFailed;

  /// No description provided for @fundNavSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'净值走势'**
  String get fundNavSectionTitle;

  /// No description provided for @fundNavStaleWarning.
  ///
  /// In zh, this message translates to:
  /// **'最新净值已超过 3 个月，数据可能过时'**
  String get fundNavStaleWarning;

  /// No description provided for @fundNavTypeAdjusted.
  ///
  /// In zh, this message translates to:
  /// **'复权净值'**
  String get fundNavTypeAdjusted;

  /// No description provided for @fundNewsEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'稍后再来看看'**
  String get fundNewsEmptyMessage;

  /// No description provided for @fundNewsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无基金资讯'**
  String get fundNewsEmptyTitle;

  /// No description provided for @fundNewsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载基金资讯…'**
  String get fundNewsLoading;

  /// No description provided for @fundNewsReadTag.
  ///
  /// In zh, this message translates to:
  /// **'已读'**
  String get fundNewsReadTag;

  /// No description provided for @fundNewsTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金资讯'**
  String get fundNewsTitle;

  /// No description provided for @fundOfferingsEmptyActiveMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前没有正在募集的基金'**
  String get fundOfferingsEmptyActiveMessage;

  /// No description provided for @fundOfferingsEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'暂无{status}的基金'**
  String fundOfferingsEmptyTitle(String status);

  /// No description provided for @fundOfferingsEmptyUpcomingMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前没有即将募集的基金'**
  String get fundOfferingsEmptyUpcomingMessage;

  /// No description provided for @fundOfferingsLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在加载基金募集列表…'**
  String get fundOfferingsLoading;

  /// No description provided for @fundOfferingsPeriodRange.
  ///
  /// In zh, this message translates to:
  /// **'募集期 {start} ~ {end}'**
  String fundOfferingsPeriodRange(String start, String end);

  /// No description provided for @fundOfferingsTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金募集'**
  String get fundOfferingsTitle;

  /// No description provided for @fundOutlookRange.
  ///
  /// In zh, this message translates to:
  /// **'区间'**
  String get fundOutlookRange;

  /// No description provided for @fundOutlookValue.
  ///
  /// In zh, this message translates to:
  /// **'数值'**
  String get fundOutlookValue;

  /// No description provided for @fundPeerMaxDrawdown.
  ///
  /// In zh, this message translates to:
  /// **'同类回撤'**
  String get fundPeerMaxDrawdown;

  /// No description provided for @fundPeerSharpe.
  ///
  /// In zh, this message translates to:
  /// **'同类夏普'**
  String get fundPeerSharpe;

  /// No description provided for @fundPerShareYuan.
  ///
  /// In zh, this message translates to:
  /// **'{value} 元/份'**
  String fundPerShareYuan(String value);

  /// No description provided for @fundPeriodColumn.
  ///
  /// In zh, this message translates to:
  /// **'周期'**
  String get fundPeriodColumn;

  /// No description provided for @fundProfileScale.
  ///
  /// In zh, this message translates to:
  /// **'基金规模'**
  String get fundProfileScale;

  /// No description provided for @fundProfileTitle.
  ///
  /// In zh, this message translates to:
  /// **'基金基本资料'**
  String get fundProfileTitle;

  /// No description provided for @fundProfileUnitNav.
  ///
  /// In zh, this message translates to:
  /// **'单位净值'**
  String get fundProfileUnitNav;

  /// No description provided for @fundRange1Month.
  ///
  /// In zh, this message translates to:
  /// **'近1月'**
  String get fundRange1Month;

  /// No description provided for @fundRange1Week.
  ///
  /// In zh, this message translates to:
  /// **'近1周'**
  String get fundRange1Week;

  /// No description provided for @fundRange1Year.
  ///
  /// In zh, this message translates to:
  /// **'近1年'**
  String get fundRange1Year;

  /// No description provided for @fundRange2Years.
  ///
  /// In zh, this message translates to:
  /// **'近2年'**
  String get fundRange2Years;

  /// No description provided for @fundRange3Months.
  ///
  /// In zh, this message translates to:
  /// **'近3月'**
  String get fundRange3Months;

  /// No description provided for @fundRange3Years.
  ///
  /// In zh, this message translates to:
  /// **'近3年'**
  String get fundRange3Years;

  /// No description provided for @fundRange5Years.
  ///
  /// In zh, this message translates to:
  /// **'近5年'**
  String get fundRange5Years;

  /// No description provided for @fundRange6Months.
  ///
  /// In zh, this message translates to:
  /// **'近半年'**
  String get fundRange6Months;

  /// No description provided for @fundRangeSinceInception.
  ///
  /// In zh, this message translates to:
  /// **'成立以来'**
  String get fundRangeSinceInception;

  /// No description provided for @fundRangeYtd.
  ///
  /// In zh, this message translates to:
  /// **'今年以来'**
  String get fundRangeYtd;

  /// No description provided for @fundRateAnnualSuffix.
  ///
  /// In zh, this message translates to:
  /// **'/年'**
  String get fundRateAnnualSuffix;

  /// No description provided for @fundRealtimeUnavailableNavFallback.
  ///
  /// In zh, this message translates to:
  /// **'实时行情暂不可用，展示最新单位净值'**
  String get fundRealtimeUnavailableNavFallback;

  /// No description provided for @fundReportPeriodValue.
  ///
  /// In zh, this message translates to:
  /// **'报告期 {period}'**
  String fundReportPeriodValue(String period);

  /// No description provided for @fundReportTypeAnnual.
  ///
  /// In zh, this message translates to:
  /// **'年报'**
  String get fundReportTypeAnnual;

  /// No description provided for @fundReportTypeQuarter.
  ///
  /// In zh, this message translates to:
  /// **'季度'**
  String get fundReportTypeQuarter;

  /// No description provided for @fundReportingPeriod.
  ///
  /// In zh, this message translates to:
  /// **'报告期'**
  String get fundReportingPeriod;

  /// No description provided for @fundReturnsTitle.
  ///
  /// In zh, this message translates to:
  /// **'区间收益'**
  String get fundReturnsTitle;

  /// No description provided for @fundScoreAntiRisk.
  ///
  /// In zh, this message translates to:
  /// **'抗风险'**
  String get fundScoreAntiRisk;

  /// No description provided for @fundScoreCompany.
  ///
  /// In zh, this message translates to:
  /// **'公司'**
  String get fundScoreCompany;

  /// No description provided for @fundScoreComposite.
  ///
  /// In zh, this message translates to:
  /// **'综合'**
  String get fundScoreComposite;

  /// No description provided for @fundScoreFundamentals.
  ///
  /// In zh, this message translates to:
  /// **'基本面'**
  String get fundScoreFundamentals;

  /// No description provided for @fundScoreManager.
  ///
  /// In zh, this message translates to:
  /// **'经理'**
  String get fundScoreManager;

  /// No description provided for @fundScoreReturn.
  ///
  /// In zh, this message translates to:
  /// **'收益'**
  String get fundScoreReturn;

  /// No description provided for @fundScoreYear.
  ///
  /// In zh, this message translates to:
  /// **'{year}年'**
  String fundScoreYear(String year);

  /// No description provided for @fundShareLabel.
  ///
  /// In zh, this message translates to:
  /// **'基金摘要'**
  String get fundShareLabel;

  /// No description provided for @fundShareTooltip.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get fundShareTooltip;

  /// No description provided for @fundSharpe.
  ///
  /// In zh, this message translates to:
  /// **'夏普'**
  String get fundSharpe;

  /// No description provided for @fundTabFinance.
  ///
  /// In zh, this message translates to:
  /// **'财务'**
  String get fundTabFinance;

  /// No description provided for @fundTabHoldings.
  ///
  /// In zh, this message translates to:
  /// **'持仓'**
  String get fundTabHoldings;

  /// No description provided for @fundTabInfo.
  ///
  /// In zh, this message translates to:
  /// **'资料'**
  String get fundTabInfo;

  /// No description provided for @fundTabOverview.
  ///
  /// In zh, this message translates to:
  /// **'概览'**
  String get fundTabOverview;

  /// No description provided for @fundTabRating.
  ///
  /// In zh, this message translates to:
  /// **'评价'**
  String get fundTabRating;

  /// No description provided for @fundTablePeerAverage.
  ///
  /// In zh, this message translates to:
  /// **'同类均值'**
  String get fundTablePeerAverage;

  /// No description provided for @fundTablePeerTotal.
  ///
  /// In zh, this message translates to:
  /// **'同类总数'**
  String get fundTablePeerTotal;

  /// No description provided for @fundTableRank.
  ///
  /// In zh, this message translates to:
  /// **'排名'**
  String get fundTableRank;

  /// No description provided for @fundTableReturn.
  ///
  /// In zh, this message translates to:
  /// **'收益率'**
  String get fundTableReturn;

  /// No description provided for @fundTopHoldersTitle.
  ///
  /// In zh, this message translates to:
  /// **'前十大持有人'**
  String get fundTopHoldersTitle;

  /// No description provided for @fundTradeRulesTitle.
  ///
  /// In zh, this message translates to:
  /// **'交易规则'**
  String get fundTradeRulesTitle;

  /// No description provided for @fundYuanAmount.
  ///
  /// In zh, this message translates to:
  /// **'{value} 元'**
  String fundYuanAmount(String value);

  /// No description provided for @marketSpecialAShareStockCount.
  ///
  /// In zh, this message translates to:
  /// **'A 股 {count} 只'**
  String marketSpecialAShareStockCount(int count);

  /// No description provided for @marketSpecialAbnormalMonitorTitle.
  ///
  /// In zh, this message translates to:
  /// **'异动监控'**
  String get marketSpecialAbnormalMonitorTitle;

  /// No description provided for @marketSpecialAboutData.
  ///
  /// In zh, this message translates to:
  /// **'关于数据'**
  String get marketSpecialAboutData;

  /// No description provided for @marketSpecialAllMarketIndices.
  ///
  /// In zh, this message translates to:
  /// **'全部大盘指数'**
  String get marketSpecialAllMarketIndices;

  /// No description provided for @marketSpecialAnomalyFallbackTag.
  ///
  /// In zh, this message translates to:
  /// **'异动'**
  String get marketSpecialAnomalyFallbackTag;

  /// No description provided for @marketSpecialAnomalyTabDaily.
  ///
  /// In zh, this message translates to:
  /// **'当日解读'**
  String get marketSpecialAnomalyTabDaily;

  /// No description provided for @marketSpecialAnomalyTabHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史回顾'**
  String get marketSpecialAnomalyTabHistory;

  /// No description provided for @marketSpecialAnomalyTabMonitor.
  ///
  /// In zh, this message translates to:
  /// **'监控'**
  String get marketSpecialAnomalyTabMonitor;

  /// No description provided for @marketSpecialAnomalyTitle.
  ///
  /// In zh, this message translates to:
  /// **'异动'**
  String get marketSpecialAnomalyTitle;

  /// No description provided for @marketSpecialAuctionAShareOnly.
  ///
  /// In zh, this message translates to:
  /// **'集合竞价仅支持 A 股代码'**
  String get marketSpecialAuctionAShareOnly;

  /// No description provided for @marketSpecialAuctionAmount.
  ///
  /// In zh, this message translates to:
  /// **'竞价额 {value}'**
  String marketSpecialAuctionAmount(String value);

  /// No description provided for @marketSpecialAuctionAmountLabel.
  ///
  /// In zh, this message translates to:
  /// **'竞价额'**
  String get marketSpecialAuctionAmountLabel;

  /// No description provided for @marketSpecialAuctionBenchmarkDescription.
  ///
  /// In zh, this message translates to:
  /// **'基准取自所选交易日集合竞价表现突出的个股，点击名称进入个股详情。'**
  String get marketSpecialAuctionBenchmarkDescription;

  /// No description provided for @marketSpecialAuctionBenchmarkTitle.
  ///
  /// In zh, this message translates to:
  /// **'短线风向标竞价基准'**
  String get marketSpecialAuctionBenchmarkTitle;

  /// No description provided for @marketSpecialAuctionChangePct.
  ///
  /// In zh, this message translates to:
  /// **'竞价涨幅'**
  String get marketSpecialAuctionChangePct;

  /// No description provided for @marketSpecialAuctionCodeHint.
  ///
  /// In zh, this message translates to:
  /// **'代码用逗号分隔，如 600519.SH,000001.SZ'**
  String get marketSpecialAuctionCodeHint;

  /// No description provided for @marketSpecialAuctionInputHint.
  ///
  /// In zh, this message translates to:
  /// **'默认带出自选中的 A 股；集合竞价 09:15–09:25 更新'**
  String get marketSpecialAuctionInputHint;

  /// No description provided for @marketSpecialAuctionInputPrompt.
  ///
  /// In zh, this message translates to:
  /// **'输入股票代码查看竞价'**
  String get marketSpecialAuctionInputPrompt;

  /// No description provided for @marketSpecialAuctionLiveWindow.
  ///
  /// In zh, this message translates to:
  /// **'竞价进行中 09:15–09:25'**
  String get marketSpecialAuctionLiveWindow;

  /// No description provided for @marketSpecialAuctionNotReady.
  ///
  /// In zh, this message translates to:
  /// **'竞价数据未就绪'**
  String get marketSpecialAuctionNotReady;

  /// No description provided for @marketSpecialAuctionOutsideWindow.
  ///
  /// In zh, this message translates to:
  /// **'非竞价时段，快照为开盘终态'**
  String get marketSpecialAuctionOutsideWindow;

  /// No description provided for @marketSpecialAuctionPriceCaption.
  ///
  /// In zh, this message translates to:
  /// **'竞价价'**
  String get marketSpecialAuctionPriceCaption;

  /// No description provided for @marketSpecialAuctionSnapshotFootnote.
  ///
  /// In zh, this message translates to:
  /// **'竞价价为匹配价；未匹配量正数表示买方占优、负数卖方占优；点击行查看竞价额、换手与流通市值等完整字段。'**
  String get marketSpecialAuctionSnapshotFootnote;

  /// No description provided for @marketSpecialAuctionSnapshotPending.
  ///
  /// In zh, this message translates to:
  /// **'服务端尚未生成当日快照，稍后下拉刷新'**
  String get marketSpecialAuctionSnapshotPending;

  /// No description provided for @marketSpecialAuctionTabBenchmark.
  ///
  /// In zh, this message translates to:
  /// **'竞价基准'**
  String get marketSpecialAuctionTabBenchmark;

  /// No description provided for @marketSpecialAuctionTabOpportunities.
  ///
  /// In zh, this message translates to:
  /// **'竞价机会'**
  String get marketSpecialAuctionTabOpportunities;

  /// No description provided for @marketSpecialAuctionTabSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'竞价快照'**
  String get marketSpecialAuctionTabSnapshot;

  /// No description provided for @marketSpecialAuctionTitle.
  ///
  /// In zh, this message translates to:
  /// **'集合竞价'**
  String get marketSpecialAuctionTitle;

  /// No description provided for @marketSpecialAuctionTurnover.
  ///
  /// In zh, this message translates to:
  /// **'竞价换手'**
  String get marketSpecialAuctionTurnover;

  /// No description provided for @marketSpecialAuctionValue.
  ///
  /// In zh, this message translates to:
  /// **'竞价金额'**
  String get marketSpecialAuctionValue;

  /// No description provided for @marketSpecialAuctionVolumeLabel.
  ///
  /// In zh, this message translates to:
  /// **'竞价量'**
  String get marketSpecialAuctionVolumeLabel;

  /// No description provided for @marketSpecialAuctionVsPrevVolume.
  ///
  /// In zh, this message translates to:
  /// **'竞价量 / 昨日量'**
  String get marketSpecialAuctionVsPrevVolume;

  /// No description provided for @marketSpecialAuctionYesterdayRatio.
  ///
  /// In zh, this message translates to:
  /// **'昨日成交比'**
  String get marketSpecialAuctionYesterdayRatio;

  /// No description provided for @marketSpecialAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get marketSpecialAuto;

  /// No description provided for @marketSpecialAutoLatestTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'自动（最新交易日）'**
  String get marketSpecialAutoLatestTradeDate;

  /// No description provided for @marketSpecialBenchmarkDate.
  ///
  /// In zh, this message translates to:
  /// **'基准日 {date}'**
  String marketSpecialBenchmarkDate(String date);

  /// No description provided for @marketSpecialBoardTiers.
  ///
  /// In zh, this message translates to:
  /// **'连板层级'**
  String get marketSpecialBoardTiers;

  /// No description provided for @marketSpecialBoardsUnit.
  ///
  /// In zh, this message translates to:
  /// **'{count} 板'**
  String marketSpecialBoardsUnit(int count);

  /// No description provided for @marketSpecialBuyAmount.
  ///
  /// In zh, this message translates to:
  /// **'买入额'**
  String get marketSpecialBuyAmount;

  /// No description provided for @marketSpecialBuyCount.
  ///
  /// In zh, this message translates to:
  /// **'买入家数'**
  String get marketSpecialBuyCount;

  /// No description provided for @marketSpecialBuySeats.
  ///
  /// In zh, this message translates to:
  /// **'买入营业部'**
  String get marketSpecialBuySeats;

  /// No description provided for @marketSpecialBuyValue.
  ///
  /// In zh, this message translates to:
  /// **'买 {value}'**
  String marketSpecialBuyValue(String value);

  /// No description provided for @marketSpecialChange.
  ///
  /// In zh, this message translates to:
  /// **'增减'**
  String get marketSpecialChange;

  /// No description provided for @marketSpecialChangeDateOrRetry.
  ///
  /// In zh, this message translates to:
  /// **'换一个交易日或稍后重试。'**
  String get marketSpecialChangeDateOrRetry;

  /// No description provided for @marketSpecialChangePct.
  ///
  /// In zh, this message translates to:
  /// **'涨跌幅'**
  String get marketSpecialChangePct;

  /// No description provided for @marketSpecialCheckBackLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后再看'**
  String get marketSpecialCheckBackLater;

  /// No description provided for @marketSpecialClassicTrackRecord.
  ///
  /// In zh, this message translates to:
  /// **'经典战绩'**
  String get marketSpecialClassicTrackRecord;

  /// No description provided for @marketSpecialCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get marketSpecialCollapse;

  /// No description provided for @marketSpecialConcepts.
  ///
  /// In zh, this message translates to:
  /// **'概念'**
  String get marketSpecialConcepts;

  /// No description provided for @marketSpecialConsecutiveBoardCount.
  ///
  /// In zh, this message translates to:
  /// **'连板计数'**
  String get marketSpecialConsecutiveBoardCount;

  /// No description provided for @marketSpecialConsecutiveBoards.
  ///
  /// In zh, this message translates to:
  /// **'连板'**
  String get marketSpecialConsecutiveBoards;

  /// No description provided for @marketSpecialContinueSwipeToLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'继续上滑加载更多'**
  String get marketSpecialContinueSwipeToLoadMore;

  /// No description provided for @marketSpecialContractCode.
  ///
  /// In zh, this message translates to:
  /// **'合约代码'**
  String get marketSpecialContractCode;

  /// No description provided for @marketSpecialCountAndMode.
  ///
  /// In zh, this message translates to:
  /// **'{count} 条 · {mode}'**
  String marketSpecialCountAndMode(int count, String mode);

  /// No description provided for @marketSpecialCurrentPrice.
  ///
  /// In zh, this message translates to:
  /// **'现价'**
  String get marketSpecialCurrentPrice;

  /// No description provided for @marketSpecialDataDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'行情由同花顺金融数据 API 提供，可能存在延迟，仅供参考，不构成投资建议。'**
  String get marketSpecialDataDisclaimer;

  /// No description provided for @marketSpecialDataSourceUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'数据源暂不可用'**
  String get marketSpecialDataSourceUnavailable;

  /// No description provided for @marketSpecialDate.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get marketSpecialDate;

  /// No description provided for @marketSpecialDateRangeTo.
  ///
  /// In zh, this message translates to:
  /// **'至'**
  String get marketSpecialDateRangeTo;

  /// No description provided for @marketSpecialDayRange.
  ///
  /// In zh, this message translates to:
  /// **'{days} 日区间'**
  String marketSpecialDayRange(int days);

  /// No description provided for @marketSpecialDaysCount.
  ///
  /// In zh, this message translates to:
  /// **'{days} 日'**
  String marketSpecialDaysCount(int days);

  /// No description provided for @marketSpecialDepartmentData.
  ///
  /// In zh, this message translates to:
  /// **'营业部数据'**
  String get marketSpecialDepartmentData;

  /// No description provided for @marketSpecialDragonHotMoneyTab.
  ///
  /// In zh, this message translates to:
  /// **'游资榜'**
  String get marketSpecialDragonHotMoneyTab;

  /// No description provided for @marketSpecialDragonInstitutionTab.
  ///
  /// In zh, this message translates to:
  /// **'机构榜'**
  String get marketSpecialDragonInstitutionTab;

  /// No description provided for @marketSpecialDragonInstitutionTitle.
  ///
  /// In zh, this message translates to:
  /// **'龙虎榜机构详情'**
  String get marketSpecialDragonInstitutionTitle;

  /// No description provided for @marketSpecialDragonPublicDisclosureSource.
  ///
  /// In zh, this message translates to:
  /// **'{thscode} · 数据来自龙虎榜公开披露'**
  String marketSpecialDragonPublicDisclosureSource(String thscode);

  /// No description provided for @marketSpecialDragonSheetSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{code} · 游资净买 {value}'**
  String marketSpecialDragonSheetSubtitle(String code, String value);

  /// No description provided for @marketSpecialDragonTigerTitle.
  ///
  /// In zh, this message translates to:
  /// **'龙虎榜'**
  String get marketSpecialDragonTigerTitle;

  /// No description provided for @marketSpecialEmptyBoardHint.
  ///
  /// In zh, this message translates to:
  /// **'这个板块暂无指数，下拉可重试。'**
  String get marketSpecialEmptyBoardHint;

  /// No description provided for @marketSpecialEmptySearchHint.
  ///
  /// In zh, this message translates to:
  /// **'换个关键词试试，或清空搜索查看全部。'**
  String get marketSpecialEmptySearchHint;

  /// No description provided for @marketSpecialEndBeforeStart.
  ///
  /// In zh, this message translates to:
  /// **'结束日期不能早于开始日期'**
  String get marketSpecialEndBeforeStart;

  /// No description provided for @marketSpecialEnterAtLeastOneCode.
  ///
  /// In zh, this message translates to:
  /// **'请输入至少一个股票代码'**
  String get marketSpecialEnterAtLeastOneCode;

  /// No description provided for @marketSpecialEntryFee.
  ///
  /// In zh, this message translates to:
  /// **'入场费 {value}'**
  String marketSpecialEntryFee(String value);

  /// No description provided for @marketSpecialEntryFeeLabel.
  ///
  /// In zh, this message translates to:
  /// **'入场费'**
  String get marketSpecialEntryFeeLabel;

  /// No description provided for @marketSpecialEquivalentLots.
  ///
  /// In zh, this message translates to:
  /// **'折合手数'**
  String get marketSpecialEquivalentLots;

  /// No description provided for @marketSpecialExactBoardChip.
  ///
  /// In zh, this message translates to:
  /// **'{boardNum}连板 · {count}只'**
  String marketSpecialExactBoardChip(int boardNum, int count);

  /// No description provided for @marketSpecialExactBoardDistribution.
  ///
  /// In zh, this message translates to:
  /// **'精确连板分布'**
  String get marketSpecialExactBoardDistribution;

  /// No description provided for @marketSpecialExcludeSt.
  ///
  /// In zh, this message translates to:
  /// **'排除 ST'**
  String get marketSpecialExcludeSt;

  /// No description provided for @marketSpecialExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开'**
  String get marketSpecialExpand;

  /// No description provided for @marketSpecialExplanation.
  ///
  /// In zh, this message translates to:
  /// **'说明'**
  String get marketSpecialExplanation;

  /// No description provided for @marketSpecialFiledApplicationsHint.
  ///
  /// In zh, this message translates to:
  /// **'港股公司递交上市申请后会按申请时间展示'**
  String get marketSpecialFiledApplicationsHint;

  /// No description provided for @marketSpecialFinalOpeningSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'开盘终态'**
  String get marketSpecialFinalOpeningSnapshot;

  /// No description provided for @marketSpecialFinalState.
  ///
  /// In zh, this message translates to:
  /// **'终态'**
  String get marketSpecialFinalState;

  /// No description provided for @marketSpecialFirstLimitAt.
  ///
  /// In zh, this message translates to:
  /// **'首次 {time}'**
  String marketSpecialFirstLimitAt(String time);

  /// No description provided for @marketSpecialFirstSealedAt.
  ///
  /// In zh, this message translates to:
  /// **'首封 {time}'**
  String marketSpecialFirstSealedAt(String time);

  /// No description provided for @marketSpecialFloatMarketCap.
  ///
  /// In zh, this message translates to:
  /// **'流通市值'**
  String get marketSpecialFloatMarketCap;

  /// No description provided for @marketSpecialFundList.
  ///
  /// In zh, this message translates to:
  /// **'基金列表'**
  String get marketSpecialFundList;

  /// No description provided for @marketSpecialFundRaising.
  ///
  /// In zh, this message translates to:
  /// **'基金募集'**
  String get marketSpecialFundRaising;

  /// No description provided for @marketSpecialFuturesContractNote.
  ///
  /// In zh, this message translates to:
  /// **'合约必须是上游在库合约；不在库的代码会返回 3001。'**
  String get marketSpecialFuturesContractNote;

  /// No description provided for @marketSpecialFuturesContractRequired.
  ///
  /// In zh, this message translates to:
  /// **'请输入期货合约代码，例如 CU2612.SHF'**
  String get marketSpecialFuturesContractRequired;

  /// No description provided for @marketSpecialFuturesReceiptsTitle.
  ///
  /// In zh, this message translates to:
  /// **'期货仓单'**
  String get marketSpecialFuturesReceiptsTitle;

  /// No description provided for @marketSpecialGain.
  ///
  /// In zh, this message translates to:
  /// **'涨幅'**
  String get marketSpecialGain;

  /// No description provided for @marketSpecialHeatValue.
  ///
  /// In zh, this message translates to:
  /// **'热度 {value}'**
  String marketSpecialHeatValue(String value);

  /// No description provided for @marketSpecialHistoricalListRecords.
  ///
  /// In zh, this message translates to:
  /// **'历史上榜记录'**
  String get marketSpecialHistoricalListRecords;

  /// No description provided for @marketSpecialHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史'**
  String get marketSpecialHistory;

  /// No description provided for @marketSpecialHkIpo.
  ///
  /// In zh, this message translates to:
  /// **'港股新股'**
  String get marketSpecialHkIpo;

  /// No description provided for @marketSpecialHkIpoSectionApplications.
  ///
  /// In zh, this message translates to:
  /// **'递表记录'**
  String get marketSpecialHkIpoSectionApplications;

  /// No description provided for @marketSpecialHkIpoSectionAwaitingListing.
  ///
  /// In zh, this message translates to:
  /// **'待上市'**
  String get marketSpecialHkIpoSectionAwaitingListing;

  /// No description provided for @marketSpecialHkIpoSectionSubscribing.
  ///
  /// In zh, this message translates to:
  /// **'认购中'**
  String get marketSpecialHkIpoSectionSubscribing;

  /// No description provided for @marketSpecialHotListTitle.
  ///
  /// In zh, this message translates to:
  /// **'同花顺热榜'**
  String get marketSpecialHotListTitle;

  /// No description provided for @marketSpecialHotMoneyCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 家游资'**
  String marketSpecialHotMoneyCount(int count);

  /// No description provided for @marketSpecialHotMoneyNetBuy.
  ///
  /// In zh, this message translates to:
  /// **'游资净买'**
  String get marketSpecialHotMoneyNetBuy;

  /// No description provided for @marketSpecialHotRankTitle.
  ///
  /// In zh, this message translates to:
  /// **'热度排名'**
  String get marketSpecialHotRankTitle;

  /// No description provided for @marketSpecialIgnoredNonAShareCodes.
  ///
  /// In zh, this message translates to:
  /// **'已忽略 {count} 个非 A 股代码'**
  String marketSpecialIgnoredNonAShareCodes(int count);

  /// No description provided for @marketSpecialIndexCatalogNote.
  ///
  /// In zh, this message translates to:
  /// **'指数目录由上游固定维护，新指数要等上游更新后才会出现。'**
  String get marketSpecialIndexCatalogNote;

  /// No description provided for @marketSpecialIndexConstituentsSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索名称或代码（共 {count} 只）'**
  String marketSpecialIndexConstituentsSearchHint(int count);

  /// No description provided for @marketSpecialIndexConstituentsTitle.
  ///
  /// In zh, this message translates to:
  /// **'{thscode} 成分股'**
  String marketSpecialIndexConstituentsTitle(String thscode);

  /// No description provided for @marketSpecialIndexCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只'**
  String marketSpecialIndexCount(int count);

  /// No description provided for @marketSpecialIndexGuideConstituents.
  ///
  /// In zh, this message translates to:
  /// **'成分股一次最多返回 300 条，列表行情按一次批量快照拉取。'**
  String get marketSpecialIndexGuideConstituents;

  /// No description provided for @marketSpecialIndexGuideKline.
  ///
  /// In zh, this message translates to:
  /// **'指数 K 线只支持日线（接口限制），周/月 K 由日线聚合。'**
  String get marketSpecialIndexGuideKline;

  /// No description provided for @marketSpecialIndexGuideRealtime.
  ///
  /// In zh, this message translates to:
  /// **'交易时段行情每 10 秒自动刷新；盘前与休市时不刷新，可能延迟 1 个交易日。'**
  String get marketSpecialIndexGuideRealtime;

  /// No description provided for @marketSpecialIndexGuideTap.
  ///
  /// In zh, this message translates to:
  /// **'点按任意一行进入指数详情，可看盘口、K 线与指数成分股。'**
  String get marketSpecialIndexGuideTap;

  /// No description provided for @marketSpecialIndexGuideTitle.
  ///
  /// In zh, this message translates to:
  /// **'指数使用说明'**
  String get marketSpecialIndexGuideTitle;

  /// No description provided for @marketSpecialIndexOverviewTitle.
  ///
  /// In zh, this message translates to:
  /// **'指数总览'**
  String get marketSpecialIndexOverviewTitle;

  /// No description provided for @marketSpecialInstBuy.
  ///
  /// In zh, this message translates to:
  /// **'机构买入'**
  String get marketSpecialInstBuy;

  /// No description provided for @marketSpecialInstNetBuy.
  ///
  /// In zh, this message translates to:
  /// **'机构净买'**
  String get marketSpecialInstNetBuy;

  /// No description provided for @marketSpecialInstNetBuyRatio.
  ///
  /// In zh, this message translates to:
  /// **'机构净买占比'**
  String get marketSpecialInstNetBuyRatio;

  /// No description provided for @marketSpecialInstNetBuyValue.
  ///
  /// In zh, this message translates to:
  /// **'机构净买 {value}'**
  String marketSpecialInstNetBuyValue(String value);

  /// No description provided for @marketSpecialInstSell.
  ///
  /// In zh, this message translates to:
  /// **'机构卖出'**
  String get marketSpecialInstSell;

  /// No description provided for @marketSpecialInstTrading.
  ///
  /// In zh, this message translates to:
  /// **'机构买卖'**
  String get marketSpecialInstTrading;

  /// No description provided for @marketSpecialInstitutionBuyCount.
  ///
  /// In zh, this message translates to:
  /// **'机构买入家数'**
  String get marketSpecialInstitutionBuyCount;

  /// No description provided for @marketSpecialInstitutionCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 家'**
  String marketSpecialInstitutionCount(int count);

  /// No description provided for @marketSpecialInstitutionSellCount.
  ///
  /// In zh, this message translates to:
  /// **'机构卖出家数'**
  String get marketSpecialInstitutionSellCount;

  /// No description provided for @marketSpecialIntradayUpdates.
  ///
  /// In zh, this message translates to:
  /// **'盘中与盘后持续更新'**
  String get marketSpecialIntradayUpdates;

  /// No description provided for @marketSpecialIpoAShare.
  ///
  /// In zh, this message translates to:
  /// **'A 股申购'**
  String get marketSpecialIpoAShare;

  /// No description provided for @marketSpecialIpoMarketBeijing.
  ///
  /// In zh, this message translates to:
  /// **'北交所'**
  String get marketSpecialIpoMarketBeijing;

  /// No description provided for @marketSpecialIpoMarketShanghaiShenzhen.
  ///
  /// In zh, this message translates to:
  /// **'沪深'**
  String get marketSpecialIpoMarketShanghaiShenzhen;

  /// No description provided for @marketSpecialIpoPriceTbd.
  ///
  /// In zh, this message translates to:
  /// **'待定'**
  String get marketSpecialIpoPriceTbd;

  /// No description provided for @marketSpecialIpoRowSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'{thscode} · 申购码 {code}'**
  String marketSpecialIpoRowSubtitle(String thscode, String code);

  /// No description provided for @marketSpecialIpoStatusAwaitingListing.
  ///
  /// In zh, this message translates to:
  /// **'待上市'**
  String get marketSpecialIpoStatusAwaitingListing;

  /// No description provided for @marketSpecialIpoStatusSubscribable.
  ///
  /// In zh, this message translates to:
  /// **'可申购'**
  String get marketSpecialIpoStatusSubscribable;

  /// No description provided for @marketSpecialIpoStatusUpcoming.
  ///
  /// In zh, this message translates to:
  /// **'待申购'**
  String get marketSpecialIpoStatusUpcoming;

  /// No description provided for @marketSpecialIssueDetailDisclaimer.
  ///
  /// In zh, this message translates to:
  /// **'发行详情只表示招股价格区间与费用，不代表当前仍可认购。'**
  String get marketSpecialIssueDetailDisclaimer;

  /// No description provided for @marketSpecialIssueDetailUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'发行详情暂时不可用'**
  String get marketSpecialIssueDetailUnavailable;

  /// No description provided for @marketSpecialIssuePrice.
  ///
  /// In zh, this message translates to:
  /// **'发行价 {value}'**
  String marketSpecialIssuePrice(String value);

  /// No description provided for @marketSpecialIssuePriceTbd.
  ///
  /// In zh, this message translates to:
  /// **'发行价 待定'**
  String get marketSpecialIssuePriceTbd;

  /// No description provided for @marketSpecialLadderFive.
  ///
  /// In zh, this message translates to:
  /// **'五板'**
  String get marketSpecialLadderFive;

  /// No description provided for @marketSpecialLadderFour.
  ///
  /// In zh, this message translates to:
  /// **'四板'**
  String get marketSpecialLadderFour;

  /// No description provided for @marketSpecialLadderGroupTitle.
  ///
  /// In zh, this message translates to:
  /// **'{label} · {count} 只'**
  String marketSpecialLadderGroupTitle(String label, int count);

  /// No description provided for @marketSpecialLadderSevenPlus.
  ///
  /// In zh, this message translates to:
  /// **'七板以上'**
  String get marketSpecialLadderSevenPlus;

  /// No description provided for @marketSpecialLadderSix.
  ///
  /// In zh, this message translates to:
  /// **'六板'**
  String get marketSpecialLadderSix;

  /// No description provided for @marketSpecialLadderThree.
  ///
  /// In zh, this message translates to:
  /// **'三板'**
  String get marketSpecialLadderThree;

  /// No description provided for @marketSpecialLadderTwo.
  ///
  /// In zh, this message translates to:
  /// **'二板'**
  String get marketSpecialLadderTwo;

  /// No description provided for @marketSpecialLastLimitAt.
  ///
  /// In zh, this message translates to:
  /// **'最后 {time}'**
  String marketSpecialLastLimitAt(String time);

  /// No description provided for @marketSpecialLastPrice.
  ///
  /// In zh, this message translates to:
  /// **'最新价'**
  String get marketSpecialLastPrice;

  /// No description provided for @marketSpecialLatestTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'最近交易日'**
  String get marketSpecialLatestTradeDate;

  /// No description provided for @marketSpecialLimitTopicTitle.
  ///
  /// In zh, this message translates to:
  /// **'涨跌停专题'**
  String get marketSpecialLimitTopicTitle;

  /// No description provided for @marketSpecialLimitUpReason.
  ///
  /// In zh, this message translates to:
  /// **'涨停原因'**
  String get marketSpecialLimitUpReason;

  /// No description provided for @marketSpecialLimitUpStats.
  ///
  /// In zh, this message translates to:
  /// **'涨停统计'**
  String get marketSpecialLimitUpStats;

  /// No description provided for @marketSpecialLimitUpTime.
  ///
  /// In zh, this message translates to:
  /// **'涨停时间'**
  String get marketSpecialLimitUpTime;

  /// No description provided for @marketSpecialListingDate.
  ///
  /// In zh, this message translates to:
  /// **'上市 {date}'**
  String marketSpecialListingDate(String date);

  /// No description provided for @marketSpecialListingDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'上市日期'**
  String get marketSpecialListingDateLabel;

  /// No description provided for @marketSpecialListingReason.
  ///
  /// In zh, this message translates to:
  /// **'上榜原因'**
  String get marketSpecialListingReason;

  /// No description provided for @marketSpecialLiveSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'实时快照'**
  String get marketSpecialLiveSnapshot;

  /// No description provided for @marketSpecialLoadMoreFailed.
  ///
  /// In zh, this message translates to:
  /// **'加载失败，点击重试'**
  String get marketSpecialLoadMoreFailed;

  /// No description provided for @marketSpecialLoadedAll.
  ///
  /// In zh, this message translates to:
  /// **'已加载全部 {count} 条'**
  String marketSpecialLoadedAll(int count);

  /// No description provided for @marketSpecialLoadingBoardQuotes.
  ///
  /// In zh, this message translates to:
  /// **'正在加载板块行情…'**
  String get marketSpecialLoadingBoardQuotes;

  /// No description provided for @marketSpecialLoadingLimitPool.
  ///
  /// In zh, this message translates to:
  /// **'正在加载涨跌停数据…'**
  String get marketSpecialLoadingLimitPool;

  /// No description provided for @marketSpecialLoadingQuota.
  ///
  /// In zh, this message translates to:
  /// **'正在加载额度数据…'**
  String get marketSpecialLoadingQuota;

  /// No description provided for @marketSpecialLotSize.
  ///
  /// In zh, this message translates to:
  /// **'每手股数'**
  String get marketSpecialLotSize;

  /// No description provided for @marketSpecialMarketAllA.
  ///
  /// In zh, this message translates to:
  /// **'全 A'**
  String get marketSpecialMarketAllA;

  /// No description provided for @marketSpecialMarketGem.
  ///
  /// In zh, this message translates to:
  /// **'创业板'**
  String get marketSpecialMarketGem;

  /// No description provided for @marketSpecialMarketIndicesFootnote.
  ///
  /// In zh, this message translates to:
  /// **'行情快照来自同花顺金融数据接口，盘中缓存 30 秒、盘后 5 分钟。共 {count} 个大盘指数；首页展示哪些可在市场页「编辑」里勾选。'**
  String marketSpecialMarketIndicesFootnote(int count);

  /// No description provided for @marketSpecialMarketMainBoard.
  ///
  /// In zh, this message translates to:
  /// **'沪深主板'**
  String get marketSpecialMarketMainBoard;

  /// No description provided for @marketSpecialMarketShanghaiA.
  ///
  /// In zh, this message translates to:
  /// **'沪 A'**
  String get marketSpecialMarketShanghaiA;

  /// No description provided for @marketSpecialMarketShenzhenA.
  ///
  /// In zh, this message translates to:
  /// **'深 A'**
  String get marketSpecialMarketShenzhenA;

  /// No description provided for @marketSpecialMarketStar.
  ///
  /// In zh, this message translates to:
  /// **'科创板'**
  String get marketSpecialMarketStar;

  /// No description provided for @marketSpecialMatchingPrice.
  ///
  /// In zh, this message translates to:
  /// **'匹配价 {value}'**
  String marketSpecialMatchingPrice(String value);

  /// No description provided for @marketSpecialMatchingPriceLabel.
  ///
  /// In zh, this message translates to:
  /// **'匹配价'**
  String get marketSpecialMatchingPriceLabel;

  /// No description provided for @marketSpecialMaxRange30Days.
  ///
  /// In zh, this message translates to:
  /// **'单次最多查询 30 天'**
  String get marketSpecialMaxRange30Days;

  /// No description provided for @marketSpecialMetricLimitUp.
  ///
  /// In zh, this message translates to:
  /// **'涨停'**
  String get marketSpecialMetricLimitUp;

  /// No description provided for @marketSpecialMetricOpened.
  ///
  /// In zh, this message translates to:
  /// **'开板'**
  String get marketSpecialMetricOpened;

  /// No description provided for @marketSpecialMetricSealRate.
  ///
  /// In zh, this message translates to:
  /// **'封板率'**
  String get marketSpecialMetricSealRate;

  /// No description provided for @marketSpecialMetricTouched.
  ///
  /// In zh, this message translates to:
  /// **'触板'**
  String get marketSpecialMetricTouched;

  /// No description provided for @marketSpecialMonitorRangeUnknown.
  ///
  /// In zh, this message translates to:
  /// **'监控区间 --'**
  String get marketSpecialMonitorRangeUnknown;

  /// No description provided for @marketSpecialMonitoringSince.
  ///
  /// In zh, this message translates to:
  /// **'{start} ~ 监控中'**
  String marketSpecialMonitoringSince(String start);

  /// No description provided for @marketSpecialMonitoringTag.
  ///
  /// In zh, this message translates to:
  /// **'{label} · 监控中'**
  String marketSpecialMonitoringTag(String label);

  /// No description provided for @marketSpecialNetBuy.
  ///
  /// In zh, this message translates to:
  /// **'净买 {value}'**
  String marketSpecialNetBuy(String value);

  /// No description provided for @marketSpecialNetBuyAmount.
  ///
  /// In zh, this message translates to:
  /// **'净买额'**
  String get marketSpecialNetBuyAmount;

  /// No description provided for @marketSpecialNetBuyRatio.
  ///
  /// In zh, this message translates to:
  /// **'净买占比'**
  String get marketSpecialNetBuyRatio;

  /// No description provided for @marketSpecialNewShareTitle.
  ///
  /// In zh, this message translates to:
  /// **'新股与募资'**
  String get marketSpecialNewShareTitle;

  /// No description provided for @marketSpecialNextPage.
  ///
  /// In zh, this message translates to:
  /// **'下一页'**
  String get marketSpecialNextPage;

  /// No description provided for @marketSpecialNoAuctionBenchmarkHint.
  ///
  /// In zh, this message translates to:
  /// **'该交易日可能尚未生成，下拉刷新'**
  String get marketSpecialNoAuctionBenchmarkHint;

  /// No description provided for @marketSpecialNoAuctionBenchmarks.
  ///
  /// In zh, this message translates to:
  /// **'暂无竞价基准'**
  String get marketSpecialNoAuctionBenchmarks;

  /// No description provided for @marketSpecialNoAuctionData.
  ///
  /// In zh, this message translates to:
  /// **'没有竞价数据'**
  String get marketSpecialNoAuctionData;

  /// No description provided for @marketSpecialNoAuctionDataHint.
  ///
  /// In zh, this message translates to:
  /// **'非交易时段或代码无效时可能为空'**
  String get marketSpecialNoAuctionDataHint;

  /// No description provided for @marketSpecialNoAuctionHint.
  ///
  /// In zh, this message translates to:
  /// **'当前日期/市场下无匹配记录，试试切换日期或市场'**
  String get marketSpecialNoAuctionHint;

  /// No description provided for @marketSpecialNoAuctionOpportunities.
  ///
  /// In zh, this message translates to:
  /// **'没有集合竞价机会'**
  String get marketSpecialNoAuctionOpportunities;

  /// No description provided for @marketSpecialNoConsecutiveBoardStocks.
  ///
  /// In zh, this message translates to:
  /// **'当日没有连板股'**
  String get marketSpecialNoConsecutiveBoardStocks;

  /// No description provided for @marketSpecialNoDailyAnomalies.
  ///
  /// In zh, this message translates to:
  /// **'暂无当日异动解读'**
  String get marketSpecialNoDailyAnomalies;

  /// No description provided for @marketSpecialNoDataForTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'所选交易日暂无数据'**
  String get marketSpecialNoDataForTradeDate;

  /// No description provided for @marketSpecialNoDragonListedStocks.
  ///
  /// In zh, this message translates to:
  /// **'当日暂无上榜个股'**
  String get marketSpecialNoDragonListedStocks;

  /// No description provided for @marketSpecialNoFiledApplications.
  ///
  /// In zh, this message translates to:
  /// **'暂无递表记录'**
  String get marketSpecialNoFiledApplications;

  /// No description provided for @marketSpecialNoHistory.
  ///
  /// In zh, this message translates to:
  /// **'暂无历史记录'**
  String get marketSpecialNoHistory;

  /// No description provided for @marketSpecialNoHkIpoAwaitingListing.
  ///
  /// In zh, this message translates to:
  /// **'当前没有待上市的港股新股'**
  String get marketSpecialNoHkIpoAwaitingListing;

  /// No description provided for @marketSpecialNoHkIpoHint.
  ///
  /// In zh, this message translates to:
  /// **'港股招股与上市节奏不定期，换到另一个阶段看看'**
  String get marketSpecialNoHkIpoHint;

  /// No description provided for @marketSpecialNoHkIpoSubscribable.
  ///
  /// In zh, this message translates to:
  /// **'当前没有可认购的新股'**
  String get marketSpecialNoHkIpoSubscribable;

  /// No description provided for @marketSpecialNoHotHistoryForDate.
  ///
  /// In zh, this message translates to:
  /// **'该日暂无热股排行'**
  String get marketSpecialNoHotHistoryForDate;

  /// No description provided for @marketSpecialNoHotMoneyListed.
  ///
  /// In zh, this message translates to:
  /// **'暂无游资上榜'**
  String get marketSpecialNoHotMoneyListed;

  /// No description provided for @marketSpecialNoHotStockData.
  ///
  /// In zh, this message translates to:
  /// **'暂无热股数据'**
  String get marketSpecialNoHotStockData;

  /// No description provided for @marketSpecialNoInstitutionRecords.
  ///
  /// In zh, this message translates to:
  /// **'暂无机构上榜记录'**
  String get marketSpecialNoInstitutionRecords;

  /// No description provided for @marketSpecialNoInstitutionRecordsHint.
  ///
  /// In zh, this message translates to:
  /// **'该股票在该交易日没有机构专用席位数据。'**
  String get marketSpecialNoInstitutionRecordsHint;

  /// No description provided for @marketSpecialNoIpoAtStage.
  ///
  /// In zh, this message translates to:
  /// **'该阶段暂无新股'**
  String get marketSpecialNoIpoAtStage;

  /// No description provided for @marketSpecialNoLadderData.
  ///
  /// In zh, this message translates to:
  /// **'暂无连板数据'**
  String get marketSpecialNoLadderData;

  /// No description provided for @marketSpecialNoMatchingConstituents.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的成分股'**
  String get marketSpecialNoMatchingConstituents;

  /// No description provided for @marketSpecialNoMatchingIndices.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的指数'**
  String get marketSpecialNoMatchingIndices;

  /// No description provided for @marketSpecialNoMore.
  ///
  /// In zh, this message translates to:
  /// **'没有更多了'**
  String get marketSpecialNoMore;

  /// No description provided for @marketSpecialNoQuotaData.
  ///
  /// In zh, this message translates to:
  /// **'暂无额度数据'**
  String get marketSpecialNoQuotaData;

  /// No description provided for @marketSpecialNoQuotaFunds.
  ///
  /// In zh, this message translates to:
  /// **'该分类暂无可购额度基金'**
  String get marketSpecialNoQuotaFunds;

  /// No description provided for @marketSpecialNoRangeAnomalies.
  ///
  /// In zh, this message translates to:
  /// **'该区间暂无异动解读'**
  String get marketSpecialNoRangeAnomalies;

  /// No description provided for @marketSpecialNoReceipts.
  ///
  /// In zh, this message translates to:
  /// **'该区间暂无仓单数据'**
  String get marketSpecialNoReceipts;

  /// No description provided for @marketSpecialNoRegulatoryAnomalies.
  ///
  /// In zh, this message translates to:
  /// **'暂无监管异动'**
  String get marketSpecialNoRegulatoryAnomalies;

  /// No description provided for @marketSpecialNoSkyrocketData.
  ///
  /// In zh, this message translates to:
  /// **'暂无飙升数据'**
  String get marketSpecialNoSkyrocketData;

  /// No description provided for @marketSpecialNoTrackRecord.
  ///
  /// In zh, this message translates to:
  /// **'该营业部暂无代表战绩'**
  String get marketSpecialNoTrackRecord;

  /// No description provided for @marketSpecialOfferPrice.
  ///
  /// In zh, this message translates to:
  /// **'招股价 {value}'**
  String marketSpecialOfferPrice(String value);

  /// No description provided for @marketSpecialOfferPriceRange.
  ///
  /// In zh, this message translates to:
  /// **'招股价区间'**
  String get marketSpecialOfferPriceRange;

  /// No description provided for @marketSpecialOneYearHistoryAvailable.
  ///
  /// In zh, this message translates to:
  /// **'近一年可查'**
  String get marketSpecialOneYearHistoryAvailable;

  /// No description provided for @marketSpecialOpenBoardCount.
  ///
  /// In zh, this message translates to:
  /// **'开板 {count} 次'**
  String marketSpecialOpenBoardCount(int count);

  /// No description provided for @marketSpecialOpenBoardTimes.
  ///
  /// In zh, this message translates to:
  /// **'开板次数'**
  String get marketSpecialOpenBoardTimes;

  /// No description provided for @marketSpecialOpenPrice.
  ///
  /// In zh, this message translates to:
  /// **'开盘价'**
  String get marketSpecialOpenPrice;

  /// No description provided for @marketSpecialOpenStockDetail.
  ///
  /// In zh, this message translates to:
  /// **'进入个股详情'**
  String get marketSpecialOpenStockDetail;

  /// No description provided for @marketSpecialOpportunityType.
  ///
  /// In zh, this message translates to:
  /// **'机会类型'**
  String get marketSpecialOpportunityType;

  /// No description provided for @marketSpecialPageNumber.
  ///
  /// In zh, this message translates to:
  /// **'第 {page} 页'**
  String marketSpecialPageNumber(int page);

  /// No description provided for @marketSpecialPastYearDash.
  ///
  /// In zh, this message translates to:
  /// **'近一年 —'**
  String get marketSpecialPastYearDash;

  /// No description provided for @marketSpecialPastYearReturn.
  ///
  /// In zh, this message translates to:
  /// **'近一年 {value}'**
  String marketSpecialPastYearReturn(String value);

  /// No description provided for @marketSpecialPeakSealOrder.
  ///
  /// In zh, this message translates to:
  /// **'峰值封单'**
  String get marketSpecialPeakSealOrder;

  /// No description provided for @marketSpecialPickHotHistoryDate.
  ///
  /// In zh, this message translates to:
  /// **'选择历史热股日期'**
  String get marketSpecialPickHotHistoryDate;

  /// No description provided for @marketSpecialPrevClose.
  ///
  /// In zh, this message translates to:
  /// **'昨收'**
  String get marketSpecialPrevClose;

  /// No description provided for @marketSpecialPrevTurnover.
  ///
  /// In zh, this message translates to:
  /// **'昨日成交额'**
  String get marketSpecialPrevTurnover;

  /// No description provided for @marketSpecialPrevTurnoverAmount.
  ///
  /// In zh, this message translates to:
  /// **'昨日成交额 {value}'**
  String marketSpecialPrevTurnoverAmount(String value);

  /// No description provided for @marketSpecialPreviousPage.
  ///
  /// In zh, this message translates to:
  /// **'上一页'**
  String get marketSpecialPreviousPage;

  /// No description provided for @marketSpecialPromotionRate.
  ///
  /// In zh, this message translates to:
  /// **'晋级率 {rate}'**
  String marketSpecialPromotionRate(String rate);

  /// No description provided for @marketSpecialQdiiQuotaTitle.
  ///
  /// In zh, this message translates to:
  /// **'QDII 额度'**
  String get marketSpecialQdiiQuotaTitle;

  /// No description provided for @marketSpecialQuery.
  ///
  /// In zh, this message translates to:
  /// **'查询'**
  String get marketSpecialQuery;

  /// No description provided for @marketSpecialQueryCriteria.
  ///
  /// In zh, this message translates to:
  /// **'查询条件'**
  String get marketSpecialQueryCriteria;

  /// No description provided for @marketSpecialQuotaLimit.
  ///
  /// In zh, this message translates to:
  /// **'限额 {value}'**
  String marketSpecialQuotaLimit(String value);

  /// No description provided for @marketSpecialQuotaRawNote.
  ///
  /// In zh, this message translates to:
  /// **'数值为上游原样字符串，未做单位换算。'**
  String get marketSpecialQuotaRawNote;

  /// No description provided for @marketSpecialQuotaRetryHint.
  ///
  /// In zh, this message translates to:
  /// **'额度数据随上游更新，可稍后重试。'**
  String get marketSpecialQuotaRetryHint;

  /// No description provided for @marketSpecialQuotaSummary.
  ///
  /// In zh, this message translates to:
  /// **'额度汇总'**
  String get marketSpecialQuotaSummary;

  /// No description provided for @marketSpecialQuotaSummaryLine.
  ///
  /// In zh, this message translates to:
  /// **'总数 {total} · 可购 {buy} · 限额 {limit}'**
  String marketSpecialQuotaSummaryLine(String total, String buy, String limit);

  /// No description provided for @marketSpecialRangeTruncatedWarning.
  ///
  /// In zh, this message translates to:
  /// **'区间超过 30 天，仅返回前 30 天数据'**
  String get marketSpecialRangeTruncatedWarning;

  /// No description provided for @marketSpecialRankNumber.
  ///
  /// In zh, this message translates to:
  /// **'第 {rank} 名'**
  String marketSpecialRankNumber(int rank);

  /// No description provided for @marketSpecialRating.
  ///
  /// In zh, this message translates to:
  /// **'评级'**
  String get marketSpecialRating;

  /// No description provided for @marketSpecialRealtime.
  ///
  /// In zh, this message translates to:
  /// **'实时'**
  String get marketSpecialRealtime;

  /// No description provided for @marketSpecialReceiptData.
  ///
  /// In zh, this message translates to:
  /// **'仓单数据'**
  String get marketSpecialReceiptData;

  /// No description provided for @marketSpecialReceiptDataCount.
  ///
  /// In zh, this message translates to:
  /// **'仓单数据（{count} 个交易日）'**
  String marketSpecialReceiptDataCount(int count);

  /// No description provided for @marketSpecialReceiptVolume.
  ///
  /// In zh, this message translates to:
  /// **'仓单量'**
  String get marketSpecialReceiptVolume;

  /// No description provided for @marketSpecialRecentMonths.
  ///
  /// In zh, this message translates to:
  /// **'近 {months} 月'**
  String marketSpecialRecentMonths(int months);

  /// No description provided for @marketSpecialRefreshFailed.
  ///
  /// In zh, this message translates to:
  /// **'刷新失败，请稍后重试'**
  String get marketSpecialRefreshFailed;

  /// No description provided for @marketSpecialRelatedSector.
  ///
  /// In zh, this message translates to:
  /// **'关联板块'**
  String get marketSpecialRelatedSector;

  /// No description provided for @marketSpecialRelatedStockCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只关联个股'**
  String marketSpecialRelatedStockCount(int count);

  /// No description provided for @marketSpecialSealOrderAmount.
  ///
  /// In zh, this message translates to:
  /// **'封单 {value}'**
  String marketSpecialSealOrderAmount(String value);

  /// No description provided for @marketSpecialSealOrderValueLabel.
  ///
  /// In zh, this message translates to:
  /// **'封单额'**
  String get marketSpecialSealOrderValueLabel;

  /// No description provided for @marketSpecialSealedAt.
  ///
  /// In zh, this message translates to:
  /// **'{time} 封板'**
  String marketSpecialSealedAt(String time);

  /// No description provided for @marketSpecialSearchBoardHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索{board}名称或代码'**
  String marketSpecialSearchBoardHint(String board);

  /// No description provided for @marketSpecialSeat.
  ///
  /// In zh, this message translates to:
  /// **'席位'**
  String get marketSpecialSeat;

  /// No description provided for @marketSpecialSeatId.
  ///
  /// In zh, this message translates to:
  /// **'席位 ID {id}'**
  String marketSpecialSeatId(String id);

  /// No description provided for @marketSpecialSelectDate.
  ///
  /// In zh, this message translates to:
  /// **'选择日期'**
  String get marketSpecialSelectDate;

  /// No description provided for @marketSpecialSelectTradeDate.
  ///
  /// In zh, this message translates to:
  /// **'选择交易日'**
  String get marketSpecialSelectTradeDate;

  /// No description provided for @marketSpecialSellAmount.
  ///
  /// In zh, this message translates to:
  /// **'卖出额'**
  String get marketSpecialSellAmount;

  /// No description provided for @marketSpecialSellCount.
  ///
  /// In zh, this message translates to:
  /// **'卖出家数'**
  String get marketSpecialSellCount;

  /// No description provided for @marketSpecialSellSeats.
  ///
  /// In zh, this message translates to:
  /// **'卖出营业部'**
  String get marketSpecialSellSeats;

  /// No description provided for @marketSpecialSellValue.
  ///
  /// In zh, this message translates to:
  /// **'卖 {value}'**
  String marketSpecialSellValue(String value);

  /// No description provided for @marketSpecialServerStatus.
  ///
  /// In zh, this message translates to:
  /// **'服务端状态：{status}'**
  String marketSpecialServerStatus(String status);

  /// No description provided for @marketSpecialSharesCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 股'**
  String marketSpecialSharesCount(int count);

  /// No description provided for @marketSpecialSnapshot.
  ///
  /// In zh, this message translates to:
  /// **'快照'**
  String get marketSpecialSnapshot;

  /// No description provided for @marketSpecialSnapshotUpdatedAt.
  ///
  /// In zh, this message translates to:
  /// **'{phase} · 更新 {time}'**
  String marketSpecialSnapshotUpdatedAt(String phase, String time);

  /// No description provided for @marketSpecialSortChangePct.
  ///
  /// In zh, this message translates to:
  /// **'涨跌幅'**
  String get marketSpecialSortChangePct;

  /// No description provided for @marketSpecialSortName.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get marketSpecialSortName;

  /// No description provided for @marketSpecialSortTurnover.
  ///
  /// In zh, this message translates to:
  /// **'成交额'**
  String get marketSpecialSortTurnover;

  /// No description provided for @marketSpecialSourceUnavailableHint.
  ///
  /// In zh, this message translates to:
  /// **'该区间暂无数据或服务降级，请换个日期或稍后重试'**
  String get marketSpecialSourceUnavailableHint;

  /// No description provided for @marketSpecialStaleDragonDataNotice.
  ///
  /// In zh, this message translates to:
  /// **'当前为上一交易日（{date}）数据，今日榜单盘后更新'**
  String marketSpecialStaleDragonDataNotice(String date);

  /// No description provided for @marketSpecialStatRange.
  ///
  /// In zh, this message translates to:
  /// **'统计区间'**
  String get marketSpecialStatRange;

  /// No description provided for @marketSpecialStockCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 只'**
  String marketSpecialStockCount(int count);

  /// No description provided for @marketSpecialSubscriptionDateLabel.
  ///
  /// In zh, this message translates to:
  /// **'申购 {date}'**
  String marketSpecialSubscriptionDateLabel(String date);

  /// No description provided for @marketSpecialSubscriptionDeadline.
  ///
  /// In zh, this message translates to:
  /// **'截止 {date}'**
  String marketSpecialSubscriptionDeadline(String date);

  /// No description provided for @marketSpecialSubscriptionDeadlineLabel.
  ///
  /// In zh, this message translates to:
  /// **'截止申购'**
  String get marketSpecialSubscriptionDeadlineLabel;

  /// No description provided for @marketSpecialSwipeToLoadMore.
  ///
  /// In zh, this message translates to:
  /// **'上滑加载更多'**
  String get marketSpecialSwipeToLoadMore;

  /// No description provided for @marketSpecialSwitchCategoryHint.
  ///
  /// In zh, this message translates to:
  /// **'可切换其它分类查看。'**
  String get marketSpecialSwitchCategoryHint;

  /// No description provided for @marketSpecialTabBrokenPool.
  ///
  /// In zh, this message translates to:
  /// **'炸板池'**
  String get marketSpecialTabBrokenPool;

  /// No description provided for @marketSpecialTabHistory.
  ///
  /// In zh, this message translates to:
  /// **'历史排行'**
  String get marketSpecialTabHistory;

  /// No description provided for @marketSpecialTabHotStocks.
  ///
  /// In zh, this message translates to:
  /// **'热股榜'**
  String get marketSpecialTabHotStocks;

  /// No description provided for @marketSpecialTabLadder.
  ///
  /// In zh, this message translates to:
  /// **'连板天梯'**
  String get marketSpecialTabLadder;

  /// No description provided for @marketSpecialTabLimitDownPool.
  ///
  /// In zh, this message translates to:
  /// **'跌停池'**
  String get marketSpecialTabLimitDownPool;

  /// No description provided for @marketSpecialTabLimitUpPool.
  ///
  /// In zh, this message translates to:
  /// **'涨停池'**
  String get marketSpecialTabLimitUpPool;

  /// No description provided for @marketSpecialTabSkyrocket.
  ///
  /// In zh, this message translates to:
  /// **'飙升榜'**
  String get marketSpecialTabSkyrocket;

  /// No description provided for @marketSpecialTabStats.
  ///
  /// In zh, this message translates to:
  /// **'统计'**
  String get marketSpecialTabStats;

  /// No description provided for @marketSpecialTagLimitDown.
  ///
  /// In zh, this message translates to:
  /// **'跌停'**
  String get marketSpecialTagLimitDown;

  /// No description provided for @marketSpecialTagLimitUp.
  ///
  /// In zh, this message translates to:
  /// **'涨停'**
  String get marketSpecialTagLimitUp;

  /// No description provided for @marketSpecialTagNew.
  ///
  /// In zh, this message translates to:
  /// **'新股'**
  String get marketSpecialTagNew;

  /// No description provided for @marketSpecialTagRapidDecline.
  ///
  /// In zh, this message translates to:
  /// **'快速下挫'**
  String get marketSpecialTagRapidDecline;

  /// No description provided for @marketSpecialTagRapidRally.
  ///
  /// In zh, this message translates to:
  /// **'快速拉升'**
  String get marketSpecialTagRapidRally;

  /// No description provided for @marketSpecialTagSharpFall.
  ///
  /// In zh, this message translates to:
  /// **'大跌'**
  String get marketSpecialTagSharpFall;

  /// No description provided for @marketSpecialTagSharpRise.
  ///
  /// In zh, this message translates to:
  /// **'大涨'**
  String get marketSpecialTagSharpRise;

  /// No description provided for @marketSpecialThisHotMoneyNetBuy.
  ///
  /// In zh, this message translates to:
  /// **'该游资净买'**
  String get marketSpecialThisHotMoneyNetBuy;

  /// No description provided for @marketSpecialThisHotMoneyNetBuyRatio.
  ///
  /// In zh, this message translates to:
  /// **'该游资净买占比'**
  String get marketSpecialThisHotMoneyNetBuyRatio;

  /// No description provided for @marketSpecialTimesUnit.
  ///
  /// In zh, this message translates to:
  /// **'{count} 次'**
  String marketSpecialTimesUnit(int count);

  /// No description provided for @marketSpecialTotalRecords.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 条'**
  String marketSpecialTotalRecords(int count);

  /// No description provided for @marketSpecialTotalStocks.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 只'**
  String marketSpecialTotalStocks(int count);

  /// No description provided for @marketSpecialTrackRecordLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'战绩加载失败'**
  String get marketSpecialTrackRecordLoadFailed;

  /// No description provided for @marketSpecialTradeDetails.
  ///
  /// In zh, this message translates to:
  /// **'交易详情'**
  String get marketSpecialTradeDetails;

  /// No description provided for @marketSpecialTryAdjacentDates.
  ///
  /// In zh, this message translates to:
  /// **'试试相邻交易日'**
  String get marketSpecialTryAdjacentDates;

  /// No description provided for @marketSpecialTryAnotherDay.
  ///
  /// In zh, this message translates to:
  /// **'换一天看看'**
  String get marketSpecialTryAnotherDay;

  /// No description provided for @marketSpecialTryAnotherMarketOrStage.
  ///
  /// In zh, this message translates to:
  /// **'切换市场或发行阶段看看'**
  String get marketSpecialTryAnotherMarketOrStage;

  /// No description provided for @marketSpecialTurnover.
  ///
  /// In zh, this message translates to:
  /// **'成交额'**
  String get marketSpecialTurnover;

  /// No description provided for @marketSpecialTurnoverAmount.
  ///
  /// In zh, this message translates to:
  /// **'成交 {value}'**
  String marketSpecialTurnoverAmount(String value);

  /// No description provided for @marketSpecialTurnoverLabel.
  ///
  /// In zh, this message translates to:
  /// **'成交额'**
  String get marketSpecialTurnoverLabel;

  /// No description provided for @marketSpecialTurnoverRate.
  ///
  /// In zh, this message translates to:
  /// **'换手 {value}'**
  String marketSpecialTurnoverRate(String value);

  /// No description provided for @marketSpecialUnlimited.
  ///
  /// In zh, this message translates to:
  /// **'无限额'**
  String get marketSpecialUnlimited;

  /// No description provided for @marketSpecialUnlimitedCount.
  ///
  /// In zh, this message translates to:
  /// **'无限额 {count}'**
  String marketSpecialUnlimitedCount(String count);

  /// No description provided for @marketSpecialUnmatchedCaption.
  ///
  /// In zh, this message translates to:
  /// **'未匹配'**
  String get marketSpecialUnmatchedCaption;

  /// No description provided for @marketSpecialUnmatchedVolume.
  ///
  /// In zh, this message translates to:
  /// **'未匹配量'**
  String get marketSpecialUnmatchedVolume;

  /// No description provided for @marketSpecialUpdatedAfterClose.
  ///
  /// In zh, this message translates to:
  /// **'交易日盘后更新'**
  String get marketSpecialUpdatedAfterClose;

  /// No description provided for @marketSpecialUpdatesAfterCloseOnTradingDays.
  ///
  /// In zh, this message translates to:
  /// **'交易日盘后会更新'**
  String get marketSpecialUpdatesAfterCloseOnTradingDays;

  /// No description provided for @marketSpecialVolumeRatio.
  ///
  /// In zh, this message translates to:
  /// **'量比'**
  String get marketSpecialVolumeRatio;

  /// No description provided for @settingsUpdateAutoCheck.
  ///
  /// In zh, this message translates to:
  /// **'自动检查更新'**
  String get settingsUpdateAutoCheck;

  /// No description provided for @settingsUpdateAutoCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'保存开关失败，请稍后重试'**
  String get settingsUpdateAutoCheckFailed;

  /// No description provided for @settingsUpdateAutoCheckHint.
  ///
  /// In zh, this message translates to:
  /// **'启动后自动检查，每 24 小时最多一次；有新版本时弹窗提示。'**
  String get settingsUpdateAutoCheckHint;

  /// No description provided for @settingsUpdateCancel.
  ///
  /// In zh, this message translates to:
  /// **'取消下载'**
  String get settingsUpdateCancel;

  /// No description provided for @settingsUpdateCheckAgain.
  ///
  /// In zh, this message translates to:
  /// **'重新检查'**
  String get settingsUpdateCheckAgain;

  /// No description provided for @settingsUpdateCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败，请稍后重试。'**
  String get settingsUpdateCheckFailed;

  /// No description provided for @settingsUpdateCheckNow.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get settingsUpdateCheckNow;

  /// No description provided for @settingsUpdateChecking.
  ///
  /// In zh, this message translates to:
  /// **'正在检查更新…'**
  String get settingsUpdateChecking;

  /// No description provided for @settingsUpdateChecksumFailed.
  ///
  /// In zh, this message translates to:
  /// **'安装包校验失败，请重新下载。'**
  String get settingsUpdateChecksumFailed;

  /// No description provided for @settingsUpdateContinueInstall.
  ///
  /// In zh, this message translates to:
  /// **'继续安装'**
  String get settingsUpdateContinueInstall;

  /// No description provided for @settingsUpdateCurrentVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本'**
  String get settingsUpdateCurrentVersion;

  /// No description provided for @settingsUpdateDownload.
  ///
  /// In zh, this message translates to:
  /// **'下载并更新'**
  String get settingsUpdateDownload;

  /// No description provided for @settingsUpdateDownloadFailed.
  ///
  /// In zh, this message translates to:
  /// **'下载失败，请重试。'**
  String get settingsUpdateDownloadFailed;

  /// No description provided for @settingsUpdateDownloadRetry.
  ///
  /// In zh, this message translates to:
  /// **'重试下载'**
  String get settingsUpdateDownloadRetry;

  /// No description provided for @settingsUpdateDownloadingTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在下载更新'**
  String get settingsUpdateDownloadingTitle;

  /// No description provided for @settingsUpdateFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'更新未完成'**
  String get settingsUpdateFailedTitle;

  /// No description provided for @settingsUpdateInstall.
  ///
  /// In zh, this message translates to:
  /// **'安装更新'**
  String get settingsUpdateInstall;

  /// No description provided for @settingsUpdateInstallFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法启动安装，请重试。'**
  String get settingsUpdateInstallFailed;

  /// No description provided for @settingsUpdateInstallerOpened.
  ///
  /// In zh, this message translates to:
  /// **'已打开系统安装器，请按系统提示完成安装。'**
  String get settingsUpdateInstallerOpened;

  /// No description provided for @settingsUpdateLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后'**
  String get settingsUpdateLater;

  /// No description provided for @settingsUpdateNewVersion.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 v{version}'**
  String settingsUpdateNewVersion(String version);

  /// No description provided for @settingsUpdateNoCompatibleApk.
  ///
  /// In zh, this message translates to:
  /// **'当前设备架构没有可用的安装包。'**
  String get settingsUpdateNoCompatibleApk;

  /// No description provided for @settingsUpdateNotes.
  ///
  /// In zh, this message translates to:
  /// **'更新说明'**
  String get settingsUpdateNotes;

  /// No description provided for @settingsUpdateOpenFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法打开系统设置，请手动开启权限。'**
  String get settingsUpdateOpenFailed;

  /// No description provided for @settingsUpdateOpenSettings.
  ///
  /// In zh, this message translates to:
  /// **'去开启权限'**
  String get settingsUpdateOpenSettings;

  /// No description provided for @settingsUpdatePackageInvalid.
  ///
  /// In zh, this message translates to:
  /// **'安装包信息异常，无法安装。'**
  String get settingsUpdatePackageInvalid;

  /// No description provided for @settingsUpdatePermissionHint.
  ///
  /// In zh, this message translates to:
  /// **'请在系统设置中允许本应用安装未知应用，返回后点击“继续安装”。'**
  String get settingsUpdatePermissionHint;

  /// No description provided for @settingsUpdatePermissionTitle.
  ///
  /// In zh, this message translates to:
  /// **'允许安装未知应用'**
  String get settingsUpdatePermissionTitle;

  /// No description provided for @settingsUpdatePlatformHint.
  ///
  /// In zh, this message translates to:
  /// **'当前平台仅展示运行时版本；应用内更新目前只支持 Android。'**
  String get settingsUpdatePlatformHint;

  /// No description provided for @settingsUpdateProgress.
  ///
  /// In zh, this message translates to:
  /// **'正在下载 {received} / {total}（{percent}%）'**
  String settingsUpdateProgress(String received, String total, int percent);

  /// No description provided for @settingsUpdatePromptHint.
  ///
  /// In zh, this message translates to:
  /// **'更新将在应用内下载并校验，随后打开系统安装器。'**
  String get settingsUpdatePromptHint;

  /// No description provided for @settingsUpdatePromptTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本'**
  String get settingsUpdatePromptTitle;

  /// No description provided for @settingsUpdateReady.
  ///
  /// In zh, this message translates to:
  /// **'下载完成，校验通过，可以安装。'**
  String get settingsUpdateReady;

  /// No description provided for @settingsUpdateSection.
  ///
  /// In zh, this message translates to:
  /// **'软件更新'**
  String get settingsUpdateSection;

  /// No description provided for @settingsUpdateSignatureFailed.
  ///
  /// In zh, this message translates to:
  /// **'安装包签名校验失败，已取消安装。'**
  String get settingsUpdateSignatureFailed;

  /// No description provided for @settingsUpdateSize.
  ///
  /// In zh, this message translates to:
  /// **'安装包大小：{size}'**
  String settingsUpdateSize(String size);

  /// No description provided for @settingsUpdateSkip.
  ///
  /// In zh, this message translates to:
  /// **'跳过此版本'**
  String get settingsUpdateSkip;

  /// No description provided for @settingsUpdateSkipped.
  ///
  /// In zh, this message translates to:
  /// **'已跳过 v{version}，自动检查不再提示此版本。'**
  String settingsUpdateSkipped(String version);

  /// No description provided for @settingsUpdateUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'已是最新版本'**
  String get settingsUpdateUpToDate;

  /// No description provided for @settingsUpdateVerifying.
  ///
  /// In zh, this message translates to:
  /// **'正在校验安装包…'**
  String get settingsUpdateVerifying;

  /// No description provided for @settingsUpdateVerifyingTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在校验安装包'**
  String get settingsUpdateVerifyingTitle;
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
