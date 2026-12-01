import 'package:equatable/equatable.dart';
import 'package:taskflow_mobile/core/errors/api_exception.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';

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
      page: safeInt(json['page'], 1),
      limit: safeInt(json['limit'], 20),
      total: safeInt(json['total'], 0),
      totalPages: safeInt(json['totalPages'], 0),
    );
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
    throw const ApiException(
      message: 'Unexpected response format from server.',
    );
  }

  static void ensureSuccess(Map<String, dynamic> envelope) {
    if (envelope.containsKey('success') && envelope['success'] == false) {
      final rawErrors = envelope['errors'];
      final fieldErrors = rawErrors is List
          ? rawErrors
              .whereType<Map>()
              .map(
                (e) => FieldValidationError.fromJson(safeMap(e)),
              )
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
    if (map.containsKey('data')) {
      final data = map['data'];
      if (data == null) {
        throw ApiException(
          message: safeString(map['message'], 'No data returned from server.'),
        );
      }
      return mapper(data);
    }
    return mapper(map);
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
            .map((e) => itemMapper(safeMap(e)))
            .toList()
        : <T>[];
    final rawMeta = map['pagination'] ?? map['meta'];
    final meta = rawMeta is Map
        ? PaginationMeta.fromJson(safeMap(rawMeta))
        : PaginationMeta(
            page: 1,
            limit: items.isEmpty ? 20 : items.length,
            total: items.length,
            totalPages: items.isEmpty ? 0 : 1,
          );
    return PaginatedResponse<T>(items: items, meta: meta);
  }
}
