import '../../../../core/l10n/app_translator.dart';

// ignore_for_file: constant_identifier_names

export 'branch_recursive_contribution_models.dart';

enum PaymentMethod {
  Cash('Tiền mặt'),
  BankTransfer('Chuyển khoản VietQR');

  final String _displayName;
  String get displayName => appTr(_displayName);
  const PaymentMethod(this._displayName);

  static PaymentMethod fromString(String? val) {
    if (val == null) return PaymentMethod.Cash;
    final lower = val.toLowerCase();
    if (lower.contains('bank') ||
        lower.contains('transfer') ||
        lower.contains('qr')) {
      return PaymentMethod.BankTransfer;
    }
    return PaymentMethod.Cash;
  }
}

enum ConversionMethod {
  BtcBenchmark('Định mức BTC'),
  Invoice('Theo hóa đơn thực tế'),
  Agreement('Thỏa thuận gia tộc');

  final String _displayName;
  String get displayName => appTr(_displayName);
  const ConversionMethod(this._displayName);

  static ConversionMethod fromString(String? val) {
    if (val == null) return ConversionMethod.Agreement;
    for (final method in ConversionMethod.values) {
      if (method.name.toLowerCase() == val.toLowerCase()) {
        return method;
      }
    }
    return ConversionMethod.Agreement;
  }
}

enum InKindProcessingStatus {
  Pending('Chờ phân loại', 0xFFE65100, 0xFFFFF3E0),
  Consumed('Đã dùng cho sự kiện', 0xFF455A64, 0xFFECEFF1),
  Returned('Đã hoàn trả', 0xFF0277BD, 0xFFE1F5FE),
  AddedToCommonAssets('Đã nhập kho từ đường', 0xFF2E7D32, 0xFFE8F5E9);

  final String _displayName;
  String get displayName => appTr(_displayName);
  final int colorValue;
  final int bgColorValue;
  const InKindProcessingStatus(
    this._displayName,
    this.colorValue,
    this.bgColorValue,
  );

  static InKindProcessingStatus fromString(String? val) {
    if (val == null) return InKindProcessingStatus.Pending;
    for (final status in InKindProcessingStatus.values) {
      if (status.name.toLowerCase() == val.toLowerCase()) {
        return status;
      }
    }
    return InKindProcessingStatus.Pending;
  }
}

class MemberAllocationDto {
  final String memberId;
  final String memberName;
  final String generation;
  final double amount;
  final double percentage;

  const MemberAllocationDto({
    required this.memberId,
    required this.memberName,
    required this.generation,
    required this.amount,
    required this.percentage,
  });

  factory MemberAllocationDto.fromJson(Map<String, dynamic> json) {
    return MemberAllocationDto(
      memberId: (json['memberId'] ?? '') as String,
      memberName: (json['memberName'] ?? '') as String,
      generation: (json['generation'] ?? appTr('Thành viên')) as String,
      amount: ((json['recordedAmount'] ?? json['amount'] ?? 0) as num)
          .toDouble(),
      percentage: ((json['percentage'] ?? 100.0) as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'memberId': memberId,
      'memberName': memberName,
      'amount': amount,
      'recordedAmount': amount,
    };
  }
}

class ElectronicReceiptDto {
  final String receiptNumber;
  final String contributionId;
  final String eventId;
  final String? eventName;
  final String payerMemberId;
  final String? payerMemberName;
  final String receiverAccountId;
  final double amount;
  final String? amountInWords;
  final PaymentMethod paymentMethod;
  final DateTime? contributionDate;
  final List<MemberAllocationDto> allocations;

  const ElectronicReceiptDto({
    required this.receiptNumber,
    required this.contributionId,
    required this.eventId,
    this.eventName,
    required this.payerMemberId,
    this.payerMemberName,
    required this.receiverAccountId,
    required this.amount,
    this.amountInWords,
    required this.paymentMethod,
    this.contributionDate,
    this.allocations = const [],
  });

  factory ElectronicReceiptDto.fromJson(Map<String, dynamic> json) {
    final rawAlloc = json['allocations'] as List<dynamic>?;
    final allocList = rawAlloc != null
        ? rawAlloc
              .map(
                (e) => MemberAllocationDto.fromJson(e as Map<String, dynamic>),
              )
              .toList()
        : <MemberAllocationDto>[];

    DateTime? date;
    if (json['contributionDate'] != null) {
      date = DateTime.tryParse(json['contributionDate'].toString())?.toLocal();
    }

    return ElectronicReceiptDto(
      receiptNumber: (json['receiptNumber'] ?? '') as String,
      contributionId: (json['contributionId'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      payerMemberId: (json['payerMemberId'] ?? '') as String,
      payerMemberName: json['payerMemberName'] as String?,
      receiverAccountId: (json['receiverAccountId'] ?? '') as String,
      amount: ((json['amount'] ?? 0) as num).toDouble(),
      amountInWords: json['amountInWords'] as String?,
      paymentMethod: PaymentMethod.fromString(
        json['paymentMethod']?.toString(),
      ),
      contributionDate: date,
      allocations: allocList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'receiptNumber': receiptNumber,
      'contributionId': contributionId,
      'eventId': eventId,
      'eventName': eventName,
      'payerMemberId': payerMemberId,
      'payerMemberName': payerMemberName,
      'receiverAccountId': receiverAccountId,
      'amount': amount,
      'amountInWords': amountInWords,
      'paymentMethod': paymentMethod.name,
      'contributionDate': contributionDate?.toIso8601String(),
      'allocations': allocations.map((e) => e.toJson()).toList(),
    };
  }
}

class InKindElectronicReceiptDto {
  final String receiptNumber;
  final String contributionId;
  final String eventId;
  final String? eventName;
  final String payerMemberId;
  final String? payerMemberName;
  final String receiverAccountId;
  final String itemName;
  final double quantity;
  final String unit;
  final ConversionMethod conversionMethod;
  final double convertedMonetaryValue;
  final String? convertedMonetaryValueInWords;
  final InKindProcessingStatus processingStatus;
  final String? storageLocation;
  final DateTime? contributionDate;
  final List<MemberAllocationDto> allocations;

  const InKindElectronicReceiptDto({
    required this.receiptNumber,
    required this.contributionId,
    required this.eventId,
    this.eventName,
    required this.payerMemberId,
    this.payerMemberName,
    required this.receiverAccountId,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.conversionMethod,
    required this.convertedMonetaryValue,
    this.convertedMonetaryValueInWords,
    this.processingStatus = InKindProcessingStatus.Pending,
    this.storageLocation,
    this.contributionDate,
    this.allocations = const [],
  });

  factory InKindElectronicReceiptDto.fromJson(Map<String, dynamic> json) {
    final rawAlloc = json['allocations'] as List<dynamic>?;
    final allocList = rawAlloc != null
        ? rawAlloc
              .map(
                (e) => MemberAllocationDto.fromJson(e as Map<String, dynamic>),
              )
              .toList()
        : <MemberAllocationDto>[];

    DateTime? date;
    if (json['contributionDate'] != null) {
      date = DateTime.tryParse(json['contributionDate'].toString())?.toLocal();
    }

    return InKindElectronicReceiptDto(
      receiptNumber: (json['receiptNumber'] ?? '') as String,
      contributionId: (json['contributionId'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      payerMemberId: (json['payerMemberId'] ?? '') as String,
      payerMemberName: json['payerMemberName'] as String?,
      receiverAccountId: (json['receiverAccountId'] ?? '') as String,
      itemName: (json['itemName'] ?? '') as String,
      quantity: ((json['quantity'] ?? 1) as num).toDouble(),
      unit: (json['unit'] ?? appTr('món')) as String,
      conversionMethod: ConversionMethod.fromString(
        json['conversionMethod']?.toString(),
      ),
      convertedMonetaryValue: ((json['convertedMonetaryValue'] ?? 0) as num)
          .toDouble(),
      convertedMonetaryValueInWords:
          json['convertedMonetaryValueInWords'] as String?,
      processingStatus: InKindProcessingStatus.fromString(
        json['processingStatus']?.toString(),
      ),
      storageLocation: json['storageLocation'] as String?,
      contributionDate: date,
      allocations: allocList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'receiptNumber': receiptNumber,
      'contributionId': contributionId,
      'eventId': eventId,
      'eventName': eventName,
      'payerMemberId': payerMemberId,
      'payerMemberName': payerMemberName,
      'receiverAccountId': receiverAccountId,
      'itemName': itemName,
      'quantity': quantity,
      'unit': unit,
      'conversionMethod': conversionMethod.name,
      'convertedMonetaryValue': convertedMonetaryValue,
      'convertedMonetaryValueInWords': convertedMonetaryValueInWords,
      'processingStatus': processingStatus.name,
      'storageLocation': storageLocation,
      'contributionDate': contributionDate?.toIso8601String(),
      'allocations': allocations.map((e) => e.toJson()).toList(),
    };
  }

  InKindElectronicReceiptDto copyWith({
    InKindProcessingStatus? processingStatus,
    String? storageLocation,
  }) {
    return InKindElectronicReceiptDto(
      receiptNumber: receiptNumber,
      contributionId: contributionId,
      eventId: eventId,
      eventName: eventName,
      payerMemberId: payerMemberId,
      payerMemberName: payerMemberName,
      receiverAccountId: receiverAccountId,
      itemName: itemName,
      quantity: quantity,
      unit: unit,
      conversionMethod: conversionMethod,
      convertedMonetaryValue: convertedMonetaryValue,
      convertedMonetaryValueInWords: convertedMonetaryValueInWords,
      processingStatus: processingStatus ?? this.processingStatus,
      storageLocation: storageLocation ?? this.storageLocation,
      contributionDate: contributionDate,
      allocations: allocations,
    );
  }
}

class ClanAssetDto {
  final String assetId;
  final String assetName;
  final int quantity;
  final String unit;
  final double assessedValue;
  final String storageLocation;
  final String? originContributionId;
  final String? originDonorName;
  final DateTime createdAt;

  const ClanAssetDto({
    required this.assetId,
    required this.assetName,
    required this.quantity,
    required this.unit,
    required this.assessedValue,
    required this.storageLocation,
    this.originContributionId,
    this.originDonorName,
    required this.createdAt,
  });

  factory ClanAssetDto.fromJson(Map<String, dynamic> json) {
    DateTime date = DateTime.now();
    if (json['createdAt'] != null) {
      date =
          DateTime.tryParse(json['createdAt'].toString())?.toLocal() ??
          DateTime.now();
    }

    return ClanAssetDto(
      assetId: (json['assetId'] ?? '') as String,
      assetName: (json['assetName'] ?? '') as String,
      quantity: ((json['quantity'] ?? 1) as num).toInt(),
      unit: (json['unit'] ?? appTr('món')) as String,
      assessedValue: ((json['assessedValue'] ?? 0) as num).toDouble(),
      storageLocation:
          (json['storageLocation'] ?? appTr('Nhà thờ từ đường tổ')) as String,
      originContributionId: json['originContributionId'] as String?,
      originDonorName: json['originDonorName'] as String?,
      createdAt: date,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'assetId': assetId,
      'assetName': assetName,
      'quantity': quantity,
      'unit': unit,
      'assessedValue': assessedValue,
      'storageLocation': storageLocation,
      'originContributionId': originContributionId,
      'originDonorName': originDonorName,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}

/// DTO Lịch sử đóng góp cá nhân & gia đình (US-49, Task #175)
class MemberContributionHistoryResponseDto {
  final String memberId;
  final String memberName;
  final String? branchId;
  final String? branchName;
  final String? clanId;
  final double totalPersonalContributed;
  final double totalAllocated;
  final List<MemberContributionHistoryItemDto> items;

  const MemberContributionHistoryResponseDto({
    required this.memberId,
    required this.memberName,
    this.branchId,
    this.branchName,
    this.clanId,
    required this.totalPersonalContributed,
    required this.totalAllocated,
    required this.items,
  });

  factory MemberContributionHistoryResponseDto.fromJson(
    Map<String, dynamic> json,
  ) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return MemberContributionHistoryResponseDto(
      memberId: (json['memberId'] ?? '') as String,
      memberName: (json['memberName'] ?? '') as String,
      branchId: json['branchId'] as String?,
      branchName: json['branchName'] as String?,
      clanId: json['clanId'] as String?,
      totalPersonalContributed: ((json['totalPersonalContributed'] ?? 0) as num)
          .toDouble(),
      totalAllocated: ((json['totalAllocated'] ?? 0) as num).toDouble(),
      items: rawItems
          .map(
            (e) => MemberContributionHistoryItemDto.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }
}

class MemberContributionHistoryItemDto {
  final String contributionId;
  final String receiptNumber;
  final String eventId;
  final String? eventName;
  final String payerMemberId;
  final String? payerMemberName;
  final String contributionType;
  final PaymentMethod paymentMethod;
  final String? itemName;
  final double quantity;
  final String? unit;
  final double totalMonetaryValue;
  final double myAllocatedAmount;
  final String status;
  final DateTime? contributionDate;

  const MemberContributionHistoryItemDto({
    required this.contributionId,
    required this.receiptNumber,
    required this.eventId,
    this.eventName,
    required this.payerMemberId,
    this.payerMemberName,
    required this.contributionType,
    required this.paymentMethod,
    this.itemName,
    required this.quantity,
    this.unit,
    required this.totalMonetaryValue,
    required this.myAllocatedAmount,
    required this.status,
    this.contributionDate,
  });

  factory MemberContributionHistoryItemDto.fromJson(Map<String, dynamic> json) {
    DateTime? date;
    if (json['contributionDate'] != null) {
      date = DateTime.tryParse(json['contributionDate'].toString())?.toLocal();
    }

    return MemberContributionHistoryItemDto(
      contributionId: (json['contributionId'] ?? '') as String,
      receiptNumber: (json['receiptNumber'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      payerMemberId: (json['payerMemberId'] ?? '') as String,
      payerMemberName: json['payerMemberName'] as String?,
      contributionType: (json['contributionType'] ?? 'Cash') as String,
      paymentMethod: PaymentMethod.fromString(
        json['paymentMethod']?.toString(),
      ),
      itemName: json['itemName'] as String?,
      quantity: ((json['quantity'] ?? 1) as num).toDouble(),
      unit: json['unit'] as String?,
      totalMonetaryValue: ((json['totalMonetaryValue'] ?? 0) as num).toDouble(),
      myAllocatedAmount: ((json['myAllocatedAmount'] ?? 0) as num).toDouble(),
      status: (json['status'] ?? 'Completed') as String,
      contributionDate: date,
    );
  }
}

/// DTO Giao dịch chuyển khoản chưa đối soát (US-50, Task #178)
class UnreconciledContributionDto {
  final String contributionId;
  final String receiptNumber;
  final String eventId;
  final String? eventName;
  final String payerMemberId;
  final String? payerMemberName;
  final double amount;
  final String? amountInWords;
  final DateTime? contributionDate;
  final String? bankTransactionCode;
  final String? transferProofUrl;
  final bool isReconciled;

  const UnreconciledContributionDto({
    required this.contributionId,
    required this.receiptNumber,
    required this.eventId,
    this.eventName,
    required this.payerMemberId,
    this.payerMemberName,
    required this.amount,
    this.amountInWords,
    this.contributionDate,
    this.bankTransactionCode,
    this.transferProofUrl,
    this.isReconciled = false,
  });

  factory UnreconciledContributionDto.fromJson(Map<String, dynamic> json) {
    DateTime? date;
    if (json['contributionDate'] != null) {
      date = DateTime.tryParse(json['contributionDate'].toString())?.toLocal();
    }

    return UnreconciledContributionDto(
      contributionId: (json['contributionId'] ?? '') as String,
      receiptNumber: (json['receiptNumber'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      payerMemberId: (json['payerMemberId'] ?? '') as String,
      payerMemberName: json['payerMemberName'] as String?,
      amount: ((json['amount'] ?? 0) as num).toDouble(),
      amountInWords: json['amountInWords'] as String?,
      contributionDate: date,
      bankTransactionCode: json['bankTransactionCode'] as String?,
      transferProofUrl: json['transferProofUrl'] as String?,
      isReconciled: json['isReconciled'] == true,
    );
  }
}

/// Request DTO Xác nhận đối soát ngân hàng (US-50, Task #178)
class ReconcileContributionRequestDto {
  final String bankTransactionCode;
  final String? transferProofUrl;
  final String? note;

  const ReconcileContributionRequestDto({
    required this.bankTransactionCode,
    this.transferProofUrl,
    this.note,
  });

  Map<String, dynamic> toJson() {
    return {
      'bankTransactionCode': bankTransactionCode.trim(),
      if (transferProofUrl != null && transferProofUrl!.trim().isNotEmpty)
        'transferProofUrl': transferProofUrl!.trim()
      else
        'transferProofUrl': null,
      if (note != null && note!.trim().isNotEmpty)
        'note': note!.trim()
      else
        'note': null,
    };
  }
}

/// Request DTO Cập nhật kiểm kê tài sản định kỳ (US-52, Task #184)
class AuditClanAssetRequestDto {
  final int actualQuantity;
  final String conditionStatus;
  final String? storageLocation;
  final String? notes;

  const AuditClanAssetRequestDto({
    required this.actualQuantity,
    required this.conditionStatus,
    this.storageLocation,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'actualQuantity': actualQuantity,
      'conditionStatus': conditionStatus.trim(),
      if (storageLocation != null && storageLocation!.trim().isNotEmpty)
        'storageLocation': storageLocation!.trim()
      else
        'storageLocation': null,
      if (notes != null && notes!.trim().isNotEmpty)
        'notes': notes!.trim()
      else
        'notes': null,
    };
  }
}

/// DTO Lịch sử kiểm kê tài sản (US-52, Task #184)
class ClanAssetAuditResponseDto {
  final String auditId;
  final String assetId;
  final DateTime? auditDate;
  final int previousQuantity;
  final int actualQuantity;
  final String previousCondition;
  final String conditionStatus;
  final String? storageLocation;
  final String? auditorAccountId;
  final String? notes;
  final DateTime? createdAt;

  const ClanAssetAuditResponseDto({
    required this.auditId,
    required this.assetId,
    this.auditDate,
    required this.previousQuantity,
    required this.actualQuantity,
    required this.previousCondition,
    required this.conditionStatus,
    this.storageLocation,
    this.auditorAccountId,
    this.notes,
    this.createdAt,
  });

  factory ClanAssetAuditResponseDto.fromJson(Map<String, dynamic> json) {
    DateTime? aDate;
    if (json['auditDate'] != null) {
      aDate = DateTime.tryParse(json['auditDate'].toString())?.toLocal();
    }
    DateTime? cDate;
    if (json['createdAt'] != null) {
      cDate = DateTime.tryParse(json['createdAt'].toString())?.toLocal();
    }

    return ClanAssetAuditResponseDto(
      auditId: (json['auditId'] ?? '') as String,
      assetId: (json['assetId'] ?? '') as String,
      auditDate: aDate,
      previousQuantity: ((json['previousQuantity'] ?? 0) as num).toInt(),
      actualQuantity: ((json['actualQuantity'] ?? 0) as num).toInt(),
      previousCondition: (json['previousCondition'] ?? 'Good') as String,
      conditionStatus: (json['conditionStatus'] ?? 'Good') as String,
      storageLocation: json['storageLocation'] as String?,
      auditorAccountId: json['auditorAccountId'] as String?,
      notes: json['notes'] as String?,
      createdAt: cDate,
    );
  }
}

/// Request DTO Sinh mã VietQR động đóng góp trực tuyến (US-53, Task #187)
class GenerateVietQrRequestDto {
  final String eventId;
  final String? memberId;
  final double amount;
  final String? note;
  final List<MemberAllocationDto> allocations;

  const GenerateVietQrRequestDto({
    required this.eventId,
    this.memberId,
    required this.amount,
    this.note,
    this.allocations = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'eventId': eventId.trim(),
      if (memberId != null && memberId!.trim().isNotEmpty)
        'memberId': memberId!.trim()
      else
        'memberId': null,
      'amount': amount,
      'allocations': allocations
          .map((allocation) => allocation.toJson())
          .toList(),
      if (note != null && note!.trim().isNotEmpty)
        'note': note!.trim()
      else
        'note': null,
    };
  }
}

/// DTO Chi tiết mã VietQR sinh ra (US-53, Task #187)
class VietQrResponseDto {
  final String paymentId;
  final String qrCodeUrl;
  final String qrPayload;
  final String bankBin;
  final String bankName;
  final String accountNumber;
  final String accountName;
  final double amount;
  final String transferContent;
  final String eventId;
  final String? eventName;
  final String? memberId;
  final String? memberName;

  const VietQrResponseDto({
    this.paymentId = '',
    required this.qrCodeUrl,
    required this.qrPayload,
    required this.bankBin,
    required this.bankName,
    required this.accountNumber,
    required this.accountName,
    required this.amount,
    required this.transferContent,
    required this.eventId,
    this.eventName,
    this.memberId,
    this.memberName,
  });

  factory VietQrResponseDto.fromJson(Map<String, dynamic> json) {
    return VietQrResponseDto(
      paymentId: (json['paymentId'] ?? '') as String,
      qrCodeUrl: (json['qrCodeUrl'] ?? '') as String,
      qrPayload: (json['qrPayload'] ?? '') as String,
      bankBin: (json['bankBin'] ?? '') as String,
      bankName: (json['bankName'] ?? '') as String,
      accountNumber: (json['accountNumber'] ?? '') as String,
      accountName: (json['accountName'] ?? '') as String,
      amount: ((json['amount'] ?? 0) as num).toDouble(),
      transferContent: (json['transferContent'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      memberId: json['memberId'] as String?,
      memberName: json['memberName'] as String?,
    );
  }
}

/// DTO Kiểm tra chốt hiện vật sự kiện (US-51, Task #181)
class EventPendingInKindCheckResponseDto {
  final String eventId;
  final String? eventName;
  final bool hasPendingItems;
  final int pendingCount;
  final String warningMessage;

  const EventPendingInKindCheckResponseDto({
    required this.eventId,
    this.eventName,
    required this.hasPendingItems,
    required this.pendingCount,
    required this.warningMessage,
  });

  factory EventPendingInKindCheckResponseDto.fromJson(
    Map<String, dynamic> json,
  ) {
    return EventPendingInKindCheckResponseDto(
      eventId: (json['eventId'] ?? '') as String,
      eventName: json['eventName'] as String?,
      hasPendingItems: json['hasPendingItems'] == true,
      pendingCount: ((json['pendingCount'] ?? 0) as num).toInt(),
      warningMessage: (json['warningMessage'] ?? '') as String,
    );
  }
}

/// DTO Thông tin tài khoản ngân hàng và hồ sơ dòng họ (Multi-tenant Clan Profile & Banking)
class ClanBankingInfoDto {
  final String clanId;
  final String? clanName;
  final String? ancestorName;
  final String? originLocation;
  final int? establishedYear;
  final String? description;
  final String bankBin;
  final String? bankName;
  final String bankAccountNumber;
  final String bankAccountName;
  final String qrTemplate;

  const ClanBankingInfoDto({
    required this.clanId,
    this.clanName,
    this.ancestorName,
    this.originLocation,
    this.establishedYear,
    this.description,
    required this.bankBin,
    this.bankName,
    required this.bankAccountNumber,
    required this.bankAccountName,
    required this.qrTemplate,
  });

  factory ClanBankingInfoDto.fromJson(Map<String, dynamic> json) {
    return ClanBankingInfoDto(
      clanId: (json['clanId'] ?? '') as String,
      clanName: json['clanName'] as String?,
      ancestorName: json['ancestorName'] as String?,
      originLocation: json['originLocation'] as String?,
      establishedYear: json['establishedYear'] != null
          ? int.tryParse(json['establishedYear'].toString())
          : null,
      description: json['description'] as String?,
      bankBin: (json['bankBin'] ?? '') as String,
      bankName: json['bankName'] as String?,
      bankAccountNumber: (json['bankAccountNumber'] ?? '') as String,
      bankAccountName: (json['bankAccountName'] ?? '') as String,
      qrTemplate: (json['qrTemplate'] ?? 'compact2') as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'clanId': clanId,
      'clanName': clanName,
      'ancestorName': ancestorName,
      'originLocation': originLocation,
      'establishedYear': establishedYear,
      'description': description,
      'bankBin': bankBin,
      'bankAccountNumber': bankAccountNumber,
      'bankAccountName': bankAccountName,
      'qrTemplate': qrTemplate,
    };
  }
}

/// Request DTO cập nhật tài khoản ngân hàng và hồ sơ dòng họ
class UpdateClanBankingRequestDto {
  final String bankBin;
  final String bankAccountNumber;
  final String bankAccountName;
  final String qrTemplate;
  final String? clanName;
  final String? ancestorName;
  final String? originLocation;
  final int? establishedYear;
  final String? description;

  const UpdateClanBankingRequestDto({
    required this.bankBin,
    required this.bankAccountNumber,
    required this.bankAccountName,
    this.qrTemplate = 'compact2',
    this.clanName,
    this.ancestorName,
    this.originLocation,
    this.establishedYear,
    this.description,
  });

  Map<String, dynamic> toJson() => {
    'bankBin': bankBin,
    'bankAccountNumber': bankAccountNumber,
    'bankAccountName': bankAccountName,
    'qrTemplate': qrTemplate,
    if (clanName != null && clanName!.isNotEmpty) 'clanName': clanName,
    if (ancestorName != null && ancestorName!.isNotEmpty)
      'ancestorName': ancestorName,
    if (originLocation != null && originLocation!.isNotEmpty)
      'originLocation': originLocation,
    if (establishedYear != null) 'establishedYear': establishedYear,
    if (description != null && description!.isNotEmpty)
      'description': description,
  };
}

/// Quantity column is DECIMAL(10,2). Accept either local decimal separator.
double? parseItemQuantity(String input) {
  final value = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,8}(?:\.\d{1,2})?$').hasMatch(value)) return null;
  final quantity = double.tryParse(value);
  return quantity != null && quantity >= 0.01 ? quantity : null;
}

/// DTO Định mức hiện vật cúng tiến (Event Item Benchmark - US-10)
class EventItemBenchmarkDto {
  final String benchmarkId;
  final String eventId;
  final String clanId;
  final String itemName;
  final String unit;
  final double unitPrice;
  final String? note;
  final DateTime? createdAt;

  const EventItemBenchmarkDto({
    required this.benchmarkId,
    required this.eventId,
    required this.clanId,
    required this.itemName,
    required this.unit,
    required this.unitPrice,
    this.note,
    this.createdAt,
  });

  // Both inputs are DECIMAL(*,2). Round neither the quantity nor the VND total.
  double? totalFor(double? quantity) {
    if (quantity == null ||
        quantity < 0.01 ||
        !quantity.isFinite ||
        !unitPrice.isFinite ||
        unitPrice < 0)
      return null;
    final product = (unitPrice * 100).round() * (quantity * 100).round();
    if (product > 9007199254740991 || product % 10000 != 0) return null;
    return product / 10000;
  }

  factory EventItemBenchmarkDto.fromJson(Map<String, dynamic> json) {
    DateTime? date;
    if (json['createdAt'] != null) {
      date = DateTime.tryParse(json['createdAt'].toString())?.toLocal();
    }
    return EventItemBenchmarkDto(
      benchmarkId: (json['benchmarkId'] ?? '') as String,
      eventId: (json['eventId'] ?? '') as String,
      clanId: (json['clanId'] ?? '') as String,
      itemName: (json['itemName'] ?? '') as String,
      unit: (json['unit'] ?? '') as String,
      unitPrice: ((json['unitPrice'] ?? 0) as num).toDouble(),
      note: json['note'] as String?,
      createdAt: date,
    );
  }

  Map<String, dynamic> toJson() => {
    'benchmarkId': benchmarkId,
    'eventId': eventId,
    'clanId': clanId,
    'itemName': itemName,
    'unit': unit,
    'unitPrice': unitPrice,
    'note': note,
    'createdAt': createdAt?.toIso8601String(),
  };
}

/// Request DTO tạo mới định mức hiện vật cúng tiến
class CreateEventItemBenchmarkRequestDto {
  final String itemName;
  final String unit;
  final double unitPrice;
  final String? note;

  const CreateEventItemBenchmarkRequestDto({
    required this.itemName,
    required this.unit,
    required this.unitPrice,
    this.note,
  });

  Map<String, dynamic> toJson() => {
    'itemName': itemName,
    'unit': unit,
    'unitPrice': unitPrice,
    if (note != null && note!.isNotEmpty) 'note': note,
  };
}
