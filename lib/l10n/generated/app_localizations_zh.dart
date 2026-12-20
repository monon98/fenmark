// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Fenmark';

  @override
  String get navMarket => '市场';

  @override
  String get navWatchlist => '自选';

  @override
  String get navNews => '资讯';

  @override
  String get navSettings => '设置';

  @override
  String get commonSearchThscode => '搜索 thscode';

  @override
  String get commonRetry => '重试';

  @override
  String get commonCancel => '取消';

  @override
  String get commonConfirm => '确定';

  @override
  String get commonDone => '完成';

  @override
  String get commonClose => '关闭';

  @override
  String get commonDelete => '删除';

  @override
  String get commonSave => '保存';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonSettings => '设置';

  @override
  String get commonLoading => '加载中…';

  @override
  String get commonLoadFailed => '加载失败';

  @override
  String get commonNoData => '暂无数据';

  @override
  String get commonMore => '更多';

  @override
  String get commonViewAll => '查看全部';

  @override
  String get commonAll => '全部';

  @override
  String get commonRefresh => '刷新';

  @override
  String get commonBack => '返回';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonAdd => '添加';

  @override
  String get commonNetworkError => '网络异常，请稍后重试';

  @override
  String get commonUnknownError => '未知错误';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonOpen => '打开';

  @override
  String get commonCopy => '复制';

  @override
  String get commonRetryLater => '请稍后重试';

  @override
  String get commonDataDisclaimer => '数据仅供参考，不构成投资建议';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsLanguage => '应用语言';

  @override
  String get settingsLanguageSystem => '跟随系统';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageHint => '只影响界面文案；行情、公司名称等上游数据保持原文。';

  @override
  String get settingsLanguageSaveFailed => '语言保存失败，请重试';

  @override
  String get settingsAccountSection => '账户与连接';

  @override
  String get settingsGoConfigure => '去配置';

  @override
  String get settingsReplace => '更换';

  @override
  String get settingsAppearanceSection => '显示与外观';

  @override
  String get settingsNetworkSection => '网络与刷新';

  @override
  String get settingsCacheSection => '本地缓存';

  @override
  String get settingsIndexSection => '本地全量 thscode 索引';

  @override
  String get settingsDataSection => '数据管理';

  @override
  String get settingsResetSection => '清空与重置';

  @override
  String get settingsAboutSection => '关于';

  @override
  String get settingsReading => '读取中…';

  @override
  String get settingsNotConfigured => '未配置';

  @override
  String get settingsLastTested => '最近测试时间';

  @override
  String get settingsNoRecord => '暂无记录';

  @override
  String get settingsTesting => '正在测试…';

  @override
  String get settingsTestConnection => '测试连接';

  @override
  String settingsProbeOk(int ms) {
    return '接口正常 · $ms ms';
  }

  @override
  String get settingsKeyStorageHint => '仅存本机加密存储，请求时通过 X-api-key 头透传，不写日志、不上传。';

  @override
  String get settingsProvider => '提供方';

  @override
  String get settingsProviderValue => '同花顺金融数据接口';

  @override
  String get settingsApp => '应用';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsDataDisclaimer => '数据免责';

  @override
  String get settingsDataDisclaimerValue => '仅供参考，不构成投资建议；Fenmark 为独立产品，非官方';

  @override
  String get settingsDeveloperInfo => '开发者信息与缓存口径';

  @override
  String get settingsApiBaseUrl => '接口地址';

  @override
  String get settingsQuoteCache => '行情缓存';

  @override
  String get settingsQuoteCacheValue => '盘中 30s / 盘后 5min';

  @override
  String get settingsKlineCache => 'K 线缓存';

  @override
  String get settingsKlineCacheValue => '1 天';

  @override
  String get settingsTechStack => '技术栈';

  @override
  String get settingsPrivacy => '隐私';

  @override
  String get settingsPrivacyValue => 'API Key 仅存本机，不采集个人数据';

  @override
  String get settingsThemeMode => '主题模式';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsThemeHint => '跟随系统会随系统深色模式切换；浅色 / 深色只影响本应用。';

  @override
  String get settingsAccentTitle => '主题色';

  @override
  String get settingsAccentHint => '只替换品牌色（按钮 / 选中态 / 链接），涨跌色与图表色不随主题色变化。';

  @override
  String get settingsRiseFallTitle => '国际配色（绿涨红跌）';

  @override
  String get settingsRiseFallHint => '默认 A 股惯例「红涨绿跌」；打开后上涨为绿色、下跌为红色，只影响本机显示。';

  @override
  String get settingsColorSaveFailed => '配色保存失败，请重试';

  @override
  String get settingsAccentSaveFailed => '主题色保存失败，请重试';

  @override
  String get settingsThemeSaveFailed => '主题保存失败，请重试';

  @override
  String get settingsWifiOnlyTitle => '仅 Wi-Fi 刷新';

  @override
  String get settingsWifiOnlyHint =>
      '打开后，下拉刷新与市场页手动刷新在移动网络下跳过（Wi-Fi / 以太网不受影响）；交易时段自动刷新不受此开关限制。';

  @override
  String get settingsThrottleTitle => '节流模式（默认关闭）';

  @override
  String get settingsThrottleHint =>
      '开启后：资讯/自选列表封面与配图不自动下载（点按单张才加载），网页文章不再在 App 内打开。行情与 K 线不受影响。';

  @override
  String get settingsAutoRefreshHint =>
      '自动刷新：市场页、指数总览、指数成分股与自选页在交易时段每 10 秒刷新一次行情（指数总览仅刷新当前板块；自选仅刷新有行情接口的类型）；盘后不发请求。';

  @override
  String get settingsSaveFailed => '保存失败，请稍后重试';

  @override
  String get settingsIndexReading => '读取状态…';

  @override
  String settingsIndexBuilding(int progress, int count) {
    return '构建中 $progress% · $count 条';
  }

  @override
  String settingsIndexBuilt(int count, String date) {
    return '已建立 $count 条 · $date';
  }

  @override
  String get settingsIndexNotBuilt => '未建立（搜索仍走接口）';

  @override
  String get settingsIndexHint =>
      '把全部 ~79072 个 thscode（股票/指数/基金…）缓存到本机，搜索时优先本地模糊匹配：离线可用、不受接口限流影响。构建约需 1–2 分钟，期间搜索仍走接口，完成后自动生效。';

  @override
  String get settingsIndexAutoTitle => '闲时自动构建（7 天刷新一次）';

  @override
  String get settingsIndexBuildingLabel => '构建中…';

  @override
  String get settingsIndexBuild => '立即构建';

  @override
  String get settingsIndexRebuild => '重新构建';

  @override
  String get settingsDataHint =>
      '导出 CSV / 数据库时会弹出系统保存框，可自选保存位置；CSV 含 BOM，Excel 直接打开不乱码；导入 CSV 只读取「代码」列（名称列可选），会加入当前自选分组；导出数据库为整库备份（自选、行情缓存与设置，不含 API Key），导入数据库会覆盖本机全部数据。';

  @override
  String get settingsExporting => '导出中…';

  @override
  String get settingsExportCsv => '导出 CSV';

  @override
  String get settingsImporting => '导入中…';

  @override
  String get settingsImportCsv => '导入 CSV';

  @override
  String get settingsExportDb => '导出数据库';

  @override
  String get settingsImportDb => '导入数据库';

  @override
  String get settingsExportCsvEmptyTooltip => '自选为空，暂无导出的数据';

  @override
  String get settingsExportCsvTooltip => '选择保存位置并导出自选股行情';

  @override
  String get settingsImportCsvTooltip => '从 CSV 导入自选代码到当前分组';

  @override
  String get settingsExportDbTooltip => '选择保存位置并导出整库（自选/行情缓存/settings）';

  @override
  String get settingsImportDbTooltip => '用本应用导出的数据库备份覆盖本机数据';

  @override
  String get settingsResetHint => '清空自选会删除本机全部自选记录（不影响行情缓存与设置），需二次确认。';

  @override
  String get settingsClearWatchlist => '清空自选';

  @override
  String get settingsNoWatchlist => '暂无自选股';

  @override
  String get settingsDeleteAllWatchlist => '删除全部自选';

  @override
  String settingsDbExported(String location, String path) {
    return '数据库已导出到$location\n$path';
  }

  @override
  String get settingsDbExportFailed => '导出数据库失败，请稍后重试';

  @override
  String get settingsWatchlistEmptyExport => '自选列表已为空，没有需要导出的内容';

  @override
  String settingsCsvExported(int count, String location, String path) {
    return '已导出 $count 只自选股到$location\n$path';
  }

  @override
  String get settingsCsvExportFailed => '导出失败，请稍后重试';

  @override
  String get settingsCsvNoRows => 'CSV 中没有可导入的自选代码';

  @override
  String settingsCsvNoRowsInvalid(int count) {
    return 'CSV 中没有可导入的自选代码（$count 行代码格式无效）';
  }

  @override
  String settingsCsvAdded(int count) {
    return '已导入 $count 只自选';
  }

  @override
  String settingsCsvSkipped(int count) {
    return '跳过已存在 $count 只';
  }

  @override
  String settingsCsvDuplicates(int count) {
    return '文件内重复 $count 行';
  }

  @override
  String settingsCsvInvalid(int count) {
    return '无效 $count 行';
  }

  @override
  String get settingsCsvSeparator => '，';

  @override
  String get settingsCsvImportFailed => '导入 CSV 失败，请确认文件格式';

  @override
  String get settingsImportDbTitle => '导入数据库';

  @override
  String settingsImportDbConfirm(String name) {
    return '将用「$name」覆盖本机全部数据（自选、行情缓存与设置，不含 API Key），无法撤销。导入前建议先导出当前数据库。';
  }

  @override
  String get settingsOverwriteImport => '覆盖导入';

  @override
  String get settingsDbImported => '数据库导入成功';

  @override
  String get settingsDbImportFailed => '导入数据库失败，请确认文件是本应用的数据库备份';

  @override
  String get settingsApiKeyMissing => '未配置 API Key，请先保存后再测试';

  @override
  String get settingsTestFailed => '测试失败，请稍后重试';

  @override
  String settingsCacheHint(int days) {
    return '行情快照、K 线等缓存保留 $days 天；清除后再次打开会重新请求接口。';
  }

  @override
  String get settingsQuoteSnapshot => '行情快照';

  @override
  String settingsQuoteCount(int count) {
    return '$count 条';
  }

  @override
  String get settingsKline => 'K 线';

  @override
  String settingsBarCount(int count) {
    return '$count 根';
  }

  @override
  String get settingsDbSize => '数据库占用';

  @override
  String get settingsLastWrite => '最近写入';

  @override
  String get settingsCacheStatsFailed => '缓存统计失败';

  @override
  String get settingsCacheStatsLoading => '正在统计…';

  @override
  String get settingsClearCache => '清除缓存';

  @override
  String get settingsClearQuotesOnly => '仅清行情';

  @override
  String get settingsNoQuoteSnapshot => '暂无行情快照';

  @override
  String get settingsClearBarsOnly => '仅清 K 线';

  @override
  String get settingsNoBarCache => '暂无 K 线缓存';

  @override
  String get settingsCacheCleared => '缓存已清除';

  @override
  String get settingsClearFailed => '清除失败，请重试';

  @override
  String get settingsQuotesCleared => '行情快照已清除';

  @override
  String get settingsBarsCleared => 'K 线缓存已清除';

  @override
  String get settingsWatchlistAlreadyEmpty => '自选列表已为空';

  @override
  String settingsClearWatchlistMessage(int count) {
    return '将删除全部 $count 只自选股，不可撤销。';
  }

  @override
  String get settingsClearConfirm => '清空';

  @override
  String get settingsWatchlistCleared => '已清空自选';

  @override
  String get settingsClearWatchlistFailed => '清空失败，请重试';

  @override
  String settingsAccentSemantics(String label) {
    return '主题色 $label';
  }

  @override
  String get settingsExportUnsupported => '当前平台不支持导出文件';

  @override
  String get settingsExportDialogTitle => '选择保存位置';

  @override
  String get settingsExportChosenLocation => '你选择的位置';

  @override
  String get settingsImportUnsupported => '当前平台不支持导入文件';

  @override
  String get settingsImportNoLocalPath => '无法获取所选文件的本地路径';

  @override
  String get settingsCsvEmpty => 'CSV 为空或缺少表头';

  @override
  String get settingsCsvMissingCodeColumn => 'CSV 缺少「代码」列';

  @override
  String settingsIndexBuildFailed(String error) {
    return '构建失败：$error';
  }

  @override
  String get settingsTokenPasteFirst => '请粘贴 API Key';

  @override
  String get settingsTokenTooShort => 'API Key 至少 8 位，请粘贴完整内容';

  @override
  String get settingsTokenUnchanged => '未发生变化';

  @override
  String get settingsTokenClipboardEmpty => '剪贴板中没有可用文本';

  @override
  String get settingsTokenReplaceTitle => '更换 API Key';

  @override
  String get settingsTokenReplaceHint =>
      'Key 更新后立即生效；验证失败会回滚到原 Key（未配置时保持未配置），不会残留无效 Key。';

  @override
  String get settingsTokenNotConfigured => '当前未配置 Key';

  @override
  String settingsTokenCurrent(String masked) {
    return '当前 Key：$masked';
  }

  @override
  String get settingsTokenNewLabel => '新的 API Key';

  @override
  String get settingsTokenPaste => '粘贴';

  @override
  String get settingsTokenValidateSave => '验证并保存';

  @override
  String get coreReportFirstQuarter => '一季报';

  @override
  String get coreReportInterim => '中报';

  @override
  String get coreReportThirdQuarter => '三季报';

  @override
  String get coreReportAnnual => '年报';

  @override
  String get coreReportQuarterly => '季报';

  @override
  String get coreStatementOperatingIncome => '营业总收入';

  @override
  String get coreStatementOperatingCosts => '营业成本';

  @override
  String get coreStatementOperatingExpenses => '营业费用';

  @override
  String get coreStatementSellingExpenses => '销售费用';

  @override
  String get coreStatementAdminExpenses => '管理费用';

  @override
  String get coreStatementRndExpenses => '研发费用';

  @override
  String get coreStatementOperatingProfit => '营业利润';

  @override
  String get coreStatementInterestExpense => '利息费用';

  @override
  String get coreStatementProfitTotal => '利润总额';

  @override
  String get coreStatementIncomeTaxExpense => '所得税费用';

  @override
  String get coreStatementNetProfit => '净利润';

  @override
  String get coreStatementParentNetProfit => '归母净利润';

  @override
  String get coreStatementBasicEps => '基本每股收益';

  @override
  String get coreStatementTotalAssets => '资产总计';

  @override
  String get coreStatementTotalCurrentAssets => '流动资产合计';

  @override
  String get coreStatementTotalNonCurrentAssets => '非流动资产合计';

  @override
  String get coreStatementCash => '货币资金';

  @override
  String get coreStatementAccountsReceivable => '应收账款';

  @override
  String get coreStatementTotalDebt => '负债合计';

  @override
  String get coreStatementTotalEquity => '股东权益合计';

  @override
  String get coreStatementOperatingCashFlow => '经营活动现金流净额';

  @override
  String get coreStatementInvestingCashFlow => '投资活动现金流净额';

  @override
  String get coreStatementFinancingCashFlow => '筹资活动现金流净额';

  @override
  String get coreStatementPayFixedAssets => '购建资产等支付';

  @override
  String get coreStatementPayDividends => '分配股利等支付';

  @override
  String get coreStatementCashNetIncrease => '现金及等价物净增加';

  @override
  String get coreFundPeriod1Week => '近1周';

  @override
  String get coreFundPeriod1Month => '近1月';

  @override
  String get coreFundPeriod3Months => '近3月';

  @override
  String get coreFundPeriod6Months => '近半年';

  @override
  String get coreFundPeriod1Year => '近1年';

  @override
  String get coreFundPeriod2Years => '近2年';

  @override
  String get coreFundPeriod3Years => '近3年';

  @override
  String get coreFundPeriod5Years => '近5年';

  @override
  String get coreFundPeriodYtd => '今年以来';

  @override
  String get coreFundPeriodSinceInception => '成立以来';

  @override
  String get coreHolderScopeMerged => '合并份额';

  @override
  String get coreHolderScopeSeparate => '独立份额';

  @override
  String get coreHolderScopeDisclosure => '披露口径';

  @override
  String get coreFundOfferingActive => '当前募集';

  @override
  String get coreFundOfferingUpcoming => '即将募集';

  @override
  String get coreFundIncome => '收入';

  @override
  String get coreFundIncomeTotal => '收入合计';

  @override
  String get coreFundIncomeInvestment => '投资收益';

  @override
  String get coreFundIncomeStockInvestment => '股票投资收益';

  @override
  String get coreFundIncomeBondInvestment => '债券投资收益';

  @override
  String get coreFundIncomeFundInvestment => '基金投资收益';

  @override
  String get coreFundIncomeDividend => '股利收入';

  @override
  String get coreFundIncomeInterest => '利息收入';

  @override
  String get coreFundIncomeFairValue => '公允价值变动收益';

  @override
  String get coreFundIncomeExchange => '汇兑收益';

  @override
  String get coreFundIncomeOther => '其他收入';

  @override
  String get coreFundIncomeFee => '费用';

  @override
  String get coreFundIncomeTotalFee => '费用合计';

  @override
  String get coreFundIncomeManagerReward => '管理人报酬';

  @override
  String get coreFundIncomeCustodianFee => '托管费';

  @override
  String get coreFundIncomeTransactionCost => '交易成本';

  @override
  String get coreFundIncomeTaxSurcharge => '税费';

  @override
  String get coreFundIncomeProfitTotal => '利润总额';

  @override
  String get coreFundIncomeNetProfit => '净利润';

  @override
  String get coreFundBalanceTotalAssets => '资产总计';

  @override
  String get coreFundBalanceBankDeposit => '银行存款';

  @override
  String get coreFundBalanceFundInvestment => '基金投资';

  @override
  String get coreFundBalanceStockInvestment => '股票投资';

  @override
  String get coreFundBalanceBondInvestment => '债券投资';

  @override
  String get coreFundBalanceTransactionalFinancialAssets => '交易性金融资产';

  @override
  String get coreFundBalanceOtherAssets => '其他资产';

  @override
  String get coreFundBalanceTotalLiability => '负债合计';

  @override
  String get coreFundBalanceOtherLiability => '其他负债';

  @override
  String get coreFundBalanceOwnerTotalEquity => '所有者权益合计';

  @override
  String get coreFundBalanceUndistributedProfit => '未分配利润';

  @override
  String get coreFundBalanceLiabilityAndOwnerEquity => '负债和所有者权益总计';

  @override
  String get coreQdiiQuotaNazhi100 => '纳指100';

  @override
  String get coreQdiiQuotaMeigukeji => '美股科技';

  @override
  String get coreQdiiQuotaBiaopu => '标普';

  @override
  String get coreQdiiQuotaYatai => '亚太';

  @override
  String get coreQdiiQuotaOuzhou => '欧洲';

  @override
  String get coreQdiiQuotaUncategorized => '未分类';

  @override
  String get coreQdiiTabHot => '热门';

  @override
  String get coreQdiiTabUs => '美国';

  @override
  String get coreIndexTypeIndustry => '行业';

  @override
  String get coreIndexTypeRegion => '地域';

  @override
  String get coreIndexTypeConcept => '概念';

  @override
  String get coreIndexTypeIndex => '指数';

  @override
  String get coreIndexTypeBoard => '板块';

  @override
  String get coreAssetTypeAStock => 'A股';

  @override
  String get coreAssetTypeIndex => '指数';

  @override
  String get coreAssetTypeFund => '基金';

  @override
  String get coreAssetTypeBond => '债券';

  @override
  String get coreAssetTypeFutures => '期货';

  @override
  String get coreAssetTypeOption => '期权';

  @override
  String get coreAssetTypeForex => '外汇';

  @override
  String get coreAssetTypeOther => '其他';

  @override
  String get coreAssetTypeOtcFund => '场外基金';

  @override
  String get coreAssetTypeCommodityIndex => '商品指数';

  @override
  String get coreKlineIntervalDay => '日K';

  @override
  String get coreKlineIntervalWeek => '周K';

  @override
  String get coreKlineIntervalMonth => '月K';

  @override
  String get coreKlineRange1Month => '近1月';

  @override
  String get coreKlineRange3Months => '近3月';

  @override
  String get coreKlineRange6Months => '近半年';

  @override
  String get coreKlineRange1Year => '近1年';

  @override
  String get coreKlineRange3Years => '近3年';

  @override
  String get coreKlineRange5Years => '近5年';

  @override
  String get coreKlineRange10Years => '近10年';

  @override
  String get coreAdjustNone => '不复权';

  @override
  String get coreAdjustForward => '前复权';

  @override
  String get coreAdjustBackward => '后复权';

  @override
  String get coreBoardLevelFirst => '首板';

  @override
  String get coreBoardLevelTwo => '二板';

  @override
  String get coreBoardLevelThree => '三板';

  @override
  String get coreBoardLevelFour => '四板';

  @override
  String get coreBoardLevelFivePlus => '五板+';

  @override
  String get coreHotListPeriodDay => '日榜';

  @override
  String get coreHotListPeriodHour => '小时榜';

  @override
  String get coreAbnMonitorCurrent => '当前';

  @override
  String get coreAbnMonitorHistory => '历史';

  @override
  String coreBacktestRuleRange(
    String name,
    String min,
    String minOp,
    String maxOp,
    String max,
  ) {
    return '$name：$min $minOp 值 $maxOp $max';
  }

  @override
  String coreBacktestRuleMin(String name, String op, String min) {
    return '$name：值 $op $min';
  }

  @override
  String coreBacktestRuleMax(String name, String op, String max) {
    return '$name：值 $op $max';
  }

  @override
  String coreBacktestRuleAny(String name) {
    return '$name：任意值';
  }

  @override
  String sharedShareStockHeader(String name, String code) {
    return '股票｜$name（$code）';
  }

  @override
  String sharedShareIndexHeader(String name, String code) {
    return '指数｜$name（$code）';
  }

  @override
  String sharedShareFundHeader(String name, String code) {
    return '基金｜$name（$code）';
  }

  @override
  String get sharedShareLatestUnavailable => '最新 --';

  @override
  String sharedShareLatestQuote(String price, String change, String pct) {
    return '最新 $price  $change  $pct';
  }

  @override
  String sharedShareDataTime(String time) {
    return '数据时间 $time';
  }

  @override
  String get sharedShareSourceFenmark => '来源：Fenmark';

  @override
  String sharedShareUnitNav(String nav) {
    return '单位净值 $nav';
  }

  @override
  String sharedShareNavDate(String date) {
    return '净值日期 $date';
  }

  @override
  String sharedShareNavDateStale(String date) {
    return '净值日期 $date（超过 3 个月，仅参考）';
  }

  @override
  String get sharedShareOtcNoRealtime => '场外基金无实时行情';

  @override
  String get sharedShareDataUnavailable => '数据暂不可用';

  @override
  String get sharedShareDefaultLabel => '摘要';

  @override
  String get sharedShareTitle => '分享';

  @override
  String sharedShareCopyLabel(String label) {
    return '复制$label';
  }

  @override
  String get sharedSaveScreenshot => '保存截图…';

  @override
  String sharedShareCopiedNotice(String label) {
    return '已复制$label，可粘贴分享';
  }

  @override
  String get sharedScreenshotSaveFailed => '截图保存失败，请重试';

  @override
  String sharedScreenshotSavedTo(String location) {
    return '截图已保存到$location';
  }

  @override
  String get sharedGroupNameHint => '分组名称';

  @override
  String get sharedCheckApiKey => '检查 API Key';

  @override
  String get sharedClear => '清空';

  @override
  String get sharedTapToLoad => '点按加载';

  @override
  String get sharedThrottleWebBlocked => '网络节流已开启，未加载网页；可在「设置 → 网络节流」关闭';

  @override
  String get sharedAccentBlue => '金融蓝';

  @override
  String get sharedAccentTeal => '深海青';

  @override
  String get sharedAccentViolet => '稳健紫';

  @override
  String get sharedAccentAmber => '暖金';

  @override
  String get sharedAccentSlate => '石墨';

  @override
  String get sharedAccentRose => '玫红';

  @override
  String get onboardingWelcomeTitle => '欢迎使用 Fenmark';

  @override
  String get onboardingWelcomeSubtitle => 'A 股行情 · 自选股 · K 线，数据来自同花顺金融数据接口';

  @override
  String get onboardingStep1Title => '注册同花顺金融数据平台';

  @override
  String onboardingStep1Description(String url) {
    return '打开 $url，使用手机号注册并登录。';
  }

  @override
  String get onboardingStep2Title => '创建应用并获取 API Key';

  @override
  String get onboardingStep2Description =>
      '在控制台创建应用，进入「API Key」页复制 X-api-key 的完整内容。';

  @override
  String get onboardingStep3Title => '粘贴到下方并验证';

  @override
  String get onboardingStep3Description => 'Key 只保存在本机加密存储，不会上传到任何第三方服务器。';

  @override
  String get onboardingCopyApplyUrl => '复制申请地址';

  @override
  String get onboardingKeyEmptyError => '请粘贴从控制台复制的 API Key';

  @override
  String get onboardingKeyIncompleteError =>
      'API Key 不完整（至少 8 位），请回到控制台重新复制完整内容';

  @override
  String get onboardingApplyUrlCopied => '申请地址已复制';

  @override
  String get onboardingKeyHint => '粘贴 X-api-key 内容';

  @override
  String get onboardingVerifyButton => '验证并进入';

  @override
  String get onboardingFooterNote => '服务端状态码非 0 时会给出中文提示；Key 校验失败将自动清除，不会残留。';

  @override
  String get stockQuoteLoadingRetry => '行情加载中，请稍后重试';

  @override
  String get stockShareLabel => '行情摘要';

  @override
  String get stockShare => '分享';

  @override
  String get stockTabQuote => '行情';

  @override
  String get stockTabNews => '资讯';

  @override
  String get stockTabFundamentals => '基本面';

  @override
  String get stockInstrumentNameMissing => '未匹配到名称，可能是代码有误，或搜索接口暂时不可用。';

  @override
  String get stockNewsNoticeDisclaimer => '公告与新闻来自公开接口；解读仅供参考。';

  @override
  String get stockValuationUnavailable => '估值数据暂不可用，稍后下拉刷新重试。';

  @override
  String get stockFundamentalsDisclaimer => '概览与财务数据来自公开接口；缺失项显示「--」，不代表为 0。';

  @override
  String get stockAShareFallback => 'A 股';

  @override
  String get stockProfileTitle => '公司概览';

  @override
  String get stockFieldName => '名称';

  @override
  String get stockFieldCode => '代码';

  @override
  String get stockFieldExchange => '交易所';

  @override
  String get stockFieldType => '类型';

  @override
  String get stockFieldCurrency => '币种';

  @override
  String get stockFieldListDate => '上市日期';

  @override
  String get stockIndexClosedNote => '休市 · 指数行情为最近交易日收盘';

  @override
  String get stockIndexDelayedNote => '最近交易日收盘 · 指数行情可能延迟 1 个交易日';

  @override
  String get stockOrderBookTitle => '盘口';

  @override
  String get stockOpen => '今开';

  @override
  String get stockHigh => '最高';

  @override
  String get stockLow => '最低';

  @override
  String get stockPrevClose => '昨收';

  @override
  String get stockVolume => '成交量';

  @override
  String get stockTurnover => '成交额';

  @override
  String get stockSectorLinksTitle => '所属板块';

  @override
  String get stockSectorLinksNote => '点击查看对应指数行情；数据来自同花顺指数成分接口。';

  @override
  String get stockValuationTitle => '估值';

  @override
  String get stockPeTtm => '市盈率(TTM)';

  @override
  String get stockPeMrq => '市盈率(MRQ)';

  @override
  String get stockPbMrq => '市净率(MRQ)';

  @override
  String get stockPsTtm => '市销率(TTM)';

  @override
  String get stockPcfTtm => '市现率(TTM)';

  @override
  String get stockConstituentsTitle => '成分股';

  @override
  String get stockConstituentsLoading => '正在获取成分股…';

  @override
  String get stockConstituentsLoadFailed => '成分股暂时获取失败，可稍后重试';

  @override
  String stockConstituentsSummary(int count) {
    return '共 $count 只成分股，点击查看并搜索';
  }

  @override
  String get stockFinancialsTitle => '财务指标';

  @override
  String stockFinancialsTitleWithReport(String report) {
    return '财务指标 · $report';
  }

  @override
  String get stockFinancialsFullReport => '查看完整报表';

  @override
  String get stockFinGroupGrowth => '成长性';

  @override
  String get stockFinGroupProfitability => '盈利能力';

  @override
  String get stockFinGroupSolvency => '偿债能力';

  @override
  String get stockFinGroupOperation => '营运能力';

  @override
  String get stockFinGroupCashFlow => '现金流';

  @override
  String get stockFinRevenueYoy => '营收同比';

  @override
  String get stockFinOperatingProfitYoy => '营业利润同比';

  @override
  String get stockFinTotalAssetsGrowth => '总资产增速';

  @override
  String get stockFinParentNetProfitYoy => '归母净利同比';

  @override
  String get stockFinTotalAssetsNetMargin => '总资产净利率';

  @override
  String get stockFinDeductedWeightedRoe => '扣非加权 ROE';

  @override
  String get stockFinGrossMargin => '毛利率';

  @override
  String get stockFinNetMargin => '净利率';

  @override
  String get stockFinWeightedRoe => '加权 ROE';

  @override
  String get stockFinCurrentRatio => '流动比率';

  @override
  String get stockFinCashRatio => '现金比率';

  @override
  String get stockFinQuickRatio => '速动比率';

  @override
  String get stockFinInterestCoverage => '已获利息倍数';

  @override
  String get stockFinDebtRatio => '资产负债率';

  @override
  String get stockFinTotalAssetsTurnover => '总资产周转率';

  @override
  String get stockFinInventoryTurnover => '存货周转率';

  @override
  String get stockFinLongTermDebtEquity => '长期负债权益比';

  @override
  String get stockFinCurrentAssetsTurnover => '流动资产周转率';

  @override
  String get stockFinReceivablesTurnover => '应收账款周转率';

  @override
  String get stockFinNetProfitCashContent => '净利润现金含量';

  @override
  String get stockFinCashOperatingIndex => '现金营运指数';

  @override
  String get stockFinOcfToRevenue => '经营现金流/营收';

  @override
  String get stockFinCashMeetsInvestment => '现金满足投资比';

  @override
  String get stockKlineChartTitle => 'K 线图';

  @override
  String stockKlineBarCount(int count) {
    return '共 $count 根';
  }

  @override
  String get stockKlineFullscreenTooltip => '全屏分析';

  @override
  String get stockKlinePeriodRange => '周期范围';

  @override
  String get stockKlineViewMode => '图形';

  @override
  String get stockKlineIndicator => '指标';

  @override
  String get stockPleaseRetryLater => '请稍后重试';

  @override
  String get stockKlineLoadFailed => 'K 线加载失败';

  @override
  String get stockKlineNoData => '暂无 K 线数据';

  @override
  String stockKlineNoDataInRange(String range) {
    return '$range内没有可用行情';
  }

  @override
  String get stockKlineViewCandle => '蜡烛图';

  @override
  String get stockKlineViewCompare => '趋势图';

  @override
  String get stockKlineFreeZoom => '自由缩放';

  @override
  String get stockKlineAdjust => '复权';

  @override
  String get stockKlineInterval => '周期';

  @override
  String get stockKlineRange => '周期范围';

  @override
  String get stockKlineRangeShort => '范围';

  @override
  String get stockKlineSubchart => '副图';

  @override
  String get stockKlineMovingAverage => '均线';

  @override
  String get stockKlineMacd => 'MACD';

  @override
  String get stockKlineCurrentOptionHint => '当前选项高亮显示';

  @override
  String get stockExitFullscreen => '退出全屏';

  @override
  String get stockKlineConfigTitle => '配置';

  @override
  String get stockCompareBenchmark => '对比基准';

  @override
  String get stockCompareBenchmarkTitle => '对比基准';

  @override
  String stockCompareBenchmarkSubtitle(int max) {
    return '最多选 $max 个；不选则只显示个股走势。选择会全局保存。';
  }

  @override
  String get stockCompareBenchmarkLimit => '已达上限，取消一个后再添加。';

  @override
  String get stockClear => '清空';

  @override
  String get stockSaving => '保存中…';

  @override
  String get stockBenchmarkSaveFailed => '保存失败，请重试';

  @override
  String get stockCompareLoadFailed => '对比指数加载失败';

  @override
  String get stockCompareRetryHint => '可切回单图或稍后重试';

  @override
  String get stockCompareNoData => '暂无对比数据';

  @override
  String get stockCompareNoDataMessage => '窗口内没有可用行情';

  @override
  String stockCompareMoreCount(int count) {
    return '+$count 条';
  }

  @override
  String get stockCollapse => '收起';

  @override
  String stockCompareSemantics(int lines, int visible) {
    return '对比走势图，$lines 条序列，可见 $visible 根 K 线';
  }

  @override
  String get stockBenchmarkCsi300 => '沪深300';

  @override
  String get stockBenchmarkSseComposite => '上证指数';

  @override
  String get stockBenchmarkSzseComponent => '深证成指';

  @override
  String get stockBenchmarkChiNext => '创业板指';

  @override
  String get stockBenchmarkStar50 => '科创50';

  @override
  String get stockBenchmarkCsi500 => '中证500';

  @override
  String get stockBenchmarkCsi1000 => '中证1000';

  @override
  String get stockBenchmarkSse50 => '上证50';

  @override
  String stockAdjustDividendPerShare(String price) {
    return '每股派息 $price 元';
  }

  @override
  String stockAdjustBonusPerShare(String price) {
    return '每股送转 $price 股';
  }

  @override
  String get stockAdjustEventLabel => '除权除息';

  @override
  String get stockListSeparator => '，';

  @override
  String get stockSemicolonSeparator => '；';

  @override
  String stockTooltipChange(String pct) {
    return '  涨跌 $pct';
  }

  @override
  String stockTooltipVolume(String volume) {
    return '  量 $volume';
  }

  @override
  String stockTooltipAmount(String amount) {
    return '  额 $amount';
  }

  @override
  String stockTooltipAdjustEvents(String text) {
    return '\n除权除息：$text';
  }

  @override
  String stockTooltipOhlc(String open, String high, String low, String close) {
    return '开 $open  高 $high\n低 $low  收 $close\n';
  }

  @override
  String get stockKlineSemanticsEmpty => 'K 线图，暂无数据';

  @override
  String stockKlineSemantics(int count, String close) {
    return 'K 线图，共 $count 根，最新收盘 $close';
  }

  @override
  String stockKlineSemanticsEvents(String base, int count) {
    return '$base，含 $count 个除权除息日';
  }

  @override
  String stockKlineSemanticsIndicators(
    String base,
    String overlay,
    String panes,
  ) {
    return '$base；主图 $overlay，副图 $panes';
  }

  @override
  String get stockKlineExMarker => '除';

  @override
  String get stockStatRangeChange => '区间涨跌';

  @override
  String get stockStatAmplitude => '振幅';

  @override
  String get stockStatBarCount => '根数';

  @override
  String stockWeeklyOverviewSemantics(int count) {
    return '周线概览，共 $count 周，点选或拖动定位主图窗口';
  }

  @override
  String get stockIndicatorMaInteger => 'MA 周期必须是整数';

  @override
  String get stockIndicatorMaDuplicate => 'MA 周期不能重复';

  @override
  String get stockIndicatorMaRequired => '至少保留一条 MA 周期';

  @override
  String get stockIndicatorMacdInteger => 'MACD 参数必须是整数';

  @override
  String get stockIndicatorRangeInvalid =>
      '范围：MA 2–250；MACD 快线 2–100、慢线需大于快线且 ≤200、信号 1–100';

  @override
  String get stockSaveFailed => '保存失败，请重试';

  @override
  String get stockIndicatorSheetTitle => '指标参数';

  @override
  String get stockIndicatorSheetSubtitle =>
      '全局生效：保存后详情页与全屏 K 线共用；留空的 MA 槽位不显示。';

  @override
  String get stockIndicatorMaLabel => '均线周期（MA）';

  @override
  String get stockIndicatorMacdLabel => 'MACD 参数';

  @override
  String get stockIndicatorMacdFast => '快线';

  @override
  String get stockIndicatorMacdSlow => '慢线';

  @override
  String get stockIndicatorMacdSignal => '信号';

  @override
  String get stockIndicatorRestoreDefaults => '恢复默认';

  @override
  String get stockIndicatorMainOverlay => '主图指标';

  @override
  String get stockIndicatorSubPanes => '副图指标';

  @override
  String get stockIndicatorAdd => '指标';

  @override
  String get stockIndicatorManageTitle => '指标管理';

  @override
  String get stockIndicatorNone => '无';

  @override
  String get stockIndicatorOverlayHint => '同一时间只显示一个主图叠加指标';

  @override
  String get stockIndicatorPanesHint => '最多同时显示 2 个，按选择顺序从上到下排列';

  @override
  String get stockIndicatorManageSubtitle => '主图选一个；副图最多选两个。修改立即生效。';

  @override
  String get stockIndicatorNameMa => 'MA';

  @override
  String get stockIndicatorNameEma => 'EMA';

  @override
  String get stockIndicatorNameBoll => 'BOLL';

  @override
  String get stockIndicatorNameMacd => 'MACD';

  @override
  String get stockIndicatorNameKdj => 'KDJ';

  @override
  String get stockIndicatorNameRsi => 'RSI';

  @override
  String get stockIndicatorNameWr => 'WR';

  @override
  String get stockIndicatorNameAtr => 'ATR';

  @override
  String get stockIndicatorNameObv => 'OBV';

  @override
  String get stockIndicatorNameDmi => 'DMI';

  @override
  String get stockIndicatorNameCci => 'CCI';

  @override
  String get stockIndicatorNameBias => 'BIAS';

  @override
  String get stockIndicatorNameRoc => 'ROC';

  @override
  String get stockIndicatorNameTrix => 'TRIX';

  @override
  String get stockIndicatorNamePsy => 'PSY';

  @override
  String get stockIndicatorDescMa => '简单移动平均线，显示所选周期的平均价格。';

  @override
  String get stockIndicatorDescEma => '指数移动平均线，近期价格的权重更高。';

  @override
  String get stockIndicatorDescBoll => '布林带，以移动平均线为中轨，上下轨为加减若干倍标准差。';

  @override
  String get stockIndicatorDescVol => '成交量，以柱状图展示每个周期的成交量，并可用均线观察量能变化。';

  @override
  String get stockIndicatorDescMacd => '指数平滑异同移动平均线，比较快线 DIF 与信号线 DEA 来判断动能。';

  @override
  String get stockIndicatorDescKdj => '随机指标，根据收盘价在 N 日高低区间中的位置判断超买超卖。';

  @override
  String get stockIndicatorDescRsi => '相对强弱指标，衡量所选周期内上涨与下跌力量的对比。';

  @override
  String get stockIndicatorDescWr => '威廉指标，衡量收盘价在 N 日高低区间中的位置，数值越小越接近高位。';

  @override
  String get stockIndicatorDescAtr => '真实波幅均值，衡量价格的平均波动幅度。';

  @override
  String get stockIndicatorDescObv => '能量潮，按收盘涨跌方向累计成交量，并以均线观察趋势。';

  @override
  String get stockIndicatorDescDmi => '动向指标，通过 PDI、MDI 与 ADX 观察趋势方向和强度。';

  @override
  String get stockIndicatorDescCci => '顺势指标，衡量价格偏离统计平均值的程度。';

  @override
  String get stockIndicatorDescBias => '乖离率，衡量收盘价偏离移动平均线的百分比。';

  @override
  String get stockIndicatorDescRoc => '变动率，衡量价格相对若干周期前的涨跌百分比，并附均线。';

  @override
  String get stockIndicatorDescTrix => '三重指数平滑均线的变动率，用于观察过滤短期波动后的趋势。';

  @override
  String get stockIndicatorDescPsy => '心理线，统计所选周期内上涨天数所占的比例。';

  @override
  String stockIndicatorInsufficientBars(int count) {
    return '需至少 $count 根';
  }

  @override
  String get stockIndicatorNoValidData => '暂无可计算数据';

  @override
  String get stockIndicatorInvalidRow => '参数不合法，请检查范围';

  @override
  String get stockIndicatorParamPeriods => '周期（逗号分隔）';

  @override
  String get stockIndicatorParamN => 'N';

  @override
  String get stockIndicatorParamM => 'M';

  @override
  String get stockIndicatorParamK => 'K 平滑';

  @override
  String get stockIndicatorParamD => 'D 平滑';

  @override
  String get stockIndicatorParamFast => '快线';

  @override
  String get stockIndicatorParamSlow => '慢线';

  @override
  String get stockIndicatorParamSignal => '信号';

  @override
  String get stockIndicatorParamPeriod => '周期';

  @override
  String get stockIndicatorParamMaPeriod => 'MA 周期';

  @override
  String get stockIndicatorParamMultiplier => '标准差倍数';

  @override
  String get stockIndicatorParamsHint => '多个周期用逗号分隔（2–250）';

  @override
  String get stockIndicatorParamsTitle => '参数';

  @override
  String get stockIndicatorPaneLimit => '副图最多同时显示 2 个';

  @override
  String get stockRecentDataTitle => '近期数据';

  @override
  String get stockDailyKlineLoadFailed => '日K加载失败';

  @override
  String get stockDailyKlineNoData => '暂无日K数据';

  @override
  String get stockDailyKlineNoDataMessage => '该区间没有可用的历史行情';

  @override
  String get stockColDate => '日期';

  @override
  String get stockColClose => '收盘';

  @override
  String get stockColChange => '涨跌';

  @override
  String get stockDailyLoadFailedRetry => '加载失败，点此重试';

  @override
  String get stockDailyReachedEarliest => '已经到最早一根日 K 了';

  @override
  String get stockDailyPullForEarlier => '继续下拉加载更早';

  @override
  String stockAdjustmentEventsTitle(int count) {
    return '复权事件（共 $count 次）';
  }

  @override
  String stockDividendBonusLine(String dividend, String bonus) {
    return '每股分红 $dividend · 送股 $bonus';
  }

  @override
  String get stockAdjustmentEventsNote => '除权除息数据来自复权因子事件流；不含配股明细。';

  @override
  String get stockFinancialStatementsTitle => '财务报表';

  @override
  String get stockFinancialsSourceNote => '数据来自最近 20 期财报';

  @override
  String get stockStatementNoDataMessage => '暂无该口径的报表数据';

  @override
  String get stockStatementMetricCol => '指标';

  @override
  String get stockStatementIncome => '利润表';

  @override
  String get stockStatementBalance => '资产负债表';

  @override
  String get stockStatementCashFlow => '现金流量表';

  @override
  String get stockInstitutionTitle => '龙虎榜机构';

  @override
  String get stockInstitutionEmpty => '近 60 个交易日无机构上榜记录';

  @override
  String get stockInstitutionFullDetail => '完整机构详情';

  @override
  String stockInstitutionRangeDays(int days) {
    return '$days 日';
  }

  @override
  String get stockInstitutionNetBuy => '机构净买 ';

  @override
  String stockInstitutionRangeStats(
    String buy,
    String sell,
    String buyNum,
    String sellNum,
  ) {
    return '买入 $buy · 卖出 $sell · 家数 $buyNum / $sellNum';
  }

  @override
  String get stockHotRankTitle => '同花顺热榜';

  @override
  String stockHotRankEmpty(String window) {
    return '近 $window内未进入热榜';
  }

  @override
  String get stockHotRankLatest => '最新排名';

  @override
  String stockHotRankRank(int rank) {
    return '第 $rank 名';
  }

  @override
  String stockHotRankRange(int best, int worst) {
    return '区间第 $best–$worst 名';
  }

  @override
  String stockHotRankTrendNote(String window) {
    return '近 $window日线排名走势，未入榜自然日不绘制。';
  }

  @override
  String stockHotRankSemantics(int days, int rank) {
    return '排名走势，近 $days 日，最新第 $rank 名；点按或拖动查看单日排名';
  }

  @override
  String stockHotRankTooltip(String date, int rank) {
    return '$date · 第 $rank 名';
  }

  @override
  String get stockAuctionTitle => '集合竞价';

  @override
  String get stockAuctionTurnoverAmount => '竞价额';

  @override
  String get stockAuctionVolumeRatio => '量比';

  @override
  String get stockAuctionUnmatched => '未匹配';

  @override
  String get stockAuctionTurnoverRate => '竞价换手';

  @override
  String get stockAuctionYesterdayRatio => '昨日成交比';

  @override
  String get stockAnomalyTitle => '异动解读';

  @override
  String stockAnomalyCount(int count) {
    return '$count 条';
  }

  @override
  String get stockNoticesTitle => '公告';

  @override
  String get stockNoticesLoadFailed => '公告加载失败，稍后重试。';

  @override
  String get stockNoticesReload => '重新加载';

  @override
  String get stockNoticesEmpty => '暂无公告';

  @override
  String get stockNoticesRead => '已读';

  @override
  String get stockNoticesLoading => '正在加载公告…';

  @override
  String get stockNoticesEmptyFilterHint => '换个分类试试';

  @override
  String get newsTitle => '资讯';

  @override
  String get newsTabFlash => '快讯';

  @override
  String get newsTabHot => '热门深度专题';

  @override
  String get newsLoading => '正在加载资讯…';

  @override
  String get newsEmptyTitle => '暂无资讯';

  @override
  String get newsEmptyMessage => '下拉刷新，或稍后再来看看';

  @override
  String get newsNoFavoritesTitle => '暂无收藏';

  @override
  String get newsNoFavoritesMessage => '点击资讯卡片上的收藏图标，收藏后在这里查看';

  @override
  String get newsLoadMoreFailed => '加载更多失败';

  @override
  String get newsNoMore => '没有更多了';

  @override
  String get newsPinned => '置顶';

  @override
  String get newsImportant => '重要';

  @override
  String get newsRead => '已读';

  @override
  String get newsFavorite => '收藏';

  @override
  String get newsUnfavorite => '取消收藏';

  @override
  String get newsFlashEmptyTitle => '暂无快讯';

  @override
  String get newsFlashEmptyMessage => '下拉刷新试试';

  @override
  String get newsFlashTagAShare => 'A股';

  @override
  String get newsFlashTagHk => '港股';

  @override
  String get newsFlashTagUs => '美股';

  @override
  String get newsFlashTagFutures => '期货';

  @override
  String get newsFlashTagAnomaly => '异动';

  @override
  String get newsFlashTagNotice => '公告';

  @override
  String get newsImportantOnly => '仅重要';

  @override
  String get newsFavoritesOnly => '只看收藏';

  @override
  String get newsDetailTitle => '资讯详情';

  @override
  String get newsDetailTopicUnavailable => '这条资讯是专题页（DEEP_TOPIC），接口不提供正文。';

  @override
  String get newsDetailLegacyUnavailable => '这条资讯是旧版页面（数字 id），正文接口不支持。';

  @override
  String get newsDetailLoading => '正在加载正文…';

  @override
  String newsDetailApiFailed(int code, String message) {
    return '正文接口返回失败：code=$code，$message';
  }

  @override
  String newsDetailLoadFailed(String detail) {
    return '正文加载失败：$detail';
  }

  @override
  String get newsShare => '分享';

  @override
  String get newsOpenInBrowser => '在浏览器打开';

  @override
  String get newsCopyOriginalLink => '复制原文链接';

  @override
  String get newsDetailDisclaimer => '正文为第三方内容，观点仅供参考，不构成投资建议。';

  @override
  String get newsEmptyBody => '接口返回的正文为空。';

  @override
  String get newsSummaryOnly => '以上为摘要，完整正文请查看原文。';

  @override
  String get newsReadOriginalInApp => '在 App 内阅读原文';

  @override
  String get newsOpenOriginalInBrowser => '在浏览器打开原文';

  @override
  String get newsCopyLink => '复制链接';

  @override
  String get newsReload => '重新加载';

  @override
  String newsInvalidLink(String url) {
    return '链接无效：$url';
  }

  @override
  String get newsNoBrowser => '系统未找到可打开浏览器的应用';

  @override
  String newsOpenFailed(String error) {
    return '打开失败：$error';
  }

  @override
  String get newsLinkCopied => '原文链接已复制';

  @override
  String get newsShareSummaryLabel => '资讯摘要';

  @override
  String get newsStockNews => '个股新闻';

  @override
  String newsStockPageTitle(String name) {
    return '$name 个股新闻';
  }

  @override
  String get newsStockLoading => '正在加载个股新闻…';

  @override
  String get newsStockEmptyTitle => '暂时没有新闻';

  @override
  String get newsStockEmptyMessage => '稍后再来看看';

  @override
  String get newsReadFullText => '阅读正文 ›';

  @override
  String get newsCollapse => '收起';

  @override
  String get newsExpand => '展开';

  @override
  String get newsNoticeTitle => '公告解读';

  @override
  String newsNoticeSeq(String seq) {
    return '序号 $seq';
  }

  @override
  String get newsNoticeKeyPoints => '要点';

  @override
  String get newsNoticeFindings => '解读发现';

  @override
  String get newsNoticeSummary => '小结';

  @override
  String get newsNoticeEmpty => '该公告暂无可展示的解读内容。';

  @override
  String get newsOriginalPage => '原文';

  @override
  String get newsWebLoadFailed => '页面加载失败，可能是网络或链接已失效';

  @override
  String get watchTitle => '自选';

  @override
  String get watchCloseSearch => '关闭搜索';

  @override
  String get watchSearch => '搜索自选';

  @override
  String get watchDoneSorting => '完成排序';

  @override
  String get watchReorderGroups => '调整分组顺序';

  @override
  String get watchSearchHint => '搜索名称或代码';

  @override
  String get watchSelectTitle => '选择 thscode 查看详情';

  @override
  String get watchSelectMessage => '点击左侧自选列表中的股票、指数或基金，详情会显示在这里。';

  @override
  String get watchRefreshFailed => '刷新失败，显示上次数据';

  @override
  String get watchEmptyTitle => '还没有自选股';

  @override
  String get watchEmptyMessage => '搜索 thscode 后点击「加入自选」，就能在这里跟踪行情。';

  @override
  String get watchGoSearch => '去搜索 thscode';

  @override
  String get watchPinFixed => '置顶项固定在最前，不能拖入未置顶区域';

  @override
  String get watchOrderSaveFailed => '排序保存失败，请重试';

  @override
  String get watchNoMatchTitle => '没有匹配的自选';

  @override
  String get watchNoMatchMessage => '换个名称或代码关键词试试。';

  @override
  String watchMatchCount(int matched, int total) {
    return '匹配 $matched / 共 $total 只';
  }

  @override
  String watchTotalCount(int total) {
    return '共 $total 只';
  }

  @override
  String get watchStaleQuotes => '部分行情可能不是最新，下拉可刷新。';

  @override
  String get watchGroupEmpty => '该分组暂无自选';

  @override
  String watchItemCount(int count) {
    return '$count 只';
  }

  @override
  String get watchGroupSortHint => '拖动右侧手柄调整分组顺序，完成后点右上角「完成」';

  @override
  String get watchGroupOrderSaveFailed => '分组排序保存失败，请重试';

  @override
  String watchGroupItemCount(int count) {
    return '$count 只自选';
  }

  @override
  String get watchLatestNav => '最新净值';

  @override
  String get watchUnpin => '取消置顶';

  @override
  String get watchPin => '置顶';

  @override
  String get watchPinSaveFailed => '置顶保存失败，请重试';

  @override
  String get watchRemoveTitle => '移出自选';

  @override
  String watchRemoveConfirm(String name) {
    return '确定把「$name」移出当前分组吗？';
  }

  @override
  String get watchRemove => '移出';

  @override
  String watchRemoved(String name) {
    return '已移出自选：$name';
  }

  @override
  String get watchUndo => '撤销';

  @override
  String get watchUndoFailed => '撤销失败，请稍后重试';

  @override
  String get watchDeleteFailed => '删除失败，请稍后重试';

  @override
  String get watchManageGroups => '管理分组';

  @override
  String get watchNewGroup => '新建分组';

  @override
  String get watchSortGroups => '排序分组';

  @override
  String watchRenameNamed(String name) {
    return '重命名「$name」';
  }

  @override
  String watchDeleteNamed(String name) {
    return '删除「$name」';
  }

  @override
  String get watchRename => '重命名';

  @override
  String get watchDeleteGroup => '删除分组';

  @override
  String get watchActionFailed => '操作失败，请重试';

  @override
  String get watchNeedTwoGroups => '至少两个分组才能排序';

  @override
  String watchNewNamedGroup(String category) {
    return '新建$category分组';
  }

  @override
  String get watchNameHintIndex => '例如：宽基、行业指数';

  @override
  String get watchNameHintFund => '例如：ETF、主动基金';

  @override
  String get watchNameHintStock => '例如：科技、红利、观察仓';

  @override
  String get watchCreateGroupFailed => '新建分组失败，请重试';

  @override
  String get watchCategoryStock => 'A 股';

  @override
  String get watchCategoryIndex => '指数';

  @override
  String get watchCategoryFund => '基金';

  @override
  String get watchPickCategory => '选择分组类别';

  @override
  String get watchCategoryStockDesc => 'A 股个股';

  @override
  String get watchCategoryIndexDesc => '大盘 / 行业指数';

  @override
  String get watchCategoryFundDesc => '场内 / 场外基金';

  @override
  String get watchRenameGroup => '重命名分组';

  @override
  String get watchRenameFailed => '重命名失败，请重试';

  @override
  String watchDeleteConfirmTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String get watchDeleteEmptyGroup => '该分组下没有自选股。';

  @override
  String watchDeleteGroupMessage(int count) {
    return '分组内的 $count 只自选会一并删除，行情缓存不受影响。';
  }

  @override
  String get watchDeleteGroupFailed => '删除失败，请重试';

  @override
  String get watchGroupNameHint => '分组名称';

  @override
  String get watchAssetStock => 'A股';

  @override
  String get watchAssetBond => '债券';

  @override
  String get watchAssetFutures => '期货';

  @override
  String get watchAssetOption => '期权';

  @override
  String get watchAssetForex => '外汇';

  @override
  String get watchAssetUnknown => '其他';

  @override
  String get watchAdd => '加入自选';

  @override
  String get watchAdded => '已自选';

  @override
  String watchNoGroupAutoCreate(String category) {
    return '还没有「$category」分组，将自动创建并加入。';
  }

  @override
  String watchCreateCategoryGroup(String category) {
    return '创建「$category」分组并加入';
  }

  @override
  String watchAddToCategoryGroup(String category) {
    return '加入「$category」分组';
  }

  @override
  String get watchNewGroupEllipsis => '新建分组…';

  @override
  String get watchRemovedToast => '已移出自选';

  @override
  String get watchAddedToast => '已加入自选';

  @override
  String get watchOperationFailed => '操作失败，请稍后重试';

  @override
  String get watchAnomalyTitle => '异动解读';

  @override
  String get watchEnterStockDetail => '进入个股详情';

  @override
  String get searchHint => '代码 / 名称，如 600519、茅台';

  @override
  String get searchLoading => '正在搜索…';

  @override
  String searchNoResultTitle(String query) {
    return '没有匹配「$query」的 thscode';
  }

  @override
  String get searchNoResultFiltered => '当前交易所 / 类型筛选下无结果，可清空筛选或换个关键词。';

  @override
  String get searchNoResultHint => '换个关键词试试，或确认代码是否带交易所后缀（如 600519.SH）。';

  @override
  String get searchClearFilters => '清空筛选';

  @override
  String get searchTryHot => '试试这些热门 thscode';

  @override
  String get searchHotTitle => '热门 thscode';

  @override
  String get searchStartTitle => '输入代码或名称开始搜索';

  @override
  String get searchStartMessage => '支持 A 股、指数、基金、期货等品种，例如 600519.SH、沪深300。';

  @override
  String get searchRecent => '最近搜索';

  @override
  String get searchClear => '清空';

  @override
  String get searchExchangeSh => '上交所';

  @override
  String get searchExchangeSz => '深交所';

  @override
  String get searchExchangeBj => '北交所';

  @override
  String get searchFilterExchange => '交易所';

  @override
  String get searchFilterType => '类型';

  @override
  String get searchTypeAShare => 'A 股';

  @override
  String get searchTypeIndex => '指数';

  @override
  String get searchTypeEtf => 'ETF';

  @override
  String get searchTypeLof => 'LOF';

  @override
  String get searchTypeOtcFund => '场外基金';

  @override
  String get searchTypeReits => 'REITs';

  @override
  String get searchTypeFutures => '期货';

  @override
  String get searchTypeCommodityIndex => '商品指数';

  @override
  String get searchTypeOptions => '期权';

  @override
  String get searchTypeForex => '外汇';

  @override
  String get searchNoDetailPage => '暂无详情页';

  @override
  String get marketCompareTitle => '批量对比';

  @override
  String get marketCompareCategoryStock => 'A 股';

  @override
  String get marketCompareCategoryIndex => '指数';

  @override
  String get marketCompareCategoryFund => '场内基金';

  @override
  String get marketRange1Month => '1 月';

  @override
  String get marketRange3Months => '3 月';

  @override
  String get marketRange1Year => '1 年';

  @override
  String get marketRange3Years => '3 年';

  @override
  String get marketRange5Years => '5 年';

  @override
  String get marketRange10Years => '10 年';

  @override
  String get marketRange30Days => '30 天';

  @override
  String get marketRangeCustom => '自定义';

  @override
  String marketCompareRangeHelp(String market, int years) {
    return '选择$market对比区间（≤$years 年）';
  }

  @override
  String get marketIntervalDay => '日线';

  @override
  String get marketIntervalWeek => '周线';

  @override
  String get marketIntervalMonth => '月线';

  @override
  String marketCompareNoSelection(String market) {
    return '尚未选择$market thscode';
  }

  @override
  String marketCompareExpandAll(int count) {
    return '展开全部（$count）';
  }

  @override
  String get marketCompareCollapse => '收起';

  @override
  String marketCompareFull(int max) {
    return '已满 $max';
  }

  @override
  String marketCompareAddThscode(String market) {
    return '添加$market thscode';
  }

  @override
  String marketCompareEmptyHint(int min, int max, String market) {
    return '通过搜索或从自选池添加 $min~$max 只$market thscode，即可对比区间走势。';
  }

  @override
  String get marketCompareAtLeastTwo => '至少选择 2 个 thscode';

  @override
  String marketCompareAddMore(int count, String market) {
    return '再添加 $count 只$market thscode即可开始对比。';
  }

  @override
  String get marketCompareAddThscodeShort => '添加 thscode';

  @override
  String get marketCompareInsufficientTitle => '对比数据不足';

  @override
  String marketCompareInsufficientMessage(String interval) {
    return '所选区间内至少需要两条有效$interval线；可切换区间、周期或更换 thscode 再试。';
  }

  @override
  String marketCompareMissing(String names) {
    return '以下 thscode 在所选区间内无行情：$names';
  }

  @override
  String get marketListSeparator => '、';

  @override
  String marketCompareFootnote(String market, String interval) {
    return '按各$market窗口首个交易日归一化展示区间涨跌幅；$interval口径，拖动/捏合可缩放，点按查看当日对比。';
  }

  @override
  String marketCompareMaxToast(int max) {
    return '最多对比 $max 个 thscode';
  }

  @override
  String get marketCompareFundHint =>
      '场内基金历史日线仅支持 ETF（LOF/REITs 无行情）；仅展示 .SH / .SZ 场内基金。';

  @override
  String get marketCompareSearchHint => '搜索代码或名称，如 600519 / 沪深300';

  @override
  String get marketCompareSearchResults => '搜索结果';

  @override
  String marketCompareNoMatch(String market) {
    return '没有匹配的$market thscode';
  }

  @override
  String get marketCompareWatchlistPool => '自选池（全部分组）';

  @override
  String marketCompareWatchlistEmpty(String market) {
    return '自选里暂无$market thscode，可用上方搜索添加。';
  }

  @override
  String marketCompareConfirmCount(int selected, int max) {
    return '确定（$selected/$max）';
  }

  @override
  String get marketBoardIndustry => '行业板块';

  @override
  String get marketBoardConcept => '概念板块';

  @override
  String get marketBoardRegion => '地域板块';

  @override
  String get marketBoardTszs => '特色指数';

  @override
  String get marketIndexSectionTitle => '大盘指数';

  @override
  String get marketAllIndices => '全部大盘指数';

  @override
  String get marketIndexOverview => '指数总览';

  @override
  String get marketDisplaySettings => '展示设置';

  @override
  String get marketPerRowLabel => '每行展示';

  @override
  String marketPerRowCount(int count) {
    return '$count 个';
  }

  @override
  String get marketRestoreDefaults => '恢复默认';

  @override
  String get marketEditIndicesTooltip => '编辑展示的指数';

  @override
  String get marketWifiOnlyRefreshSkipped => '已开启「仅 Wi-Fi 刷新」，当前为移动网络，已跳过本次刷新';

  @override
  String get marketDataTitle => '市场数据';

  @override
  String get marketMoreData => '更多市场数据';

  @override
  String get marketAboutData => '关于数据';

  @override
  String get marketAboutDataSummary => '数据来源与缓存说明';

  @override
  String get marketAboutDataBody =>
      '点击指数卡片查看详情。行情快照来自同花顺金融数据接口，盘中缓存 30 秒、盘后 5 分钟；无网络时展示本地缓存并提示时效。';

  @override
  String get marketEntryLimitUpTitle => '涨跌停专题';

  @override
  String get marketEntryLimitUpSubtitle => '涨停统计 · 连板天梯';

  @override
  String get marketEntryHotStocksTitle => '同花顺热榜';

  @override
  String get marketEntryHotStocksSubtitle => '飙升榜 · 热股榜';

  @override
  String get marketEntryDragonTigerTitle => '龙虎榜';

  @override
  String get marketEntryDragonTigerSubtitle => '机构榜 · 游资榜';

  @override
  String get marketEntryAuctionTitle => '集合竞价';

  @override
  String get marketEntryAuctionSubtitle => '基准 · 机会 · 快照';

  @override
  String get marketGroupCapitalAndSeats => '资金与席位';

  @override
  String get marketEntryAnomalyTitle => '异动';

  @override
  String get marketEntryAnomalySubtitle => '监控 · 当日解读';

  @override
  String get marketEntryFuturesReceiptsTitle => '期货仓单';

  @override
  String get marketEntryFuturesReceiptsSubtitle => '按合约查仓单';

  @override
  String get marketGroupIssuanceAndFunds => '发行与基金';

  @override
  String get marketEntryNewSharesTitle => '新股与募资';

  @override
  String get marketEntryNewSharesSubtitle => 'A 股 · 港股 · 基金';

  @override
  String get marketEntryQdiiTitle => 'QDII 额度';

  @override
  String get marketEntryQdiiSubtitle => '分类额度与限额';

  @override
  String get marketGroupTools => '工具';

  @override
  String get marketCompareEntrySubtitle => '区间走势对比';

  @override
  String get marketEntryBacktestTitle => '基金回测';

  @override
  String get marketEntryBacktestSubtitle => '在线运行回测';

  @override
  String get marketTradeDateLabel => '交易日';

  @override
  String get marketLatestTradeDate => '最近交易日';

  @override
  String get marketReset => '重置';

  @override
  String get marketPickTradeDate => '选择交易日';

  @override
  String get coreInfraMarketStatusTrading => '交易中';

  @override
  String get coreInfraMarketStatusClosed => '已收盘';

  @override
  String get coreInfraMarketStatusHoliday => '休市';

  @override
  String get coreInfraErrorTimeout => '请求超时，请检查网络后重试';

  @override
  String get coreInfraErrorOffline => '当前无网络连接，展示的是本地缓存数据';

  @override
  String get coreInfraErrorAuth => 'API Key 无效或未配置，请到设置页重新填写';

  @override
  String get coreInfraErrorRateLimit => '请求过于频繁，请稍后再试';

  @override
  String get coreInfraErrorDailyLimit => '今日请求额度已用完，请明日再试';

  @override
  String coreInfraErrorServer(int code) {
    return '服务返回异常（$code）';
  }

  @override
  String coreInfraErrorStorage(String message) {
    return '本地数据读写失败：$message';
  }

  @override
  String get coreInfraErrorUnknown => '发生未知错误，请稍后重试';

  @override
  String get coreInfraDataParseFailed => '数据解析失败';

  @override
  String coreInfraDbImportOpenFailed(String error) {
    return '导入的数据库无法打开：$error';
  }

  @override
  String get coreInfraDbImportFileNotFound => '找不到要导入的数据库文件';

  @override
  String get coreInfraDbImportNotSqlite => '所选文件不是有效的 SQLite 数据库';

  @override
  String get coreInfraDbImportCorrupt => '数据库备份校验失败（文件可能已损坏）';

  @override
  String get coreInfraDbImportInvalidRelations => '数据库备份存在无效的关联数据';

  @override
  String get coreInfraDbImportNotFenmark => '所选文件不是 Fenmark 的数据库备份';

  @override
  String get coreInfraDbImportVersionTooNew => '备份来自更新版本的应用，无法导入';

  @override
  String get coreInfraDbImportMissingTables => '数据库备份缺少必要的数据表';

  @override
  String coreInfraDbImportReadFailed(String error) {
    return '无法读取数据库备份：$error';
  }

  @override
  String get coreInfraUnitYi => '亿';

  @override
  String get coreInfraUnitWan => '万';

  @override
  String get coreInfraExchangeSh => '上交所';

  @override
  String get coreInfraExchangeSz => '深交所';

  @override
  String get coreInfraExchangeBj => '北交所';

  @override
  String get coreInfraFreshnessUnknown => '数据时间未知';

  @override
  String get coreInfraFreshnessJustNow => '刚刚更新';

  @override
  String coreInfraFreshnessMinutesAgo(int count) {
    return '$count 分钟前更新';
  }

  @override
  String coreInfraFreshnessHoursAgo(int count) {
    return '$count 小时前更新';
  }

  @override
  String coreInfraFreshnessDaysAgo(int count) {
    return '$count 天前更新';
  }

  @override
  String coreInfraProbeFailed(String error) {
    return '失败：$error';
  }

  @override
  String coreInfraProbeBusinessError(String code, String message) {
    return '业务错误：code=$code $message';
  }

  @override
  String coreInfraProbeEmptyData(String reason) {
    return '空数据：$reason';
  }

  @override
  String get coreInfraProbeNoSample => '无样本';

  @override
  String coreInfraProbeOk(int count) {
    return '正常（样本 $count 条）';
  }

  @override
  String get coreInfraProbeNoData => '无数据';

  @override
  String get coreInfraRiskHttp400 => 'HTTP 400（URL 过长或参数非法）';

  @override
  String get coreInfraRiskHttp403 => 'HTTP 403（鉴权失败：X-api-key 无效或未授权）';

  @override
  String get coreInfraRiskHttp429 => 'HTTP 429（限流）';

  @override
  String coreInfraRiskHttp5xx(int status) {
    return 'HTTP $status（服务端异常）';
  }

  @override
  String coreInfraRiskCodeParam(int code) {
    return '业务码 $code（参数错误：代码/字段/分页参数可能非法）';
  }

  @override
  String coreInfraRiskCodeRateLimit(int code) {
    return '业务码 $code（限流，批量过大或频率过高）';
  }

  @override
  String get coreInfraRiskCodeInternal2004 => '业务码 2004（端内专用接口，服务端不可调用）';

  @override
  String coreInfraRiskCode(int code) {
    return '业务码 $code';
  }

  @override
  String coreInfraRiskCodeWithMessage(int code, String message) {
    return '业务码 $code（$message）';
  }

  @override
  String coreInfraProbeEmptyReason(String markerKey) {
    return '返回 code=0，但样本里没有非空的 `$markerKey`';
  }

  @override
  String get coreInfraProbeReportHeader => '| 探针 | 结果 | 样本 | 耗时 | 风险 |';

  @override
  String coreInfraProbeReportSummary(int passed, int total, int warnings) {
    return '通过 $passed / $total，异常 $warnings 项。';
  }

  @override
  String get coreInfraProbeQuoteSnapshot => 'A 股实时快照（自选/详情/指数成分股共用）';

  @override
  String get coreInfraProbeIndexSnapshot => '指数实时快照';

  @override
  String get coreInfraProbeKlineDaily => '日 K 线（个股详情）';

  @override
  String get coreInfraProbeValuations => '估值快照（个股详情估值卡）';

  @override
  String get coreInfraProbeFinancials => '财务指标（报告期/营收/利润）';

  @override
  String get coreInfraProbeIndexConstituents => '指数成分股';

  @override
  String get coreInfraProbeFundProfile => '基金档案';

  @override
  String get coreInfraProbeFundHoldings => '基金持仓';

  @override
  String get coreInfraProbeFundSnapshot => '基金实时行情';

  @override
  String get coreInfraProbeNewsHotList => '热门话题（单流，上游已移除 tab_id）';

  @override
  String get coreInfraProbeNewsFlash => '快讯列表';

  @override
  String get coreInfraProbeNewsStockTimeline => '个股新闻';

  @override
  String get coreInfraProbeTickerSearch => '代码/名称搜索';

  @override
  String get fundAssetAllocationEmpty => '暂无资产配置数据';

  @override
  String get fundAssetAllocationTitle => '资产配置';

  @override
  String get fundAssetClassBond => '债券';

  @override
  String get fundAssetClassCash => '现金';

  @override
  String get fundAssetClassFund => '基金';

  @override
  String get fundAssetClassOther => '其他';

  @override
  String get fundAssetClassStock => '股票';

  @override
  String get fundAssetTypeBond => '债券';

  @override
  String get fundAssetTypeFund => '基金';

  @override
  String get fundAssetTypeStock => '股票';

  @override
  String get fundBacktestAddCondition => '添加条件';

  @override
  String fundBacktestArrayHint(int count) {
    return '$count 条条件将以 JSON 数组提交，需同时满足。';
  }

  @override
  String get fundBacktestBuyConditions => '买入条件';

  @override
  String get fundBacktestClear => '清空';

  @override
  String get fundBacktestConditionsDescription =>
      '买入与卖出条件都支持多条：单条按对象、多条按数组传给上游。频率支持 WEEKLY / MONTHLY。';

  @override
  String get fundBacktestConditionsTitle => '回测条件';

  @override
  String get fundBacktestCurveTitle => '收益曲线（相对起始日）';

  @override
  String get fundBacktestDeleteCondition => '删除该条件';

  @override
  String get fundBacktestFrequency => '买入频率';

  @override
  String get fundBacktestFrequencyMonthly => '每月';

  @override
  String get fundBacktestFrequencyWeekly => '每周';

  @override
  String get fundBacktestIndicatorDonchianChannel => '趋势强弱';

  @override
  String get fundBacktestIndicatorFieldLabel => '指标';

  @override
  String fundBacktestIndicatorLabel(String name, String code) {
    return '$name（$code）';
  }

  @override
  String get fundBacktestIndicatorPositionGain => '持仓收益率';

  @override
  String get fundBacktestIndicatorRsiPct => '净值波动';

  @override
  String get fundBacktestIndicatorTrackIndexValuation => '跟踪指数估值百分位';

  @override
  String get fundBacktestIndicatorsSheetDescription =>
      'type / value_kind 为上游定义值；状态型指标按 state_rules 的区间填写阈值，如「走强」对应 0 < 值 < 10。';

  @override
  String get fundBacktestIndicatorsSheetTitle => '可用指标说明';

  @override
  String get fundBacktestIndicatorsTooltip => '指标说明';

  @override
  String get fundBacktestInvalidInput => '请填写有效的阈值、买入次数与单次金额';

  @override
  String get fundBacktestMaxBuyCount => '最大买入次数';

  @override
  String fundBacktestMetaDescription(String description) {
    return '说明：$description';
  }

  @override
  String fundBacktestMetaOperations(String operations) {
    return '支持操作符：$operations';
  }

  @override
  String fundBacktestMetaType(String type) {
    return '类型：$type（上游定义）';
  }

  @override
  String fundBacktestMetaUnit(String unit) {
    return '单位：$unit';
  }

  @override
  String get fundBacktestMetricExcessReturn => '超额收益';

  @override
  String get fundBacktestMetricFundReturn => '基金收益';

  @override
  String get fundBacktestMetricStrategyReturn => '策略收益';

  @override
  String get fundBacktestMetricWinRate => '胜率';

  @override
  String get fundBacktestNotRunMessage => '设置条件后点「运行回测」，结果按上游口径展示。';

  @override
  String get fundBacktestNotRunTitle => '尚未运行回测';

  @override
  String get fundBacktestPerBuyAmount => '单次金额（元）';

  @override
  String get fundBacktestPickerDescription =>
      '选择一只基金后进入在线回测；回测条件与结果口径与基金详情页一致。';

  @override
  String get fundBacktestPickerNoMatch => '没有匹配的基金，试试代码或简称。';

  @override
  String get fundBacktestPickerSearchHint => '搜索基金代码或名称，如 510300 / 沪深300ETF';

  @override
  String get fundBacktestPickerSearchResults => '搜索结果';

  @override
  String get fundBacktestPickerWatchlist => '自选基金（全部分组）';

  @override
  String get fundBacktestPickerWatchlistEmpty => '自选里暂无基金，可用上方搜索选择。';

  @override
  String get fundBacktestResultTitle => '回测结果';

  @override
  String get fundBacktestRun => '运行回测';

  @override
  String get fundBacktestSellConditions => '卖出条件';

  @override
  String get fundBacktestStateRuleSeparator => '；';

  @override
  String fundBacktestStateRules(String rules) {
    return '状态规则：$rules';
  }

  @override
  String fundBacktestSummary(String startDate, String endDate, int tradeCount) {
    return '$startDate ~ $endDate · $tradeCount 笔交易';
  }

  @override
  String get fundBacktestThreshold => '阈值';

  @override
  String get fundBacktestTitle => '基金回测';

  @override
  String get fundBacktestTradeBuy => '买入';

  @override
  String get fundBacktestTradeDate => '日期';

  @override
  String get fundBacktestTradePriceSharesAmount => '价格 / 份额 / 金额';

  @override
  String get fundBacktestTradeProfit => '交易收益';

  @override
  String get fundBacktestTradeSell => '卖出';

  @override
  String get fundBacktestTradeType => '类型';

  @override
  String get fundBacktestTradesTitle => '交易明细（前 20 笔）';

  @override
  String get fundBacktestValueKindNumeric => '值类型：数值型';

  @override
  String get fundBacktestValueKindState => '值类型：状态型（按下方区间填阈值）';

  @override
  String get fundBalanceSheetEmpty => '暂无资产负债表数据';

  @override
  String get fundBalanceSheetTitle => '资产负债表';

  @override
  String get fundChargeBack => '后端收费';

  @override
  String get fundChargeFront => '买入时收取';

  @override
  String get fundCompanyEmptyTitle => '暂无公司资料';

  @override
  String get fundCompanyFundCount => '基金数量';

  @override
  String fundCompanyFundCountValue(int count) {
    return '$count 只';
  }

  @override
  String get fundCompanyLoading => '正在加载基金公司…';

  @override
  String get fundCompanyName => '公司名称';

  @override
  String get fundCompanyScale => '管理规模';

  @override
  String get fundCompanyTitle => '基金公司';

  @override
  String get fundCompanyType => '公司类型';

  @override
  String get fundDailyKlinesEmptyMessage => '该基金暂无场内日线行情（仅 ETF 支持）';

  @override
  String get fundDailyKlinesEmptyTitle => '暂无历史日线';

  @override
  String get fundDailyKlinesErrorOnlyEtf => '仅 ETF 支持场内日线行情';

  @override
  String get fundDailyKlinesNoEtfData => '该基金暂无场内日线行情';

  @override
  String get fundDailyKlinesOnlyEtf => '场内基金历史日线仅 ETF 支持';

  @override
  String fundDailyKlinesReachedFloor(int years) {
    return '已到最早可查日期（近 $years 年）';
  }

  @override
  String get fundDailyKlinesTitle => '历史日线行情';

  @override
  String fundDataTime(String time) {
    return '数据时间 $time';
  }

  @override
  String get fundDataTimeNone => '数据时间 --';

  @override
  String get fundDataTimeOffExchangeNoQuote => '数据时间 -- · 场外基金无实时行情';

  @override
  String get fundDiagnosticsDimensions => '基金诊断维度数据';

  @override
  String get fundDiagnosticsEmpty => '暂无诊断数据';

  @override
  String get fundDiagnosticsPeerDimensions => '同类基金诊断维度数据';

  @override
  String get fundDiagnosticsProfitRange => '盈利区间';

  @override
  String get fundDiagnosticsResilience => '韧性指标';

  @override
  String get fundDiagnosticsTitle => '基金诊断';

  @override
  String get fundDiagnosticsUpsideProbability => '上涨概率';

  @override
  String get fundDividendDetailTitle => '分红详情';

  @override
  String fundDividendExDate(String date) {
    return '除息 $date';
  }

  @override
  String get fundDividendExDateLabel => '除息日';

  @override
  String get fundDividendPaymentDate => '派息日';

  @override
  String get fundDividendPerTenAfterTax => '每 10 份（税后）';

  @override
  String get fundDividendPerTenBeforeTax => '每 10 份（税前）';

  @override
  String fundDividendPerTenSummary(String before, String after) {
    return '每 10 份 税前 $before 元 · 税后 $after 元';
  }

  @override
  String get fundDividendProfitBaseDate => '收益基准日';

  @override
  String get fundDividendProgress => '进度';

  @override
  String get fundDividendPublishDate => '发布日';

  @override
  String get fundDividendRecordDate => '权益登记日';

  @override
  String get fundDividendReinvestDate => '红利再投资日';

  @override
  String get fundDividendRelatedDate => '分红相关日';

  @override
  String get fundDividendsEmpty => '暂无分红记录';

  @override
  String fundDividendsSummary(int count, String total) {
    return '共 $count 次 · 累计分红 $total';
  }

  @override
  String get fundDividendsTitle => '分红记录';

  @override
  String get fundEstablishedDate => '成立日期';

  @override
  String get fundFeeCustody => '托管费';

  @override
  String get fundFeeManagement => '管理费';

  @override
  String get fundFeePurchase => '申购费';

  @override
  String get fundFeeRatesTitle => '费率';

  @override
  String get fundFeeRecurringInvestment => '定投费';

  @override
  String get fundFeeRedemption => '赎回费';

  @override
  String get fundFeeSalesService => '销售服务费';

  @override
  String get fundFinancialsAverageCurrentProfitPerUnit => '平均每份本期利润';

  @override
  String get fundFinancialsAverageNavProfitMargin => '平均净值利润率';

  @override
  String get fundFinancialsCumulativeNavGrowthRate => '累计净值增长率';

  @override
  String get fundFinancialsCumulativeUnitNav => '累计单位净值';

  @override
  String get fundFinancialsCurrentIncome => '本期收入';

  @override
  String get fundFinancialsCurrentProfit => '本期利润';

  @override
  String get fundFinancialsDistributableProfit => '可分配利润';

  @override
  String get fundFinancialsDistributableProfitPerUnit => '每份可分配利润';

  @override
  String get fundFinancialsEmpty => '暂无财务指标';

  @override
  String get fundFinancialsNavGrowthRate => '净值增长率';

  @override
  String get fundFinancialsNetAssetValue => '基金资产净值';

  @override
  String fundFinancialsPublishedOn(String date) {
    return '发布 $date';
  }

  @override
  String get fundFinancialsTitle => '财务指标';

  @override
  String get fundHolderAccountCount => '基金份额持有人户数';

  @override
  String fundHolderAccountCountValue(int count) {
    return '$count 户';
  }

  @override
  String get fundHolderAverageShares => '平均每户持有基金份额';

  @override
  String get fundHolderIndividualRatio => '个人投资者占比';

  @override
  String get fundHolderInstitutionRatio => '机构投资者占比';

  @override
  String fundHolderScopeReportPeriod(String scope, String date) {
    return '$scope · 报告期 $date';
  }

  @override
  String fundHolderSharesValue(String value) {
    return '$value 份';
  }

  @override
  String get fundHolderStaffRatio => '管理人员工持有比例';

  @override
  String get fundHolderTypeIndividual => '个人';

  @override
  String get fundHolderTypeInstitution => '机构';

  @override
  String get fundHoldersTitle => '持有人结构';

  @override
  String get fundHoldingAssetName => '资产名称';

  @override
  String get fundHoldingAssetType => '资产类型';

  @override
  String get fundHoldingCode => '代码';

  @override
  String fundHoldingGroupTitle(String group, int count) {
    return '$group（$count）';
  }

  @override
  String get fundHoldingHistoryEmpty => '暂无历史持仓';

  @override
  String fundHoldingHistoryPeriod(String date) {
    return '$date 报告期';
  }

  @override
  String get fundHoldingHistoryTitle => '历史持仓';

  @override
  String fundHoldingMarketValue(String value) {
    return '持仓市值 $value';
  }

  @override
  String get fundHoldingNavRatio => '占净值比';

  @override
  String get fundHoldingPeriodChange => '报告期增减';

  @override
  String get fundHoldingPositionCount => '持仓数量';

  @override
  String get fundHoldingRank => '持仓排名';

  @override
  String get fundHoldingSecurityMarketValueRatio => '证券市值占比';

  @override
  String get fundHoldingVsPrior => '较上期';

  @override
  String get fundHoldingsBondAssets => '债券资产';

  @override
  String get fundHoldingsConcentration => '集中度';

  @override
  String get fundHoldingsEmpty => '暂无持仓数据';

  @override
  String get fundHoldingsFundAssets => '基金资产';

  @override
  String get fundHoldingsMainIndustry => '主要持仓行业';

  @override
  String get fundHoldingsMarketValueLabel => '持仓市值';

  @override
  String get fundHoldingsStockAssets => '股票资产';

  @override
  String get fundHoldingsTitle => '重仓持仓';

  @override
  String get fundHoldingsTurnoverRate => '换手率';

  @override
  String get fundIncomeStatementEmpty => '暂无利润表数据';

  @override
  String get fundIncomeStatementTitle => '利润表';

  @override
  String fundIndicatorChartSemantics(
    int tradingDays,
    String rsi,
    String donchian,
    String pePercentile,
  ) {
    return '基金指标走势，共 $tradingDays 个交易日；最新 RSI $rsi、唐奇安通道 $donchian、估值百分位 $pePercentile%';
  }

  @override
  String get fundIndicatorHistoryDescription =>
      '净值波动（RSI）为 0–100 指标；趋势强弱（唐奇安通道）为区间位置（可负）；估值百分位为跟踪指数 PE TTM 五年分位。三条曲线各自归一化展示。';

  @override
  String get fundIndicatorHistoryEmpty => '暂无历史业绩指标';

  @override
  String get fundIndicatorHistoryTitle => '历史业绩指标';

  @override
  String fundIndicatorLatest(String date) {
    return '最新 $date';
  }

  @override
  String get fundIndicatorNavVolatility => '净值波动（RSI）';

  @override
  String fundIndicatorTooltipDonchian(String value) {
    return '趋势强弱（唐奇安） $value';
  }

  @override
  String fundIndicatorTooltipRsi(String value) {
    return '净值波动（RSI） $value';
  }

  @override
  String fundIndicatorTooltipValuation(String value) {
    return '估值百分位 $value%';
  }

  @override
  String get fundIndicatorTrendStrength => '趋势强弱（唐奇安通道）';

  @override
  String get fundIndicatorValuationPercentile => '估值百分位（跟踪指数 PE TTM 五年分位）';

  @override
  String get fundIndustryAllocationEmpty => '暂无行业配置数据';

  @override
  String get fundIndustryAllocationTitle => '行业配置';

  @override
  String get fundKlineChange => '涨跌';

  @override
  String get fundKlineClose => '收盘';

  @override
  String get fundKlineDate => '日期';

  @override
  String get fundManagerAnnualizedReturn => '年化收益率';

  @override
  String get fundManagerAwards => '获奖经历';

  @override
  String get fundManagerCareerHistory => '从业经历';

  @override
  String get fundManagerCompany => '所属公司';

  @override
  String get fundManagerDegree => '学历';

  @override
  String get fundManagerEmptyTitle => '暂无经理资料';

  @override
  String get fundManagerExperienceEmpty => '暂无从业经历';

  @override
  String get fundManagerExperienceTitle => '代表持仓';

  @override
  String get fundManagerIndustryPreference => '行业偏好';

  @override
  String get fundManagerInvestmentPhilosophy => '投资理念';

  @override
  String get fundManagerLoading => '正在加载经理数据…';

  @override
  String get fundManagerMaxReturn => '最大收益率';

  @override
  String get fundManagerName => '姓名';

  @override
  String get fundManagerNoIndustryPreference => '暂无行业偏好';

  @override
  String get fundManagerNoPhilosophy => '暂无投资理念';

  @override
  String fundManagerOthersCount(int count) {
    return '等 $count 人';
  }

  @override
  String get fundManagerPerformanceNoData => '暂无业绩数据';

  @override
  String get fundManagerPerformanceTitle => '业绩走势';

  @override
  String get fundManagerPickerTitle => '选择基金经理';

  @override
  String get fundManagerRadarComparison => '雷达图对比';

  @override
  String get fundManagerRadarEmpty => '暂无雷达对比数据';

  @override
  String get fundManagerRepresentativeFund => '代表基金';

  @override
  String get fundManagerReturnBenchmark => '基准收益率';

  @override
  String get fundManagerReturnManager => '基金经理收益率';

  @override
  String get fundManagerReturnPeer => '同类收益率';

  @override
  String get fundManagerSex => '性别';

  @override
  String get fundManagerSexFemale => '女';

  @override
  String get fundManagerSexMale => '男';

  @override
  String get fundManagerStyleTitle => '投资风格';

  @override
  String get fundManagerTenureDays => '任职天数';

  @override
  String fundManagerTenureDaysValue(int days) {
    return '$days 天';
  }

  @override
  String fundManagerTenureLabelValue(String value) {
    return '任职 $value';
  }

  @override
  String get fundManagerTenurePeriod => '任职起止';

  @override
  String get fundManagerTenurePresent => '至今';

  @override
  String get fundManagerTenureReturn => '任职回报';

  @override
  String fundManagerTenureReturnValue(String value) {
    return '任职回报 $value';
  }

  @override
  String get fundManagerTitle => '基金经理';

  @override
  String get fundManagerTopHoldings => '重仓资产';

  @override
  String get fundManagerTotalScale => '管理基金总规模';

  @override
  String get fundManagerViewMore => '查看更多经理';

  @override
  String get fundMaxDrawdown => '最大回撤';

  @override
  String fundNavDateOffExchangeNoQuote(String date) {
    return '净值日期 $date · 场外基金无实时行情';
  }

  @override
  String get fundNavEmpty => '暂无走势数据';

  @override
  String get fundNavLoadFailed => '走势加载失败，请稍后重试';

  @override
  String get fundNavSectionTitle => '净值走势';

  @override
  String get fundNavStaleWarning => '最新净值已超过 3 个月，数据可能过时';

  @override
  String get fundNavTypeAdjusted => '复权净值';

  @override
  String get fundNewsEmptyMessage => '稍后再来看看';

  @override
  String get fundNewsEmptyTitle => '暂无基金资讯';

  @override
  String get fundNewsLoading => '正在加载基金资讯…';

  @override
  String get fundNewsReadTag => '已读';

  @override
  String get fundNewsTitle => '基金资讯';

  @override
  String get fundOfferingsEmptyActiveMessage => '当前没有正在募集的基金';

  @override
  String fundOfferingsEmptyTitle(String status) {
    return '暂无$status的基金';
  }

  @override
  String get fundOfferingsEmptyUpcomingMessage => '当前没有即将募集的基金';

  @override
  String get fundOfferingsLoading => '正在加载基金募集列表…';

  @override
  String fundOfferingsPeriodRange(String start, String end) {
    return '募集期 $start ~ $end';
  }

  @override
  String get fundOfferingsTitle => '基金募集';

  @override
  String get fundOutlookRange => '区间';

  @override
  String get fundOutlookValue => '数值';

  @override
  String get fundPeerMaxDrawdown => '同类回撤';

  @override
  String get fundPeerSharpe => '同类夏普';

  @override
  String fundPerShareYuan(String value) {
    return '$value 元/份';
  }

  @override
  String get fundPeriodColumn => '周期';

  @override
  String get fundProfileScale => '基金规模';

  @override
  String get fundProfileTitle => '基金基本资料';

  @override
  String get fundProfileUnitNav => '单位净值';

  @override
  String get fundRange1Month => '近1月';

  @override
  String get fundRange1Week => '近1周';

  @override
  String get fundRange1Year => '近1年';

  @override
  String get fundRange2Years => '近2年';

  @override
  String get fundRange3Months => '近3月';

  @override
  String get fundRange3Years => '近3年';

  @override
  String get fundRange5Years => '近5年';

  @override
  String get fundRange6Months => '近半年';

  @override
  String get fundRangeSinceInception => '成立以来';

  @override
  String get fundRangeYtd => '今年以来';

  @override
  String get fundRateAnnualSuffix => '/年';

  @override
  String get fundRealtimeUnavailableNavFallback => '实时行情暂不可用，展示最新单位净值';

  @override
  String fundReportPeriodValue(String period) {
    return '报告期 $period';
  }

  @override
  String get fundReportTypeAnnual => '年报';

  @override
  String get fundReportTypeQuarter => '季度';

  @override
  String get fundReportingPeriod => '报告期';

  @override
  String get fundReturnsTitle => '区间收益';

  @override
  String get fundScoreAntiRisk => '抗风险';

  @override
  String get fundScoreCompany => '公司';

  @override
  String get fundScoreComposite => '综合';

  @override
  String get fundScoreFundamentals => '基本面';

  @override
  String get fundScoreManager => '经理';

  @override
  String get fundScoreReturn => '收益';

  @override
  String fundScoreYear(String year) {
    return '$year年';
  }

  @override
  String get fundShareLabel => '基金摘要';

  @override
  String get fundShareTooltip => '分享';

  @override
  String get fundSharpe => '夏普';

  @override
  String get fundTabFinance => '财务';

  @override
  String get fundTabHoldings => '持仓';

  @override
  String get fundTabInfo => '资料';

  @override
  String get fundTabOverview => '概览';

  @override
  String get fundTabRating => '评价';

  @override
  String get fundTablePeerAverage => '同类均值';

  @override
  String get fundTablePeerTotal => '同类总数';

  @override
  String get fundTableRank => '排名';

  @override
  String get fundTableReturn => '收益率';

  @override
  String get fundTopHoldersTitle => '前十大持有人';

  @override
  String get fundTradeRulesTitle => '交易规则';

  @override
  String fundYuanAmount(String value) {
    return '$value 元';
  }

  @override
  String marketSpecialAShareStockCount(int count) {
    return 'A 股 $count 只';
  }

  @override
  String get marketSpecialAbnormalMonitorTitle => '异动监控';

  @override
  String get marketSpecialAboutData => '关于数据';

  @override
  String get marketSpecialAllMarketIndices => '全部大盘指数';

  @override
  String get marketSpecialAnomalyFallbackTag => '异动';

  @override
  String get marketSpecialAnomalyTabDaily => '当日解读';

  @override
  String get marketSpecialAnomalyTabHistory => '历史回顾';

  @override
  String get marketSpecialAnomalyTabMonitor => '监控';

  @override
  String get marketSpecialAnomalyTitle => '异动';

  @override
  String get marketSpecialAuctionAShareOnly => '集合竞价仅支持 A 股代码';

  @override
  String marketSpecialAuctionAmount(String value) {
    return '竞价额 $value';
  }

  @override
  String get marketSpecialAuctionAmountLabel => '竞价额';

  @override
  String get marketSpecialAuctionBenchmarkDescription =>
      '基准取自所选交易日集合竞价表现突出的个股，点击名称进入个股详情。';

  @override
  String get marketSpecialAuctionBenchmarkTitle => '短线风向标竞价基准';

  @override
  String get marketSpecialAuctionChangePct => '竞价涨幅';

  @override
  String get marketSpecialAuctionCodeHint => '代码用逗号分隔，如 600519.SH,000001.SZ';

  @override
  String get marketSpecialAuctionInputHint =>
      '默认带出自选中的 A 股；集合竞价 09:15–09:25 更新';

  @override
  String get marketSpecialAuctionInputPrompt => '输入股票代码查看竞价';

  @override
  String get marketSpecialAuctionLiveWindow => '竞价进行中 09:15–09:25';

  @override
  String get marketSpecialAuctionNotReady => '竞价数据未就绪';

  @override
  String get marketSpecialAuctionOutsideWindow => '非竞价时段，快照为开盘终态';

  @override
  String get marketSpecialAuctionPriceCaption => '竞价价';

  @override
  String get marketSpecialAuctionSnapshotFootnote =>
      '竞价价为匹配价；未匹配量正数表示买方占优、负数卖方占优；点击行查看竞价额、换手与流通市值等完整字段。';

  @override
  String get marketSpecialAuctionSnapshotPending => '服务端尚未生成当日快照，稍后下拉刷新';

  @override
  String get marketSpecialAuctionTabBenchmark => '竞价基准';

  @override
  String get marketSpecialAuctionTabOpportunities => '竞价机会';

  @override
  String get marketSpecialAuctionTabSnapshot => '竞价快照';

  @override
  String get marketSpecialAuctionTitle => '集合竞价';

  @override
  String get marketSpecialAuctionTurnover => '竞价换手';

  @override
  String get marketSpecialAuctionValue => '竞价金额';

  @override
  String get marketSpecialAuctionVolumeLabel => '竞价量';

  @override
  String get marketSpecialAuctionVsPrevVolume => '竞价量 / 昨日量';

  @override
  String get marketSpecialAuctionYesterdayRatio => '昨日成交比';

  @override
  String get marketSpecialAuto => '自动';

  @override
  String get marketSpecialAutoLatestTradeDate => '自动（最新交易日）';

  @override
  String marketSpecialBenchmarkDate(String date) {
    return '基准日 $date';
  }

  @override
  String get marketSpecialBoardTiers => '连板层级';

  @override
  String marketSpecialBoardsUnit(int count) {
    return '$count 板';
  }

  @override
  String get marketSpecialBuyAmount => '买入额';

  @override
  String get marketSpecialBuyCount => '买入家数';

  @override
  String get marketSpecialBuySeats => '买入营业部';

  @override
  String marketSpecialBuyValue(String value) {
    return '买 $value';
  }

  @override
  String get marketSpecialChange => '增减';

  @override
  String get marketSpecialChangeDateOrRetry => '换一个交易日或稍后重试。';

  @override
  String get marketSpecialChangePct => '涨跌幅';

  @override
  String get marketSpecialCheckBackLater => '稍后再看';

  @override
  String get marketSpecialClassicTrackRecord => '经典战绩';

  @override
  String get marketSpecialCollapse => '收起';

  @override
  String get marketSpecialConcepts => '概念';

  @override
  String get marketSpecialConsecutiveBoardCount => '连板计数';

  @override
  String get marketSpecialConsecutiveBoards => '连板';

  @override
  String get marketSpecialContinueSwipeToLoadMore => '继续上滑加载更多';

  @override
  String get marketSpecialContractCode => '合约代码';

  @override
  String marketSpecialCountAndMode(int count, String mode) {
    return '$count 条 · $mode';
  }

  @override
  String get marketSpecialCurrentPrice => '现价';

  @override
  String get marketSpecialDataDisclaimer =>
      '行情由同花顺金融数据 API 提供，可能存在延迟，仅供参考，不构成投资建议。';

  @override
  String get marketSpecialDataSourceUnavailable => '数据源暂不可用';

  @override
  String get marketSpecialDate => '日期';

  @override
  String get marketSpecialDateRangeTo => '至';

  @override
  String marketSpecialDayRange(int days) {
    return '$days 日区间';
  }

  @override
  String marketSpecialDaysCount(int days) {
    return '$days 日';
  }

  @override
  String get marketSpecialDepartmentData => '营业部数据';

  @override
  String get marketSpecialDragonHotMoneyTab => '游资榜';

  @override
  String get marketSpecialDragonInstitutionTab => '机构榜';

  @override
  String get marketSpecialDragonInstitutionTitle => '龙虎榜机构详情';

  @override
  String marketSpecialDragonPublicDisclosureSource(String thscode) {
    return '$thscode · 数据来自龙虎榜公开披露';
  }

  @override
  String marketSpecialDragonSheetSubtitle(String code, String value) {
    return '$code · 游资净买 $value';
  }

  @override
  String get marketSpecialDragonTigerTitle => '龙虎榜';

  @override
  String get marketSpecialEmptyBoardHint => '这个板块暂无指数，下拉可重试。';

  @override
  String get marketSpecialEmptySearchHint => '换个关键词试试，或清空搜索查看全部。';

  @override
  String get marketSpecialEndBeforeStart => '结束日期不能早于开始日期';

  @override
  String get marketSpecialEnterAtLeastOneCode => '请输入至少一个股票代码';

  @override
  String marketSpecialEntryFee(String value) {
    return '入场费 $value';
  }

  @override
  String get marketSpecialEntryFeeLabel => '入场费';

  @override
  String get marketSpecialEquivalentLots => '折合手数';

  @override
  String marketSpecialExactBoardChip(int boardNum, int count) {
    return '$boardNum连板 · $count只';
  }

  @override
  String get marketSpecialExactBoardDistribution => '精确连板分布';

  @override
  String get marketSpecialExcludeSt => '排除 ST';

  @override
  String get marketSpecialExpand => '展开';

  @override
  String get marketSpecialExplanation => '说明';

  @override
  String get marketSpecialFiledApplicationsHint => '港股公司递交上市申请后会按申请时间展示';

  @override
  String get marketSpecialFinalOpeningSnapshot => '开盘终态';

  @override
  String get marketSpecialFinalState => '终态';

  @override
  String marketSpecialFirstLimitAt(String time) {
    return '首次 $time';
  }

  @override
  String marketSpecialFirstSealedAt(String time) {
    return '首封 $time';
  }

  @override
  String get marketSpecialFloatMarketCap => '流通市值';

  @override
  String get marketSpecialFundList => '基金列表';

  @override
  String get marketSpecialFundRaising => '基金募集';

  @override
  String get marketSpecialFuturesContractNote => '合约必须是上游在库合约；不在库的代码会返回 3001。';

  @override
  String get marketSpecialFuturesContractRequired => '请输入期货合约代码，例如 CU2612.SHF';

  @override
  String get marketSpecialFuturesReceiptsTitle => '期货仓单';

  @override
  String get marketSpecialGain => '涨幅';

  @override
  String marketSpecialHeatValue(String value) {
    return '热度 $value';
  }

  @override
  String get marketSpecialHistoricalListRecords => '历史上榜记录';

  @override
  String get marketSpecialHistory => '历史';

  @override
  String get marketSpecialHkIpo => '港股新股';

  @override
  String get marketSpecialHkIpoSectionApplications => '递表记录';

  @override
  String get marketSpecialHkIpoSectionAwaitingListing => '待上市';

  @override
  String get marketSpecialHkIpoSectionSubscribing => '认购中';

  @override
  String get marketSpecialHotListTitle => '同花顺热榜';

  @override
  String marketSpecialHotMoneyCount(int count) {
    return '$count 家游资';
  }

  @override
  String get marketSpecialHotMoneyNetBuy => '游资净买';

  @override
  String get marketSpecialHotRankTitle => '热度排名';

  @override
  String marketSpecialIgnoredNonAShareCodes(int count) {
    return '已忽略 $count 个非 A 股代码';
  }

  @override
  String get marketSpecialIndexCatalogNote => '指数目录由上游固定维护，新指数要等上游更新后才会出现。';

  @override
  String marketSpecialIndexConstituentsSearchHint(int count) {
    return '搜索名称或代码（共 $count 只）';
  }

  @override
  String marketSpecialIndexConstituentsTitle(String thscode) {
    return '$thscode 成分股';
  }

  @override
  String marketSpecialIndexCount(int count) {
    return '$count 只';
  }

  @override
  String get marketSpecialIndexGuideConstituents =>
      '成分股一次最多返回 300 条，列表行情按一次批量快照拉取。';

  @override
  String get marketSpecialIndexGuideKline => '指数 K 线只支持日线（接口限制），周/月 K 由日线聚合。';

  @override
  String get marketSpecialIndexGuideRealtime =>
      '交易时段行情每 10 秒自动刷新；盘前与休市时不刷新，可能延迟 1 个交易日。';

  @override
  String get marketSpecialIndexGuideTap => '点按任意一行进入指数详情，可看盘口、K 线与指数成分股。';

  @override
  String get marketSpecialIndexGuideTitle => '指数使用说明';

  @override
  String get marketSpecialIndexOverviewTitle => '指数总览';

  @override
  String get marketSpecialInstBuy => '机构买入';

  @override
  String get marketSpecialInstNetBuy => '机构净买';

  @override
  String get marketSpecialInstNetBuyRatio => '机构净买占比';

  @override
  String marketSpecialInstNetBuyValue(String value) {
    return '机构净买 $value';
  }

  @override
  String get marketSpecialInstSell => '机构卖出';

  @override
  String get marketSpecialInstTrading => '机构买卖';

  @override
  String get marketSpecialInstitutionBuyCount => '机构买入家数';

  @override
  String marketSpecialInstitutionCount(int count) {
    return '$count 家';
  }

  @override
  String get marketSpecialInstitutionSellCount => '机构卖出家数';

  @override
  String get marketSpecialIntradayUpdates => '盘中与盘后持续更新';

  @override
  String get marketSpecialIpoAShare => 'A 股申购';

  @override
  String get marketSpecialIpoMarketBeijing => '北交所';

  @override
  String get marketSpecialIpoMarketShanghaiShenzhen => '沪深';

  @override
  String get marketSpecialIpoPriceTbd => '待定';

  @override
  String marketSpecialIpoRowSubtitle(String thscode, String code) {
    return '$thscode · 申购码 $code';
  }

  @override
  String get marketSpecialIpoStatusAwaitingListing => '待上市';

  @override
  String get marketSpecialIpoStatusSubscribable => '可申购';

  @override
  String get marketSpecialIpoStatusUpcoming => '待申购';

  @override
  String get marketSpecialIssueDetailDisclaimer =>
      '发行详情只表示招股价格区间与费用，不代表当前仍可认购。';

  @override
  String get marketSpecialIssueDetailUnavailable => '发行详情暂时不可用';

  @override
  String marketSpecialIssuePrice(String value) {
    return '发行价 $value';
  }

  @override
  String get marketSpecialIssuePriceTbd => '发行价 待定';

  @override
  String get marketSpecialLadderFive => '五板';

  @override
  String get marketSpecialLadderFour => '四板';

  @override
  String marketSpecialLadderGroupTitle(String label, int count) {
    return '$label · $count 只';
  }

  @override
  String get marketSpecialLadderSevenPlus => '七板以上';

  @override
  String get marketSpecialLadderSix => '六板';

  @override
  String get marketSpecialLadderThree => '三板';

  @override
  String get marketSpecialLadderTwo => '二板';

  @override
  String marketSpecialLastLimitAt(String time) {
    return '最后 $time';
  }

  @override
  String get marketSpecialLastPrice => '最新价';

  @override
  String get marketSpecialLatestTradeDate => '最近交易日';

  @override
  String get marketSpecialLimitTopicTitle => '涨跌停专题';

  @override
  String get marketSpecialLimitUpReason => '涨停原因';

  @override
  String get marketSpecialLimitUpStats => '涨停统计';

  @override
  String get marketSpecialLimitUpTime => '涨停时间';

  @override
  String marketSpecialListingDate(String date) {
    return '上市 $date';
  }

  @override
  String get marketSpecialListingDateLabel => '上市日期';

  @override
  String get marketSpecialListingReason => '上榜原因';

  @override
  String get marketSpecialLiveSnapshot => '实时快照';

  @override
  String get marketSpecialLoadMoreFailed => '加载失败，点击重试';

  @override
  String marketSpecialLoadedAll(int count) {
    return '已加载全部 $count 条';
  }

  @override
  String get marketSpecialLoadingBoardQuotes => '正在加载板块行情…';

  @override
  String get marketSpecialLoadingLimitPool => '正在加载涨跌停数据…';

  @override
  String get marketSpecialLoadingQuota => '正在加载额度数据…';

  @override
  String get marketSpecialLotSize => '每手股数';

  @override
  String get marketSpecialMarketAllA => '全 A';

  @override
  String get marketSpecialMarketGem => '创业板';

  @override
  String marketSpecialMarketIndicesFootnote(int count) {
    return '行情快照来自同花顺金融数据接口，盘中缓存 30 秒、盘后 5 分钟。共 $count 个大盘指数；首页展示哪些可在市场页「编辑」里勾选。';
  }

  @override
  String get marketSpecialMarketMainBoard => '沪深主板';

  @override
  String get marketSpecialMarketShanghaiA => '沪 A';

  @override
  String get marketSpecialMarketShenzhenA => '深 A';

  @override
  String get marketSpecialMarketStar => '科创板';

  @override
  String marketSpecialMatchingPrice(String value) {
    return '匹配价 $value';
  }

  @override
  String get marketSpecialMatchingPriceLabel => '匹配价';

  @override
  String get marketSpecialMaxRange30Days => '单次最多查询 30 天';

  @override
  String get marketSpecialMetricLimitUp => '涨停';

  @override
  String get marketSpecialMetricOpened => '开板';

  @override
  String get marketSpecialMetricSealRate => '封板率';

  @override
  String get marketSpecialMetricTouched => '触板';

  @override
  String get marketSpecialMonitorRangeUnknown => '监控区间 --';

  @override
  String marketSpecialMonitoringSince(String start) {
    return '$start ~ 监控中';
  }

  @override
  String marketSpecialMonitoringTag(String label) {
    return '$label · 监控中';
  }

  @override
  String marketSpecialNetBuy(String value) {
    return '净买 $value';
  }

  @override
  String get marketSpecialNetBuyAmount => '净买额';

  @override
  String get marketSpecialNetBuyRatio => '净买占比';

  @override
  String get marketSpecialNewShareTitle => '新股与募资';

  @override
  String get marketSpecialNextPage => '下一页';

  @override
  String get marketSpecialNoAuctionBenchmarkHint => '该交易日可能尚未生成，下拉刷新';

  @override
  String get marketSpecialNoAuctionBenchmarks => '暂无竞价基准';

  @override
  String get marketSpecialNoAuctionData => '没有竞价数据';

  @override
  String get marketSpecialNoAuctionDataHint => '非交易时段或代码无效时可能为空';

  @override
  String get marketSpecialNoAuctionHint => '当前日期/市场下无匹配记录，试试切换日期或市场';

  @override
  String get marketSpecialNoAuctionOpportunities => '没有集合竞价机会';

  @override
  String get marketSpecialNoConsecutiveBoardStocks => '当日没有连板股';

  @override
  String get marketSpecialNoDailyAnomalies => '暂无当日异动解读';

  @override
  String get marketSpecialNoDataForTradeDate => '所选交易日暂无数据';

  @override
  String get marketSpecialNoDragonListedStocks => '当日暂无上榜个股';

  @override
  String get marketSpecialNoFiledApplications => '暂无递表记录';

  @override
  String get marketSpecialNoHistory => '暂无历史记录';

  @override
  String get marketSpecialNoHkIpoAwaitingListing => '当前没有待上市的港股新股';

  @override
  String get marketSpecialNoHkIpoHint => '港股招股与上市节奏不定期，换到另一个阶段看看';

  @override
  String get marketSpecialNoHkIpoSubscribable => '当前没有可认购的新股';

  @override
  String get marketSpecialNoHotHistoryForDate => '该日暂无热股排行';

  @override
  String get marketSpecialNoHotMoneyListed => '暂无游资上榜';

  @override
  String get marketSpecialNoHotStockData => '暂无热股数据';

  @override
  String get marketSpecialNoInstitutionRecords => '暂无机构上榜记录';

  @override
  String get marketSpecialNoInstitutionRecordsHint => '该股票在该交易日没有机构专用席位数据。';

  @override
  String get marketSpecialNoIpoAtStage => '该阶段暂无新股';

  @override
  String get marketSpecialNoLadderData => '暂无连板数据';

  @override
  String get marketSpecialNoMatchingConstituents => '没有匹配的成分股';

  @override
  String get marketSpecialNoMatchingIndices => '没有匹配的指数';

  @override
  String get marketSpecialNoMore => '没有更多了';

  @override
  String get marketSpecialNoQuotaData => '暂无额度数据';

  @override
  String get marketSpecialNoQuotaFunds => '该分类暂无可购额度基金';

  @override
  String get marketSpecialNoRangeAnomalies => '该区间暂无异动解读';

  @override
  String get marketSpecialNoReceipts => '该区间暂无仓单数据';

  @override
  String get marketSpecialNoRegulatoryAnomalies => '暂无监管异动';

  @override
  String get marketSpecialNoSkyrocketData => '暂无飙升数据';

  @override
  String get marketSpecialNoTrackRecord => '该营业部暂无代表战绩';

  @override
  String marketSpecialOfferPrice(String value) {
    return '招股价 $value';
  }

  @override
  String get marketSpecialOfferPriceRange => '招股价区间';

  @override
  String get marketSpecialOneYearHistoryAvailable => '近一年可查';

  @override
  String marketSpecialOpenBoardCount(int count) {
    return '开板 $count 次';
  }

  @override
  String get marketSpecialOpenBoardTimes => '开板次数';

  @override
  String get marketSpecialOpenPrice => '开盘价';

  @override
  String get marketSpecialOpenStockDetail => '进入个股详情';

  @override
  String get marketSpecialOpportunityType => '机会类型';

  @override
  String marketSpecialPageNumber(int page) {
    return '第 $page 页';
  }

  @override
  String get marketSpecialPastYearDash => '近一年 —';

  @override
  String marketSpecialPastYearReturn(String value) {
    return '近一年 $value';
  }

  @override
  String get marketSpecialPeakSealOrder => '峰值封单';

  @override
  String get marketSpecialPickHotHistoryDate => '选择历史热股日期';

  @override
  String get marketSpecialPrevClose => '昨收';

  @override
  String get marketSpecialPrevTurnover => '昨日成交额';

  @override
  String marketSpecialPrevTurnoverAmount(String value) {
    return '昨日成交额 $value';
  }

  @override
  String get marketSpecialPreviousPage => '上一页';

  @override
  String marketSpecialPromotionRate(String rate) {
    return '晋级率 $rate';
  }

  @override
  String get marketSpecialQdiiQuotaTitle => 'QDII 额度';

  @override
  String get marketSpecialQuery => '查询';

  @override
  String get marketSpecialQueryCriteria => '查询条件';

  @override
  String marketSpecialQuotaLimit(String value) {
    return '限额 $value';
  }

  @override
  String get marketSpecialQuotaRawNote => '数值为上游原样字符串，未做单位换算。';

  @override
  String get marketSpecialQuotaRetryHint => '额度数据随上游更新，可稍后重试。';

  @override
  String get marketSpecialQuotaSummary => '额度汇总';

  @override
  String marketSpecialQuotaSummaryLine(String total, String buy, String limit) {
    return '总数 $total · 可购 $buy · 限额 $limit';
  }

  @override
  String get marketSpecialRangeTruncatedWarning => '区间超过 30 天，仅返回前 30 天数据';

  @override
  String marketSpecialRankNumber(int rank) {
    return '第 $rank 名';
  }

  @override
  String get marketSpecialRating => '评级';

  @override
  String get marketSpecialRealtime => '实时';

  @override
  String get marketSpecialReceiptData => '仓单数据';

  @override
  String marketSpecialReceiptDataCount(int count) {
    return '仓单数据（$count 个交易日）';
  }

  @override
  String get marketSpecialReceiptVolume => '仓单量';

  @override
  String marketSpecialRecentMonths(int months) {
    return '近 $months 月';
  }

  @override
  String get marketSpecialRefreshFailed => '刷新失败，请稍后重试';

  @override
  String get marketSpecialRelatedSector => '关联板块';

  @override
  String marketSpecialRelatedStockCount(int count) {
    return '$count 只关联个股';
  }

  @override
  String marketSpecialSealOrderAmount(String value) {
    return '封单 $value';
  }

  @override
  String get marketSpecialSealOrderValueLabel => '封单额';

  @override
  String marketSpecialSealedAt(String time) {
    return '$time 封板';
  }

  @override
  String marketSpecialSearchBoardHint(String board) {
    return '搜索$board名称或代码';
  }

  @override
  String get marketSpecialSeat => '席位';

  @override
  String marketSpecialSeatId(String id) {
    return '席位 ID $id';
  }

  @override
  String get marketSpecialSelectDate => '选择日期';

  @override
  String get marketSpecialSelectTradeDate => '选择交易日';

  @override
  String get marketSpecialSellAmount => '卖出额';

  @override
  String get marketSpecialSellCount => '卖出家数';

  @override
  String get marketSpecialSellSeats => '卖出营业部';

  @override
  String marketSpecialSellValue(String value) {
    return '卖 $value';
  }

  @override
  String marketSpecialServerStatus(String status) {
    return '服务端状态：$status';
  }

  @override
  String marketSpecialSharesCount(int count) {
    return '$count 股';
  }

  @override
  String get marketSpecialSnapshot => '快照';

  @override
  String marketSpecialSnapshotUpdatedAt(String phase, String time) {
    return '$phase · 更新 $time';
  }

  @override
  String get marketSpecialSortChangePct => '涨跌幅';

  @override
  String get marketSpecialSortName => '名称';

  @override
  String get marketSpecialSortTurnover => '成交额';

  @override
  String get marketSpecialSourceUnavailableHint => '该区间暂无数据或服务降级，请换个日期或稍后重试';

  @override
  String marketSpecialStaleDragonDataNotice(String date) {
    return '当前为上一交易日（$date）数据，今日榜单盘后更新';
  }

  @override
  String get marketSpecialStatRange => '统计区间';

  @override
  String marketSpecialStockCount(int count) {
    return '$count 只';
  }

  @override
  String marketSpecialSubscriptionDateLabel(String date) {
    return '申购 $date';
  }

  @override
  String marketSpecialSubscriptionDeadline(String date) {
    return '截止 $date';
  }

  @override
  String get marketSpecialSubscriptionDeadlineLabel => '截止申购';

  @override
  String get marketSpecialSwipeToLoadMore => '上滑加载更多';

  @override
  String get marketSpecialSwitchCategoryHint => '可切换其它分类查看。';

  @override
  String get marketSpecialTabBrokenPool => '炸板池';

  @override
  String get marketSpecialTabHistory => '历史排行';

  @override
  String get marketSpecialTabHotStocks => '热股榜';

  @override
  String get marketSpecialTabLadder => '连板天梯';

  @override
  String get marketSpecialTabLimitDownPool => '跌停池';

  @override
  String get marketSpecialTabLimitUpPool => '涨停池';

  @override
  String get marketSpecialTabSkyrocket => '飙升榜';

  @override
  String get marketSpecialTabStats => '统计';

  @override
  String get marketSpecialTagLimitDown => '跌停';

  @override
  String get marketSpecialTagLimitUp => '涨停';

  @override
  String get marketSpecialTagNew => '新股';

  @override
  String get marketSpecialTagRapidDecline => '快速下挫';

  @override
  String get marketSpecialTagRapidRally => '快速拉升';

  @override
  String get marketSpecialTagSharpFall => '大跌';

  @override
  String get marketSpecialTagSharpRise => '大涨';

  @override
  String get marketSpecialThisHotMoneyNetBuy => '该游资净买';

  @override
  String get marketSpecialThisHotMoneyNetBuyRatio => '该游资净买占比';

  @override
  String marketSpecialTimesUnit(int count) {
    return '$count 次';
  }

  @override
  String marketSpecialTotalRecords(int count) {
    return '共 $count 条';
  }

  @override
  String marketSpecialTotalStocks(int count) {
    return '共 $count 只';
  }

  @override
  String get marketSpecialTrackRecordLoadFailed => '战绩加载失败';

  @override
  String get marketSpecialTradeDetails => '交易详情';

  @override
  String get marketSpecialTryAdjacentDates => '试试相邻交易日';

  @override
  String get marketSpecialTryAnotherDay => '换一天看看';

  @override
  String get marketSpecialTryAnotherMarketOrStage => '切换市场或发行阶段看看';

  @override
  String get marketSpecialTurnover => '成交额';

  @override
  String marketSpecialTurnoverAmount(String value) {
    return '成交 $value';
  }

  @override
  String get marketSpecialTurnoverLabel => '成交额';

  @override
  String marketSpecialTurnoverRate(String value) {
    return '换手 $value';
  }

  @override
  String get marketSpecialUnlimited => '无限额';

  @override
  String marketSpecialUnlimitedCount(String count) {
    return '无限额 $count';
  }

  @override
  String get marketSpecialUnmatchedCaption => '未匹配';

  @override
  String get marketSpecialUnmatchedVolume => '未匹配量';

  @override
  String get marketSpecialUpdatedAfterClose => '交易日盘后更新';

  @override
  String get marketSpecialUpdatesAfterCloseOnTradingDays => '交易日盘后会更新';

  @override
  String get marketSpecialVolumeRatio => '量比';

  @override
  String get settingsUpdateAutoCheck => '自动检查更新';

  @override
  String get settingsUpdateAutoCheckFailed => '保存开关失败，请稍后重试';

  @override
  String get settingsUpdateAutoCheckHint => '启动后自动检查，每 24 小时最多一次；有新版本时弹窗提示。';

  @override
  String get settingsUpdateCancel => '取消下载';

  @override
  String get settingsUpdateCheckAgain => '重新检查';

  @override
  String get settingsUpdateCheckFailed => '检查更新失败，请稍后重试。';

  @override
  String get settingsUpdateCheckNow => '检查更新';

  @override
  String get settingsUpdateChecking => '正在检查更新…';

  @override
  String get settingsUpdateChecksumFailed => '安装包校验失败，请重新下载。';

  @override
  String get settingsUpdateContinueInstall => '继续安装';

  @override
  String get settingsUpdateCurrentVersion => '当前版本';

  @override
  String get settingsUpdateDownload => '下载并更新';

  @override
  String get settingsUpdateDownloadFailed => '下载失败，请重试。';

  @override
  String get settingsUpdateDownloadRetry => '重试下载';

  @override
  String get settingsUpdateDownloadingTitle => '正在下载更新';

  @override
  String get settingsUpdateFailedTitle => '更新未完成';

  @override
  String get settingsUpdateInstall => '安装更新';

  @override
  String get settingsUpdateInstallFailed => '无法启动安装，请重试。';

  @override
  String get settingsUpdateInstallerOpened => '已打开系统安装器，请按系统提示完成安装。';

  @override
  String get settingsUpdateLater => '稍后';

  @override
  String settingsUpdateNewVersion(String version) {
    return '发现新版本 v$version';
  }

  @override
  String get settingsUpdateNoCompatibleApk => '当前设备架构没有可用的安装包。';

  @override
  String get settingsUpdateNotes => '更新说明';

  @override
  String get settingsUpdateOpenFailed => '无法打开系统设置，请手动开启权限。';

  @override
  String get settingsUpdateOpenSettings => '去开启权限';

  @override
  String get settingsUpdatePackageInvalid => '安装包信息异常，无法安装。';

  @override
  String get settingsUpdatePermissionHint => '请在系统设置中允许本应用安装未知应用，返回后点击“继续安装”。';

  @override
  String get settingsUpdatePermissionTitle => '允许安装未知应用';

  @override
  String get settingsUpdatePlatformHint => '当前平台仅展示运行时版本；应用内更新目前只支持 Android。';

  @override
  String settingsUpdateProgress(String received, String total, int percent) {
    return '正在下载 $received / $total（$percent%）';
  }

  @override
  String get settingsUpdatePromptHint => '更新将在应用内下载并校验，随后打开系统安装器。';

  @override
  String get settingsUpdatePromptTitle => '发现新版本';

  @override
  String get settingsUpdateReady => '下载完成，校验通过，可以安装。';

  @override
  String get settingsUpdateSection => '软件更新';

  @override
  String get settingsUpdateSignatureFailed => '安装包签名校验失败，已取消安装。';

  @override
  String settingsUpdateSize(String size) {
    return '安装包大小：$size';
  }

  @override
  String get settingsUpdateSkip => '跳过此版本';

  @override
  String settingsUpdateSkipped(String version) {
    return '已跳过 v$version，自动检查不再提示此版本。';
  }

  @override
  String get settingsUpdateUpToDate => '已是最新版本';

  @override
  String get settingsUpdateVerifying => '正在校验安装包…';

  @override
  String get settingsUpdateVerifyingTitle => '正在校验安装包';
}
