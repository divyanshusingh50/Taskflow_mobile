import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';

part 'user_model.g.dart';

@JsonSerializable(createFactory: false)
@UserRoleConverter()
class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
    this.role = UserRole.user,
    this.organisationId = '',
    this.organisation,
    this.organisationName,
    this.isActive = true,
    required this.createdAt,
    this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String email;
  final String? profileImage;
  final UserRole role;
  final String organisationId;
  @JsonKey(includeToJson: false)
  final OrganisationSummaryModel? organisation;
  final String? organisationName;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => role.isAdmin;

  String get displayOrganisationName =>
      organisationName ?? organisation?.name ?? '';

  UserSummaryModel toSummary() => UserSummaryModel(
        id: id,
        name: name,
        email: email,
        profileImage: profileImage,
      );

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawOrg = json['organisationId'];
    final orgSummary = rawOrg is Map
        ? OrganisationSummaryModel.fromDynamic(rawOrg)
        : null;
    final orgId = readRefId(rawOrg) ?? '';
    final orgName =
        safeNullableString(json['organisationName']) ?? orgSummary?.name;

    return UserModel(
      id: readEntityId(json),
      name: safeString(json['name']),
      email: safeString(json['email']),
      profileImage: safeNullableString(json['profileImage']),
      role: json['role'] == null
          ? UserRole.user
          : UserRole.fromJsonValue(json['role']),
      organisationId: orgId,
      organisation: orgSummary,
      organisationName: orgName,
      isActive: safeBool(json['isActive'], true),
      createdAt: safeDateTime(json['createdAt']),
      updatedAt: safeNullableDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$UserModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        profileImage,
        role,
        organisationId,
        organisation,
        organisationName,
        isActive,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable(createFactory: false)
class UserSummaryModel extends Equatable {
  const UserSummaryModel({
    required this.id,
    required this.name,
    required this.email,
    this.profileImage,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String email;
  final String? profileImage;

  factory UserSummaryModel.fromJson(Map<String, dynamic> json) {
    return UserSummaryModel(
      id: readEntityId(json),
      name: safeString(json['name'], 'Unknown User'),
      email: safeString(json['email']),
      profileImage: safeNullableString(json['profileImage']),
    );
  }

  factory UserSummaryModel.fromDynamic(dynamic value) {
    if (value is String) {
      return UserSummaryModel(
        id: value,
        name: 'User',
        email: '',
      );
    }
    if (value is Map) {
      return UserSummaryModel.fromJson(safeMap(value));
    }
    return const UserSummaryModel(
      id: '',
      name: 'Unknown User',
      email: '',
    );
  }

  Map<String, dynamic> toJson() => _$UserSummaryModelToJson(this);

  @override
  List<Object?> get props => [id, name, email, profileImage];
}

@JsonSerializable(createFactory: false)
class AuthResponseModel extends Equatable {
  const AuthResponseModel({
    required this.accessToken,
    required this.user,
  });

  final String accessToken;
  final UserModel user;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    return AuthResponseModel(
      accessToken: safeString(json['accessToken'] ?? json['token']),
      user: UserModel.fromJson(safeMap(json['user'])),
    );
  }

  Map<String, dynamic> toJson() => _$AuthResponseModelToJson(this);

  @override
  List<Object?> get props => [accessToken, user];
}

@JsonSerializable()
@UserRoleConverter()
class RegisterRequestModel {
  const RegisterRequestModel({
    required this.name,
    required this.email,
    required this.password,
    required this.organisationId,
    this.profileImage,
    this.role = UserRole.user,
  });

  final String name;
  final String email;
  final String password;
  final String organisationId;
  @JsonKey(includeIfNull: false)
  final String? profileImage;
  final UserRole role;

  factory RegisterRequestModel.fromJson(Map<String, dynamic> json) =>
      _$RegisterRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$RegisterRequestModelToJson(this);
}

@JsonSerializable()
class LoginRequestModel {
  const LoginRequestModel({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  factory LoginRequestModel.fromJson(Map<String, dynamic> json) =>
      _$LoginRequestModelFromJson(json);

  Map<String, dynamic> toJson() => _$LoginRequestModelToJson(this);
}
