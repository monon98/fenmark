import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 资产类型（`docs/data-model-and-storage.md` §2.1 `instrument.asset_type`）。
enum AssetType {
  stock('stock'),
  marketIndex('index'),
  fund('fund'),
  bond('bond'),
  futures('futures'),
  option('option'),
  forex('forex'),
  unknown('unknown');

  const AssetType(this.wire);

  /// 内部存储值。
  final String wire;

  /// 展示标签（随当前语言变化）。
  String get label => switch (this) {
    AssetType.stock => L10n.current.coreAssetTypeAStock,
    AssetType.marketIndex => L10n.current.coreAssetTypeIndex,
    AssetType.fund => L10n.current.coreAssetTypeFund,
    AssetType.bond => L10n.current.coreAssetTypeBond,
    AssetType.futures => L10n.current.coreAssetTypeFutures,
    AssetType.option => L10n.current.coreAssetTypeOption,
    AssetType.forex => L10n.current.coreAssetTypeForex,
    AssetType.unknown => L10n.current.coreAssetTypeOther,
  };

  /// 服务端 `asset_type` 取值（`docs/api-contract.md` §3.4）→ 内部枚举。
  static AssetType fromWire(Object? value) => switch (value?.toString()) {
    'a-share' || 'stock' => AssetType.stock,
    'a-share-index' || 'index' => AssetType.marketIndex,
    'fund-otc' ||
    'fund-etf' ||
    'fund-lof' ||
    'fund-reits' ||
    'fund' => AssetType.fund,
    'futures' || 'futures-commodity-index' => AssetType.futures,
    'options' || 'option' => AssetType.option,
    'bond' => AssetType.bond,
    'forex' => AssetType.forex,
    _ => AssetType.unknown,
  };
}

/// 标的（服务端不返回中文名时由 `meta/tickers/search` 解析后缓存，
/// 见 `docs/api-contract.md` §2）。
class Instrument {
  const Instrument({
    required this.thscode,
    required this.name,
    this.ticker,
    this.exchange,
    this.assetType = AssetType.stock,
    this.sourceAssetType,
    this.currency = 'CNY',
    this.listDate,
    this.updatedAt,
  });

  factory Instrument.fromJson(Map<String, dynamic> json) => Instrument(
    thscode: asString(json['thscode']) ?? '',
    ticker: asString(json['ticker']),
    name: asString(json['name']) ?? '',
    exchange: asString(json['exchange']),
    assetType: AssetType.fromWire(json['asset_type']),
    sourceAssetType:
        asString(json['source_asset_type']) ?? asString(json['asset_type']),
    currency: asString(json['currency']) ?? 'CNY',
    listDate: asString(json['list_date']),
    updatedAt: asInt(json['updated_at']),
  );

  final String thscode;
  final String? ticker;
  final String name;

  /// SH / SZ / BJ，其他市场为 `null`。
  final String? exchange;
  final AssetType assetType;

  /// 服务端原始 `asset_type`（如 `fund-etf`），仅用于展示更细的类型；
  /// 本地缓存后可能为 null。
  final String? sourceAssetType;
  final String currency;
  final String? listDate;

  /// 本地更新时间（毫秒），仅本地表使用。
  final int? updatedAt;

  /// 展示用类型：服务端原始类型优先（ETF/LOF/场外基金/指数…），
  /// 否则退回 [AssetType.label]。
  String get typeLabel => switch (sourceAssetType) {
    'a-share' => L10n.current.coreAssetTypeAStock,
    'a-share-index' => L10n.current.coreAssetTypeIndex,
    'fund-etf' => 'ETF',
    'fund-lof' => 'LOF',
    'fund-otc' => L10n.current.coreAssetTypeOtcFund,
    'fund-reits' => 'REITs',
    'options' => L10n.current.coreAssetTypeOption,
    'futures' => L10n.current.coreAssetTypeFutures,
    'futures-commodity-index' => L10n.current.coreAssetTypeCommodityIndex,
    'bond' => L10n.current.coreAssetTypeBond,
    'forex' => L10n.current.coreAssetTypeForex,
    _ => assetType.label,
  };

  /// 纯代码（无交易所后缀）。
  String get plainTicker => ticker ?? thscode.split('.').first;

  /// 客户端是否已提供该类型的详情页：A 股与指数共用个股详情页，基金使用基金详情页；
  /// 期货、期权、外汇、债券暂无详情页（API 支持情况见 `docs/api-inventory.md` §6）。
  bool get hasDetailPage => switch (assetType) {
    AssetType.stock || AssetType.marketIndex || AssetType.fund => true,
    _ => false,
  };

  /// 展示用「代码.交易所」。
  String get displayCode =>
      ticker == null ? thscode : '$plainTicker.${_suffix()}';

  String _suffix() {
    final dot = thscode.indexOf('.');
    return dot < 0 ? '' : thscode.substring(dot + 1);
  }

  Instrument copyWith({
    String? thscode,
    String? ticker,
    String? name,
    String? exchange,
    AssetType? assetType,
    String? sourceAssetType,
    String? currency,
    String? listDate,
    int? updatedAt,
  }) => Instrument(
    thscode: thscode ?? this.thscode,
    ticker: ticker ?? this.ticker,
    name: name ?? this.name,
    exchange: exchange ?? this.exchange,
    assetType: assetType ?? this.assetType,
    sourceAssetType: sourceAssetType ?? this.sourceAssetType,
    currency: currency ?? this.currency,
    listDate: listDate ?? this.listDate,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'thscode': thscode,
    'ticker': ticker,
    'name': name,
    'exchange': exchange,
    'asset_type': assetType.wire,
    'source_asset_type': sourceAssetType,
    'currency': currency,
    'list_date': listDate,
    'updated_at': updatedAt,
  };

  @override
  String toString() => 'Instrument($thscode $name)';
}
