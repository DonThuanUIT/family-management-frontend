import 'package:flutter/foundation.dart';

double? _parseNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}

int? _parseNullableInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

DateTime? _parseNullableDateTime(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  if (value is String && value.trim().isNotEmpty) {
    return DateTime.tryParse(value.trim());
  }
  return null;
}

@immutable
class DeathAnniversaryEventSuggestionDto {
  final String suggestionId;
  final String memberId;
  final String eventName;
  final DateTime? eventDatetime;
  final String? eventDateLunar;
  final String? location;
  final double? estimatedBudget;
  final String? description;
  final int daysRemaining;

  const DeathAnniversaryEventSuggestionDto({
    required this.suggestionId,
    required this.memberId,
    required this.eventName,
    this.eventDatetime,
    this.eventDateLunar,
    this.location,
    this.estimatedBudget,
    this.description,
    this.daysRemaining = 0,
  });

  factory DeathAnniversaryEventSuggestionDto.fromJson(
    Map<String, dynamic> json,
  ) {
    final requestBody = json['requestBody'] is Map<String, dynamic>
        ? json['requestBody'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return DeathAnniversaryEventSuggestionDto(
      suggestionId: (json['suggestionId'] as String?)?.trim() ?? '',
      memberId: (json['memberId'] as String?)?.trim() ?? '',
      eventName:
          (json['eventName'] as String?)?.trim() ??
          (requestBody['eventName'] as String?)?.trim() ??
          '',
      eventDatetime: _parseNullableDateTime(
        json['eventDatetime'] ?? requestBody['eventDatetime'],
      ),
      eventDateLunar:
          (json['eventDateLunar'] as String?)?.trim() ??
          (requestBody['eventDateLunar'] as String?)?.trim(),
      location:
          (json['location'] as String?)?.trim() ??
          (requestBody['location'] as String?)?.trim(),
      estimatedBudget: _parseNullableDouble(
        json['estimatedBudget'] ?? requestBody['estimatedBudget'],
      ),
      description:
          (json['description'] as String?)?.trim() ??
          (requestBody['description'] as String?)?.trim(),
      daysRemaining: _parseNullableInt(json['daysRemaining']) ?? 0,
    );
  }
}

@immutable
class DeathAnniversaryDto {
  final String memberId;
  final String memberFullName;
  final int? generation;
  final String? branchId;
  final String? branchName;
  final DateTime? deathDate;
  final String? deathDateLunar;
  final int? lunarDay;
  final int? lunarMonth;
  final bool leapMonth;
  final int? anniversaryYear;
  final DateTime? anniversaryDate;
  final int daysRemaining;
  final int? milestoneDays;
  final bool reminderTriggered;
  final bool alreadyReminded;
  final DeathAnniversaryEventSuggestionDto? suggestion;
  final DateTime? computedAt;

  const DeathAnniversaryDto({
    required this.memberId,
    required this.memberFullName,
    this.generation,
    this.branchId,
    this.branchName,
    this.deathDate,
    this.deathDateLunar,
    this.lunarDay,
    this.lunarMonth,
    this.leapMonth = false,
    this.anniversaryYear,
    this.anniversaryDate,
    this.daysRemaining = 0,
    this.milestoneDays,
    this.reminderTriggered = false,
    this.alreadyReminded = false,
    this.suggestion,
    this.computedAt,
  });

  bool get isReminded => alreadyReminded || reminderTriggered;

  factory DeathAnniversaryDto.fromJson(Map<String, dynamic> json) {
    return DeathAnniversaryDto(
      memberId: (json['memberId'] as String?)?.trim() ?? '',
      memberFullName: (json['memberFullName'] as String?)?.trim() ?? '',
      generation: _parseNullableInt(json['generation']),
      branchId: (json['branchId'] as String?)?.trim(),
      branchName: (json['branchName'] as String?)?.trim(),
      deathDate: _parseNullableDateTime(json['deathDate']),
      deathDateLunar: (json['deathDateLunar'] as String?)?.trim(),
      lunarDay: _parseNullableInt(json['lunarDay']),
      lunarMonth: _parseNullableInt(json['lunarMonth']),
      leapMonth: json['leapMonth'] == true,
      anniversaryYear: _parseNullableInt(json['anniversaryYear']),
      anniversaryDate: _parseNullableDateTime(json['anniversaryDate']),
      daysRemaining: _parseNullableInt(json['daysRemaining']) ?? 0,
      milestoneDays: _parseNullableInt(json['milestoneDays']),
      reminderTriggered: json['reminderTriggered'] == true,
      alreadyReminded: json['alreadyReminded'] == true,
      suggestion: json['suggestion'] is Map<String, dynamic>
          ? DeathAnniversaryEventSuggestionDto.fromJson(
              json['suggestion'] as Map<String, dynamic>,
            )
          : null,
      computedAt: _parseNullableDateTime(json['computedAt']),
    );
  }
}

@immutable
class DeathAnniversaryReminderDto {
  final String reminderId;
  final String memberId;
  final int? anniversaryYear;
  final int? lunarYear;
  final int milestoneDays;
  final DateTime? anniversaryDate;
  final DateTime? triggerDate;
  final int recipientCount;

  const DeathAnniversaryReminderDto({
    required this.reminderId,
    required this.memberId,
    this.anniversaryYear,
    this.lunarYear,
    this.milestoneDays = 0,
    this.anniversaryDate,
    this.triggerDate,
    this.recipientCount = 0,
  });

  factory DeathAnniversaryReminderDto.fromJson(Map<String, dynamic> json) {
    return DeathAnniversaryReminderDto(
      reminderId: (json['reminderId'] as String?)?.trim() ?? '',
      memberId: (json['memberId'] as String?)?.trim() ?? '',
      anniversaryYear: _parseNullableInt(json['anniversaryYear']),
      lunarYear: _parseNullableInt(json['lunarYear']),
      milestoneDays: _parseNullableInt(json['milestoneDays']) ?? 0,
      anniversaryDate: _parseNullableDateTime(json['anniversaryDate']),
      triggerDate: _parseNullableDateTime(json['triggerDate']),
      recipientCount: _parseNullableInt(json['recipientCount']) ?? 0,
    );
  }
}

@immutable
class DeathAnniversaryScanResultDto {
  final int remindersSent;
  final String clanId;
  final String referenceDate;

  const DeathAnniversaryScanResultDto({
    required this.remindersSent,
    required this.clanId,
    required this.referenceDate,
  });

  factory DeathAnniversaryScanResultDto.fromJson(Map<String, dynamic> json) {
    return DeathAnniversaryScanResultDto(
      remindersSent: _parseNullableInt(json['remindersSent']) ?? 0,
      clanId: (json['clanId'] as String?)?.trim() ?? '',
      referenceDate: (json['referenceDate'] as String?)?.trim() ?? '',
    );
  }
}
