import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

/// Model báo cáo tiền thẩm định điều kiện trước khi khóa sổ sự kiện (US-57).
/// Quét sạch các điểm nghẽn: chứng từ cần giải trình, tạm ứng chưa tất toán, công việc chưa xong.
@immutable
class EventLockPrecheckModel {
  final String eventId;
  final String eventName;
  final String status;
  final bool canClose;
  final String summaryMessage;
  final int needsExplanationCount;
  final List<PendingSettlementItemModel> needsExplanationVouchers;
  final int unsettledAdvanceCount;
  final List<UnsettledAdvanceItemModel> unsettledAdvanceVouchers;
  final int uncompletedTaskCount;
  final List<UncompletedTaskItemModel> uncompletedTasks;
  final DateTime? checkedAt;

  const EventLockPrecheckModel({
    required this.eventId,
    required this.eventName,
    required this.status,
    required this.canClose,
    required this.summaryMessage,
    required this.needsExplanationCount,
    required this.needsExplanationVouchers,
    required this.unsettledAdvanceCount,
    required this.unsettledAdvanceVouchers,
    required this.uncompletedTaskCount,
    required this.uncompletedTasks,
    this.checkedAt,
  });

  /// Tổng số điểm nghẽn chặn khóa sổ sự kiện
  int get totalBlockingCount =>
      needsExplanationCount + unsettledAdvanceCount + uncompletedTaskCount;

  factory EventLockPrecheckModel.fromJson(Map<String, dynamic> json) {
    return EventLockPrecheckModel(
      eventId: json['eventId'] as String? ?? '',
      eventName: json['eventName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      canClose: json['canClose'] as bool? ?? false,
      summaryMessage: json['summaryMessage'] as String? ?? '',
      needsExplanationCount:
          (json['needsExplanationCount'] as num?)?.toInt() ?? 0,
      needsExplanationVouchers:
          (json['needsExplanationVouchers'] as List<dynamic>?)
              ?.map(
                (e) => PendingSettlementItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      unsettledAdvanceCount:
          (json['unsettledAdvanceCount'] as num?)?.toInt() ?? 0,
      unsettledAdvanceVouchers:
          (json['unsettledAdvanceVouchers'] as List<dynamic>?)
              ?.map(
                (e) => UnsettledAdvanceItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      uncompletedTaskCount:
          (json['uncompletedTaskCount'] as num?)?.toInt() ?? 0,
      uncompletedTasks:
          (json['uncompletedTasks'] as List<dynamic>?)
              ?.map(
                (e) => UncompletedTaskItemModel.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      checkedAt: json['checkedAt'] != null
          ? DateTime.tryParse(json['checkedAt'].toString())?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'eventName': eventName,
    'status': status,
    'canClose': canClose,
    'summaryMessage': summaryMessage,
    'needsExplanationCount': needsExplanationCount,
    'needsExplanationVouchers': needsExplanationVouchers
        .map((e) => e.toJson())
        .toList(),
    'unsettledAdvanceCount': unsettledAdvanceCount,
    'unsettledAdvanceVouchers': unsettledAdvanceVouchers
        .map((e) => e.toJson())
        .toList(),
    'uncompletedTaskCount': uncompletedTaskCount,
    'uncompletedTasks': uncompletedTasks.map((e) => e.toJson()).toList(),
    'checkedAt': checkedAt?.toUtc().toIso8601String(),
  };
}

/// Chi tiết khoản chi bị từ chối / cần giải trình chặn khóa sổ (NeedsExplanation).
@immutable
class PendingSettlementItemModel {
  final String settlementVoucherId;
  final String advanceVoucherId;
  final String taskId;
  final String taskName;
  final String recipientMemberId;
  final String recipientMemberName;
  final double actualExpenseAmount;
  final double differenceAmount;
  final String status;
  final String rejectionReason;

  const PendingSettlementItemModel({
    required this.settlementVoucherId,
    required this.advanceVoucherId,
    required this.taskId,
    required this.taskName,
    required this.recipientMemberId,
    required this.recipientMemberName,
    required this.actualExpenseAmount,
    required this.differenceAmount,
    required this.status,
    required this.rejectionReason,
  });

  String get formattedActualExpense =>
      AppFormatters.formatVnd(actualExpenseAmount.round());

  String get formattedDifference =>
      AppFormatters.formatVnd(differenceAmount.abs().round());

  factory PendingSettlementItemModel.fromJson(Map<String, dynamic> json) {
    return PendingSettlementItemModel(
      settlementVoucherId: json['settlementVoucherId'] as String? ?? '',
      advanceVoucherId: json['advanceVoucherId'] as String? ?? '',
      taskId: json['taskId'] as String? ?? '',
      taskName: json['taskName'] as String? ?? '',
      recipientMemberId: json['recipientMemberId'] as String? ?? '',
      recipientMemberName: json['recipientMemberName'] as String? ?? '',
      actualExpenseAmount:
          (json['actualExpenseAmount'] as num?)?.toDouble() ?? 0.0,
      differenceAmount: (json['differenceAmount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? 'NeedsExplanation',
      rejectionReason: json['rejectionReason'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'settlementVoucherId': settlementVoucherId,
    'advanceVoucherId': advanceVoucherId,
    'taskId': taskId,
    'taskName': taskName,
    'recipientMemberId': recipientMemberId,
    'recipientMemberName': recipientMemberName,
    'actualExpenseAmount': actualExpenseAmount,
    'differenceAmount': differenceAmount,
    'status': status,
    'rejectionReason': rejectionReason,
  };
}

/// Chi tiết khoản tạm ứng chưa được tất toán hoàn tất.
@immutable
class UnsettledAdvanceItemModel {
  final String advanceVoucherId;
  final String taskId;
  final String taskName;
  final String recipientMemberId;
  final String recipientMemberName;
  final double advanceAmount;
  final String status;
  final DateTime? settlementDeadline;

  const UnsettledAdvanceItemModel({
    required this.advanceVoucherId,
    required this.taskId,
    required this.taskName,
    required this.recipientMemberId,
    required this.recipientMemberName,
    required this.advanceAmount,
    required this.status,
    this.settlementDeadline,
  });

  String get formattedAdvanceAmount =>
      AppFormatters.formatVnd(advanceAmount.round());

  String get formattedDeadline => settlementDeadline != null
      ? AppFormatters.formatDate(settlementDeadline!)
      : appTr('Chưa đặt');

  factory UnsettledAdvanceItemModel.fromJson(Map<String, dynamic> json) {
    return UnsettledAdvanceItemModel(
      advanceVoucherId: json['advanceVoucherId'] as String? ?? '',
      taskId: json['taskId'] as String? ?? '',
      taskName: json['taskName'] as String? ?? '',
      recipientMemberId: json['recipientMemberId'] as String? ?? '',
      recipientMemberName: json['recipientMemberName'] as String? ?? '',
      advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      status: json['status'] as String? ?? '',
      settlementDeadline: json['settlementDeadline'] != null
          ? DateTime.tryParse(json['settlementDeadline'].toString())?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'advanceVoucherId': advanceVoucherId,
    'taskId': taskId,
    'taskName': taskName,
    'recipientMemberId': recipientMemberId,
    'recipientMemberName': recipientMemberName,
    'advanceAmount': advanceAmount,
    'status': status,
    'settlementDeadline': settlementDeadline?.toUtc().toIso8601String(),
  };
}

/// Chi tiết công việc sự kiện chưa hoàn thành.
@immutable
class UncompletedTaskItemModel {
  final String taskId;
  final String taskName;
  final String status;
  final String? assignedMemberId;
  final String? assignedMemberName;
  final DateTime? deadline;

  const UncompletedTaskItemModel({
    required this.taskId,
    required this.taskName,
    required this.status,
    this.assignedMemberId,
    this.assignedMemberName,
    this.deadline,
  });

  String get formattedDeadline => deadline != null
      ? AppFormatters.formatDate(deadline!)
      : appTr('Không có hạn chót');

  factory UncompletedTaskItemModel.fromJson(Map<String, dynamic> json) {
    return UncompletedTaskItemModel(
      taskId: json['taskId'] as String? ?? '',
      taskName: json['taskName'] as String? ?? '',
      status: json['status'] as String? ?? '',
      assignedMemberId: json['assignedMemberId'] as String?,
      assignedMemberName: json['assignedMemberName'] as String?,
      deadline: json['deadline'] != null
          ? DateTime.tryParse(json['deadline'].toString())?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'taskId': taskId,
    'taskName': taskName,
    'status': status,
    'assignedMemberId': assignedMemberId,
    'assignedMemberName': assignedMemberName,
    'deadline': deadline?.toUtc().toIso8601String(),
  };
}
