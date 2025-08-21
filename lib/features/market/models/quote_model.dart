import 'package:freezed_annotation/freezed_annotation.dart';

part 'quote_model.freezed.dart';
part 'quote_model.g.dart';

/// Stock quote model with secure data handling
@freezed
class Quote with _$Quote {
  const factory Quote({
    required String symbol,
    required String companyName,
    required double price,
    required double change,
    required double changePercent,
    required int volume,
    required double marketCap,
    required DateTime lastUpdated,
    String? currency,
    double? dayHigh,
    double? dayLow,
    double? yearHigh,
    double? yearLow,
    double? dividendYield,
    double? peRatio,
  }) = _Quote;

  factory Quote.fromJson(Map<String, dynamic> json) => _$QuoteFromJson(json);
}

/// Chart data point model
@freezed
class ChartDataPoint with _$ChartDataPoint {
  const factory ChartDataPoint({
    required DateTime timestamp,
    required double price,
    required int volume,
    double? open,
    double? high,
    double? low,
    double? close,
  }) = _ChartDataPoint;

  factory ChartDataPoint.fromJson(Map<String, dynamic> json) => 
      _$ChartDataPointFromJson(json);
}

/// Market status model
@freezed
class MarketStatus with _$MarketStatus {
  const factory MarketStatus({
    required bool isOpen,
    required String status, // 'open', 'closed', 'pre-market', 'after-hours'
    DateTime? nextOpen,
    DateTime? nextClose,
    String? timezone,
  }) = _MarketStatus;

  factory MarketStatus.fromJson(Map<String, dynamic> json) => 
      _$MarketStatusFromJson(json);
}
