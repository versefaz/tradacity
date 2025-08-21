import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/secure_http.dart';
import '../../../core/logger.dart';
import '../models/quote_model.dart';

/// Market data provider with secure API integration
final marketServiceProvider = Provider<MarketService>((ref) {
  return MarketService();
});

/// Quotes provider for a list of symbols
final quotesProvider = FutureProvider.family<List<Quote>, List<String>>((ref, symbols) async {
  final marketService = ref.read(marketServiceProvider);
  return marketService.getQuotes(symbols);
});

/// Individual quote provider
final quoteProvider = FutureProvider.family<Quote, String>((ref, symbol) async {
  final marketService = ref.read(marketServiceProvider);
  return marketService.getQuote(symbol);
});

/// Market service for handling API calls
class MarketService {
  /// Get quotes for multiple symbols
  Future<List<Quote>> getQuotes(List<String> symbols) async {
    try {
      final dio = await SecureHttp.create();
      
      // In a real implementation, this would call your secure API
      // For demo purposes, we'll return mock data
      SecureLogger.info('Fetching quotes for symbols: ${symbols.join(', ')}');
      
      // Simulate API delay
      await Future.delayed(const Duration(seconds: 1));
      
      // Mock data - replace with actual API call
      return _generateMockQuotes(symbols);
      
      // Real API call would look like:
      // final response = await dio.get('/quotes', queryParameters: {
      //   'symbols': symbols.join(','),
      // });
      // 
      // if (response.statusCode == 200) {
      //   final data = response.data as List;
      //   return data.map((json) => Quote.fromJson(json)).toList();
      // } else {
      //   throw Exception('Failed to fetch quotes: ${response.statusCode}');
      // }
      
    } catch (e) {
      SecureLogger.error('Failed to fetch quotes', error: e);
      rethrow;
    }
  }

  /// Get quote for a single symbol
  Future<Quote> getQuote(String symbol) async {
    try {
      final dio = await SecureHttp.create();
      
      SecureLogger.info('Fetching quote for symbol: $symbol');
      
      // Simulate API delay
      await Future.delayed(const Duration(milliseconds: 500));
      
      // Mock data - replace with actual API call
      return _generateMockQuote(symbol);
      
      // Real API call would look like:
      // final response = await dio.get('/quotes/$symbol');
      // 
      // if (response.statusCode == 200) {
      //   return Quote.fromJson(response.data);
      // } else {
      //   throw Exception('Failed to fetch quote: ${response.statusCode}');
      // }
      
    } catch (e) {
      SecureLogger.error('Failed to fetch quote for $symbol', error: e);
      rethrow;
    }
  }

  /// Generate mock quotes for demo purposes
  List<Quote> _generateMockQuotes(List<String> symbols) {
    final mockData = {
      'AAPL': {'price': 175.43, 'change': 2.15, 'name': 'Apple Inc.'},
      'GOOGL': {'price': 2847.52, 'change': -15.23, 'name': 'Alphabet Inc.'},
      'MSFT': {'price': 378.85, 'change': 5.67, 'name': 'Microsoft Corporation'},
      'TSLA': {'price': 248.42, 'change': -8.91, 'name': 'Tesla, Inc.'},
      'AMZN': {'price': 3342.88, 'change': 12.45, 'name': 'Amazon.com, Inc.'},
    };

    return symbols.map((symbol) {
      final data = mockData[symbol] ?? {'price': 100.0, 'change': 0.0, 'name': 'Unknown Company'};
      final price = data['price'] as double;
      final change = data['change'] as double;
      final changePercent = (change / (price - change)) * 100;
      
      return Quote(
        symbol: symbol,
        companyName: data['name'] as String,
        price: price,
        change: change,
        changePercent: changePercent,
        volume: 1000000 + (symbol.hashCode % 10000000),
        marketCap: price * 1000000000,
        lastUpdated: DateTime.now(),
      );
    }).toList();
  }

  /// Generate mock quote for a single symbol
  Quote _generateMockQuote(String symbol) {
    return _generateMockQuotes([symbol]).first;
  }
}
