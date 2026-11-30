import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';

class PaginationMeta extends Equatable {
  const PaginationMeta({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasNextPage => page < totalPages;

  factory PaginationMeta.empty({int page = 1, int limit = 20}) {
    return PaginationMeta(
      page: page,
      limit: limit,
      total: 0,
      totalPages: 0,
    );
  }

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      page: _asInt(json['page'], 1),
      limit: _asInt(json['limit'], 20),
      total: _asInt(json['total'], 0),
      totalPages: _asInt(json['totalPages'], 0),
    );
  }

  static int _asInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  @override
  List<Object?> get props => [page, limit, total, totalPages];
}

class PaginatedResponse<T> extends Equatable {
  const PaginatedResponse({
    required this.items,
    required this.meta,
  });

  final List<T> items;
  final PaginationMeta meta;

  @override
  List<Object?> get props => [items, meta];
}

class ApiResponseParser {
  ApiResponseParser._();

  static Map<String, dynamic> asMap(dynamic body) {
    if (body is Map<String, dynamic>) return body;
    if (body is Map) return Map<String, dynamic>.from(body);
    throw const ApiException(message: 'Unexpected response format from server.');
  }

  static void ensureSuccess(Map<String, dynamic> envelope) {
    if (envelope.containsKey('success') && envelope['success'] == false) {
      final rawErrors = envelope['errors'];
      final fieldErrors = rawErrors is List
          ? rawErrors
              .whereType<Map>()
              .map((e) => FieldValidationError.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const <FieldValidationError>[];
      throw ApiException(
        message: (envelope['message'] ?? 'Request failed').toString(),
        errors: fieldErrors,
      );
    }
  }

  static T extractData<T>(
    dynamic body,
    T Function(dynamic data) mapper,
  ) {
    final map = asMap(body);
    ensureSuccess(map);
    final data = map.containsKey('data') ? map['data'] : map;
    return mapper(data);
  }

  static PaginatedResponse<T> extractPaginated<T>(
    dynamic body,
    T Function(Map<String, dynamic> json) itemMapper,
  ) {
    final map = asMap(body);
    ensureSuccess(map);
    final rawData = map['data'];
    final items = rawData is List
        ? rawData
            .whereType<Map>()
            .map((e) => itemMapper(Map<String, dynamic>.from(e)))
            .toList()
        : <T>[];
    final rawMeta = map['meta'];
    final meta = rawMeta is Map
        ? PaginationMeta.fromJson(Map<String, dynamic>.from(rawMeta))
        : PaginationMeta(
            page: 1,
            limit: items.length,
            total: items.length,
            totalPages: items.isEmpty ? 0 : 1,
          );
    return PaginatedResponse<T>(items: items, meta: meta);
  }
}
