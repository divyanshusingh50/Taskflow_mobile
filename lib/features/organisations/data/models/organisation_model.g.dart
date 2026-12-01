// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'organisation_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Map<String, dynamic> _$OrganisationSummaryModelToJson(
  OrganisationSummaryModel instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'hashCode': instance.hashCode,
  '_id': instance.id,
  'name': instance.name,
  'logo': instance.logo,
  'workType': const WorkTypeConverter().toJson(instance.workType),
  'industry': instance.industry,
  'location': instance.location,
  'isActive': instance.isActive,
  'props': instance.props,
};

Map<String, dynamic> _$OrganisationModelToJson(OrganisationModel instance) =>
    <String, dynamic>{
      'stringify': instance.stringify,
      'hashCode': instance.hashCode,
      '_id': instance.id,
      'name': instance.name,
      'description': instance.description,
      'location': instance.location,
      'workType': const WorkTypeConverter().toJson(instance.workType),
      'industry': instance.industry,
      'website': instance.website,
      'email': instance.email,
      'logo': instance.logo,
      'createdBy': instance.createdBy,
      'isActive': instance.isActive,
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
      'props': instance.props,
    };

OrganisationAdminPayload _$OrganisationAdminPayloadFromJson(
  Map<String, dynamic> json,
) => OrganisationAdminPayload(
  name: json['name'] as String,
  email: json['email'] as String,
  password: json['password'] as String,
);

Map<String, dynamic> _$OrganisationAdminPayloadToJson(
  OrganisationAdminPayload instance,
) => <String, dynamic>{
  'name': instance.name,
  'email': instance.email,
  'password': instance.password,
};

OrganisationRegisterRequest _$OrganisationRegisterRequestFromJson(
  Map<String, dynamic> json,
) => OrganisationRegisterRequest(
  name: json['name'] as String,
  description: json['description'] as String,
  location: LocationModel.fromJson(json['location'] as Map<String, dynamic>),
  workType: const WorkTypeConverter().fromJson(json['workType']),
  industry: json['industry'] as String,
  website: json['website'] as String?,
  email: json['email'] as String?,
  logo: json['logo'] as String?,
  admin: OrganisationAdminPayload.fromJson(
    json['admin'] as Map<String, dynamic>,
  ),
);

Map<String, dynamic> _$OrganisationRegisterRequestToJson(
  OrganisationRegisterRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'location': instance.location.toJson(),
  'workType': const WorkTypeConverter().toJson(instance.workType),
  'industry': instance.industry,
  'website': instance.website,
  'email': instance.email,
  'logo': instance.logo,
  'admin': instance.admin.toJson(),
};

OrganisationUpdateRequest _$OrganisationUpdateRequestFromJson(
  Map<String, dynamic> json,
) => OrganisationUpdateRequest(
  name: json['name'] as String?,
  description: json['description'] as String?,
  location: json['location'] == null
      ? null
      : LocationModel.fromJson(json['location'] as Map<String, dynamic>),
  workType: const WorkTypeConverter().fromJson(json['workType']),
  industry: json['industry'] as String?,
  website: json['website'] as String?,
  email: json['email'] as String?,
  logo: json['logo'] as String?,
);

Map<String, dynamic> _$OrganisationUpdateRequestToJson(
  OrganisationUpdateRequest instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'location': instance.location?.toJson(),
  'workType': _$JsonConverterToJson<dynamic, WorkType>(
    instance.workType,
    const WorkTypeConverter().toJson,
  ),
  'industry': instance.industry,
  'website': instance.website,
  'email': instance.email,
  'logo': instance.logo,
};

Json? _$JsonConverterToJson<Json, Value>(
  Value? value,
  Json? Function(Value value) toJson,
) => value == null ? null : toJson(value);
