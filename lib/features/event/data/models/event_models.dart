import 'package:intl/intl.dart';

import '../../../../core/security/rbac_models.dart';

/// Model nhân sự ban tổ chức được chỉ định cho sự kiện (`event_personnel`).
class EventPersonnelModel {
  final String memberId;
  final String? memberName;
  final String
  eventRole; // 'HeadOfOrganizer', 'EventTreasurer', 'OrganizerMember'
  final bool isReadOnly;
  final DateTime? assignedAt;

  const EventPersonnelModel({
    required this.memberId,
    this.memberName,
    required this.eventRole,
    this.isReadOnly = false,
    this.assignedAt,
  });

  EventContextualRole? get roleEnum => EventContextualRole.fromCode(eventRole);

  String get roleDisplayName {
    return roleEnum?.displayName ?? eventRole;
  }

  factory EventPersonnelModel.fromJson(Map<String, dynamic> json) {
    return EventPersonnelModel(
      memberId: (json['memberId'] as String?) ?? '',
      memberName: json['memberName'] as String?,
      eventRole: (json['eventRole'] as String?) ?? '',
      isReadOnly: (json['isReadOnly'] as bool?) ?? false,
      assignedAt: (json['assignedDate'] ?? json['assignedAt']) != null
          ? DateTime.tryParse(
              (json['assignedDate'] ?? json['assignedAt']).toString(),
            )
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'memberId': memberId,
    'eventRole': eventRole,
  };
}

/// Registration request and review payloads (US-06 / US-41).
class RegistrationChange {
  final String action;
  final Map<String, dynamic> body;
  const RegistrationChange._(this.action, this.body);

  RegistrationChange.modify(
    UpdateRegistrationRequestDto proposal,
    String reason,
  ) : this._('request-modification', {
        'proposedTotalAttendees': proposal.totalAttendees,
        'proposedVegetarianMeals': proposal.vegetarianMeals,
        'proposedSavoryMeals': proposal.savoryMeals,
        'proposedDietaryRequirements': proposal.dietaryRequirements,
        'proposedTransportationNotes': proposal.transportationNotes,
        'modificationReason': reason.trim(),
      });

  RegistrationChange.cancel(String reason)
    : this._('request-cancellation', {'cancellationReason': reason.trim()});

  RegistrationChange.review(bool approved, String reason)
    : this._('review', {
        'approved': approved,
        if (!approved) 'rejectionReason': reason.trim(),
      });
}

/// Thông tin đăng ký tham dự sự kiện của hộ gia đình.
class RegistrationModel {
  final int? proposedTotalAttendees;
  final int? proposedVegetarianMeals;
  final int? proposedSavoryMeals;
  final String? proposedDietaryRequirements;
  final String? proposedTransportationNotes;
  final String? modificationReason;
  final String? rejectionReason;
  final String? reviewedAt;

  final String registrationId;
  final String eventId;
  final String representativeMemberId;
  final String representativeMemberName;
  final int totalAttendees;
  final int vegetarianMeals;
  final int savoryMeals;
  final String? dietaryRequirements;
  final String? transportationNotes;
  final String status;

  const RegistrationModel({
    this.proposedTotalAttendees,
    this.proposedVegetarianMeals,
    this.proposedSavoryMeals,
    this.proposedDietaryRequirements,
    this.proposedTransportationNotes,
    this.modificationReason,
    this.rejectionReason,
    this.reviewedAt,

    required this.registrationId,
    required this.eventId,
    required this.representativeMemberId,
    required this.representativeMemberName,
    required this.totalAttendees,
    required this.vegetarianMeals,
    required this.savoryMeals,
    this.dietaryRequirements,
    this.transportationNotes,
    required this.status,
  });

  bool get pending =>
      status == 'PendingCancellation' || status == 'PendingModification';
  bool get isCancelled => status == 'Cancelled';

  factory RegistrationModel.fromJson(Map<String, dynamic> json) {
    return RegistrationModel(
      proposedTotalAttendees: (json['proposedTotalAttendees'] as num?)?.toInt(),
      proposedVegetarianMeals: (json['proposedVegetarianMeals'] as num?)
          ?.toInt(),
      proposedSavoryMeals: (json['proposedSavoryMeals'] as num?)?.toInt(),
      proposedDietaryRequirements: json['proposedDietaryRequirements']
          ?.toString(),
      proposedTransportationNotes: json['proposedTransportationNotes']
          ?.toString(),
      modificationReason: json['modificationReason']?.toString(),
      rejectionReason: json['rejectionReason']?.toString(),
      reviewedAt: json['reviewedAt']?.toString(),

      registrationId: json['registrationId']?.toString() ?? '',
      eventId: json['eventId']?.toString() ?? '',
      representativeMemberId: json['representativeMemberId']?.toString() ?? '',
      representativeMemberName:
          json['representativeMemberName']?.toString() ?? '',
      totalAttendees: (json['totalAttendees'] as num?)?.toInt() ?? 1,
      vegetarianMeals: (json['vegetarianMeals'] as num?)?.toInt() ?? 0,
      savoryMeals: (json['savoryMeals'] as num?)?.toInt() ?? 0,
      dietaryRequirements: json['dietaryRequirements']?.toString(),
      transportationNotes: json['transportationNotes']?.toString(),
      status: json['status']?.toString() ?? 'Confirmed',
    );
  }
}

/// DTO nộp đăng ký tham dự mới (`POST /api/v1/events/{eventId}/registrations`).
class RegisterAttendeesRequestDto {
  final int totalAttendees;
  final int vegetarianMeals;
  final int savoryMeals;
  final String? dietaryRequirements;
  final String? transportationNotes;

  const RegisterAttendeesRequestDto({
    required this.totalAttendees,
    this.vegetarianMeals = 0,
    this.savoryMeals = 0,
    this.dietaryRequirements,
    this.transportationNotes,
  });

  Map<String, dynamic> toJson() => {
    'totalAttendees': totalAttendees,
    'vegetarianMeals': vegetarianMeals,
    'savoryMeals': savoryMeals,
    if (dietaryRequirements != null && dietaryRequirements!.trim().isNotEmpty)
      'dietaryRequirements': dietaryRequirements!.trim(),
    if (transportationNotes != null && transportationNotes!.trim().isNotEmpty)
      'transportationNotes': transportationNotes!.trim(),
  };
}

/// DTO cập nhật đăng ký tham dự trước khi chốt (`PUT /api/v1/registrations/{id}` - US-41).
class UpdateRegistrationRequestDto {
  final int totalAttendees;
  final int vegetarianMeals;
  final int savoryMeals;
  final String? dietaryRequirements;
  final String? transportationNotes;

  const UpdateRegistrationRequestDto({
    required this.totalAttendees,
    this.vegetarianMeals = 0,
    this.savoryMeals = 0,
    this.dietaryRequirements,
    this.transportationNotes,
  });

  Map<String, dynamic> toJson() => {
    'totalAttendees': totalAttendees,
    'vegetarianMeals': vegetarianMeals,
    'savoryMeals': savoryMeals,
    if (dietaryRequirements != null && dietaryRequirements!.trim().isNotEmpty)
      'dietaryRequirements': dietaryRequirements!.trim(),
    if (transportationNotes != null && transportationNotes!.trim().isNotEmpty)
      'transportationNotes': transportationNotes!.trim(),
  };
}

/// Model bản ghi thông báo sự kiện (`event_notifications` - US-22).
class EventNotificationModel {
  final String notificationId;
  final String eventId;
  final String title;
  final String? contentChanges;
  final DateTime sentTime;
  final String? triggeredBy;

  const EventNotificationModel({
    required this.notificationId,
    required this.eventId,
    required this.title,
    this.contentChanges,
    required this.sentTime,
    this.triggeredBy,
  });

  factory EventNotificationModel.fromJson(Map<String, dynamic> json) {
    return EventNotificationModel(
      notificationId: (json['notificationId'] as String?) ?? '',
      eventId: (json['eventId'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      contentChanges: json['contentChanges'] as String?,
      sentTime: json['sentTime'] != null
          ? DateTime.tryParse(json['sentTime'].toString())?.toLocal() ??
                DateTime.now()
          : DateTime.now(),
      triggeredBy: json['triggeredBy'] as String?,
    );
  }

  String get formattedSentTime {
    return DateFormat('HH:mm - dd/MM/yyyy').format(sentTime.toLocal());
  }
}

/// Model Sự Kiện Dòng Họ (`events`).
class EventModel implements EventPersonnelSnapshot {
  final String eventId;
  final String eventName;
  final String? description;
  final DateTime eventDatetime;
  final String? eventDateLunar;
  final String location;
  final double estimatedBudget;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? closedAt;
  final List<EventPersonnelModel> personnel;
  @override
  final bool includesPersonnel;

  // Metadata mở rộng phục vụ hiển thị UI sinh động
  final int registeredHouseholds;
  final int banquetTables;
  final int completedTasks;
  final int totalTasks;
  final double donatedAmount;

  // Cấu hình hạn chót đăng ký & sức chứa tối đa (US-43)
  final DateTime? registrationDeadline;
  final int? maxCapacity;
  final int currentAttendees;
  final int? remainingSlots;

  const EventModel({
    required this.eventId,
    required this.eventName,
    this.description,
    required this.eventDatetime,
    this.eventDateLunar,
    required this.location,
    this.estimatedBudget = 0.0,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.closedAt,
    this.personnel = const [],
    this.includesPersonnel = true,
    this.registeredHouseholds = 0,
    this.banquetTables = 0,
    this.completedTasks = 0,
    this.totalTasks = 0,
    this.donatedAmount = 0.0,
    this.registrationDeadline,
    this.maxCapacity,
    this.currentAttendees = 0,
    this.remainingSlots,
  });

  bool get isRegistrationDeadlinePassed =>
      registrationDeadline != null &&
      !DateTime.now().isBefore(registrationDeadline!);

  int? get effectiveRemainingSlots {
    if (remainingSlots != null) return remainingSlots;
    if (maxCapacity == null) return null;
    final left = maxCapacity! - currentAttendees;
    return left < 0 ? 0 : left;
  }

  bool get isCapacityFull =>
      maxCapacity != null && (effectiveRemainingSlots ?? 0) <= 0;

  EventLifecycleStatus get lifecycleStatus =>
      EventLifecycleStatus.fromCode(status);

  bool get isClosed => lifecycleStatus == EventLifecycleStatus.closed;

  String get formattedSolarDate {
    return DateFormat('dd/MM/yyyy').format(eventDatetime);
  }

  String get formattedSolarTime {
    return DateFormat('HH:mm').format(eventDatetime);
  }

  String get formattedSolarDayMonth {
    return DateFormat('dd/MM').format(eventDatetime);
  }

  String get formattedBudgetMillion {
    if (estimatedBudget <= 0) return '0 Tr';
    final million = estimatedBudget / 1000000;
    return '${million.toStringAsFixed(million.truncateToDouble() == million ? 0 : 1)} Tr';
  }

  String get formattedDonatedMillion {
    if (donatedAmount <= 0) return '0 Tr';
    final million = donatedAmount / 1000000;
    return '${million.toStringAsFixed(million.truncateToDouble() == million ? 0 : 1)} Tr';
  }

  double get taskProgress {
    if (totalTasks <= 0) return 0.0;
    return (completedTasks / totalTasks).clamp(0.0, 1.0);
  }

  /// Tìm Trưởng Ban Tổ Chức
  EventPersonnelModel? get headOfOrganizer {
    for (final p in personnel) {
      if (p.eventRole == 'HeadOfOrganizer') return p;
    }
    return null;
  }

  /// Tìm Thủ Quỹ Sự Kiện
  EventPersonnelModel? get eventTreasurer {
    for (final p in personnel) {
      if (p.eventRole == 'EventTreasurer') return p;
    }
    return null;
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    final personnelList =
        (json['personnel'] as List<dynamic>?)
            ?.map(
              (e) => EventPersonnelModel.fromJson(e as Map<String, dynamic>),
            )
            .toList() ??
        [];

    final estimatedBudgetNum = json['estimatedBudget'];
    final double budget = estimatedBudgetNum is num
        ? estimatedBudgetNum.toDouble()
        : double.tryParse(estimatedBudgetNum?.toString() ?? '0') ?? 0.0;

    return EventModel(
      eventId: (json['eventId'] as String?) ?? '',
      eventName: (json['eventName'] as String?) ?? '',
      description: json['description'] as String?,
      eventDatetime: json['eventDatetime'] != null
          ? DateTime.tryParse(json['eventDatetime'].toString())?.toLocal() ??
                DateTime.now()
          : DateTime.now(),
      eventDateLunar: json['eventDateLunar'] as String?,
      location: (json['location'] as String?) ?? '',
      estimatedBudget: budget,
      status: (json['status'] as String?) ?? 'Draft',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
                DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())?.toLocal() ??
                DateTime.now()
          : DateTime.now(),
      closedAt: json['closedAt'] != null
          ? DateTime.tryParse(json['closedAt'].toString())?.toLocal()
          : null,
      personnel: personnelList,
      includesPersonnel: json['personnel'] != null,
      registeredHouseholds:
          (json['registeredHouseholds'] as num?)?.toInt() ?? 0,
      banquetTables: (json['banquetTables'] as num?)?.toInt() ?? 0,
      completedTasks: (json['completedTasks'] as num?)?.toInt() ?? 0,
      totalTasks: (json['totalTasks'] as num?)?.toInt() ?? 0,
      donatedAmount: (json['donatedAmount'] as num?)?.toDouble() ?? 0.0,
      registrationDeadline: json['registrationDeadline'] != null
          ? DateTime.tryParse(json['registrationDeadline'].toString())
                ?.toLocal()
          : null,
      maxCapacity: (json['maxCapacity'] as num?)?.toInt(),
      currentAttendees: (json['currentAttendees'] as num?)?.toInt() ?? 0,
      remainingSlots: (json['remainingSlots'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'eventName': eventName,
    'description': description,
    'eventDatetime': eventDatetime.toIso8601String(),
    'eventDateLunar': eventDateLunar,
    'location': location,
    'estimatedBudget': estimatedBudget,
    'status': status,
  };

  EventModel copyWith({
    String? eventName,
    String? description,
    DateTime? eventDatetime,
    String? eventDateLunar,
    String? location,
    double? estimatedBudget,
    String? status,
    List<EventPersonnelModel>? personnel,
    int? registeredHouseholds,
    int? banquetTables,
    int? completedTasks,
    int? totalTasks,
    double? donatedAmount,
    DateTime? registrationDeadline,
    int? maxCapacity,
    int? currentAttendees,
    int? remainingSlots,
  }) {
    return EventModel(
      eventId: eventId,
      eventName: eventName ?? this.eventName,
      description: description ?? this.description,
      eventDatetime: eventDatetime ?? this.eventDatetime,
      eventDateLunar: eventDateLunar ?? this.eventDateLunar,
      location: location ?? this.location,
      estimatedBudget: estimatedBudget ?? this.estimatedBudget,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      closedAt: status == 'Closed' ? (closedAt ?? DateTime.now()) : closedAt,
      personnel: personnel ?? this.personnel,
      includesPersonnel: personnel != null || includesPersonnel,
      registeredHouseholds: registeredHouseholds ?? this.registeredHouseholds,
      banquetTables: banquetTables ?? this.banquetTables,
      completedTasks: completedTasks ?? this.completedTasks,
      totalTasks: totalTasks ?? this.totalTasks,
      donatedAmount: donatedAmount ?? this.donatedAmount,
      registrationDeadline: registrationDeadline ?? this.registrationDeadline,
      maxCapacity: maxCapacity ?? this.maxCapacity,
      currentAttendees: currentAttendees ?? this.currentAttendees,
      remainingSlots: remainingSlots ?? this.remainingSlots,
    );
  }
}

/// DTO khởi tạo sự kiện mới (`POST /api/v1/events`).
class CreateEventRequestDto {
  final String eventName;
  final String? description;
  final DateTime eventDatetime;
  final String? eventDateLunar;
  final String location;
  final double estimatedBudget;
  final DateTime? registrationDeadline;
  final int? maxCapacity;

  const CreateEventRequestDto({
    required this.eventName,
    this.description,
    required this.eventDatetime,
    this.eventDateLunar,
    required this.location,
    this.estimatedBudget = 0.0,
    this.registrationDeadline,
    this.maxCapacity,
  });

  Map<String, dynamic> toJson() => {
    'eventName': eventName.trim(),
    if (description != null && description!.trim().isNotEmpty)
      'description': description!.trim(),
    'eventDatetime': eventDatetime.toUtc().toIso8601String(),
    if (eventDateLunar != null && eventDateLunar!.trim().isNotEmpty)
      'eventDateLunar': eventDateLunar!.trim(),
    'location': location.trim(),
    'estimatedBudget': estimatedBudget,
    if (registrationDeadline != null)
      'registrationDeadline': registrationDeadline!.toUtc().toIso8601String(),
    if (maxCapacity != null) 'maxCapacity': maxCapacity,
  };
}

/// DTO cập nhật sự kiện (`PUT /api/v1/events/{eventId}` - US-22).
class UpdateEventRequestDto {
  final String eventName;
  final String? description;
  final DateTime eventDatetime;
  final String? eventDateLunar;
  final String location;
  final double estimatedBudget;
  final DateTime? registrationDeadline;
  final int? maxCapacity;

  const UpdateEventRequestDto({
    required this.eventName,
    this.description,
    required this.eventDatetime,
    this.eventDateLunar,
    required this.location,
    this.estimatedBudget = 0.0,
    this.registrationDeadline,
    this.maxCapacity,
  });

  Map<String, dynamic> toJson() => {
    'eventName': eventName.trim(),
    if (description != null && description!.trim().isNotEmpty)
      'description': description!.trim(),
    'eventDatetime': eventDatetime.toUtc().toIso8601String(),
    if (eventDateLunar != null && eventDateLunar!.trim().isNotEmpty)
      'eventDateLunar': eventDateLunar!.trim(),
    'location': location.trim(),
    'estimatedBudget': estimatedBudget,
    'registrationDeadline': registrationDeadline?.toUtc().toIso8601String(),
    'maxCapacity': maxCapacity,
  };
}

/// DTO chuyển đổi trạng thái vòng đời (`PATCH /api/v1/events/{eventId}/status`).
class UpdateEventStatusRequestDto {
  final String newStatus;

  const UpdateEventStatusRequestDto({required this.newStatus});

  Map<String, dynamic> toJson() => {'status': newStatus};
}

/// DTO chỉ định nhân sự (`POST /api/v1/events/{eventId}/personnel`).
class AssignPersonnelRequestDto {
  final List<({String memberId, String role})> personnel;

  const AssignPersonnelRequestDto({required this.personnel});

  Map<String, dynamic> toJson() => {
    'personnel': [
      for (final item in personnel)
        {'memberId': item.memberId, 'role': item.role},
    ],
  };
}

/// Tùy chọn chi/nhánh trong bộ lọc Dashboard Hậu Cần (US-42).
class LogisticsBranchOptionModel {
  final String branchId;
  final String branchName;

  const LogisticsBranchOptionModel({
    required this.branchId,
    required this.branchName,
  });

  factory LogisticsBranchOptionModel.fromJson(Map<String, dynamic> json) {
    return LogisticsBranchOptionModel(
      branchId: json['branchId']?.toString() ?? '',
      branchName: json['branchName']?.toString() ?? '',
    );
  }
}

/// Chi tiết từng hộ đăng ký trong Dashboard Hậu Cần (US-42).
class RegisteredAttendeeModel {
  final String memberId;
  final String fullName;
  const RegisteredAttendeeModel({
    required this.memberId,
    required this.fullName,
  });
  factory RegisteredAttendeeModel.fromJson(Map<String, dynamic> json) =>
      RegisteredAttendeeModel(
        memberId: json['memberId']?.toString() ?? '',
        fullName: json['fullName']?.toString() ?? '',
      );
}

class HouseholdLogisticsItemModel {
  final String registrationId;
  final String representativeMemberId;
  final String representativeName;
  final String? branchId;
  final String? branchName;
  final int totalAttendees;
  final int savoryMeals;
  final int vegetarianMeals;
  final int shuttleSeats;
  final String? dietaryRequirements;
  final String? transportationNotes;
  final String status;
  final DateTime? registrationDate;
  final List<RegisteredAttendeeModel> attendingMembers;
  final int unnamedAttendees;

  const HouseholdLogisticsItemModel({
    required this.registrationId,
    required this.representativeMemberId,
    required this.representativeName,
    this.branchId,
    this.branchName,
    required this.totalAttendees,
    required this.savoryMeals,
    required this.vegetarianMeals,
    required this.shuttleSeats,
    this.dietaryRequirements,
    this.transportationNotes,
    required this.status,
    this.registrationDate,
    this.attendingMembers = const [],
    this.unnamedAttendees = 0,
  });

  factory HouseholdLogisticsItemModel.fromJson(Map<String, dynamic> json) {
    return HouseholdLogisticsItemModel(
      registrationId: json['registrationId']?.toString() ?? '',
      representativeMemberId: json['representativeMemberId']?.toString() ?? '',
      representativeName: json['representativeName']?.toString() ?? '',
      branchId: json['branchId']?.toString(),
      branchName: json['branchName']?.toString(),
      totalAttendees: (json['totalAttendees'] as num?)?.toInt() ?? 0,
      savoryMeals: (json['savoryMeals'] as num?)?.toInt() ?? 0,
      vegetarianMeals: (json['vegetarianMeals'] as num?)?.toInt() ?? 0,
      shuttleSeats: (json['shuttleSeats'] as num?)?.toInt() ?? 0,
      dietaryRequirements: json['dietaryRequirements']?.toString(),
      transportationNotes: json['transportationNotes']?.toString(),
      status: json['status']?.toString() ?? 'Confirmed',
      attendingMembers: (json['attendingMembers'] as List<dynamic>? ?? const [])
          .map(
            (e) => RegisteredAttendeeModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      unnamedAttendees:
          (json['unnamedAttendees'] as num?)?.toInt() ??
          (json['totalAttendees'] as num?)?.toInt() ??
          0,
      registrationDate: json['registrationDate'] != null
          ? DateTime.tryParse(json['registrationDate'].toString())?.toLocal()
          : null,
    );
  }
}

/// DTO bảng tổng hợp hậu cần tức thời cho Ban tổ chức (US-42).
class EventLogisticsSummaryModel {
  final String eventId;
  final String eventName;
  final String? branchId;
  final String? branchName;
  final int totalRegistrations;
  final int totalAttendees;
  final int totalSavoryMeals;
  final int totalVegetarianMeals;
  final int totalShuttleSeats;
  final List<LogisticsBranchOptionModel> availableBranches;
  final List<HouseholdLogisticsItemModel> registrations;

  const EventLogisticsSummaryModel({
    required this.eventId,
    required this.eventName,
    this.branchId,
    this.branchName,
    required this.totalRegistrations,
    required this.totalAttendees,
    required this.totalSavoryMeals,
    required this.totalVegetarianMeals,
    required this.totalShuttleSeats,
    this.availableBranches = const [],
    this.registrations = const [],
  });

  factory EventLogisticsSummaryModel.fromJson(Map<String, dynamic> json) {
    return EventLogisticsSummaryModel(
      eventId: json['eventId']?.toString() ?? '',
      eventName: json['eventName']?.toString() ?? '',
      branchId: json['branchId']?.toString(),
      branchName: json['branchName']?.toString(),
      totalRegistrations: (json['totalRegistrations'] as num?)?.toInt() ?? 0,
      totalAttendees: (json['totalAttendees'] as num?)?.toInt() ?? 0,
      totalSavoryMeals: (json['totalSavoryMeals'] as num?)?.toInt() ?? 0,
      totalVegetarianMeals:
          (json['totalVegetarianMeals'] as num?)?.toInt() ?? 0,
      totalShuttleSeats: (json['totalShuttleSeats'] as num?)?.toInt() ?? 0,
      availableBranches:
          (json['availableBranches'] as List<dynamic>?)
              ?.map(
                (e) => LogisticsBranchOptionModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      registrations:
          (json['registrations'] as List<dynamic>?)
              ?.map(
                (e) => HouseholdLogisticsItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
    );
  }
}
