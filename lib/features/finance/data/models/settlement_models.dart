import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import 'advance_voucher_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Trạng thái của Phiếu quyết toán chi tiêu thực tế (US-54, US-55, US-56, US-12).
enum ExpenseSettlementStatusEnum {
  awaitingVerification('ChoDoiSoat', 'Chờ đối soát'),
  pendingReview('PendingReview', 'Chờ duyệt'),
  valid('Valid', 'Hợp lệ'),
  needsExplanation('NeedsExplanation', 'Cần giải trình'),
  settled('Settled', 'Đã hoàn tất');

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);

  const ExpenseSettlementStatusEnum(this.code, this._displayName);

  static ExpenseSettlementStatusEnum fromCode(String? code) {
    if (code == null) return ExpenseSettlementStatusEnum.awaitingVerification;
    final lower = code.toLowerCase();
    if (lower == 'pendingreview' || lower == 'cho_duyet') {
      return ExpenseSettlementStatusEnum.pendingReview;
    }
    if (lower == 'valid' || lower == 'hop_le') {
      return ExpenseSettlementStatusEnum.valid;
    }
    if (lower == 'needsexplanation' || lower == 'can_giai_trinh') {
      return ExpenseSettlementStatusEnum.needsExplanation;
    }
    if (lower == 'settled' || lower == 'da_tat_toan' || lower == 'datattoan') {
      return ExpenseSettlementStatusEnum.settled;
    }
    return ExpenseSettlementStatusEnum.values.firstWhere(
      (e) => e.code.toLowerCase() == lower,
      orElse: () => ExpenseSettlementStatusEnum.awaitingVerification,
    );
  }

  Color get badgeBackgroundColor {
    switch (this) {
      case ExpenseSettlementStatusEnum.awaitingVerification:
      case ExpenseSettlementStatusEnum.pendingReview:
        return const Color(0xFFFEF3C7); // Hổ phách nhạt
      case ExpenseSettlementStatusEnum.valid:
        return const Color(0xFFE0F2FE); // Xanh dương nhạt
      case ExpenseSettlementStatusEnum.needsExplanation:
        return const Color(0xFFFFDAD6); // Đỏ cảnh báo chặn khóa sổ
      case ExpenseSettlementStatusEnum.settled:
        return const Color(0xFFDCFCE7); // Xanh lục hoàn tất
    }
  }

  Color get badgeTextColor {
    switch (this) {
      case ExpenseSettlementStatusEnum.awaitingVerification:
      case ExpenseSettlementStatusEnum.pendingReview:
        return const Color(0xFFB45309);
      case ExpenseSettlementStatusEnum.valid:
        return const Color(0xFF0369A1);
      case ExpenseSettlementStatusEnum.needsExplanation:
        return const Color(0xFFBA1A1A);
      case ExpenseSettlementStatusEnum.settled:
        return const Color(0xFF15803D);
    }
  }

  Color get badgeBorderColor {
    switch (this) {
      case ExpenseSettlementStatusEnum.awaitingVerification:
      case ExpenseSettlementStatusEnum.pendingReview:
        return const Color(0xFFF59E0B);
      case ExpenseSettlementStatusEnum.valid:
        return const Color(0xFF38BDF8);
      case ExpenseSettlementStatusEnum.needsExplanation:
        return const Color(0xFFFCA5A5);
      case ExpenseSettlementStatusEnum.settled:
        return const Color(0xFF4ADE80);
    }
  }

  IconData get icon {
    switch (this) {
      case ExpenseSettlementStatusEnum.awaitingVerification:
      case ExpenseSettlementStatusEnum.pendingReview:
        return Icons.hourglass_top_rounded;
      case ExpenseSettlementStatusEnum.valid:
        return Icons.verified_outlined;
      case ExpenseSettlementStatusEnum.needsExplanation:
        return Icons.report_problem_outlined;
      case ExpenseSettlementStatusEnum.settled:
        return Icons.check_circle_outline_rounded;
    }
  }
}

/// DTO Phản hồi phiếu quyết toán chi tiêu thực tế từ Backend (SettlementResponse).
@immutable
class SettlementModel {
  final String settlementVoucherId;
  final String advanceVoucherId;
  final String? taskId;
  final String? taskName;
  final String? eventId;
  final String? eventName;
  final String? clanId;
  final String? recipientMemberId;
  final String? recipientName;
  final double advanceAmount;
  final double actualExpenseAmount;
  final double differenceAmount; // actual - advance (>0 chi thêm, <0 hoàn ứng)
  final String? invoiceAttachmentUrl;
  final String? expenseNotes;
  final AdvanceVoucherStatusEnum advanceVoucherStatus;
  final ExpenseSettlementStatusEnum settlementStatus;
  final String? submittedByAccountId;
  final String? treasurerAccountId;
  final String? treasurerName;
  final String? rejectionReason;
  final DateTime? settledAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SettlementModel({
    required this.settlementVoucherId,
    required this.advanceVoucherId,
    this.taskId,
    this.taskName,
    this.eventId,
    this.eventName,
    this.clanId,
    this.recipientMemberId,
    this.recipientName,
    required this.advanceAmount,
    required this.actualExpenseAmount,
    required this.differenceAmount,
    this.invoiceAttachmentUrl,
    this.expenseNotes,
    required this.advanceVoucherStatus,
    required this.settlementStatus,
    this.submittedByAccountId,
    this.treasurerAccountId,
    this.treasurerName,
    this.rejectionReason,
    this.settledAt,
    this.createdAt,
    this.updatedAt,
  });

  /// Chênh lệch > 0: Thực chi nhiều hơn tạm ứng -> Cần chi bù tiền thiếu
  bool get isDeficit => differenceAmount > 0;

  /// Chênh lệch < 0: Thực chi ít hơn tạm ứng -> Cần hoàn ứng tiền thừa
  bool get isRefund => differenceAmount < 0;

  /// Khớp đúng 0 đ
  bool get isExactMatch => differenceAmount == 0;

  /// Số tiền chênh lệch tuyệt đối
  double get absDifferenceAmount => differenceAmount.abs();

  String get formattedAdvanceAmount =>
      AppFormatters.formatVnd(advanceAmount.round());

  String get formattedActualExpenseAmount =>
      AppFormatters.formatVnd(actualExpenseAmount.round());

  String get formattedDifferenceAmount =>
      AppFormatters.formatVnd(absDifferenceAmount.round());

  String get differenceDescription {
    if (isDeficit) {
      return appTr('Quỹ cần chi bù $formattedDifferenceAmount');
    } else if (isRefund) {
      return appTr('Thành viên hoàn ứng $formattedDifferenceAmount');
    }
    return appTr('Khớp hoàn toàn (0 đ)');
  }

  /// Danh sách URLs nếu hóa đơn được lưu nhiều ảnh cách nhau dấu phẩy hoặc chấm phẩy
  List<String> get invoiceAttachmentUrls {
    if (invoiceAttachmentUrl == null || invoiceAttachmentUrl!.trim().isEmpty) {
      return const [];
    }
    return invoiceAttachmentUrl!
        .split(RegExp(r'[,;\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  factory SettlementModel.fromJson(Map<String, dynamic> json) {
    return SettlementModel(
      settlementVoucherId: json['settlementVoucherId'] as String? ?? '',
      advanceVoucherId: json['advanceVoucherId'] as String? ?? '',
      taskId: json['taskId'] as String?,
      taskName: json['taskName'] as String?,
      eventId: json['eventId'] as String?,
      eventName: json['eventName'] as String?,
      clanId: json['clanId'] as String?,
      recipientMemberId: json['recipientMemberId'] as String?,
      recipientName: json['recipientName'] as String?,
      advanceAmount: (json['advanceAmount'] as num?)?.toDouble() ?? 0.0,
      actualExpenseAmount:
          (json['actualExpenseAmount'] as num?)?.toDouble() ?? 0.0,
      differenceAmount: (json['differenceAmount'] as num?)?.toDouble() ?? 0.0,
      invoiceAttachmentUrl: json['invoiceAttachmentUrl'] as String?,
      expenseNotes: json['expenseNotes'] as String?,
      advanceVoucherStatus: AdvanceVoucherStatusEnum.fromCode(
        json['advanceVoucherStatus'] as String?,
      ),
      settlementStatus: ExpenseSettlementStatusEnum.fromCode(
        json['settlementStatus'] as String?,
      ),
      submittedByAccountId: json['submittedByAccountId'] as String?,
      treasurerAccountId: json['treasurerAccountId'] as String?,
      treasurerName: json['treasurerName'] as String?,
      rejectionReason: json['rejectionReason'] as String?,
      settledAt: json['settledAt'] != null
          ? DateTime.tryParse(json['settledAt'].toString())?.toLocal()
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())?.toLocal()
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())?.toLocal()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'settlementVoucherId': settlementVoucherId,
    'advanceVoucherId': advanceVoucherId,
    'taskId': taskId,
    'taskName': taskName,
    'eventId': eventId,
    'eventName': eventName,
    'clanId': clanId,
    'recipientMemberId': recipientMemberId,
    'recipientName': recipientName,
    'advanceAmount': advanceAmount,
    'actualExpenseAmount': actualExpenseAmount,
    'differenceAmount': differenceAmount,
    'invoiceAttachmentUrl': invoiceAttachmentUrl,
    'expenseNotes': expenseNotes,
    'advanceVoucherStatus': advanceVoucherStatus.code,
    'settlementStatus': settlementStatus.code,
    'submittedByAccountId': submittedByAccountId,
    'treasurerAccountId': treasurerAccountId,
    'treasurerName': treasurerName,
    'rejectionReason': rejectionReason,
    'settledAt': settledAt?.toUtc().toIso8601String(),
    'createdAt': createdAt?.toUtc().toIso8601String(),
    'updatedAt': updatedAt?.toUtc().toIso8601String(),
  };
}

/// DTO nộp ảnh hóa đơn / chứng từ thực tế (US-54).
class SubmitReceiptsRequestDto {
  final String advanceVoucherId;
  final double actualExpenseAmount;
  final String? expenseNotes;
  final String? invoiceAttachmentUrl;

  const SubmitReceiptsRequestDto({
    required this.advanceVoucherId,
    required this.actualExpenseAmount,
    this.expenseNotes,
    this.invoiceAttachmentUrl,
  });

  Map<String, dynamic> toJson() => {
    'advanceVoucherId': advanceVoucherId,
    'actualExpenseAmount': actualExpenseAmount,
    if (expenseNotes != null) 'expenseNotes': expenseNotes,
    if (invoiceAttachmentUrl != null)
      'invoiceAttachmentUrl': invoiceAttachmentUrl,
  };
}

/// DTO đối soát chứng từ thực chi và tự động sinh phiếu quyết toán (US-12).
class ReconcileSettlementRequestDto {
  final String advanceVoucherId;
  final double? actualExpenseAmount;
  final String? expenseNotes;

  const ReconcileSettlementRequestDto({
    required this.advanceVoucherId,
    this.actualExpenseAmount,
    this.expenseNotes,
  });

  Map<String, dynamic> toJson() => {
    'advanceVoucherId': advanceVoucherId,
    if (actualExpenseAmount != null) 'actualExpenseAmount': actualExpenseAmount,
    if (expenseNotes != null) 'expenseNotes': expenseNotes,
  };
}

/// DTO từ chối chứng từ chi: đổi status sang 'NeedsExplanation' và bật cờ chặn khóa sổ (US-55).
class RejectSettlementRequestDto {
  final String advanceVoucherId;
  final String rejectionReason;

  const RejectSettlementRequestDto({
    required this.advanceVoucherId,
    required this.rejectionReason,
  });

  Map<String, dynamic> toJson() => {
    'advanceVoucherId': advanceVoucherId,
    'rejectionReason': rejectionReason,
  };
}

/// DTO xác nhận nhận lại tiền thừa (hoàn ứng) hoặc chi bù tiền thiếu (US-56).
class ConfirmSettlementBalanceRequestDto {
  final String advanceVoucherId;
  final double? amount;
  final String? paymentMethod; // TIEN_MAT, CHUYEN_KHOAN
  final String? notes;

  const ConfirmSettlementBalanceRequestDto({
    required this.advanceVoucherId,
    this.amount,
    this.paymentMethod,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
    'advanceVoucherId': advanceVoucherId,
    if (amount != null) 'amount': amount,
    if (paymentMethod != null) 'paymentMethod': paymentMethod,
    if (notes != null) 'notes': notes,
  };
}
