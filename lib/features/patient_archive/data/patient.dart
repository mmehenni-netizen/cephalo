import 'package:odf_ai/core/database/time_utils.dart';

class Patient {
  const Patient({
    required this.id,
    required this.fullName,
    this.familyName = '',
    this.address = '',
    required this.gender,
    this.birthDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fullName;
  final String familyName;
  final String address;
  final String gender;
  final DateTime? birthDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get shortId => id.length >= 8 ? id.substring(0, 8) : id;

  String? get birthDateYmd =>
      birthDate == null ? null : TimeUtils.formatYmd(birthDate!);

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  static String isoDay(DateTime date) => TimeUtils.formatYmd(date);

  int? ageYearsAt(DateTime reference) {
    final birth = birthDate;
    if (birth == null) return null;
    var years = reference.year - birth.year;
    if (reference.month < birth.month ||
        (reference.month == birth.month && reference.day < birth.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }

  Patient copyWith({
    String? fullName,
    String? familyName,
    String? address,
    String? gender,
    DateTime? birthDate,
    bool clearBirthDate = false,
    DateTime? updatedAt,
  }) => Patient(
    id: id,
    fullName: fullName ?? this.fullName,
    familyName: familyName ?? this.familyName,
    address: address ?? this.address,
    gender: gender ?? this.gender,
    birthDate: clearBirthDate ? null : (birthDate ?? this.birthDate),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory Patient.fromMap(Map<String, Object?> map) {
    return Patient(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      familyName: (map['family_name'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      gender: map['gender'] as String,
      birthDate: TimeUtils.parseYmd(map['birth_date'] as String?),
      createdAt:
          TimeUtils.parseIsoUtc(map['created_at'] as String?) ??
          DateTime.now().toUtc(),
      updatedAt:
          TimeUtils.parseIsoUtc(map['updated_at'] as String?) ??
          DateTime.now().toUtc(),
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'full_name': fullName,
    'family_name': familyName,
    'address': address,
    'gender': gender,
    'birth_date': birthDateYmd,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': updatedAt.toUtc().toIso8601String(),
  };
}

/// Patient row read from `v_patient_summary`, including session counts and latest finalized date.
class PatientSummary {
  const PatientSummary({
    required this.id,
    required this.fullName,
    this.familyName = '',
    this.address = '',
    required this.gender,
    this.birthDate,
    required this.createdAt,
    required this.updatedAt,
    this.sessionCount = 0,
    this.lastSessionDate,
  });

  final String id;
  final String fullName;
  final String familyName;
  final String address;
  final String gender;
  final DateTime? birthDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int sessionCount;
  final DateTime? lastSessionDate;

  String get shortId => id.length >= 8 ? id.substring(0, 8) : id;

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  int? ageYearsAt(DateTime reference) => toPatient().ageYearsAt(reference);

  Patient toPatient() => Patient(
    id: id,
    fullName: fullName,
    familyName: familyName,
    address: address,
    gender: gender,
    birthDate: birthDate,
    createdAt: createdAt,
    updatedAt: updatedAt,
  );

  factory PatientSummary.fromMap(Map<String, Object?> map) {
    return PatientSummary(
      id: map['id'] as String,
      fullName: map['full_name'] as String,
      familyName: (map['family_name'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      gender: map['gender'] as String,
      birthDate: TimeUtils.parseYmd(map['birth_date'] as String?),
      createdAt:
          TimeUtils.parseIsoUtc(map['created_at'] as String?) ??
          DateTime.now().toUtc(),
      updatedAt:
          TimeUtils.parseIsoUtc(map['updated_at'] as String?) ??
          DateTime.now().toUtc(),
      sessionCount: (map['session_count'] as num?)?.toInt() ?? 0,
      lastSessionDate: TimeUtils.parseYmd(map['last_session_date'] as String?),
    );
  }
}
