import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/models/json_helpers.dart';

part 'organisation_model.g.dart';

@JsonSerializable(createFactory: false, createToJson: false)
class LocationModel extends Equatable {
  const LocationModel({
    this.country = '',
    this.state = '',
    this.city = '',
    this.address,
  });

  final String country;
  final String state;
  final String city;
  final String? address;

  String get formatted {
    final parts = [city, state, country]
        .where((e) => e.trim().isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      country: safeString(json['country']),
      state: safeString(json['state']),
      city: safeString(json['city']),
      address: safeNullableString(json['address']),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'country': country,
        'state': state,
        'city': city,
        if (address != null && address!.trim().isNotEmpty)
          'address': address!.trim(),
      };

  @override
  List<Object?> get props => [country, state, city, address];
}

@JsonSerializable(createFactory: false)
@WorkTypeConverter()
class OrganisationSummaryModel extends Equatable {
  const OrganisationSummaryModel({
    required this.id,
    required this.name,
    this.logo,
    this.workType = WorkType.unknown,
    this.industry,
    this.location,
    this.isActive = true,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String? logo;
  final WorkType workType;
  final String? industry;
  final LocationModel? location;
  final bool isActive;

  factory OrganisationSummaryModel.fromJson(Map<String, dynamic> json) {
    return OrganisationSummaryModel(
      id: readEntityId(json),
      name: safeString(json['name']),
      logo: safeNullableString(json['logo']),
      workType: json['workType'] == null
          ? WorkType.unknown
          : WorkType.fromJsonValue(json['workType']),
      industry: safeNullableString(json['industry']),
      location: json['location'] is Map
          ? LocationModel.fromJson(safeMap(json['location']))
          : null,
      isActive: safeBool(json['isActive'], true),
    );
  }

  static OrganisationSummaryModel? fromDynamic(dynamic value) {
    if (value == null) return null;
    if (value is String) {
      if (value.isEmpty) return null;
      return OrganisationSummaryModel(id: value, name: '');
    }
    if (value is Map) {
      return OrganisationSummaryModel.fromJson(safeMap(value));
    }
    return null;
  }

  Map<String, dynamic> toJson() => _$OrganisationSummaryModelToJson(this);

  @override
  List<Object?> get props =>
      [id, name, logo, workType, industry, location, isActive];
}

@JsonSerializable(createFactory: false)
@WorkTypeConverter()
class OrganisationModel extends Equatable {
  const OrganisationModel({
    required this.id,
    required this.name,
    this.description = '',
    this.location = const LocationModel(),
    this.workType = WorkType.other,
    this.industry = '',
    this.website,
    this.email,
    this.logo,
    this.createdBy,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  @JsonKey(name: '_id')
  final String id;
  final String name;
  final String description;
  final LocationModel location;
  final WorkType workType;
  final String industry;
  final String? website;
  final String? email;
  final String? logo;
  final String? createdBy;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  OrganisationSummaryModel toSummary() => OrganisationSummaryModel(
        id: id,
        name: name,
        logo: logo,
        workType: workType,
        industry: industry,
        location: location,
        isActive: isActive,
      );

  factory OrganisationModel.fromJson(Map<String, dynamic> json) {
    return OrganisationModel(
      id: readEntityId(json),
      name: safeString(json['name']),
      description: safeString(json['description']),
      location: json['location'] is Map
          ? LocationModel.fromJson(safeMap(json['location']))
          : const LocationModel(),
      workType: json['workType'] == null
          ? WorkType.other
          : WorkType.fromJsonValue(json['workType']),
      industry: safeString(json['industry']),
      website: safeNullableString(json['website']),
      email: safeNullableString(json['email']),
      logo: safeNullableString(json['logo']),
      createdBy: readRefId(json['createdBy']),
      isActive: safeBool(json['isActive'], true),
      createdAt: safeNullableDateTime(json['createdAt']),
      updatedAt: safeNullableDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() => _$OrganisationModelToJson(this);

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        location,
        workType,
        industry,
        website,
        email,
        logo,
        createdBy,
        isActive,
        createdAt,
        updatedAt,
      ];
}

@JsonSerializable()
class OrganisationAdminPayload {
  const OrganisationAdminPayload({
    required this.name,
    required this.email,
    required this.password,
  });

  final String name;
  final String email;
  final String password;

  factory OrganisationAdminPayload.fromJson(Map<String, dynamic> json) =>
      _$OrganisationAdminPayloadFromJson(json);

  Map<String, dynamic> toJson() => _$OrganisationAdminPayloadToJson(this);
}

@JsonSerializable(explicitToJson: true)
@WorkTypeConverter()
class OrganisationRegisterRequest {
  const OrganisationRegisterRequest({
    required this.name,
    required this.description,
    required this.location,
    required this.workType,
    required this.industry,
    this.website,
    this.email,
    this.logo,
    required this.admin,
  });

  final String name;
  final String description;
  final LocationModel location;
  final WorkType workType;
  final String industry;
  final String? website;
  final String? email;
  final String? logo;
  final OrganisationAdminPayload admin;

  factory OrganisationRegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$OrganisationRegisterRequestFromJson(json);

  Map<String, dynamic> toJson() => _$OrganisationRegisterRequestToJson(this);
}

@JsonSerializable(explicitToJson: true)
@WorkTypeConverter()
class OrganisationUpdateRequest {
  const OrganisationUpdateRequest({
    this.name,
    this.description,
    this.location,
    this.workType,
    this.industry,
    this.website,
    this.email,
    this.logo,
  });

  final String? name;
  final String? description;
  final LocationModel? location;
  final WorkType? workType;
  final String? industry;
  final String? website;
  final String? email;
  final String? logo;

  factory OrganisationUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$OrganisationUpdateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$OrganisationUpdateRequestToJson(this);
}
