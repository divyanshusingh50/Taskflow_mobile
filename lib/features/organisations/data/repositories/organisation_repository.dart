import 'package:dio/dio.dart';
import 'package:taskflow_mobile/core/constants/api_endpoints.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/core/network/api_response.dart';
import 'package:taskflow_mobile/core/network/dio_client.dart';
import 'package:taskflow_mobile/core/storage/token_storage.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';

class OrganisationRegisterResult {
  const OrganisationRegisterResult({
    required this.organisation,
    required this.user,
    required this.accessToken,
  });

  final OrganisationModel organisation;
  final UserModel user;
  final String accessToken;
}

abstract class OrganisationRepository {
  Future<List<OrganisationModel>> getPublicOrganisations({
    String? search,
    WorkType? workType,
  });

  Future<OrganisationRegisterResult> registerOrganisation(
    OrganisationRegisterRequest request,
  );

  Future<OrganisationModel> getOrganisationById(String id);

  Future<OrganisationModel> updateOrganisation(
    String id,
    OrganisationUpdateRequest request,
  );
}

class OrganisationRepositoryImpl implements OrganisationRepository {
  OrganisationRepositoryImpl({
    required DioClient dioClient,
    required TokenStorage tokenStorage,
  })  : _dioClient = dioClient,
        _tokenStorage = tokenStorage;

  final DioClient _dioClient;
  final TokenStorage _tokenStorage;

  @override
  Future<List<OrganisationModel>> getPublicOrganisations({
    String? search,
    WorkType? workType,
  }) async {
    try {
      final response = await _dioClient.get(
        ApiEndpoints.organisations,
        queryParameters: {
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (workType != null && workType != WorkType.unknown)
            'workType': workType.apiValue,
        },
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => (data as List)
            .whereType<Map>()
            .map((e) => OrganisationModel.fromJson(safeMap(e)))
            .toList(),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  String _extractToken(
    Map<String, dynamic> rootMap,
    Map<String, dynamic> payload,
    Headers headers,
  ) {
    final direct = safeString(
      payload['accessToken'] ??
          payload['token'] ??
          payload['jwt'] ??
          rootMap['accessToken'] ??
          rootMap['token'] ??
          rootMap['jwt'],
    ).trim();
    if (direct.isNotEmpty) return direct;

    final authHeader = headers.value('authorization')?.trim() ?? '';
    if (authHeader.toLowerCase().startsWith('bearer ')) {
      return authHeader.substring(7).trim();
    }
    return headers.value('x-auth-token')?.trim() ?? '';
  }

  @override
  Future<OrganisationRegisterResult> registerOrganisation(
    OrganisationRegisterRequest request,
  ) async {
    try {
      final response = await _dioClient.post(
        ApiEndpoints.registerOrganisation,
        data: request.toJson(),
      );
      final rootMap = ApiResponseParser.asMap(response.data);
      final parsed = ApiResponseParser.extractData(
        response.data,
        (data) {
          final map = safeMap(data);
          final org = OrganisationModel.fromJson(safeMap(map['organisation']));
          final user = UserModel.fromJson(safeMap(map['user']));
          final token = _extractToken(rootMap, map, response.headers);
          return OrganisationRegisterResult(
            organisation: org,
            user: user,
            accessToken: token,
          );
        },
      );

      if (parsed.accessToken.isNotEmpty) {
        await _tokenStorage.saveToken(parsed.accessToken);
        try {
          final meResponse = await _dioClient.get(
            ApiEndpoints.me,
            options: Options(extra: const {'skipAuthRedirect': true}),
          );
          final verifiedUser = ApiResponseParser.extractData(
            meResponse.data,
            (data) {
              final meMap = safeMap(data);
              final userMap = meMap['user'] is Map ? safeMap(meMap['user']) : meMap;
              return UserModel.fromJson(userMap);
            },
          );
          return OrganisationRegisterResult(
            organisation: parsed.organisation,
            user: verifiedUser,
            accessToken: parsed.accessToken,
          );
        } catch (_) {
          // Registration token was rejected by /auth/me; try obtaining a login session.
          await _tokenStorage.clearToken();
        }
      }

      try {
        final loginRes = await _dioClient.post(
          ApiEndpoints.login,
          data: {
            'email': request.admin.email.trim().toLowerCase(),
            'password': request.admin.password,
          },
        );
        final loginAuth = ApiResponseParser.extractData(
          loginRes.data,
          (data) => AuthResponseModel.fromJson(safeMap(data)),
        );
        if (loginAuth.accessToken.isNotEmpty) {
          await _tokenStorage.saveToken(loginAuth.accessToken);
          return OrganisationRegisterResult(
            organisation: parsed.organisation,
            user: loginAuth.user,
            accessToken: loginAuth.accessToken,
          );
        }
      } catch (_) {
        await _tokenStorage.clearToken();
      }

      return OrganisationRegisterResult(
        organisation: parsed.organisation,
        user: parsed.user,
        accessToken: '',
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<OrganisationModel> getOrganisationById(String id) async {
    try {
      final response = await _dioClient.get(ApiEndpoints.organisationById(id));
      return ApiResponseParser.extractData(
        response.data,
        (data) => OrganisationModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }

  @override
  Future<OrganisationModel> updateOrganisation(
    String id,
    OrganisationUpdateRequest request,
  ) async {
    try {
      final response = await _dioClient.put(
        ApiEndpoints.organisationById(id),
        data: request.toJson(),
      );
      return ApiResponseParser.extractData(
        response.data,
        (data) => OrganisationModel.fromJson(safeMap(data)),
      );
    } catch (e) {
      throw Failure.fromException(e);
    }
  }
}
