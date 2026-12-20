// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Fenmark';

  @override
  String get navMarket => 'Market';

  @override
  String get navWatchlist => 'Watchlist';

  @override
  String get navNews => 'News';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonSearchThscode => 'Search thscode';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonConfirm => 'OK';

  @override
  String get commonDone => 'Done';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonLoadFailed => 'Failed to load';

  @override
  String get commonNoData => 'No data';

  @override
  String get commonMore => 'More';

  @override
  String get commonViewAll => 'View all';

  @override
  String get commonAll => 'All';

  @override
  String get commonRefresh => 'Refresh';

  @override
  String get commonBack => 'Back';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonAdd => 'Add';

  @override
  String get commonNetworkError => 'Network error. Please try again later.';

  @override
  String get commonUnknownError => 'Something went wrong';

  @override
  String get commonCopied => 'Copied';

  @override
  String get commonOpen => 'Open';

  @override
  String get commonCopy => 'Copy';

  @override
  String get commonRetryLater => 'Please try again later';

  @override
  String get commonDataDisclaimer =>
      'For reference only. Not investment advice.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'App language';

  @override
  String get settingsLanguageSystem => 'Follow system';

  @override
  String get settingsLanguageZh => '简体中文';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageHint =>
      'Affects interface text only. Market data and company names stay as provided by the source.';

  @override
  String get settingsLanguageSaveFailed =>
      'Could not save language. Please try again.';

  @override
  String get settingsAccountSection => 'Account & connection';

  @override
  String get settingsGoConfigure => 'Configure';

  @override
  String get settingsReplace => 'Replace';

  @override
  String get settingsAppearanceSection => 'Display & appearance';

  @override
  String get settingsNetworkSection => 'Network & refresh';

  @override
  String get settingsCacheSection => 'Local cache';

  @override
  String get settingsIndexSection => 'Full local thscode index';

  @override
  String get settingsDataSection => 'Data management';

  @override
  String get settingsResetSection => 'Clear & reset';

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsReading => 'Reading…';

  @override
  String get settingsNotConfigured => 'Not configured';

  @override
  String get settingsLastTested => 'Last test';

  @override
  String get settingsNoRecord => 'No record';

  @override
  String get settingsTesting => 'Testing…';

  @override
  String get settingsTestConnection => 'Test connection';

  @override
  String settingsProbeOk(int ms) {
    return 'API OK · $ms ms';
  }

  @override
  String get settingsKeyStorageHint =>
      'Stored encrypted on this device only and sent in the X-api-key header. Never logged or uploaded.';

  @override
  String get settingsProvider => 'Provider';

  @override
  String get settingsProviderValue => 'Hithink Finance API';

  @override
  String get settingsApp => 'App';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsDataDisclaimer => 'Disclaimer';

  @override
  String get settingsDataDisclaimerValue =>
      'For reference only, not investment advice. Fenmark is an independent product, not affiliated with the provider.';

  @override
  String get settingsDeveloperInfo => 'Developer info & cache policy';

  @override
  String get settingsApiBaseUrl => 'API base URL';

  @override
  String get settingsQuoteCache => 'Quote cache';

  @override
  String get settingsQuoteCacheValue => '30s during trading / 5min after close';

  @override
  String get settingsKlineCache => 'K-line cache';

  @override
  String get settingsKlineCacheValue => '1 day';

  @override
  String get settingsTechStack => 'Tech stack';

  @override
  String get settingsPrivacy => 'Privacy';

  @override
  String get settingsPrivacyValue =>
      'API Key stays on this device. No personal data is collected.';

  @override
  String get settingsThemeMode => 'Theme mode';

  @override
  String get settingsThemeSystem => 'Follow system';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeHint =>
      'Follow system switches with your device dark mode; Light / Dark affect this app only.';

  @override
  String get settingsAccentTitle => 'Accent color';

  @override
  String get settingsAccentHint =>
      'Changes the brand color only (buttons / selected states / links); gain/loss and chart colors stay unchanged.';

  @override
  String get settingsRiseFallTitle =>
      'International colors (green up, red down)';

  @override
  String get settingsRiseFallHint =>
      'Defaults to the A-share convention (red up, green down). Turning this on makes gains green and losses red on this device only.';

  @override
  String get settingsColorSaveFailed => 'Color save failed. Please try again.';

  @override
  String get settingsAccentSaveFailed =>
      'Accent color save failed. Please try again.';

  @override
  String get settingsThemeSaveFailed => 'Theme save failed. Please try again.';

  @override
  String get settingsWifiOnlyTitle => 'Refresh on Wi-Fi only';

  @override
  String get settingsWifiOnlyHint =>
      'When on, pull-to-refresh and manual market refresh are skipped on mobile data (Wi-Fi / Ethernet unaffected); scheduled trading-hours refresh is not restricted by this switch.';

  @override
  String get settingsThrottleTitle => 'Throttle mode (off by default)';

  @override
  String get settingsThrottleHint =>
      'When on, covers and images in news / watchlist lists are not downloaded automatically (tap one to load), and web articles no longer open inside the app. Quotes and K-lines are unaffected.';

  @override
  String get settingsAutoRefreshHint =>
      'Auto refresh: the market page, index overview, index constituents and watchlist refresh quotes every 10 seconds during trading hours (index overview refreshes the current board only; watchlist refreshes types that have a quote API). No requests after close.';

  @override
  String get settingsSaveFailed => 'Save failed. Please try again later.';

  @override
  String get settingsIndexReading => 'Reading status…';

  @override
  String settingsIndexBuilding(int progress, int count) {
    return 'Building $progress% · $count entries';
  }

  @override
  String settingsIndexBuilt(int count, String date) {
    return '$count entries built · $date';
  }

  @override
  String get settingsIndexNotBuilt => 'Not built (search still uses the API)';

  @override
  String get settingsIndexHint =>
      'Caches all ~79072 thscodes (stocks / indices / funds…) locally so search prefers local fuzzy matching: works offline and avoids API rate limits. Building takes about 1–2 minutes; search keeps using the API meanwhile and switches automatically when done.';

  @override
  String get settingsIndexAutoTitle => 'Build when idle (refresh every 7 days)';

  @override
  String get settingsIndexBuildingLabel => 'Building…';

  @override
  String get settingsIndexBuild => 'Build now';

  @override
  String get settingsIndexRebuild => 'Rebuild';

  @override
  String get settingsDataHint =>
      'Export CSV/database opens the system save dialog so you can choose where to save. CSV includes a BOM so Excel opens it correctly; importing CSV reads only the Code column (Name optional) and adds entries to the current watchlist group. Export database backs up the whole database (watchlist, quote cache and settings, no API Key); importing database overwrites all local data.';

  @override
  String get settingsExporting => 'Exporting…';

  @override
  String get settingsExportCsv => 'Export CSV';

  @override
  String get settingsImporting => 'Importing…';

  @override
  String get settingsImportCsv => 'Import CSV';

  @override
  String get settingsExportDb => 'Export database';

  @override
  String get settingsImportDb => 'Import database';

  @override
  String get settingsExportCsvEmptyTooltip =>
      'Watchlist is empty; nothing to export';

  @override
  String get settingsExportCsvTooltip =>
      'Choose a location and export watchlist quotes';

  @override
  String get settingsImportCsvTooltip =>
      'Import watchlist codes from CSV into the current group';

  @override
  String get settingsExportDbTooltip =>
      'Choose a location and export the whole database (watchlist / quote cache / settings)';

  @override
  String get settingsImportDbTooltip =>
      'Overwrite local data with a database backup exported by this app';

  @override
  String get settingsResetHint =>
      'Clearing the watchlist deletes all local watchlist records (quote cache and settings are unaffected) and asks for confirmation.';

  @override
  String get settingsClearWatchlist => 'Clear watchlist';

  @override
  String get settingsNoWatchlist => 'No watchlist stocks';

  @override
  String get settingsDeleteAllWatchlist => 'Delete all watchlist stocks';

  @override
  String settingsDbExported(String location, String path) {
    return 'Database exported to $location\n$path';
  }

  @override
  String get settingsDbExportFailed =>
      'Database export failed. Please try again later.';

  @override
  String get settingsWatchlistEmptyExport =>
      'The watchlist is empty; nothing to export';

  @override
  String settingsCsvExported(int count, String location, String path) {
    return 'Exported $count watchlist stocks to $location\n$path';
  }

  @override
  String get settingsCsvExportFailed =>
      'Export failed. Please try again later.';

  @override
  String get settingsCsvNoRows => 'No watchlist codes to import from the CSV';

  @override
  String settingsCsvNoRowsInvalid(int count) {
    return 'No watchlist codes to import from the CSV ($count rows have invalid codes)';
  }

  @override
  String settingsCsvAdded(int count) {
    return 'Imported $count watchlist stocks';
  }

  @override
  String settingsCsvSkipped(int count) {
    return 'Skipped $count existing';
  }

  @override
  String settingsCsvDuplicates(int count) {
    return '$count duplicate rows in file';
  }

  @override
  String settingsCsvInvalid(int count) {
    return '$count invalid rows';
  }

  @override
  String get settingsCsvSeparator => ', ';

  @override
  String get settingsCsvImportFailed =>
      'CSV import failed. Check the file format.';

  @override
  String get settingsImportDbTitle => 'Import database';

  @override
  String settingsImportDbConfirm(String name) {
    return 'This will overwrite all local data with \"$name\" (watchlist, quote cache and settings, no API Key). This cannot be undone. Export the current database first if needed.';
  }

  @override
  String get settingsOverwriteImport => 'Overwrite and import';

  @override
  String get settingsDbImported => 'Database imported';

  @override
  String get settingsDbImportFailed =>
      'Database import failed. Make sure the file is a backup exported by this app.';

  @override
  String get settingsApiKeyMissing =>
      'No API Key configured. Save one before testing.';

  @override
  String get settingsTestFailed => 'Test failed. Please try again later.';

  @override
  String settingsCacheHint(int days) {
    return 'Quote snapshots, K-lines and other caches are kept for $days days; clearing makes the app fetch them again on next open.';
  }

  @override
  String get settingsQuoteSnapshot => 'Quote snapshots';

  @override
  String settingsQuoteCount(int count) {
    return '$count entries';
  }

  @override
  String get settingsKline => 'K-lines';

  @override
  String settingsBarCount(int count) {
    return '$count bars';
  }

  @override
  String get settingsDbSize => 'Database size';

  @override
  String get settingsLastWrite => 'Last write';

  @override
  String get settingsCacheStatsFailed => 'Failed to load cache stats';

  @override
  String get settingsCacheStatsLoading => 'Calculating…';

  @override
  String get settingsClearCache => 'Clear cache';

  @override
  String get settingsClearQuotesOnly => 'Clear quotes only';

  @override
  String get settingsNoQuoteSnapshot => 'No quote snapshots';

  @override
  String get settingsClearBarsOnly => 'Clear K-lines only';

  @override
  String get settingsNoBarCache => 'No K-line cache';

  @override
  String get settingsCacheCleared => 'Cache cleared';

  @override
  String get settingsClearFailed => 'Clear failed. Please try again.';

  @override
  String get settingsQuotesCleared => 'Quote snapshots cleared';

  @override
  String get settingsBarsCleared => 'K-line cache cleared';

  @override
  String get settingsWatchlistAlreadyEmpty => 'The watchlist is already empty';

  @override
  String settingsClearWatchlistMessage(int count) {
    return 'This will delete all $count watchlist stocks. This cannot be undone.';
  }

  @override
  String get settingsClearConfirm => 'Clear';

  @override
  String get settingsWatchlistCleared => 'Watchlist cleared';

  @override
  String get settingsClearWatchlistFailed => 'Clear failed. Please try again.';

  @override
  String settingsAccentSemantics(String label) {
    return 'Accent color $label';
  }

  @override
  String get settingsExportUnsupported =>
      'File export is not supported on this platform';

  @override
  String get settingsExportDialogTitle => 'Choose save location';

  @override
  String get settingsExportChosenLocation => 'the location you chose';

  @override
  String get settingsImportUnsupported =>
      'File import is not supported on this platform';

  @override
  String get settingsImportNoLocalPath =>
      'Could not get the local path of the selected file';

  @override
  String get settingsCsvEmpty => 'CSV is empty or missing the header';

  @override
  String get settingsCsvMissingCodeColumn => 'CSV is missing the Code column';

  @override
  String settingsIndexBuildFailed(String error) {
    return 'Build failed: $error';
  }

  @override
  String get settingsTokenPasteFirst => 'Paste an API Key first';

  @override
  String get settingsTokenTooShort =>
      'API Key must be at least 8 characters; paste the full value';

  @override
  String get settingsTokenUnchanged => 'No changes';

  @override
  String get settingsTokenClipboardEmpty =>
      'No text available in the clipboard';

  @override
  String get settingsTokenReplaceTitle => 'Replace API Key';

  @override
  String get settingsTokenReplaceHint =>
      'The new key takes effect immediately; if validation fails it rolls back to the previous key (or stays unconfigured), so no invalid key remains.';

  @override
  String get settingsTokenNotConfigured => 'No key configured';

  @override
  String settingsTokenCurrent(String masked) {
    return 'Current key: $masked';
  }

  @override
  String get settingsTokenNewLabel => 'New API Key';

  @override
  String get settingsTokenPaste => 'Paste';

  @override
  String get settingsTokenValidateSave => 'Validate & save';

  @override
  String get coreReportFirstQuarter => 'Q1 report';

  @override
  String get coreReportInterim => 'Interim report';

  @override
  String get coreReportThirdQuarter => 'Q3 report';

  @override
  String get coreReportAnnual => 'Annual report';

  @override
  String get coreReportQuarterly => 'Quarterly report';

  @override
  String get coreStatementOperatingIncome => 'Total operating income';

  @override
  String get coreStatementOperatingCosts => 'Operating costs';

  @override
  String get coreStatementOperatingExpenses => 'Operating expenses';

  @override
  String get coreStatementSellingExpenses => 'Selling expenses';

  @override
  String get coreStatementAdminExpenses => 'Administrative expenses';

  @override
  String get coreStatementRndExpenses => 'R&D expenses';

  @override
  String get coreStatementOperatingProfit => 'Operating profit';

  @override
  String get coreStatementInterestExpense => 'Interest expense';

  @override
  String get coreStatementProfitTotal => 'Total profit';

  @override
  String get coreStatementIncomeTaxExpense => 'Income tax expense';

  @override
  String get coreStatementNetProfit => 'Net profit';

  @override
  String get coreStatementParentNetProfit =>
      'Net profit attributable to parent';

  @override
  String get coreStatementBasicEps => 'Basic EPS';

  @override
  String get coreStatementTotalAssets => 'Total assets';

  @override
  String get coreStatementTotalCurrentAssets => 'Total current assets';

  @override
  String get coreStatementTotalNonCurrentAssets => 'Total non-current assets';

  @override
  String get coreStatementCash => 'Cash and cash equivalents';

  @override
  String get coreStatementAccountsReceivable => 'Accounts receivable';

  @override
  String get coreStatementTotalDebt => 'Total liabilities';

  @override
  String get coreStatementTotalEquity => 'Total shareholders\' equity';

  @override
  String get coreStatementOperatingCashFlow =>
      'Net cash flow from operating activities';

  @override
  String get coreStatementInvestingCashFlow =>
      'Net cash flow from investing activities';

  @override
  String get coreStatementFinancingCashFlow =>
      'Net cash flow from financing activities';

  @override
  String get coreStatementPayFixedAssets =>
      'Payments for fixed assets and other assets';

  @override
  String get coreStatementPayDividends =>
      'Payments for dividends and other distributions';

  @override
  String get coreStatementCashNetIncrease =>
      'Net increase in cash and cash equivalents';

  @override
  String get coreFundPeriod1Week => '1W';

  @override
  String get coreFundPeriod1Month => '1M';

  @override
  String get coreFundPeriod3Months => '3M';

  @override
  String get coreFundPeriod6Months => '6M';

  @override
  String get coreFundPeriod1Year => '1Y';

  @override
  String get coreFundPeriod2Years => '2Y';

  @override
  String get coreFundPeriod3Years => '3Y';

  @override
  String get coreFundPeriod5Years => '5Y';

  @override
  String get coreFundPeriodYtd => 'YTD';

  @override
  String get coreFundPeriodSinceInception => 'Since inception';

  @override
  String get coreHolderScopeMerged => 'Combined share classes';

  @override
  String get coreHolderScopeSeparate => 'Separate share classes';

  @override
  String get coreHolderScopeDisclosure => 'Disclosure scope';

  @override
  String get coreFundOfferingActive => 'Open for subscription';

  @override
  String get coreFundOfferingUpcoming => 'Upcoming offering';

  @override
  String get coreFundIncome => 'Income';

  @override
  String get coreFundIncomeTotal => 'Total income';

  @override
  String get coreFundIncomeInvestment => 'Investment income';

  @override
  String get coreFundIncomeStockInvestment => 'Income from stock investments';

  @override
  String get coreFundIncomeBondInvestment => 'Income from bond investments';

  @override
  String get coreFundIncomeFundInvestment => 'Income from fund investments';

  @override
  String get coreFundIncomeDividend => 'Dividend income';

  @override
  String get coreFundIncomeInterest => 'Interest income';

  @override
  String get coreFundIncomeFairValue => 'Gains from changes in fair value';

  @override
  String get coreFundIncomeExchange => 'Exchange gains';

  @override
  String get coreFundIncomeOther => 'Other income';

  @override
  String get coreFundIncomeFee => 'Expenses';

  @override
  String get coreFundIncomeTotalFee => 'Total expenses';

  @override
  String get coreFundIncomeManagerReward => 'Manager remuneration';

  @override
  String get coreFundIncomeCustodianFee => 'Custodian fees';

  @override
  String get coreFundIncomeTransactionCost => 'Transaction costs';

  @override
  String get coreFundIncomeTaxSurcharge => 'Taxes and surcharges';

  @override
  String get coreFundIncomeProfitTotal => 'Total profit';

  @override
  String get coreFundIncomeNetProfit => 'Net profit';

  @override
  String get coreFundBalanceTotalAssets => 'Total assets';

  @override
  String get coreFundBalanceBankDeposit => 'Bank deposits';

  @override
  String get coreFundBalanceFundInvestment => 'Fund investments';

  @override
  String get coreFundBalanceStockInvestment => 'Stock investments';

  @override
  String get coreFundBalanceBondInvestment => 'Bond investments';

  @override
  String get coreFundBalanceTransactionalFinancialAssets =>
      'Financial assets held for trading';

  @override
  String get coreFundBalanceOtherAssets => 'Other assets';

  @override
  String get coreFundBalanceTotalLiability => 'Total liabilities';

  @override
  String get coreFundBalanceOtherLiability => 'Other liabilities';

  @override
  String get coreFundBalanceOwnerTotalEquity => 'Total owners\' equity';

  @override
  String get coreFundBalanceUndistributedProfit => 'Undistributed profit';

  @override
  String get coreFundBalanceLiabilityAndOwnerEquity =>
      'Total liabilities and owners\' equity';

  @override
  String get coreQdiiQuotaNazhi100 => 'Nasdaq 100';

  @override
  String get coreQdiiQuotaMeigukeji => 'US tech';

  @override
  String get coreQdiiQuotaBiaopu => 'S&P 500';

  @override
  String get coreQdiiQuotaYatai => 'Asia-Pacific';

  @override
  String get coreQdiiQuotaOuzhou => 'Europe';

  @override
  String get coreQdiiQuotaUncategorized => 'Uncategorized';

  @override
  String get coreQdiiTabHot => 'Popular';

  @override
  String get coreQdiiTabUs => 'US';

  @override
  String get coreIndexTypeIndustry => 'Industry';

  @override
  String get coreIndexTypeRegion => 'Region';

  @override
  String get coreIndexTypeConcept => 'Concept';

  @override
  String get coreIndexTypeIndex => 'Index';

  @override
  String get coreIndexTypeBoard => 'Sector';

  @override
  String get coreAssetTypeAStock => 'A-share';

  @override
  String get coreAssetTypeIndex => 'Index';

  @override
  String get coreAssetTypeFund => 'Fund';

  @override
  String get coreAssetTypeBond => 'Bond';

  @override
  String get coreAssetTypeFutures => 'Futures';

  @override
  String get coreAssetTypeOption => 'Option';

  @override
  String get coreAssetTypeForex => 'Forex';

  @override
  String get coreAssetTypeOther => 'Other';

  @override
  String get coreAssetTypeOtcFund => 'OTC fund';

  @override
  String get coreAssetTypeCommodityIndex => 'Commodity index';

  @override
  String get coreKlineIntervalDay => 'Daily';

  @override
  String get coreKlineIntervalWeek => 'Weekly';

  @override
  String get coreKlineIntervalMonth => 'Monthly';

  @override
  String get coreKlineRange1Month => '1M';

  @override
  String get coreKlineRange3Months => '3M';

  @override
  String get coreKlineRange6Months => '6M';

  @override
  String get coreKlineRange1Year => '1Y';

  @override
  String get coreKlineRange3Years => '3Y';

  @override
  String get coreKlineRange5Years => '5Y';

  @override
  String get coreKlineRange10Years => '10Y';

  @override
  String get coreAdjustNone => 'Unadjusted';

  @override
  String get coreAdjustForward => 'Forward-adjusted';

  @override
  String get coreAdjustBackward => 'Backward-adjusted';

  @override
  String get coreBoardLevelFirst => 'First board';

  @override
  String get coreBoardLevelTwo => 'Second board';

  @override
  String get coreBoardLevelThree => 'Third board';

  @override
  String get coreBoardLevelFour => 'Fourth board';

  @override
  String get coreBoardLevelFivePlus => 'Fifth board+';

  @override
  String get coreHotListPeriodDay => 'Daily ranking';

  @override
  String get coreHotListPeriodHour => 'Hourly ranking';

  @override
  String get coreAbnMonitorCurrent => 'Current';

  @override
  String get coreAbnMonitorHistory => 'History';

  @override
  String coreBacktestRuleRange(
    String name,
    String min,
    String minOp,
    String maxOp,
    String max,
  ) {
    return '$name: $min $minOp value $maxOp $max';
  }

  @override
  String coreBacktestRuleMin(String name, String op, String min) {
    return '$name: value $op $min';
  }

  @override
  String coreBacktestRuleMax(String name, String op, String max) {
    return '$name: value $op $max';
  }

  @override
  String coreBacktestRuleAny(String name) {
    return '$name: any value';
  }

  @override
  String sharedShareStockHeader(String name, String code) {
    return 'Stock | $name ($code)';
  }

  @override
  String sharedShareIndexHeader(String name, String code) {
    return 'Index | $name ($code)';
  }

  @override
  String sharedShareFundHeader(String name, String code) {
    return 'Fund | $name ($code)';
  }

  @override
  String get sharedShareLatestUnavailable => 'Latest --';

  @override
  String sharedShareLatestQuote(String price, String change, String pct) {
    return 'Latest $price  $change  $pct';
  }

  @override
  String sharedShareDataTime(String time) {
    return 'Data time $time';
  }

  @override
  String get sharedShareSourceFenmark => 'Source: Fenmark';

  @override
  String sharedShareUnitNav(String nav) {
    return 'Unit NAV $nav';
  }

  @override
  String sharedShareNavDate(String date) {
    return 'NAV date $date';
  }

  @override
  String sharedShareNavDateStale(String date) {
    return 'NAV date $date (over 3 months old; for reference only)';
  }

  @override
  String get sharedShareOtcNoRealtime =>
      'No real-time quotes for off-exchange funds';

  @override
  String get sharedShareDataUnavailable => 'Data unavailable';

  @override
  String get sharedShareDefaultLabel => 'Summary';

  @override
  String get sharedShareTitle => 'Share';

  @override
  String sharedShareCopyLabel(String label) {
    return 'Copy $label';
  }

  @override
  String get sharedSaveScreenshot => 'Save screenshot...';

  @override
  String sharedShareCopiedNotice(String label) {
    return 'Copied $label. Paste it to share.';
  }

  @override
  String get sharedScreenshotSaveFailed =>
      'Could not save screenshot. Please try again.';

  @override
  String sharedScreenshotSavedTo(String location) {
    return 'Screenshot saved to $location';
  }

  @override
  String get sharedGroupNameHint => 'Group name';

  @override
  String get sharedCheckApiKey => 'Check API Key';

  @override
  String get sharedClear => 'Clear';

  @override
  String get sharedTapToLoad => 'Tap to load';

  @override
  String get sharedThrottleWebBlocked =>
      'Network throttling is on, so the page was not loaded. Turn it off in Settings → Network throttling.';

  @override
  String get sharedAccentBlue => 'Finance Blue';

  @override
  String get sharedAccentTeal => 'Deep Teal';

  @override
  String get sharedAccentViolet => 'Violet';

  @override
  String get sharedAccentAmber => 'Warm Gold';

  @override
  String get sharedAccentSlate => 'Graphite';

  @override
  String get sharedAccentRose => 'Rose';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Fenmark';

  @override
  String get onboardingWelcomeSubtitle =>
      'A-share quotes · Watchlists · Candlestick charts, with data from the Hithink Finance Data API';

  @override
  String get onboardingStep1Title =>
      'Sign up for the Hithink Finance Data Platform';

  @override
  String onboardingStep1Description(String url) {
    return 'Open $url, then sign up and log in with your phone number.';
  }

  @override
  String get onboardingStep2Title => 'Create an app and get an API Key';

  @override
  String get onboardingStep2Description =>
      'Create an app in the console, then open the API Key page and copy the full X-api-key value.';

  @override
  String get onboardingStep3Title => 'Paste it below and verify';

  @override
  String get onboardingStep3Description =>
      'The key is stored only in encrypted storage on this device and is never sent to any third-party server.';

  @override
  String get onboardingCopyApplyUrl => 'Copy signup URL';

  @override
  String get onboardingKeyEmptyError =>
      'Paste the API Key you copied from the console.';

  @override
  String get onboardingKeyIncompleteError =>
      'The API Key is incomplete (at least 8 characters). Go back to the console and copy the full value.';

  @override
  String get onboardingApplyUrlCopied => 'Signup URL copied';

  @override
  String get onboardingKeyHint => 'Paste your X-api-key';

  @override
  String get onboardingVerifyButton => 'Verify and continue';

  @override
  String get onboardingFooterNote =>
      'If the server returns a non-zero status code, a message is shown; a key that fails verification is cleared automatically and never kept.';

  @override
  String get stockQuoteLoadingRetry =>
      'Quotes are still loading. Please try again shortly.';

  @override
  String get stockShareLabel => 'Quote Summary';

  @override
  String get stockShare => 'Share';

  @override
  String get stockTabQuote => 'Quote';

  @override
  String get stockTabNews => 'News';

  @override
  String get stockTabFundamentals => 'Fundamentals';

  @override
  String get stockInstrumentNameMissing =>
      'No matching name found. The code may be incorrect, or the search API is temporarily unavailable.';

  @override
  String get stockNewsNoticeDisclaimer =>
      'Notices and news come from public APIs; interpretations are for reference only.';

  @override
  String get stockValuationUnavailable =>
      'Valuation data is temporarily unavailable. Pull down to refresh later.';

  @override
  String get stockFundamentalsDisclaimer =>
      'Overview and financial data come from public APIs; missing items show \"--\" and do not mean zero.';

  @override
  String get stockAShareFallback => 'A-Share';

  @override
  String get stockProfileTitle => 'Company Overview';

  @override
  String get stockFieldName => 'Name';

  @override
  String get stockFieldCode => 'Code';

  @override
  String get stockFieldExchange => 'Exchange';

  @override
  String get stockFieldType => 'Type';

  @override
  String get stockFieldCurrency => 'Currency';

  @override
  String get stockFieldListDate => 'Listing Date';

  @override
  String get stockIndexClosedNote =>
      'Market closed · Index quotes reflect the latest trading day close';

  @override
  String get stockIndexDelayedNote =>
      'Latest trading day close · Index quotes may be delayed by 1 trading day';

  @override
  String get stockOrderBookTitle => 'Order Book';

  @override
  String get stockOpen => 'Open';

  @override
  String get stockHigh => 'High';

  @override
  String get stockLow => 'Low';

  @override
  String get stockPrevClose => 'Prev Close';

  @override
  String get stockVolume => 'Volume';

  @override
  String get stockTurnover => 'Turnover';

  @override
  String get stockSectorLinksTitle => 'Related Sectors';

  @override
  String get stockSectorLinksNote =>
      'Tap to view the corresponding index; data from the THS index constituents API.';

  @override
  String get stockValuationTitle => 'Valuation';

  @override
  String get stockPeTtm => 'P/E (TTM)';

  @override
  String get stockPeMrq => 'P/E (MRQ)';

  @override
  String get stockPbMrq => 'P/B (MRQ)';

  @override
  String get stockPsTtm => 'P/S (TTM)';

  @override
  String get stockPcfTtm => 'P/CF (TTM)';

  @override
  String get stockConstituentsTitle => 'Constituents';

  @override
  String get stockConstituentsLoading => 'Loading constituents…';

  @override
  String get stockConstituentsLoadFailed =>
      'Could not load constituents. Please try again later.';

  @override
  String stockConstituentsSummary(int count) {
    return '$count constituents. Tap to view and search.';
  }

  @override
  String get stockFinancialsTitle => 'Financial Metrics';

  @override
  String stockFinancialsTitleWithReport(String report) {
    return 'Financial Metrics · $report';
  }

  @override
  String get stockFinancialsFullReport => 'View Full Reports';

  @override
  String get stockFinGroupGrowth => 'Growth';

  @override
  String get stockFinGroupProfitability => 'Profitability';

  @override
  String get stockFinGroupSolvency => 'Solvency';

  @override
  String get stockFinGroupOperation => 'Operating Efficiency';

  @override
  String get stockFinGroupCashFlow => 'Cash Flow';

  @override
  String get stockFinRevenueYoy => 'Revenue YoY';

  @override
  String get stockFinOperatingProfitYoy => 'Operating Profit YoY';

  @override
  String get stockFinTotalAssetsGrowth => 'Total Assets Growth';

  @override
  String get stockFinParentNetProfitYoy =>
      'Net Profit Attributable to Parent YoY';

  @override
  String get stockFinTotalAssetsNetMargin => 'Return on Total Assets';

  @override
  String get stockFinDeductedWeightedRoe => 'Deducted Weighted ROE';

  @override
  String get stockFinGrossMargin => 'Gross Margin';

  @override
  String get stockFinNetMargin => 'Net Margin';

  @override
  String get stockFinWeightedRoe => 'Weighted ROE';

  @override
  String get stockFinCurrentRatio => 'Current Ratio';

  @override
  String get stockFinCashRatio => 'Cash Ratio';

  @override
  String get stockFinQuickRatio => 'Quick Ratio';

  @override
  String get stockFinInterestCoverage => 'Interest Coverage';

  @override
  String get stockFinDebtRatio => 'Debt-to-Assets Ratio';

  @override
  String get stockFinTotalAssetsTurnover => 'Total Assets Turnover';

  @override
  String get stockFinInventoryTurnover => 'Inventory Turnover';

  @override
  String get stockFinLongTermDebtEquity => 'Long-Term Debt-to-Equity';

  @override
  String get stockFinCurrentAssetsTurnover => 'Current Assets Turnover';

  @override
  String get stockFinReceivablesTurnover => 'Receivables Turnover';

  @override
  String get stockFinNetProfitCashContent => 'Net Profit Cash Content';

  @override
  String get stockFinCashOperatingIndex => 'Cash Operating Index';

  @override
  String get stockFinOcfToRevenue => 'Operating Cash Flow / Revenue';

  @override
  String get stockFinCashMeetsInvestment => 'Cash-to-Investment Ratio';

  @override
  String get stockKlineChartTitle => 'K-line Chart';

  @override
  String stockKlineBarCount(int count) {
    return '$count bars';
  }

  @override
  String get stockKlineFullscreenTooltip => 'Full-Screen Analysis';

  @override
  String get stockKlinePeriodRange => 'Range';

  @override
  String get stockKlineViewMode => 'Chart Type';

  @override
  String get stockKlineIndicator => 'Indicators';

  @override
  String get stockPleaseRetryLater => 'Please try again later';

  @override
  String get stockKlineLoadFailed => 'Failed to load K-line';

  @override
  String get stockKlineNoData => 'No K-line data';

  @override
  String stockKlineNoDataInRange(String range) {
    return 'No quotes available in $range';
  }

  @override
  String get stockKlineViewCandle => 'Candlestick';

  @override
  String get stockKlineViewCompare => 'Trend';

  @override
  String get stockKlineFreeZoom => 'Free Zoom';

  @override
  String get stockKlineAdjust => 'Adjustment';

  @override
  String get stockKlineInterval => 'Interval';

  @override
  String get stockKlineRange => 'Range';

  @override
  String get stockKlineRangeShort => 'Range';

  @override
  String get stockKlineSubchart => 'Subchart';

  @override
  String get stockKlineMovingAverage => 'Moving Averages';

  @override
  String get stockKlineMacd => 'MACD';

  @override
  String get stockKlineCurrentOptionHint =>
      'The current selection is highlighted';

  @override
  String get stockExitFullscreen => 'Exit Full Screen';

  @override
  String get stockKlineConfigTitle => 'Settings';

  @override
  String get stockCompareBenchmark => 'Benchmarks';

  @override
  String get stockCompareBenchmarkTitle => 'Benchmark Indices';

  @override
  String stockCompareBenchmarkSubtitle(int max) {
    return 'Select up to $max; with none selected, only the stock trend is shown. Your selection is saved globally.';
  }

  @override
  String get stockCompareBenchmarkLimit =>
      'Limit reached. Remove one before adding another.';

  @override
  String get stockClear => 'Clear';

  @override
  String get stockSaving => 'Saving…';

  @override
  String get stockBenchmarkSaveFailed => 'Failed to save. Please try again.';

  @override
  String get stockCompareLoadFailed => 'Failed to load benchmark indices';

  @override
  String get stockCompareRetryHint =>
      'Switch back to a single chart or try again later';

  @override
  String get stockCompareNoData => 'No comparison data';

  @override
  String get stockCompareNoDataMessage => 'No quotes available in this window';

  @override
  String stockCompareMoreCount(int count) {
    return '+$count more';
  }

  @override
  String get stockCollapse => 'Collapse';

  @override
  String stockCompareSemantics(int lines, int visible) {
    return 'Comparison chart, $lines series, $visible visible bars';
  }

  @override
  String get stockBenchmarkCsi300 => 'CSI 300';

  @override
  String get stockBenchmarkSseComposite => 'SSE Composite';

  @override
  String get stockBenchmarkSzseComponent => 'SZSE Component';

  @override
  String get stockBenchmarkChiNext => 'ChiNext';

  @override
  String get stockBenchmarkStar50 => 'STAR 50';

  @override
  String get stockBenchmarkCsi500 => 'CSI 500';

  @override
  String get stockBenchmarkCsi1000 => 'CSI 1000';

  @override
  String get stockBenchmarkSse50 => 'SSE 50';

  @override
  String stockAdjustDividendPerShare(String price) {
    return 'Dividend CNY $price/share';
  }

  @override
  String stockAdjustBonusPerShare(String price) {
    return 'Bonus shares $price/share';
  }

  @override
  String get stockAdjustEventLabel => 'Ex-rights/ex-dividend';

  @override
  String get stockListSeparator => ', ';

  @override
  String get stockSemicolonSeparator => '; ';

  @override
  String stockTooltipChange(String pct) {
    return '  Change $pct';
  }

  @override
  String stockTooltipVolume(String volume) {
    return '  Vol $volume';
  }

  @override
  String stockTooltipAmount(String amount) {
    return '  Amt $amount';
  }

  @override
  String stockTooltipAdjustEvents(String text) {
    return '\nEx-rights/ex-dividend: $text';
  }

  @override
  String stockTooltipOhlc(String open, String high, String low, String close) {
    return 'O $open  H $high\nL $low  C $close\n';
  }

  @override
  String get stockKlineSemanticsEmpty => 'K-line chart, no data';

  @override
  String stockKlineSemantics(int count, String close) {
    return 'K-line chart, $count bars, latest close $close';
  }

  @override
  String stockKlineSemanticsEvents(String base, int count) {
    return '$base, including $count ex-rights/ex-dividend dates';
  }

  @override
  String stockKlineSemanticsIndicators(
    String base,
    String overlay,
    String panes,
  ) {
    return '$base; main $overlay; sub charts $panes';
  }

  @override
  String get stockKlineExMarker => 'Ex';

  @override
  String get stockStatRangeChange => 'Range Change';

  @override
  String get stockStatAmplitude => 'Amplitude';

  @override
  String get stockStatBarCount => 'Bars';

  @override
  String stockWeeklyOverviewSemantics(int count) {
    return 'Weekly overview, $count weeks; tap or drag to position the main chart window';
  }

  @override
  String get stockIndicatorMaInteger => 'MA periods must be whole numbers';

  @override
  String get stockIndicatorMaDuplicate => 'MA periods must be unique';

  @override
  String get stockIndicatorMaRequired => 'Keep at least one MA period';

  @override
  String get stockIndicatorMacdInteger =>
      'MACD parameters must be whole numbers';

  @override
  String get stockIndicatorRangeInvalid =>
      'Ranges: MA 2–250; MACD fast 2–100, slow must be greater than fast and ≤200, signal 1–100';

  @override
  String get stockSaveFailed => 'Failed to save. Please try again.';

  @override
  String get stockIndicatorSheetTitle => 'Indicator Settings';

  @override
  String get stockIndicatorSheetSubtitle =>
      'Applies globally: shared by the detail page and full-screen chart after saving. Empty MA slots are hidden.';

  @override
  String get stockIndicatorMaLabel => 'MA Periods';

  @override
  String get stockIndicatorMacdLabel => 'MACD Parameters';

  @override
  String get stockIndicatorMacdFast => 'Fast';

  @override
  String get stockIndicatorMacdSlow => 'Slow';

  @override
  String get stockIndicatorMacdSignal => 'Signal';

  @override
  String get stockIndicatorRestoreDefaults => 'Restore Defaults';

  @override
  String get stockIndicatorMainOverlay => 'Main indicator';

  @override
  String get stockIndicatorSubPanes => 'Sub charts';

  @override
  String get stockIndicatorAdd => 'Indicators';

  @override
  String get stockIndicatorManageTitle => 'Indicators';

  @override
  String get stockIndicatorNone => 'None';

  @override
  String get stockIndicatorOverlayHint =>
      'Only one main overlay indicator at a time';

  @override
  String get stockIndicatorPanesHint =>
      'Up to 2, ordered from top to bottom as selected';

  @override
  String get stockIndicatorManageSubtitle =>
      'Pick one main indicator and up to two sub charts. Changes apply immediately.';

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
  String get stockIndicatorDescMa =>
      'Simple moving average: the mean price over the selected periods.';

  @override
  String get stockIndicatorDescEma =>
      'Exponential moving average: recent prices carry more weight.';

  @override
  String get stockIndicatorDescBoll =>
      'Bollinger Bands: a moving average as the middle band, with bands a set number of standard deviations away.';

  @override
  String get stockIndicatorDescVol =>
      'Volume: bars show traded volume for each period, optionally overlaid with moving averages.';

  @override
  String get stockIndicatorDescMacd =>
      'Moving average convergence divergence: compares fast DIF with its DEA signal line to gauge momentum.';

  @override
  String get stockIndicatorDescKdj =>
      'Stochastic oscillator: where the close sits within the N-period high-low range, showing overbought or oversold conditions.';

  @override
  String get stockIndicatorDescRsi =>
      'Relative strength index: compares the strength of gains and losses over the selected periods.';

  @override
  String get stockIndicatorDescWr =>
      'Williams %R: where the close sits within the N-period high-low range; lower values are closer to the high.';

  @override
  String get stockIndicatorDescAtr =>
      'Average true range: measures the average size of price swings.';

  @override
  String get stockIndicatorDescObv =>
      'On-balance volume: accumulates volume by the direction of the close, with a moving average to show the trend.';

  @override
  String get stockIndicatorDescDmi =>
      'Directional movement: uses PDI, MDI and ADX to gauge trend direction and strength.';

  @override
  String get stockIndicatorDescCci =>
      'Commodity Channel Index: measures how far prices deviate from their statistical average.';

  @override
  String get stockIndicatorDescBias =>
      'Bias ratio: the percentage gap between the close and its moving average.';

  @override
  String get stockIndicatorDescRoc =>
      'Rate of change: the percentage move from the price a set number of periods earlier, with a moving average.';

  @override
  String get stockIndicatorDescTrix =>
      'Rate of change of a triple-smoothed exponential moving average, showing trends with short-term noise filtered out.';

  @override
  String get stockIndicatorDescPsy =>
      'Psychological line: the share of up days within the selected period.';

  @override
  String stockIndicatorInsufficientBars(int count) {
    return 'Needs at least $count bars';
  }

  @override
  String get stockIndicatorNoValidData => 'No computable data';

  @override
  String get stockIndicatorInvalidRow => 'Invalid parameters, check the range';

  @override
  String get stockIndicatorParamPeriods => 'Periods (comma-separated)';

  @override
  String get stockIndicatorParamN => 'N';

  @override
  String get stockIndicatorParamM => 'M';

  @override
  String get stockIndicatorParamK => 'K smoothing';

  @override
  String get stockIndicatorParamD => 'D smoothing';

  @override
  String get stockIndicatorParamFast => 'Fast';

  @override
  String get stockIndicatorParamSlow => 'Slow';

  @override
  String get stockIndicatorParamSignal => 'Signal';

  @override
  String get stockIndicatorParamPeriod => 'Period';

  @override
  String get stockIndicatorParamMaPeriod => 'MA period';

  @override
  String get stockIndicatorParamMultiplier => 'Std-dev multiplier';

  @override
  String get stockIndicatorParamsHint => 'Separate periods with commas (2–250)';

  @override
  String get stockIndicatorParamsTitle => 'Parameters';

  @override
  String get stockIndicatorPaneLimit =>
      'Up to 2 sub charts can be shown at once';

  @override
  String get stockRecentDataTitle => 'Recent Data';

  @override
  String get stockDailyKlineLoadFailed => 'Failed to load daily K-line';

  @override
  String get stockDailyKlineNoData => 'No daily K-line data';

  @override
  String get stockDailyKlineNoDataMessage =>
      'No historical quotes available for this range';

  @override
  String get stockColDate => 'Date';

  @override
  String get stockColClose => 'Close';

  @override
  String get stockColChange => 'Change';

  @override
  String get stockDailyLoadFailedRetry => 'Failed to load. Tap to retry';

  @override
  String get stockDailyReachedEarliest =>
      'You have reached the earliest daily bar';

  @override
  String get stockDailyPullForEarlier => 'Pull down to load earlier data';

  @override
  String stockAdjustmentEventsTitle(int count) {
    return 'Adjustment Events ($count)';
  }

  @override
  String stockDividendBonusLine(String dividend, String bonus) {
    return 'Dividend/share $dividend · Bonus shares $bonus';
  }

  @override
  String get stockAdjustmentEventsNote =>
      'Ex-rights and ex-dividend data comes from the adjustment factor event feed; rights issue details are not included.';

  @override
  String get stockFinancialStatementsTitle => 'Financial Statements';

  @override
  String get stockFinancialsSourceNote =>
      'Data from the latest 20 reporting periods';

  @override
  String get stockStatementNoDataMessage =>
      'No statement data available for this scope';

  @override
  String get stockStatementMetricCol => 'Metric';

  @override
  String get stockStatementIncome => 'Income Statement';

  @override
  String get stockStatementBalance => 'Balance Sheet';

  @override
  String get stockStatementCashFlow => 'Cash Flow Statement';

  @override
  String get stockInstitutionTitle => 'Institutional Activity';

  @override
  String get stockInstitutionEmpty =>
      'No institutional appearances in the last 60 trading days';

  @override
  String get stockInstitutionFullDetail => 'Full Institutional Details';

  @override
  String stockInstitutionRangeDays(int days) {
    return '${days}D';
  }

  @override
  String get stockInstitutionNetBuy => 'Institutional net buy ';

  @override
  String stockInstitutionRangeStats(
    String buy,
    String sell,
    String buyNum,
    String sellNum,
  ) {
    return 'Buy $buy · Sell $sell · Firms $buyNum / $sellNum';
  }

  @override
  String get stockHotRankTitle => 'THS Hot List';

  @override
  String stockHotRankEmpty(String window) {
    return 'Not on the hot list in the past $window';
  }

  @override
  String get stockHotRankLatest => 'Latest Rank';

  @override
  String stockHotRankRank(int rank) {
    return 'No. $rank';
  }

  @override
  String stockHotRankRange(int best, int worst) {
    return 'Range rank $best–$worst';
  }

  @override
  String stockHotRankTrendNote(String window) {
    return 'Daily rank trend over the past $window; days off the list are not plotted.';
  }

  @override
  String stockHotRankSemantics(int days, int rank) {
    return 'Rank trend, past $days days, latest No. $rank; tap or drag to view a single day rank';
  }

  @override
  String stockHotRankTooltip(String date, int rank) {
    return '$date · No. $rank';
  }

  @override
  String get stockAuctionTitle => 'Call Auction';

  @override
  String get stockAuctionTurnoverAmount => 'Auction Turnover';

  @override
  String get stockAuctionVolumeRatio => 'Volume Ratio';

  @override
  String get stockAuctionUnmatched => 'Unmatched';

  @override
  String get stockAuctionTurnoverRate => 'Auction Turnover Rate';

  @override
  String get stockAuctionYesterdayRatio => 'Yesterday Turnover Ratio';

  @override
  String get stockAnomalyTitle => 'Unusual Activity';

  @override
  String stockAnomalyCount(int count) {
    return '$count items';
  }

  @override
  String get stockNoticesTitle => 'Notices';

  @override
  String get stockNoticesLoadFailed =>
      'Failed to load notices. Please try again later.';

  @override
  String get stockNoticesReload => 'Reload';

  @override
  String get stockNoticesEmpty => 'No notices';

  @override
  String get stockNoticesRead => 'Read';

  @override
  String get stockNoticesLoading => 'Loading notices…';

  @override
  String get stockNoticesEmptyFilterHint => 'Try another category';

  @override
  String get newsTitle => 'News';

  @override
  String get newsTabFlash => 'Flash';

  @override
  String get newsTabHot => 'Hot Topics';

  @override
  String get newsLoading => 'Loading news…';

  @override
  String get newsEmptyTitle => 'No news yet';

  @override
  String get newsEmptyMessage => 'Pull to refresh or check back later.';

  @override
  String get newsNoFavoritesTitle => 'No bookmarks yet';

  @override
  String get newsNoFavoritesMessage =>
      'Tap the bookmark icon on a news card to save it here.';

  @override
  String get newsLoadMoreFailed => 'Failed to load more';

  @override
  String get newsNoMore => 'No more news';

  @override
  String get newsPinned => 'Pinned';

  @override
  String get newsImportant => 'Important';

  @override
  String get newsRead => 'Read';

  @override
  String get newsFavorite => 'Bookmark';

  @override
  String get newsUnfavorite => 'Remove bookmark';

  @override
  String get newsFlashEmptyTitle => 'No flash news yet';

  @override
  String get newsFlashEmptyMessage => 'Pull to refresh to try again.';

  @override
  String get newsFlashTagAShare => 'A-shares';

  @override
  String get newsFlashTagHk => 'HK stocks';

  @override
  String get newsFlashTagUs => 'US stocks';

  @override
  String get newsFlashTagFutures => 'Futures';

  @override
  String get newsFlashTagAnomaly => 'Unusual moves';

  @override
  String get newsFlashTagNotice => 'Announcements';

  @override
  String get newsImportantOnly => 'Important only';

  @override
  String get newsFavoritesOnly => 'Favorites only';

  @override
  String get newsDetailTitle => 'News details';

  @override
  String get newsDetailTopicUnavailable =>
      'This is a special topic page (DEEP_TOPIC); the full text is not available from the API.';

  @override
  String get newsDetailLegacyUnavailable =>
      'This is a legacy page (numeric ID); the full-text API does not support it.';

  @override
  String get newsDetailLoading => 'Loading full text…';

  @override
  String newsDetailApiFailed(int code, String message) {
    return 'Full-text request failed: code=$code, $message';
  }

  @override
  String newsDetailLoadFailed(String detail) {
    return 'Failed to load full text: $detail';
  }

  @override
  String get newsShare => 'Share';

  @override
  String get newsOpenInBrowser => 'Open in browser';

  @override
  String get newsCopyOriginalLink => 'Copy original link';

  @override
  String get newsDetailDisclaimer =>
      'This content is provided by a third party and is for reference only. It is not investment advice.';

  @override
  String get newsEmptyBody => 'The API returned an empty article body.';

  @override
  String get newsSummaryOnly =>
      'The above is a summary. View the original for the full text.';

  @override
  String get newsReadOriginalInApp => 'Read original in app';

  @override
  String get newsOpenOriginalInBrowser => 'Open original in browser';

  @override
  String get newsCopyLink => 'Copy link';

  @override
  String get newsReload => 'Reload';

  @override
  String newsInvalidLink(String url) {
    return 'Invalid link: $url';
  }

  @override
  String get newsNoBrowser => 'No app found to open the browser.';

  @override
  String newsOpenFailed(String error) {
    return 'Failed to open: $error';
  }

  @override
  String get newsLinkCopied => 'Original link copied';

  @override
  String get newsShareSummaryLabel => 'News summary';

  @override
  String get newsStockNews => 'Stock news';

  @override
  String newsStockPageTitle(String name) {
    return '$name — Stock News';
  }

  @override
  String get newsStockLoading => 'Loading stock news…';

  @override
  String get newsStockEmptyTitle => 'No news yet';

  @override
  String get newsStockEmptyMessage => 'Check back later.';

  @override
  String get newsReadFullText => 'Read full text ›';

  @override
  String get newsCollapse => 'Collapse';

  @override
  String get newsExpand => 'Expand';

  @override
  String get newsNoticeTitle => 'Announcement analysis';

  @override
  String newsNoticeSeq(String seq) {
    return 'No. $seq';
  }

  @override
  String get newsNoticeKeyPoints => 'Key points';

  @override
  String get newsNoticeFindings => 'Findings';

  @override
  String get newsNoticeSummary => 'Summary';

  @override
  String get newsNoticeEmpty => 'This announcement has no analysis to display.';

  @override
  String get newsOriginalPage => 'Original';

  @override
  String get newsWebLoadFailed =>
      'Page failed to load. Check your network or try the link again.';

  @override
  String get watchTitle => 'Watchlist';

  @override
  String get watchCloseSearch => 'Close search';

  @override
  String get watchSearch => 'Search watchlist';

  @override
  String get watchDoneSorting => 'Done sorting';

  @override
  String get watchReorderGroups => 'Reorder groups';

  @override
  String get watchSearchHint => 'Search name or code';

  @override
  String get watchSelectTitle => 'Select a thscode to view details';

  @override
  String get watchSelectMessage =>
      'Tap a stock, index, or fund in the left watchlist to view its details here.';

  @override
  String get watchRefreshFailed => 'Refresh failed. Showing previous data.';

  @override
  String get watchEmptyTitle => 'No watchlist items yet';

  @override
  String get watchEmptyMessage =>
      'Search a thscode and tap \"Add to Watchlist\" to track quotes here.';

  @override
  String get watchGoSearch => 'Search thscode';

  @override
  String get watchPinFixed =>
      'Pinned items stay at the top and cannot be dragged into the unpinned section.';

  @override
  String get watchOrderSaveFailed =>
      'Failed to save the order. Please try again.';

  @override
  String get watchNoMatchTitle => 'No matching watchlist items';

  @override
  String get watchNoMatchMessage => 'Try a different name or code.';

  @override
  String watchMatchCount(int matched, int total) {
    return '$matched of $total matched';
  }

  @override
  String watchTotalCount(int total) {
    return '$total items in total';
  }

  @override
  String get watchStaleQuotes =>
      'Some quotes may be out of date. Pull to refresh.';

  @override
  String get watchGroupEmpty => 'No items in this group yet';

  @override
  String watchItemCount(int count) {
    return '$count items';
  }

  @override
  String get watchGroupSortHint =>
      'Drag the handle on the right to reorder groups, then tap Done at the top right.';

  @override
  String get watchGroupOrderSaveFailed =>
      'Failed to save the group order. Please try again.';

  @override
  String watchGroupItemCount(int count) {
    return '$count watchlist items';
  }

  @override
  String get watchLatestNav => 'Latest NAV';

  @override
  String get watchUnpin => 'Unpin';

  @override
  String get watchPin => 'Pin';

  @override
  String get watchPinSaveFailed => 'Failed to save the pin. Please try again.';

  @override
  String get watchRemoveTitle => 'Remove from Watchlist';

  @override
  String watchRemoveConfirm(String name) {
    return 'Remove \"$name\" from this group?';
  }

  @override
  String get watchRemove => 'Remove';

  @override
  String watchRemoved(String name) {
    return 'Removed from Watchlist: $name';
  }

  @override
  String get watchUndo => 'Undo';

  @override
  String get watchUndoFailed => 'Undo failed. Please try again later.';

  @override
  String get watchDeleteFailed => 'Failed to delete. Please try again later.';

  @override
  String get watchManageGroups => 'Manage groups';

  @override
  String get watchNewGroup => 'New group';

  @override
  String get watchSortGroups => 'Sort groups';

  @override
  String watchRenameNamed(String name) {
    return 'Rename \"$name\"';
  }

  @override
  String watchDeleteNamed(String name) {
    return 'Delete \"$name\"';
  }

  @override
  String get watchRename => 'Rename';

  @override
  String get watchDeleteGroup => 'Delete group';

  @override
  String get watchActionFailed => 'Action failed. Please try again.';

  @override
  String get watchNeedTwoGroups => 'You need at least two groups to sort.';

  @override
  String watchNewNamedGroup(String category) {
    return 'New $category group';
  }

  @override
  String get watchNameHintIndex => 'e.g. broad-based, sector indices';

  @override
  String get watchNameHintFund => 'e.g. ETFs, active funds';

  @override
  String get watchNameHintStock => 'e.g. tech, dividend, watch position';

  @override
  String get watchCreateGroupFailed =>
      'Failed to create the group. Please try again.';

  @override
  String get watchCategoryStock => 'A-shares';

  @override
  String get watchCategoryIndex => 'Index';

  @override
  String get watchCategoryFund => 'Fund';

  @override
  String get watchPickCategory => 'Choose a group category';

  @override
  String get watchCategoryStockDesc => 'A-share stocks';

  @override
  String get watchCategoryIndexDesc => 'Market / sector indices';

  @override
  String get watchCategoryFundDesc => 'Exchange-traded / OTC funds';

  @override
  String get watchRenameGroup => 'Rename group';

  @override
  String get watchRenameFailed =>
      'Failed to rename the group. Please try again.';

  @override
  String watchDeleteConfirmTitle(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get watchDeleteEmptyGroup => 'This group has no watchlist items.';

  @override
  String watchDeleteGroupMessage(int count) {
    return 'The $count watchlist items in this group will also be deleted. Cached quotes are not affected.';
  }

  @override
  String get watchDeleteGroupFailed =>
      'Failed to delete the group. Please try again.';

  @override
  String get watchGroupNameHint => 'Group name';

  @override
  String get watchAssetStock => 'A-shares';

  @override
  String get watchAssetBond => 'Bonds';

  @override
  String get watchAssetFutures => 'Futures';

  @override
  String get watchAssetOption => 'Options';

  @override
  String get watchAssetForex => 'Forex';

  @override
  String get watchAssetUnknown => 'Other';

  @override
  String get watchAdd => 'Add to Watchlist';

  @override
  String get watchAdded => 'In Watchlist';

  @override
  String watchNoGroupAutoCreate(String category) {
    return 'No \"$category\" group yet. One will be created and added automatically.';
  }

  @override
  String watchCreateCategoryGroup(String category) {
    return 'Create \"$category\" group and add';
  }

  @override
  String watchAddToCategoryGroup(String category) {
    return 'Add to \"$category\" group';
  }

  @override
  String get watchNewGroupEllipsis => 'New group…';

  @override
  String get watchRemovedToast => 'Removed from Watchlist';

  @override
  String get watchAddedToast => 'Added to Watchlist';

  @override
  String get watchOperationFailed => 'Action failed. Please try again later.';

  @override
  String get watchAnomalyTitle => 'Anomaly analysis';

  @override
  String get watchEnterStockDetail => 'View stock details';

  @override
  String get searchHint => 'Code / name, e.g. 600519, Moutai';

  @override
  String get searchLoading => 'Searching…';

  @override
  String searchNoResultTitle(String query) {
    return 'No thscode matches \"$query\"';
  }

  @override
  String get searchNoResultFiltered =>
      'No results under the current exchange / type filters. Clear the filters or try another keyword.';

  @override
  String get searchNoResultHint =>
      'Try another keyword, or check whether the code includes an exchange suffix (e.g. 600519.SH).';

  @override
  String get searchClearFilters => 'Clear filters';

  @override
  String get searchTryHot => 'Try these popular thscodes';

  @override
  String get searchHotTitle => 'Popular thscodes';

  @override
  String get searchStartTitle => 'Enter a code or name to start searching';

  @override
  String get searchStartMessage =>
      'Supports A-shares, indices, funds, futures, and more, e.g. 600519.SH, CSI 300.';

  @override
  String get searchRecent => 'Recent searches';

  @override
  String get searchClear => 'Clear';

  @override
  String get searchExchangeSh => 'SSE';

  @override
  String get searchExchangeSz => 'SZSE';

  @override
  String get searchExchangeBj => 'BSE';

  @override
  String get searchFilterExchange => 'Exchange';

  @override
  String get searchFilterType => 'Type';

  @override
  String get searchTypeAShare => 'A-shares';

  @override
  String get searchTypeIndex => 'Index';

  @override
  String get searchTypeEtf => 'ETF';

  @override
  String get searchTypeLof => 'LOF';

  @override
  String get searchTypeOtcFund => 'OTC funds';

  @override
  String get searchTypeReits => 'REITs';

  @override
  String get searchTypeFutures => 'Futures';

  @override
  String get searchTypeCommodityIndex => 'Commodity indices';

  @override
  String get searchTypeOptions => 'Options';

  @override
  String get searchTypeForex => 'Forex';

  @override
  String get searchNoDetailPage => 'No detail page';

  @override
  String get marketCompareTitle => 'Batch Compare';

  @override
  String get marketCompareCategoryStock => 'A-share';

  @override
  String get marketCompareCategoryIndex => 'Index';

  @override
  String get marketCompareCategoryFund => 'On-exchange fund';

  @override
  String get marketRange1Month => '1M';

  @override
  String get marketRange3Months => '3M';

  @override
  String get marketRange1Year => '1Y';

  @override
  String get marketRange3Years => '3Y';

  @override
  String get marketRange5Years => '5Y';

  @override
  String get marketRange10Years => '10Y';

  @override
  String get marketRange30Days => '30D';

  @override
  String get marketRangeCustom => 'Custom';

  @override
  String marketCompareRangeHelp(String market, int years) {
    return 'Select $market comparison range (up to $years years)';
  }

  @override
  String get marketIntervalDay => 'Daily';

  @override
  String get marketIntervalWeek => 'Weekly';

  @override
  String get marketIntervalMonth => 'Monthly';

  @override
  String marketCompareNoSelection(String market) {
    return 'No $market thscode selected';
  }

  @override
  String marketCompareExpandAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get marketCompareCollapse => 'Show less';

  @override
  String marketCompareFull(int max) {
    return 'Limit reached ($max)';
  }

  @override
  String marketCompareAddThscode(String market) {
    return 'Add $market thscode';
  }

  @override
  String marketCompareEmptyHint(int min, int max, String market) {
    return 'Search or pick from your watchlist to add $min–$max $market thscode to compare their trends.';
  }

  @override
  String get marketCompareAtLeastTwo => 'Select at least 2 thscode';

  @override
  String marketCompareAddMore(int count, String market) {
    return 'Add $count more $market thscode to start comparing.';
  }

  @override
  String get marketCompareAddThscodeShort => 'Add thscode';

  @override
  String get marketCompareInsufficientTitle => 'Not enough data';

  @override
  String marketCompareInsufficientMessage(String interval) {
    return 'At least two instruments with valid $interval data are needed in this range. Try another range, interval, or thscode.';
  }

  @override
  String marketCompareMissing(String names) {
    return 'No price data in the selected range for: $names';
  }

  @override
  String get marketListSeparator => ', ';

  @override
  String marketCompareFootnote(String market, String interval) {
    return 'Returns for $market are normalized to the first trading day of each window; $interval basis. Drag or pinch to zoom; tap to view a day\'s comparison.';
  }

  @override
  String marketCompareMaxToast(int max) {
    return 'You can compare up to $max thscode';
  }

  @override
  String get marketCompareFundHint =>
      'Daily price history for on-exchange funds is available only for ETFs (LOF/REITs have no data); only .SH / .SZ funds are shown.';

  @override
  String get marketCompareSearchHint =>
      'Search code or name, e.g. 600519 / CSI 300';

  @override
  String get marketCompareSearchResults => 'Search results';

  @override
  String marketCompareNoMatch(String market) {
    return 'No matching $market thscode';
  }

  @override
  String get marketCompareWatchlistPool => 'Watchlist (all groups)';

  @override
  String marketCompareWatchlistEmpty(String market) {
    return 'No $market thscode in your watchlist yet. Search above to add some.';
  }

  @override
  String marketCompareConfirmCount(int selected, int max) {
    return 'OK ($selected/$max)';
  }

  @override
  String get marketBoardIndustry => 'Industry';

  @override
  String get marketBoardConcept => 'Concept';

  @override
  String get marketBoardRegion => 'Region';

  @override
  String get marketBoardTszs => 'Featured Indices';

  @override
  String get marketIndexSectionTitle => 'Major Indices';

  @override
  String get marketAllIndices => 'All major indices';

  @override
  String get marketIndexOverview => 'Index overview';

  @override
  String get marketDisplaySettings => 'Display settings';

  @override
  String get marketPerRowLabel => 'Per row';

  @override
  String marketPerRowCount(int count) {
    return '$count';
  }

  @override
  String get marketRestoreDefaults => 'Restore defaults';

  @override
  String get marketEditIndicesTooltip => 'Edit displayed indices';

  @override
  String get marketWifiOnlyRefreshSkipped =>
      'Wi-Fi-only refresh is enabled and you are on mobile data, so this refresh was skipped.';

  @override
  String get marketDataTitle => 'Market data';

  @override
  String get marketMoreData => 'More market data';

  @override
  String get marketAboutData => 'About the data';

  @override
  String get marketAboutDataSummary => 'Data sources and caching';

  @override
  String get marketAboutDataBody =>
      'Tap an index card to view details. Quotes come from the Hithink Finance data API and are cached for 30 seconds during trading and 5 minutes after the close. Without a network connection, locally cached data is shown with a staleness notice.';

  @override
  String get marketEntryLimitUpTitle => 'Limit-Up & Limit-Down';

  @override
  String get marketEntryLimitUpSubtitle =>
      'Limit-up stats · Consecutive boards';

  @override
  String get marketEntryHotStocksTitle => 'Hithink Hot List';

  @override
  String get marketEntryHotStocksSubtitle => 'Surging list · Hot stocks';

  @override
  String get marketEntryDragonTigerTitle => 'Dragon-Tiger List';

  @override
  String get marketEntryDragonTigerSubtitle => 'Institutions · Hot money';

  @override
  String get marketEntryAuctionTitle => 'Call Auction';

  @override
  String get marketEntryAuctionSubtitle =>
      'Benchmark · Opportunities · Snapshots';

  @override
  String get marketGroupCapitalAndSeats => 'Capital & Seats';

  @override
  String get marketEntryAnomalyTitle => 'Anomalies';

  @override
  String get marketEntryAnomalySubtitle => 'Monitor · Daily insights';

  @override
  String get marketEntryFuturesReceiptsTitle => 'Futures Warehouse Receipts';

  @override
  String get marketEntryFuturesReceiptsSubtitle => 'Receipts by contract';

  @override
  String get marketGroupIssuanceAndFunds => 'Issuance & Funds';

  @override
  String get marketEntryNewSharesTitle => 'New Shares & Fundraising';

  @override
  String get marketEntryNewSharesSubtitle => 'A-shares · HK stocks · Funds';

  @override
  String get marketEntryQdiiTitle => 'QDII Quota';

  @override
  String get marketEntryQdiiSubtitle => 'Quotas by category';

  @override
  String get marketGroupTools => 'Tools';

  @override
  String get marketCompareEntrySubtitle => 'Compare trends over time';

  @override
  String get marketEntryBacktestTitle => 'Fund Backtest';

  @override
  String get marketEntryBacktestSubtitle => 'Run backtests online';

  @override
  String get marketTradeDateLabel => 'Trade date';

  @override
  String get marketLatestTradeDate => 'Latest trading day';

  @override
  String get marketReset => 'Reset';

  @override
  String get marketPickTradeDate => 'Select trade date';

  @override
  String get coreInfraMarketStatusTrading => 'Market open';

  @override
  String get coreInfraMarketStatusClosed => 'Market closed';

  @override
  String get coreInfraMarketStatusHoliday => 'Market holiday';

  @override
  String get coreInfraErrorTimeout =>
      'Request timed out. Check your connection and try again.';

  @override
  String get coreInfraErrorOffline => 'You are offline. Showing cached data.';

  @override
  String get coreInfraErrorAuth =>
      'API Key is invalid or missing. Re-enter it in Settings.';

  @override
  String get coreInfraErrorRateLimit =>
      'Too many requests. Please try again later.';

  @override
  String get coreInfraErrorDailyLimit =>
      'Today\'s API quota has been reached. Please try again tomorrow.';

  @override
  String coreInfraErrorServer(int code) {
    return 'Server returned an error ($code)';
  }

  @override
  String coreInfraErrorStorage(String message) {
    return 'Failed to read or write local data: $message';
  }

  @override
  String get coreInfraErrorUnknown =>
      'An unexpected error occurred. Please try again later.';

  @override
  String get coreInfraDataParseFailed => 'Failed to parse data';

  @override
  String coreInfraDbImportOpenFailed(String error) {
    return 'Cannot open the imported database: $error';
  }

  @override
  String get coreInfraDbImportFileNotFound =>
      'Database file to import was not found';

  @override
  String get coreInfraDbImportNotSqlite =>
      'Selected file is not a valid SQLite database';

  @override
  String get coreInfraDbImportCorrupt =>
      'Database backup validation failed (the file may be corrupted)';

  @override
  String get coreInfraDbImportInvalidRelations =>
      'Database backup contains invalid relational data';

  @override
  String get coreInfraDbImportNotFenmark =>
      'Selected file is not a Fenmark database backup';

  @override
  String get coreInfraDbImportVersionTooNew =>
      'Backup is from a newer app version and cannot be imported';

  @override
  String get coreInfraDbImportMissingTables =>
      'Database backup is missing required tables';

  @override
  String coreInfraDbImportReadFailed(String error) {
    return 'Failed to read the database backup: $error';
  }

  @override
  String get coreInfraUnitYi => '×100M';

  @override
  String get coreInfraUnitWan => '×10K';

  @override
  String get coreInfraExchangeSh => 'SSE';

  @override
  String get coreInfraExchangeSz => 'SZSE';

  @override
  String get coreInfraExchangeBj => 'BSE';

  @override
  String get coreInfraFreshnessUnknown => 'Data time unknown';

  @override
  String get coreInfraFreshnessJustNow => 'Updated just now';

  @override
  String coreInfraFreshnessMinutesAgo(int count) {
    return 'Updated $count min ago';
  }

  @override
  String coreInfraFreshnessHoursAgo(int count) {
    return 'Updated $count hr ago';
  }

  @override
  String coreInfraFreshnessDaysAgo(int count) {
    return 'Updated $count d ago';
  }

  @override
  String coreInfraProbeFailed(String error) {
    return 'Failed: $error';
  }

  @override
  String coreInfraProbeBusinessError(String code, String message) {
    return 'Business error: code=$code $message';
  }

  @override
  String coreInfraProbeEmptyData(String reason) {
    return 'Empty data: $reason';
  }

  @override
  String get coreInfraProbeNoSample => 'No samples';

  @override
  String coreInfraProbeOk(int count) {
    return 'OK (samples: $count)';
  }

  @override
  String get coreInfraProbeNoData => 'No data';

  @override
  String get coreInfraRiskHttp400 =>
      'HTTP 400 (URL too long or invalid parameters)';

  @override
  String get coreInfraRiskHttp403 =>
      'HTTP 403 (authentication failed: X-api-key is invalid or unauthorized)';

  @override
  String get coreInfraRiskHttp429 => 'HTTP 429 (rate limited)';

  @override
  String coreInfraRiskHttp5xx(int status) {
    return 'HTTP $status (server error)';
  }

  @override
  String coreInfraRiskCodeParam(int code) {
    return 'Business code $code (invalid parameters: symbol, field, or pagination)';
  }

  @override
  String coreInfraRiskCodeRateLimit(int code) {
    return 'Business code $code (rate limited: batch too large or requests too frequent)';
  }

  @override
  String get coreInfraRiskCodeInternal2004 =>
      'Business code 2004 (in-app-only endpoint, not callable from the server)';

  @override
  String coreInfraRiskCode(int code) {
    return 'Business code $code';
  }

  @override
  String coreInfraRiskCodeWithMessage(int code, String message) {
    return 'Business code $code ($message)';
  }

  @override
  String coreInfraProbeEmptyReason(String markerKey) {
    return 'Returned code=0, but no non-empty `$markerKey` was found in the samples';
  }

  @override
  String get coreInfraProbeReportHeader =>
      '| Probe | Result | Samples | Latency | Risks |';

  @override
  String coreInfraProbeReportSummary(int passed, int total, int warnings) {
    return 'Passed $passed / $total, issues: $warnings.';
  }

  @override
  String get coreInfraProbeQuoteSnapshot =>
      'A-share real-time snapshot (shared by watchlist/detail/index constituents)';

  @override
  String get coreInfraProbeIndexSnapshot => 'Index real-time snapshot';

  @override
  String get coreInfraProbeKlineDaily => 'Daily K-line (stock detail)';

  @override
  String get coreInfraProbeValuations =>
      'Valuation snapshot (stock detail valuation card)';

  @override
  String get coreInfraProbeFinancials =>
      'Financial indicators (reporting period/revenue/profit)';

  @override
  String get coreInfraProbeIndexConstituents => 'Index constituents';

  @override
  String get coreInfraProbeFundProfile => 'Fund profile';

  @override
  String get coreInfraProbeFundHoldings => 'Fund holdings';

  @override
  String get coreInfraProbeFundSnapshot => 'Fund real-time quote';

  @override
  String get coreInfraProbeNewsHotList =>
      'Hot topics (single feed; upstream removed tab_id)';

  @override
  String get coreInfraProbeNewsFlash => 'News flash list';

  @override
  String get coreInfraProbeNewsStockTimeline => 'Stock news';

  @override
  String get coreInfraProbeTickerSearch => 'Symbol/name search';

  @override
  String get fundAssetAllocationEmpty => 'No asset allocation data';

  @override
  String get fundAssetAllocationTitle => 'Asset Allocation';

  @override
  String get fundAssetClassBond => 'Bonds';

  @override
  String get fundAssetClassCash => 'Cash';

  @override
  String get fundAssetClassFund => 'Funds';

  @override
  String get fundAssetClassOther => 'Other';

  @override
  String get fundAssetClassStock => 'Stocks';

  @override
  String get fundAssetTypeBond => 'Bond';

  @override
  String get fundAssetTypeFund => 'Fund';

  @override
  String get fundAssetTypeStock => 'Stock';

  @override
  String get fundBacktestAddCondition => 'Add Condition';

  @override
  String fundBacktestArrayHint(int count) {
    return '$count conditions will be submitted as a JSON array and must all be met.';
  }

  @override
  String get fundBacktestBuyConditions => 'Buy Conditions';

  @override
  String get fundBacktestClear => 'Clear';

  @override
  String get fundBacktestConditionsDescription =>
      'You can add multiple buy and sell conditions: a single condition is sent as an object, multiple conditions as an array. Frequency supports WEEKLY / MONTHLY.';

  @override
  String get fundBacktestConditionsTitle => 'Backtest Conditions';

  @override
  String get fundBacktestCurveTitle => 'Return Curve (Relative to Start Date)';

  @override
  String get fundBacktestDeleteCondition => 'Remove this condition';

  @override
  String get fundBacktestFrequency => 'Buy Frequency';

  @override
  String get fundBacktestFrequencyMonthly => 'Monthly';

  @override
  String get fundBacktestFrequencyWeekly => 'Weekly';

  @override
  String get fundBacktestIndicatorDonchianChannel => 'Trend Strength';

  @override
  String get fundBacktestIndicatorFieldLabel => 'Indicator';

  @override
  String fundBacktestIndicatorLabel(String name, String code) {
    return '$name ($code)';
  }

  @override
  String get fundBacktestIndicatorPositionGain => 'Position Return';

  @override
  String get fundBacktestIndicatorRsiPct => 'NAV Volatility';

  @override
  String get fundBacktestIndicatorTrackIndexValuation =>
      'Tracked Index Valuation Percentile';

  @override
  String get fundBacktestIndicatorsSheetDescription =>
      'type and value_kind are upstream-defined. For state indicators, enter thresholds based on the state_rules ranges; for example, \"Strong\" corresponds to 0 < value < 10.';

  @override
  String get fundBacktestIndicatorsSheetTitle => 'Available Indicators';

  @override
  String get fundBacktestIndicatorsTooltip => 'Indicator Reference';

  @override
  String get fundBacktestInvalidInput =>
      'Enter a valid threshold, max buy count, and amount per buy.';

  @override
  String get fundBacktestMaxBuyCount => 'Max Buy Count';

  @override
  String fundBacktestMetaDescription(String description) {
    return 'Description: $description';
  }

  @override
  String fundBacktestMetaOperations(String operations) {
    return 'Supported operators: $operations';
  }

  @override
  String fundBacktestMetaType(String type) {
    return 'Type: $type (upstream-defined)';
  }

  @override
  String fundBacktestMetaUnit(String unit) {
    return 'Unit: $unit';
  }

  @override
  String get fundBacktestMetricExcessReturn => 'Excess Return';

  @override
  String get fundBacktestMetricFundReturn => 'Fund Return';

  @override
  String get fundBacktestMetricStrategyReturn => 'Strategy Return';

  @override
  String get fundBacktestMetricWinRate => 'Win Rate';

  @override
  String get fundBacktestNotRunMessage =>
      'Set your conditions and tap \"Run Backtest\". Results follow the upstream methodology.';

  @override
  String get fundBacktestNotRunTitle => 'Backtest Not Run Yet';

  @override
  String get fundBacktestPerBuyAmount => 'Amount per Buy (CNY)';

  @override
  String get fundBacktestPickerDescription =>
      'Select a fund to run an online backtest. Conditions and result definitions follow the fund detail page.';

  @override
  String get fundBacktestPickerNoMatch =>
      'No matching funds. Try a code or short name.';

  @override
  String get fundBacktestPickerSearchHint =>
      'Search by fund code or name, e.g. 510300 / CSI 300 ETF';

  @override
  String get fundBacktestPickerSearchResults => 'Search Results';

  @override
  String get fundBacktestPickerWatchlist => 'Watchlist Funds (All Groups)';

  @override
  String get fundBacktestPickerWatchlistEmpty =>
      'No funds in your watchlist. Search above to select one.';

  @override
  String get fundBacktestResultTitle => 'Backtest Results';

  @override
  String get fundBacktestRun => 'Run Backtest';

  @override
  String get fundBacktestSellConditions => 'Sell Conditions';

  @override
  String get fundBacktestStateRuleSeparator => '; ';

  @override
  String fundBacktestStateRules(String rules) {
    return 'State rules: $rules';
  }

  @override
  String fundBacktestSummary(String startDate, String endDate, int tradeCount) {
    return '$startDate ~ $endDate · Trades: $tradeCount';
  }

  @override
  String get fundBacktestThreshold => 'Threshold';

  @override
  String get fundBacktestTitle => 'Fund Backtest';

  @override
  String get fundBacktestTradeBuy => 'Buy';

  @override
  String get fundBacktestTradeDate => 'Date';

  @override
  String get fundBacktestTradePriceSharesAmount => 'Price / Units / Amount';

  @override
  String get fundBacktestTradeProfit => 'Trade P&L';

  @override
  String get fundBacktestTradeSell => 'Sell';

  @override
  String get fundBacktestTradeType => 'Type';

  @override
  String get fundBacktestTradesTitle => 'Trade Details (First 20)';

  @override
  String get fundBacktestValueKindNumeric => 'Value type: numeric';

  @override
  String get fundBacktestValueKindState =>
      'Value type: state (fill thresholds from the ranges below)';

  @override
  String get fundBalanceSheetEmpty => 'No balance sheet data';

  @override
  String get fundBalanceSheetTitle => 'Balance Sheet';

  @override
  String get fundChargeBack => 'Back-End Load';

  @override
  String get fundChargeFront => 'Charged on Purchase';

  @override
  String get fundCompanyEmptyTitle => 'No company profile available';

  @override
  String get fundCompanyFundCount => 'Number of Funds';

  @override
  String fundCompanyFundCountValue(int count) {
    return '$count funds';
  }

  @override
  String get fundCompanyLoading => 'Loading fund company…';

  @override
  String get fundCompanyName => 'Company Name';

  @override
  String get fundCompanyScale => 'Assets Under Management';

  @override
  String get fundCompanyTitle => 'Fund Company';

  @override
  String get fundCompanyType => 'Company Type';

  @override
  String get fundDailyKlinesEmptyMessage =>
      'This fund has no exchange-traded daily K-line data (available for ETFs only).';

  @override
  String get fundDailyKlinesEmptyTitle => 'No historical daily data';

  @override
  String get fundDailyKlinesErrorOnlyEtf =>
      'Only ETFs support exchange-traded daily K-line data.';

  @override
  String get fundDailyKlinesNoEtfData =>
      'This fund has no exchange-traded daily K-line data.';

  @override
  String get fundDailyKlinesOnlyEtf =>
      'Exchange-traded fund daily K-line data is only available for ETFs.';

  @override
  String fundDailyKlinesReachedFloor(int years) {
    return 'Earliest available date reached (past $years years).';
  }

  @override
  String get fundDailyKlinesTitle => 'Historical Daily K-line';

  @override
  String fundDataTime(String time) {
    return 'Data time $time';
  }

  @override
  String get fundDataTimeNone => 'Data time --';

  @override
  String get fundDataTimeOffExchangeNoQuote =>
      'Data time -- · No real-time quotes for off-exchange funds';

  @override
  String get fundDiagnosticsDimensions => 'Fund Diagnostic Dimensions';

  @override
  String get fundDiagnosticsEmpty => 'No diagnostics data';

  @override
  String get fundDiagnosticsPeerDimensions => 'Peer Fund Diagnostic Dimensions';

  @override
  String get fundDiagnosticsProfitRange => 'Profit Range';

  @override
  String get fundDiagnosticsResilience => 'Resilience Metrics';

  @override
  String get fundDiagnosticsTitle => 'Fund Diagnostics';

  @override
  String get fundDiagnosticsUpsideProbability => 'Upside Probability';

  @override
  String get fundDividendDetailTitle => 'Dividend Details';

  @override
  String fundDividendExDate(String date) {
    return 'Ex-dividend $date';
  }

  @override
  String get fundDividendExDateLabel => 'Ex-Dividend Date';

  @override
  String get fundDividendPaymentDate => 'Payment Date';

  @override
  String get fundDividendPerTenAfterTax => 'Per 10 Units (Post-Tax)';

  @override
  String get fundDividendPerTenBeforeTax => 'Per 10 Units (Pre-Tax)';

  @override
  String fundDividendPerTenSummary(String before, String after) {
    return 'Per 10 units: $before CNY pre-tax · $after CNY post-tax';
  }

  @override
  String get fundDividendProfitBaseDate => 'Profit Base Date';

  @override
  String get fundDividendProgress => 'Progress';

  @override
  String get fundDividendPublishDate => 'Announcement Date';

  @override
  String get fundDividendRecordDate => 'Record Date';

  @override
  String get fundDividendReinvestDate => 'Reinvestment Date';

  @override
  String get fundDividendRelatedDate => 'Dividend-Related Date';

  @override
  String get fundDividendsEmpty => 'No dividend records';

  @override
  String fundDividendsSummary(int count, String total) {
    return '$count distributions · Total dividends $total';
  }

  @override
  String get fundDividendsTitle => 'Dividend History';

  @override
  String get fundEstablishedDate => 'Inception Date';

  @override
  String get fundFeeCustody => 'Custody Fee';

  @override
  String get fundFeeManagement => 'Management Fee';

  @override
  String get fundFeePurchase => 'Subscription Fee';

  @override
  String get fundFeeRatesTitle => 'Fee Rates';

  @override
  String get fundFeeRecurringInvestment => 'Regular Investment Fee';

  @override
  String get fundFeeRedemption => 'Redemption Fee';

  @override
  String get fundFeeSalesService => 'Sales Service Fee';

  @override
  String get fundFinancialsAverageCurrentProfitPerUnit =>
      'Average Current Profit per Unit';

  @override
  String get fundFinancialsAverageNavProfitMargin =>
      'Average NAV Profit Margin';

  @override
  String get fundFinancialsCumulativeNavGrowthRate =>
      'Cumulative NAV Growth Rate';

  @override
  String get fundFinancialsCumulativeUnitNav => 'Cumulative NAV per Unit';

  @override
  String get fundFinancialsCurrentIncome => 'Current Period Income';

  @override
  String get fundFinancialsCurrentProfit => 'Current Period Profit';

  @override
  String get fundFinancialsDistributableProfit => 'Distributable Profit';

  @override
  String get fundFinancialsDistributableProfitPerUnit =>
      'Distributable Profit per Unit';

  @override
  String get fundFinancialsEmpty => 'No financial indicators';

  @override
  String get fundFinancialsNavGrowthRate => 'NAV Growth Rate';

  @override
  String get fundFinancialsNetAssetValue => 'Fund Net Asset Value';

  @override
  String fundFinancialsPublishedOn(String date) {
    return 'Published $date';
  }

  @override
  String get fundFinancialsTitle => 'Financial Indicators';

  @override
  String get fundHolderAccountCount => 'Number of Fund Holders';

  @override
  String fundHolderAccountCountValue(int count) {
    return '$count accounts';
  }

  @override
  String get fundHolderAverageShares => 'Average Fund Units per Holder';

  @override
  String get fundHolderIndividualRatio => 'Individual Investor Share';

  @override
  String get fundHolderInstitutionRatio => 'Institutional Investor Share';

  @override
  String fundHolderScopeReportPeriod(String scope, String date) {
    return '$scope · Reporting period: $date';
  }

  @override
  String fundHolderSharesValue(String value) {
    return '$value units';
  }

  @override
  String get fundHolderStaffRatio => 'Management Staff Holdings Share';

  @override
  String get fundHolderTypeIndividual => 'Individual';

  @override
  String get fundHolderTypeInstitution => 'Institution';

  @override
  String get fundHoldersTitle => 'Holder Structure';

  @override
  String get fundHoldingAssetName => 'Asset Name';

  @override
  String get fundHoldingAssetType => 'Asset Type';

  @override
  String get fundHoldingCode => 'Code';

  @override
  String fundHoldingGroupTitle(String group, int count) {
    return '$group ($count)';
  }

  @override
  String get fundHoldingHistoryEmpty => 'No historical holdings';

  @override
  String fundHoldingHistoryPeriod(String date) {
    return 'Reporting period: $date';
  }

  @override
  String get fundHoldingHistoryTitle => 'Historical Holdings';

  @override
  String fundHoldingMarketValue(String value) {
    return 'Market value $value';
  }

  @override
  String get fundHoldingNavRatio => '% of NAV';

  @override
  String get fundHoldingPeriodChange => 'Period Change';

  @override
  String get fundHoldingPositionCount => 'Quantity Held';

  @override
  String get fundHoldingRank => 'Holding Rank';

  @override
  String get fundHoldingSecurityMarketValueRatio =>
      'Securities Market Value Share';

  @override
  String get fundHoldingVsPrior => 'vs prior period';

  @override
  String get fundHoldingsBondAssets => 'Bond Assets';

  @override
  String get fundHoldingsConcentration => 'Concentration';

  @override
  String get fundHoldingsEmpty => 'No holdings data';

  @override
  String get fundHoldingsFundAssets => 'Fund Assets';

  @override
  String get fundHoldingsMainIndustry => 'Main Industry';

  @override
  String get fundHoldingsMarketValueLabel => 'Market Value';

  @override
  String get fundHoldingsStockAssets => 'Stock Assets';

  @override
  String get fundHoldingsTitle => 'Top Holdings';

  @override
  String get fundHoldingsTurnoverRate => 'Turnover Rate';

  @override
  String get fundIncomeStatementEmpty => 'No income statement data';

  @override
  String get fundIncomeStatementTitle => 'Income Statement';

  @override
  String fundIndicatorChartSemantics(
    int tradingDays,
    String rsi,
    String donchian,
    String pePercentile,
  ) {
    return 'Fund indicator trend across $tradingDays trading days; latest RSI $rsi, Donchian Channel $donchian, valuation percentile $pePercentile%';
  }

  @override
  String get fundIndicatorHistoryDescription =>
      'NAV Volatility (RSI) ranges from 0 to 100; Trend Strength (Donchian Channel) is a range position that can be negative; Valuation Percentile is the tracked index\'s five-year PE TTM percentile. Each of the three curves is normalized separately.';

  @override
  String get fundIndicatorHistoryEmpty =>
      'No historical performance indicators';

  @override
  String get fundIndicatorHistoryTitle => 'Historical Performance Indicators';

  @override
  String fundIndicatorLatest(String date) {
    return 'Latest $date';
  }

  @override
  String get fundIndicatorNavVolatility => 'NAV Volatility (RSI)';

  @override
  String fundIndicatorTooltipDonchian(String value) {
    return 'Trend Strength (Donchian) $value';
  }

  @override
  String fundIndicatorTooltipRsi(String value) {
    return 'NAV Volatility (RSI) $value';
  }

  @override
  String fundIndicatorTooltipValuation(String value) {
    return 'Valuation Percentile $value%';
  }

  @override
  String get fundIndicatorTrendStrength => 'Trend Strength (Donchian Channel)';

  @override
  String get fundIndicatorValuationPercentile =>
      'Valuation Percentile (Tracked Index PE TTM 5-Year Percentile)';

  @override
  String get fundIndustryAllocationEmpty => 'No industry allocation data';

  @override
  String get fundIndustryAllocationTitle => 'Industry Allocation';

  @override
  String get fundKlineChange => 'Change';

  @override
  String get fundKlineClose => 'Close';

  @override
  String get fundKlineDate => 'Date';

  @override
  String get fundManagerAnnualizedReturn => 'Annualized Return';

  @override
  String get fundManagerAwards => 'Awards';

  @override
  String get fundManagerCareerHistory => 'Career History';

  @override
  String get fundManagerCompany => 'Company';

  @override
  String get fundManagerDegree => 'Education';

  @override
  String get fundManagerEmptyTitle => 'No manager profile';

  @override
  String get fundManagerExperienceEmpty => 'No experience data';

  @override
  String get fundManagerExperienceTitle => 'Representative Holdings';

  @override
  String get fundManagerIndustryPreference => 'Industry Preference';

  @override
  String get fundManagerInvestmentPhilosophy => 'Investment Philosophy';

  @override
  String get fundManagerLoading => 'Loading manager data…';

  @override
  String get fundManagerMaxReturn => 'Max Return';

  @override
  String get fundManagerName => 'Name';

  @override
  String get fundManagerNoIndustryPreference => 'No industry preference data';

  @override
  String get fundManagerNoPhilosophy => 'No investment philosophy provided';

  @override
  String fundManagerOthersCount(int count) {
    return '$count managers total';
  }

  @override
  String get fundManagerPerformanceNoData => 'No performance data';

  @override
  String get fundManagerPerformanceTitle => 'Performance Trend';

  @override
  String get fundManagerPickerTitle => 'Select Fund Manager';

  @override
  String get fundManagerRadarComparison => 'Radar Comparison';

  @override
  String get fundManagerRadarEmpty => 'No radar comparison data';

  @override
  String get fundManagerRepresentativeFund => 'Representative Fund';

  @override
  String get fundManagerReturnBenchmark => 'Benchmark Return';

  @override
  String get fundManagerReturnManager => 'Manager Return';

  @override
  String get fundManagerReturnPeer => 'Peer Return';

  @override
  String get fundManagerSex => 'Gender';

  @override
  String get fundManagerSexFemale => 'Female';

  @override
  String get fundManagerSexMale => 'Male';

  @override
  String get fundManagerStyleTitle => 'Investment Style';

  @override
  String get fundManagerTenureDays => 'Tenure Days';

  @override
  String fundManagerTenureDaysValue(int days) {
    return '$days days';
  }

  @override
  String fundManagerTenureLabelValue(String value) {
    return 'Tenure: $value';
  }

  @override
  String get fundManagerTenurePeriod => 'Tenure Period';

  @override
  String get fundManagerTenurePresent => 'Present';

  @override
  String get fundManagerTenureReturn => 'Tenure Return';

  @override
  String fundManagerTenureReturnValue(String value) {
    return 'Tenure return: $value';
  }

  @override
  String get fundManagerTitle => 'Fund Manager';

  @override
  String get fundManagerTopHoldings => 'Top Holdings';

  @override
  String get fundManagerTotalScale => 'Total AUM';

  @override
  String get fundManagerViewMore => 'View More Managers';

  @override
  String get fundMaxDrawdown => 'Max Drawdown';

  @override
  String fundNavDateOffExchangeNoQuote(String date) {
    return 'NAV date $date · No real-time quotes for off-exchange funds';
  }

  @override
  String get fundNavEmpty => 'No NAV trend data';

  @override
  String get fundNavLoadFailed =>
      'Failed to load trend. Please try again later.';

  @override
  String get fundNavSectionTitle => 'NAV Trend';

  @override
  String get fundNavStaleWarning =>
      'Latest NAV is over 3 months old and may be outdated.';

  @override
  String get fundNavTypeAdjusted => 'Adjusted NAV';

  @override
  String get fundNewsEmptyMessage => 'Check back later';

  @override
  String get fundNewsEmptyTitle => 'No fund news yet';

  @override
  String get fundNewsLoading => 'Loading fund news…';

  @override
  String get fundNewsReadTag => 'Read';

  @override
  String get fundNewsTitle => 'Fund News';

  @override
  String get fundOfferingsEmptyActiveMessage =>
      'No funds are currently open for subscription.';

  @override
  String fundOfferingsEmptyTitle(String status) {
    return 'No $status funds';
  }

  @override
  String get fundOfferingsEmptyUpcomingMessage => 'No upcoming fund offerings.';

  @override
  String get fundOfferingsLoading => 'Loading fund offerings…';

  @override
  String fundOfferingsPeriodRange(String start, String end) {
    return 'Offering period $start ~ $end';
  }

  @override
  String get fundOfferingsTitle => 'Fund Offerings';

  @override
  String get fundOutlookRange => 'Range';

  @override
  String get fundOutlookValue => 'Value';

  @override
  String get fundPeerMaxDrawdown => 'Peer Max Drawdown';

  @override
  String get fundPeerSharpe => 'Peer Sharpe';

  @override
  String fundPerShareYuan(String value) {
    return 'CNY $value/share';
  }

  @override
  String get fundPeriodColumn => 'Period';

  @override
  String get fundProfileScale => 'Fund Size';

  @override
  String get fundProfileTitle => 'Fund Profile';

  @override
  String get fundProfileUnitNav => 'NAV per Unit';

  @override
  String get fundRange1Month => '1M';

  @override
  String get fundRange1Week => '1W';

  @override
  String get fundRange1Year => '1Y';

  @override
  String get fundRange2Years => '2Y';

  @override
  String get fundRange3Months => '3M';

  @override
  String get fundRange3Years => '3Y';

  @override
  String get fundRange5Years => '5Y';

  @override
  String get fundRange6Months => '6M';

  @override
  String get fundRangeSinceInception => 'Since Inception';

  @override
  String get fundRangeYtd => 'YTD';

  @override
  String get fundRateAnnualSuffix => '/yr';

  @override
  String get fundRealtimeUnavailableNavFallback =>
      'Real-time quotes unavailable; showing the latest NAV per unit.';

  @override
  String fundReportPeriodValue(String period) {
    return 'Reporting period: $period';
  }

  @override
  String get fundReportTypeAnnual => 'Annual';

  @override
  String get fundReportTypeQuarter => 'Quarterly';

  @override
  String get fundReportingPeriod => 'Reporting Period';

  @override
  String get fundReturnsTitle => 'Returns by Period';

  @override
  String get fundScoreAntiRisk => 'Risk Control';

  @override
  String get fundScoreCompany => 'Company';

  @override
  String get fundScoreComposite => 'Overall';

  @override
  String get fundScoreFundamentals => 'Fundamentals';

  @override
  String get fundScoreManager => 'Manager';

  @override
  String get fundScoreReturn => 'Return';

  @override
  String fundScoreYear(String year) {
    return '$year';
  }

  @override
  String get fundShareLabel => 'Fund Summary';

  @override
  String get fundShareTooltip => 'Share';

  @override
  String get fundSharpe => 'Sharpe';

  @override
  String get fundTabFinance => 'Financials';

  @override
  String get fundTabHoldings => 'Holdings';

  @override
  String get fundTabInfo => 'Profile';

  @override
  String get fundTabOverview => 'Overview';

  @override
  String get fundTabRating => 'Ratings';

  @override
  String get fundTablePeerAverage => 'Peer Average';

  @override
  String get fundTablePeerTotal => 'Total Peers';

  @override
  String get fundTableRank => 'Rank';

  @override
  String get fundTableReturn => 'Return';

  @override
  String get fundTopHoldersTitle => 'Top 10 Holders';

  @override
  String get fundTradeRulesTitle => 'Trading Rules';

  @override
  String fundYuanAmount(String value) {
    return 'CNY $value';
  }

  @override
  String marketSpecialAShareStockCount(int count) {
    return '$count A-share stocks';
  }

  @override
  String get marketSpecialAbnormalMonitorTitle => 'Unusual Activity Monitor';

  @override
  String get marketSpecialAboutData => 'About Data';

  @override
  String get marketSpecialAllMarketIndices => 'All Market Indices';

  @override
  String get marketSpecialAnomalyFallbackTag => 'Move';

  @override
  String get marketSpecialAnomalyTabDaily => 'Daily Insights';

  @override
  String get marketSpecialAnomalyTabHistory => 'Historical Review';

  @override
  String get marketSpecialAnomalyTabMonitor => 'Monitor';

  @override
  String get marketSpecialAnomalyTitle => 'Unusual Activity';

  @override
  String get marketSpecialAuctionAShareOnly =>
      'Call auction supports A-share codes only';

  @override
  String marketSpecialAuctionAmount(String value) {
    return 'Auction amount $value';
  }

  @override
  String get marketSpecialAuctionAmountLabel => 'Auction Amount';

  @override
  String get marketSpecialAuctionBenchmarkDescription =>
      'Benchmarks are stocks with standout call auction performance on the selected trading day. Tap a name to open stock details.';

  @override
  String get marketSpecialAuctionBenchmarkTitle =>
      'Short-Term Bellwether Auction Benchmarks';

  @override
  String get marketSpecialAuctionChangePct => 'Auction Gain';

  @override
  String get marketSpecialAuctionCodeHint =>
      'Separate codes with commas, e.g. 600519.SH,000001.SZ';

  @override
  String get marketSpecialAuctionInputHint =>
      'A-share stocks from your watchlist load by default; call auction updates 09:15–09:25.';

  @override
  String get marketSpecialAuctionInputPrompt =>
      'Enter stock codes to view the call auction';

  @override
  String get marketSpecialAuctionLiveWindow =>
      'Auction in progress 09:15–09:25';

  @override
  String get marketSpecialAuctionNotReady => 'Auction data not ready';

  @override
  String get marketSpecialAuctionOutsideWindow =>
      'Outside the call auction; the snapshot is the final opening state';

  @override
  String get marketSpecialAuctionPriceCaption => 'Auction Price';

  @override
  String get marketSpecialAuctionSnapshotFootnote =>
      'The auction price is the matched price. Positive unmatched volume means buyers dominate; negative means sellers dominate. Tap a row for auction amount, turnover, float market cap and other fields.';

  @override
  String get marketSpecialAuctionSnapshotPending =>
      'Today\'s snapshot has not been generated yet. Pull down to refresh later.';

  @override
  String get marketSpecialAuctionTabBenchmark => 'Auction Benchmarks';

  @override
  String get marketSpecialAuctionTabOpportunities => 'Auction Opportunities';

  @override
  String get marketSpecialAuctionTabSnapshot => 'Auction Snapshot';

  @override
  String get marketSpecialAuctionTitle => 'Call Auction';

  @override
  String get marketSpecialAuctionTurnover => 'Auction Turnover';

  @override
  String get marketSpecialAuctionValue => 'Auction Amount';

  @override
  String get marketSpecialAuctionVolumeLabel => 'Auction Volume';

  @override
  String get marketSpecialAuctionVsPrevVolume =>
      'Auction volume / previous volume';

  @override
  String get marketSpecialAuctionYesterdayRatio =>
      'Yesterday\'s Turnover Ratio';

  @override
  String get marketSpecialAuto => 'Auto';

  @override
  String get marketSpecialAutoLatestTradeDate => 'Auto (latest trading day)';

  @override
  String marketSpecialBenchmarkDate(String date) {
    return 'Base Date $date';
  }

  @override
  String get marketSpecialBoardTiers => 'Consecutive Board Tiers';

  @override
  String marketSpecialBoardsUnit(int count) {
    return '$count boards';
  }

  @override
  String get marketSpecialBuyAmount => 'Buy Amount';

  @override
  String get marketSpecialBuyCount => 'Buying Institutions';

  @override
  String get marketSpecialBuySeats => 'Buying Branches';

  @override
  String marketSpecialBuyValue(String value) {
    return 'Buy $value';
  }

  @override
  String get marketSpecialChange => 'Change';

  @override
  String get marketSpecialChangeDateOrRetry =>
      'Try another trading day or retry later.';

  @override
  String get marketSpecialChangePct => 'Change %';

  @override
  String get marketSpecialCheckBackLater => 'Check back later';

  @override
  String get marketSpecialClassicTrackRecord => 'Notable Track Record';

  @override
  String get marketSpecialCollapse => 'Collapse';

  @override
  String get marketSpecialConcepts => 'Concepts';

  @override
  String get marketSpecialConsecutiveBoardCount => 'Board Count';

  @override
  String get marketSpecialConsecutiveBoards => 'Consecutive Boards';

  @override
  String get marketSpecialContinueSwipeToLoadMore =>
      'Keep swiping up to load more';

  @override
  String get marketSpecialContractCode => 'Contract Code';

  @override
  String marketSpecialCountAndMode(int count, String mode) {
    return '$count items · $mode';
  }

  @override
  String get marketSpecialCurrentPrice => 'Current Price';

  @override
  String get marketSpecialDataDisclaimer =>
      'Quotes are provided by the Hithink Finance data API and may be delayed. For reference only; not investment advice.';

  @override
  String get marketSpecialDataSourceUnavailable => 'Data source unavailable';

  @override
  String get marketSpecialDate => 'Date';

  @override
  String get marketSpecialDateRangeTo => 'to';

  @override
  String marketSpecialDayRange(int days) {
    return '$days-Day Range';
  }

  @override
  String marketSpecialDaysCount(int days) {
    return '$days days';
  }

  @override
  String get marketSpecialDepartmentData => 'Branch Data';

  @override
  String get marketSpecialDragonHotMoneyTab => 'Hot Money Listings';

  @override
  String get marketSpecialDragonInstitutionTab => 'Institutional Listings';

  @override
  String get marketSpecialDragonInstitutionTitle =>
      'Dragon-Tiger List: Institution Details';

  @override
  String marketSpecialDragonPublicDisclosureSource(String thscode) {
    return '$thscode · Data from public Dragon-Tiger List disclosures';
  }

  @override
  String marketSpecialDragonSheetSubtitle(String code, String value) {
    return '$code · Hot money net buy $value';
  }

  @override
  String get marketSpecialDragonTigerTitle => 'Dragon-Tiger List';

  @override
  String get marketSpecialEmptyBoardHint =>
      'No indices in this sector yet. Pull down to retry.';

  @override
  String get marketSpecialEmptySearchHint =>
      'Try another keyword or clear the search to see all.';

  @override
  String get marketSpecialEndBeforeStart =>
      'End date cannot be earlier than start date';

  @override
  String get marketSpecialEnterAtLeastOneCode =>
      'Enter at least one stock code';

  @override
  String marketSpecialEntryFee(String value) {
    return 'Entry fee $value';
  }

  @override
  String get marketSpecialEntryFeeLabel => 'Entry Fee';

  @override
  String get marketSpecialEquivalentLots => 'Equivalent Lots';

  @override
  String marketSpecialExactBoardChip(int boardNum, int count) {
    return '$boardNum-board streak · $count stocks';
  }

  @override
  String get marketSpecialExactBoardDistribution =>
      'Exact Board Streak Distribution';

  @override
  String get marketSpecialExcludeSt => 'Exclude ST';

  @override
  String get marketSpecialExpand => 'Expand';

  @override
  String get marketSpecialExplanation => 'Explanation';

  @override
  String get marketSpecialFiledApplicationsHint =>
      'Hong Kong companies\' listing applications are shown by filing date';

  @override
  String get marketSpecialFinalOpeningSnapshot => 'Final opening state';

  @override
  String get marketSpecialFinalState => 'Final';

  @override
  String marketSpecialFirstLimitAt(String time) {
    return 'First at $time';
  }

  @override
  String marketSpecialFirstSealedAt(String time) {
    return 'First sealed $time';
  }

  @override
  String get marketSpecialFloatMarketCap => 'Float Market Cap';

  @override
  String get marketSpecialFundList => 'Fund List';

  @override
  String get marketSpecialFundRaising => 'Fundraising';

  @override
  String get marketSpecialFuturesContractNote =>
      'The contract must be listed by the data provider; unlisted codes return error 3001.';

  @override
  String get marketSpecialFuturesContractRequired =>
      'Enter a futures contract code, e.g. CU2612.SHF';

  @override
  String get marketSpecialFuturesReceiptsTitle => 'Futures Warehouse Receipts';

  @override
  String get marketSpecialGain => 'Gain';

  @override
  String marketSpecialHeatValue(String value) {
    return 'Popularity $value';
  }

  @override
  String get marketSpecialHistoricalListRecords =>
      'Historical List Appearances';

  @override
  String get marketSpecialHistory => 'History';

  @override
  String get marketSpecialHkIpo => 'Hong Kong IPOs';

  @override
  String get marketSpecialHkIpoSectionApplications => 'Filed Applications';

  @override
  String get marketSpecialHkIpoSectionAwaitingListing => 'Awaiting Listing';

  @override
  String get marketSpecialHkIpoSectionSubscribing => 'Open for Subscription';

  @override
  String get marketSpecialHotListTitle => 'Hithink Hot List';

  @override
  String marketSpecialHotMoneyCount(int count) {
    return '$count hot money traders';
  }

  @override
  String get marketSpecialHotMoneyNetBuy => 'Hot Money Net Buy';

  @override
  String get marketSpecialHotRankTitle => 'Popularity Rank';

  @override
  String marketSpecialIgnoredNonAShareCodes(int count) {
    return 'Ignored $count non-A-share codes';
  }

  @override
  String get marketSpecialIndexCatalogNote =>
      'The index catalog is maintained by the data provider; new indices appear only after an upstream update.';

  @override
  String marketSpecialIndexConstituentsSearchHint(int count) {
    return 'Search name or code ($count stocks)';
  }

  @override
  String marketSpecialIndexConstituentsTitle(String thscode) {
    return '$thscode Constituents';
  }

  @override
  String marketSpecialIndexCount(int count) {
    return '$count indices';
  }

  @override
  String get marketSpecialIndexGuideConstituents =>
      'Constituents return at most 300 entries per request; list quotes are fetched in a single batch snapshot.';

  @override
  String get marketSpecialIndexGuideKline =>
      'Index candlesticks support daily bars only (API limitation); weekly and monthly bars are aggregated from daily data.';

  @override
  String get marketSpecialIndexGuideRealtime =>
      'Quotes refresh every 10 seconds during trading hours; they do not refresh pre-market or when markets are closed and may be delayed by 1 trading day.';

  @override
  String get marketSpecialIndexGuideTap =>
      'Tap any row to open index details, including quotes, candlesticks and constituents.';

  @override
  String get marketSpecialIndexGuideTitle => 'Index Guide';

  @override
  String get marketSpecialIndexOverviewTitle => 'Index Overview';

  @override
  String get marketSpecialInstBuy => 'Institutional Buy';

  @override
  String get marketSpecialInstNetBuy => 'Institutional Net Buy';

  @override
  String get marketSpecialInstNetBuyRatio => 'Institutional Net Buy Ratio';

  @override
  String marketSpecialInstNetBuyValue(String value) {
    return 'Institutional net buy $value';
  }

  @override
  String get marketSpecialInstSell => 'Institutional Sell';

  @override
  String get marketSpecialInstTrading => 'Institutional Trading';

  @override
  String get marketSpecialInstitutionBuyCount => 'Institutions Buying';

  @override
  String marketSpecialInstitutionCount(int count) {
    return '$count institutions';
  }

  @override
  String get marketSpecialInstitutionSellCount => 'Institutions Selling';

  @override
  String get marketSpecialIntradayUpdates =>
      'Updates continuously during and after trading hours';

  @override
  String get marketSpecialIpoAShare => 'A-share IPOs';

  @override
  String get marketSpecialIpoMarketBeijing => 'Beijing Stock Exchange';

  @override
  String get marketSpecialIpoMarketShanghaiShenzhen => 'Shanghai & Shenzhen';

  @override
  String get marketSpecialIpoPriceTbd => 'TBD';

  @override
  String marketSpecialIpoRowSubtitle(String thscode, String code) {
    return '$thscode · Subscription code $code';
  }

  @override
  String get marketSpecialIpoStatusAwaitingListing => 'Awaiting Listing';

  @override
  String get marketSpecialIpoStatusSubscribable => 'Open for Subscription';

  @override
  String get marketSpecialIpoStatusUpcoming => 'Upcoming';

  @override
  String get marketSpecialIssueDetailDisclaimer =>
      'Issue details show only the offer price range and fees; they do not mean the offer is still open for subscription.';

  @override
  String get marketSpecialIssueDetailUnavailable =>
      'Issue details are temporarily unavailable';

  @override
  String marketSpecialIssuePrice(String value) {
    return 'Issue price $value';
  }

  @override
  String get marketSpecialIssuePriceTbd => 'Issue price TBD';

  @override
  String get marketSpecialLadderFive => '5th Board';

  @override
  String get marketSpecialLadderFour => '4th Board';

  @override
  String marketSpecialLadderGroupTitle(String label, int count) {
    return '$label · $count stocks';
  }

  @override
  String get marketSpecialLadderSevenPlus => '7+ Boards';

  @override
  String get marketSpecialLadderSix => '6th Board';

  @override
  String get marketSpecialLadderThree => '3rd Board';

  @override
  String get marketSpecialLadderTwo => '2nd Board';

  @override
  String marketSpecialLastLimitAt(String time) {
    return 'Last at $time';
  }

  @override
  String get marketSpecialLastPrice => 'Last Price';

  @override
  String get marketSpecialLatestTradeDate => 'Latest Trading Day';

  @override
  String get marketSpecialLimitTopicTitle => 'Price Limit Topics';

  @override
  String get marketSpecialLimitUpReason => 'Limit-Up Reason';

  @override
  String get marketSpecialLimitUpStats => 'Limit-Up Statistics';

  @override
  String get marketSpecialLimitUpTime => 'Limit-Up Time';

  @override
  String marketSpecialListingDate(String date) {
    return 'Listing $date';
  }

  @override
  String get marketSpecialListingDateLabel => 'Listing Date';

  @override
  String get marketSpecialListingReason => 'Reason for Listing';

  @override
  String get marketSpecialLiveSnapshot => 'Live Snapshot';

  @override
  String get marketSpecialLoadMoreFailed => 'Failed to load. Tap to retry';

  @override
  String marketSpecialLoadedAll(int count) {
    return 'All $count items loaded';
  }

  @override
  String get marketSpecialLoadingBoardQuotes => 'Loading sector quotes…';

  @override
  String get marketSpecialLoadingLimitPool => 'Loading price limit data…';

  @override
  String get marketSpecialLoadingQuota => 'Loading quota data…';

  @override
  String get marketSpecialLotSize => 'Shares per Lot';

  @override
  String get marketSpecialMarketAllA => 'All A-shares';

  @override
  String get marketSpecialMarketGem => 'ChiNext';

  @override
  String marketSpecialMarketIndicesFootnote(int count) {
    return 'Quotes are from the Hithink Finance data API, cached for 30 seconds during trading and 5 minutes after market close. $count market indices in total; choose which appear on the home screen in Market › Edit.';
  }

  @override
  String get marketSpecialMarketMainBoard => 'SSE/SZSE Main Board';

  @override
  String get marketSpecialMarketShanghaiA => 'Shanghai A-Shares';

  @override
  String get marketSpecialMarketShenzhenA => 'Shenzhen A-Shares';

  @override
  String get marketSpecialMarketStar => 'STAR Market';

  @override
  String marketSpecialMatchingPrice(String value) {
    return 'Match price $value';
  }

  @override
  String get marketSpecialMatchingPriceLabel => 'Match Price';

  @override
  String get marketSpecialMaxRange30Days =>
      'Maximum range is 30 days per query';

  @override
  String get marketSpecialMetricLimitUp => 'Limit Up';

  @override
  String get marketSpecialMetricOpened => 'Opened';

  @override
  String get marketSpecialMetricSealRate => 'Sealing Rate';

  @override
  String get marketSpecialMetricTouched => 'Touched Limit';

  @override
  String get marketSpecialMonitorRangeUnknown => 'Monitoring range --';

  @override
  String marketSpecialMonitoringSince(String start) {
    return '$start ~ Monitoring';
  }

  @override
  String marketSpecialMonitoringTag(String label) {
    return '$label · Monitoring';
  }

  @override
  String marketSpecialNetBuy(String value) {
    return 'Net buy $value';
  }

  @override
  String get marketSpecialNetBuyAmount => 'Net Buy Amount';

  @override
  String get marketSpecialNetBuyRatio => 'Net Buy Ratio';

  @override
  String get marketSpecialNewShareTitle => 'New Shares & Fundraising';

  @override
  String get marketSpecialNextPage => 'Next';

  @override
  String get marketSpecialNoAuctionBenchmarkHint =>
      'Not generated for this trading day yet. Pull down to refresh.';

  @override
  String get marketSpecialNoAuctionBenchmarks => 'No auction benchmarks';

  @override
  String get marketSpecialNoAuctionData => 'No auction data';

  @override
  String get marketSpecialNoAuctionDataHint =>
      'May be empty outside trading hours or when codes are invalid.';

  @override
  String get marketSpecialNoAuctionHint =>
      'No matching records for this date/market. Try switching the date or market.';

  @override
  String get marketSpecialNoAuctionOpportunities =>
      'No call auction opportunities';

  @override
  String get marketSpecialNoConsecutiveBoardStocks =>
      'No stocks on consecutive board streaks today';

  @override
  String get marketSpecialNoDailyAnomalies =>
      'No daily insights on unusual moves yet';

  @override
  String get marketSpecialNoDataForTradeDate =>
      'No data for the selected trading day';

  @override
  String get marketSpecialNoDragonListedStocks => 'No stocks on the list today';

  @override
  String get marketSpecialNoFiledApplications => 'No filed applications';

  @override
  String get marketSpecialNoHistory => 'No historical records';

  @override
  String get marketSpecialNoHkIpoAwaitingListing =>
      'No Hong Kong IPOs awaiting listing';

  @override
  String get marketSpecialNoHkIpoHint =>
      'Hong Kong IPO and listing schedules are irregular. Try another stage.';

  @override
  String get marketSpecialNoHkIpoSubscribable =>
      'No new shares open for subscription';

  @override
  String get marketSpecialNoHotHistoryForDate =>
      'No hot stock rankings for that date';

  @override
  String get marketSpecialNoHotMoneyListed => 'No hot money firms on the list';

  @override
  String get marketSpecialNoHotStockData => 'No hot stock data';

  @override
  String get marketSpecialNoInstitutionRecords => 'No institutional listings';

  @override
  String get marketSpecialNoInstitutionRecordsHint =>
      'No data for institutional seats on this trading day.';

  @override
  String get marketSpecialNoIpoAtStage => 'No new shares at this stage';

  @override
  String get marketSpecialNoLadderData => 'No consecutive board data';

  @override
  String get marketSpecialNoMatchingConstituents => 'No matching constituents';

  @override
  String get marketSpecialNoMatchingIndices => 'No matching indices';

  @override
  String get marketSpecialNoMore => 'No more data';

  @override
  String get marketSpecialNoQuotaData => 'No quota data';

  @override
  String get marketSpecialNoQuotaFunds =>
      'No funds available for purchase in this category';

  @override
  String get marketSpecialNoRangeAnomalies =>
      'No insights on unusual moves for this range';

  @override
  String get marketSpecialNoReceipts =>
      'No warehouse receipt data for this period';

  @override
  String get marketSpecialNoRegulatoryAnomalies =>
      'No regulatory unusual activity';

  @override
  String get marketSpecialNoSkyrocketData => 'No surging stock data';

  @override
  String get marketSpecialNoTrackRecord =>
      'No representative trades for this branch';

  @override
  String marketSpecialOfferPrice(String value) {
    return 'Offer price $value';
  }

  @override
  String get marketSpecialOfferPriceRange => 'Offer Price Range';

  @override
  String get marketSpecialOneYearHistoryAvailable => 'Past year available';

  @override
  String marketSpecialOpenBoardCount(int count) {
    return 'Opened $count times';
  }

  @override
  String get marketSpecialOpenBoardTimes => 'Times Opened';

  @override
  String get marketSpecialOpenPrice => 'Open Price';

  @override
  String get marketSpecialOpenStockDetail => 'View Stock Details';

  @override
  String get marketSpecialOpportunityType => 'Opportunity Type';

  @override
  String marketSpecialPageNumber(int page) {
    return 'Page $page';
  }

  @override
  String get marketSpecialPastYearDash => 'Past year —';

  @override
  String marketSpecialPastYearReturn(String value) {
    return 'Past year $value';
  }

  @override
  String get marketSpecialPeakSealOrder => 'Peak Seal Order';

  @override
  String get marketSpecialPickHotHistoryDate =>
      'Select a Date for Hot Stock History';

  @override
  String get marketSpecialPrevClose => 'Prev Close';

  @override
  String get marketSpecialPrevTurnover => 'Yesterday\'s Turnover';

  @override
  String marketSpecialPrevTurnoverAmount(String value) {
    return 'Prev. turnover $value';
  }

  @override
  String get marketSpecialPreviousPage => 'Previous';

  @override
  String marketSpecialPromotionRate(String rate) {
    return 'Promotion rate $rate';
  }

  @override
  String get marketSpecialQdiiQuotaTitle => 'QDII Quota';

  @override
  String get marketSpecialQuery => 'Search';

  @override
  String get marketSpecialQueryCriteria => 'Query Criteria';

  @override
  String marketSpecialQuotaLimit(String value) {
    return 'Limit $value';
  }

  @override
  String get marketSpecialQuotaRawNote =>
      'Values are raw strings from the data provider without unit conversion.';

  @override
  String get marketSpecialQuotaRetryHint =>
      'Quota data updates with the data provider. Please try again later.';

  @override
  String get marketSpecialQuotaSummary => 'Quota Summary';

  @override
  String marketSpecialQuotaSummaryLine(String total, String buy, String limit) {
    return 'Total $total · Available $buy · Limit $limit';
  }

  @override
  String get marketSpecialRangeTruncatedWarning =>
      'Range exceeds 30 days; only the first 30 days are returned';

  @override
  String marketSpecialRankNumber(int rank) {
    return 'No. $rank';
  }

  @override
  String get marketSpecialRating => 'Rating';

  @override
  String get marketSpecialRealtime => 'Live';

  @override
  String get marketSpecialReceiptData => 'Warehouse Receipt Data';

  @override
  String marketSpecialReceiptDataCount(int count) {
    return 'Warehouse Receipt Data ($count trading days)';
  }

  @override
  String get marketSpecialReceiptVolume => 'Receipt Volume';

  @override
  String marketSpecialRecentMonths(int months) {
    return 'Last ${months}M';
  }

  @override
  String get marketSpecialRefreshFailed =>
      'Refresh failed. Please try again later.';

  @override
  String get marketSpecialRelatedSector => 'Related Sector';

  @override
  String marketSpecialRelatedStockCount(int count) {
    return '$count related stocks';
  }

  @override
  String marketSpecialSealOrderAmount(String value) {
    return 'Seal order $value';
  }

  @override
  String get marketSpecialSealOrderValueLabel => 'Seal Order Amount';

  @override
  String marketSpecialSealedAt(String time) {
    return 'Limit-up at $time';
  }

  @override
  String marketSpecialSearchBoardHint(String board) {
    return 'Search name or code in $board';
  }

  @override
  String get marketSpecialSeat => 'Seat';

  @override
  String marketSpecialSeatId(String id) {
    return 'Seat ID $id';
  }

  @override
  String get marketSpecialSelectDate => 'Select Date';

  @override
  String get marketSpecialSelectTradeDate => 'Select Trading Day';

  @override
  String get marketSpecialSellAmount => 'Sell Amount';

  @override
  String get marketSpecialSellCount => 'Selling Institutions';

  @override
  String get marketSpecialSellSeats => 'Selling Branches';

  @override
  String marketSpecialSellValue(String value) {
    return 'Sell $value';
  }

  @override
  String marketSpecialServerStatus(String status) {
    return 'Server status: $status';
  }

  @override
  String marketSpecialSharesCount(int count) {
    return '$count shares';
  }

  @override
  String get marketSpecialSnapshot => 'Snapshot';

  @override
  String marketSpecialSnapshotUpdatedAt(String phase, String time) {
    return '$phase · Updated $time';
  }

  @override
  String get marketSpecialSortChangePct => 'Change %';

  @override
  String get marketSpecialSortName => 'Name';

  @override
  String get marketSpecialSortTurnover => 'Turnover';

  @override
  String get marketSpecialSourceUnavailableHint =>
      'No data or degraded service for this range. Try another date or retry later.';

  @override
  String marketSpecialStaleDragonDataNotice(String date) {
    return 'Showing data from the previous trading day ($date); today\'s list updates after market close.';
  }

  @override
  String get marketSpecialStatRange => 'Statistics Range';

  @override
  String marketSpecialStockCount(int count) {
    return '$count stocks';
  }

  @override
  String marketSpecialSubscriptionDateLabel(String date) {
    return 'Subscribe $date';
  }

  @override
  String marketSpecialSubscriptionDeadline(String date) {
    return 'Deadline $date';
  }

  @override
  String get marketSpecialSubscriptionDeadlineLabel => 'Subscription Deadline';

  @override
  String get marketSpecialSwipeToLoadMore => 'Swipe up to load more';

  @override
  String get marketSpecialSwitchCategoryHint =>
      'Switch to another category to view more.';

  @override
  String get marketSpecialTabBrokenPool => 'Broken Limit-Up Pool';

  @override
  String get marketSpecialTabHistory => 'Historical Rankings';

  @override
  String get marketSpecialTabHotStocks => 'Hot Stocks';

  @override
  String get marketSpecialTabLadder => 'Consecutive Board Ladder';

  @override
  String get marketSpecialTabLimitDownPool => 'Limit-Down Pool';

  @override
  String get marketSpecialTabLimitUpPool => 'Limit-Up Pool';

  @override
  String get marketSpecialTabSkyrocket => 'Surging Stocks';

  @override
  String get marketSpecialTabStats => 'Statistics';

  @override
  String get marketSpecialTagLimitDown => 'Limit Down';

  @override
  String get marketSpecialTagLimitUp => 'Limit Up';

  @override
  String get marketSpecialTagNew => 'New';

  @override
  String get marketSpecialTagRapidDecline => 'Rapid Decline';

  @override
  String get marketSpecialTagRapidRally => 'Rapid Rally';

  @override
  String get marketSpecialTagSharpFall => 'Sharp Drop';

  @override
  String get marketSpecialTagSharpRise => 'Sharp Gain';

  @override
  String get marketSpecialThisHotMoneyNetBuy => 'This Firm\'s Net Buy';

  @override
  String get marketSpecialThisHotMoneyNetBuyRatio =>
      'This Firm\'s Net Buy Ratio';

  @override
  String marketSpecialTimesUnit(int count) {
    return '$count times';
  }

  @override
  String marketSpecialTotalRecords(int count) {
    return '$count records in total';
  }

  @override
  String marketSpecialTotalStocks(int count) {
    return '$count stocks in total';
  }

  @override
  String get marketSpecialTrackRecordLoadFailed =>
      'Failed to load track record';

  @override
  String get marketSpecialTradeDetails => 'Trade Details';

  @override
  String get marketSpecialTryAdjacentDates => 'Try an adjacent trading day';

  @override
  String get marketSpecialTryAnotherDay => 'Try another day';

  @override
  String get marketSpecialTryAnotherMarketOrStage =>
      'Try another market or offering stage';

  @override
  String get marketSpecialTurnover => 'Turnover';

  @override
  String marketSpecialTurnoverAmount(String value) {
    return 'Turnover $value';
  }

  @override
  String get marketSpecialTurnoverLabel => 'Turnover';

  @override
  String marketSpecialTurnoverRate(String value) {
    return 'Turnover $value';
  }

  @override
  String get marketSpecialUnlimited => 'Unlimited';

  @override
  String marketSpecialUnlimitedCount(String count) {
    return 'Unlimited: $count';
  }

  @override
  String get marketSpecialUnmatchedCaption => 'Unmatched';

  @override
  String get marketSpecialUnmatchedVolume => 'Unmatched Volume';

  @override
  String get marketSpecialUpdatedAfterClose =>
      'Updates after market close on trading days';

  @override
  String get marketSpecialUpdatesAfterCloseOnTradingDays =>
      'Updates after market close on trading days';

  @override
  String get marketSpecialVolumeRatio => 'Volume Ratio';

  @override
  String get settingsUpdateAutoCheck => 'Check for updates automatically';

  @override
  String get settingsUpdateAutoCheckFailed =>
      'Couldn\'t save the setting. Please try again.';

  @override
  String get settingsUpdateAutoCheckHint =>
      'Checks on startup at most once every 24 hours and prompts when an update is available.';

  @override
  String get settingsUpdateCancel => 'Cancel download';

  @override
  String get settingsUpdateCheckAgain => 'Check again';

  @override
  String get settingsUpdateCheckFailed =>
      'Couldn\'t check for updates. Please try again.';

  @override
  String get settingsUpdateCheckNow => 'Check for updates';

  @override
  String get settingsUpdateChecking => 'Checking for updates…';

  @override
  String get settingsUpdateChecksumFailed =>
      'Package verification failed. Please download it again.';

  @override
  String get settingsUpdateContinueInstall => 'Continue';

  @override
  String get settingsUpdateCurrentVersion => 'Current version';

  @override
  String get settingsUpdateDownload => 'Download & update';

  @override
  String get settingsUpdateDownloadFailed =>
      'Download failed. Please try again.';

  @override
  String get settingsUpdateDownloadRetry => 'Retry download';

  @override
  String get settingsUpdateDownloadingTitle => 'Downloading update';

  @override
  String get settingsUpdateFailedTitle => 'Update not completed';

  @override
  String get settingsUpdateInstall => 'Install update';

  @override
  String get settingsUpdateInstallFailed =>
      'Couldn\'t start installation. Please try again.';

  @override
  String get settingsUpdateInstallerOpened =>
      'System installer opened. Follow the prompts to finish.';

  @override
  String get settingsUpdateLater => 'Later';

  @override
  String settingsUpdateNewVersion(String version) {
    return 'Version v$version available';
  }

  @override
  String get settingsUpdateNoCompatibleApk =>
      'No package matches this device\'s architecture.';

  @override
  String get settingsUpdateNotes => 'Release notes';

  @override
  String get settingsUpdateOpenFailed =>
      'Couldn\'t open system settings. Enable the permission manually.';

  @override
  String get settingsUpdateOpenSettings => 'Open settings';

  @override
  String get settingsUpdatePackageInvalid =>
      'The package information is invalid and can\'t be installed.';

  @override
  String get settingsUpdatePermissionHint =>
      'Allow this app to install unknown apps in system settings, then return and tap Continue.';

  @override
  String get settingsUpdatePermissionTitle => 'Allow installing unknown apps';

  @override
  String get settingsUpdatePlatformHint =>
      'This platform shows version information only. In-app updates are currently available on Android.';

  @override
  String settingsUpdateProgress(String received, String total, int percent) {
    return 'Downloading $received / $total ($percent%)';
  }

  @override
  String get settingsUpdatePromptHint =>
      'The update downloads and verifies in-app, then opens the system installer.';

  @override
  String get settingsUpdatePromptTitle => 'Update available';

  @override
  String get settingsUpdateReady =>
      'Downloaded and verified. Ready to install.';

  @override
  String get settingsUpdateSection => 'Software Update';

  @override
  String get settingsUpdateSignatureFailed =>
      'Package signature verification failed. Installation was cancelled.';

  @override
  String settingsUpdateSize(String size) {
    return 'Package size: $size';
  }

  @override
  String get settingsUpdateSkip => 'Skip this version';

  @override
  String settingsUpdateSkipped(String version) {
    return 'Skipped v$version. Automatic checks won\'t prompt for it again.';
  }

  @override
  String get settingsUpdateUpToDate => 'You\'re on the latest version';

  @override
  String get settingsUpdateVerifying => 'Verifying package…';

  @override
  String get settingsUpdateVerifyingTitle => 'Verifying update';
}
