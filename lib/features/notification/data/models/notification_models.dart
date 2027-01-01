import 'package:flutter/material.dart';

import '../../../../core/l10n/app_translator.dart';

/// Danh mục thông báo cá nhân (US-39 & US-08)
enum NotificationCategoryEnum {
  event(
    'Event',
    'Sự Kiện',
    Icons.event_outlined,
    Color(0xFF0369A1),
    Color(0xFFE0F2FE),
  ),
  task(
    'Task',
    'Công Việc',
    Icons.assignment_late_outlined,
    Color(0xFF8B1E1E),
    Color(0xFFFFDAD6),
  ),
  finance(
    'Finance',
    'Tài Chính',
    Icons.account_balance_wallet_outlined,
    Color(0xFF006E2A),
    Color(0xFFE8F5E9),
  );

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);
  final IconData icon;
  final Color primaryColor;
  final Color backgroundColor;

  const NotificationCategoryEnum(
    this.code,
    this._displayName,
    this.icon,
    this.primaryColor,
    this.backgroundColor,
  );

  static NotificationCategoryEnum? fromCode(String? code) {
    if (code == null) return null;
    for (final c in NotificationCategoryEnum.values) {
      if (c.code.toLowerCase() == code.toLowerCase()) {
        return c;
      }
    }
    return null;
  }
}

/// DTO / Model Thông báo trong Hộp thư thông báo cá nhân
@immutable
class NotificationModel {
  final String notificationId;
  final String clanId;
  final NotificationCategoryEnum category;
  final String title;
  final String content;
  final String? referenceType;
  final String? referenceId;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  const NotificationModel({
    required this.notificationId,
    required this.clanId,
    required this.category,
    required this.title,
    required this.content,
    this.referenceType,
    this.referenceId,
    this.isRead = false,
    this.readAt,
    required this.createdAt,
    this.metadata,
  });

  /// Kiểm tra xem thông báo này có phải cảnh báo tiến độ hạn chót (US-08)
  bool get isTaskDeadlineWarning {
    if (category != NotificationCategoryEnum.task) return false;
    if (isTaskOverdue12HEscalation) return false;
    if (metadata?['alertLevel'] == 'Reminder24H') return true;
    final lowerTitle = title.toLowerCase();
    final lowerContent = content.toLowerCase();
    return lowerTitle.contains('cảnh báo tiến độ') ||
        lowerTitle.contains('progress warning') ||
        lowerTitle.contains('progress alert') ||
        lowerTitle.contains('nhắc nhở tiến độ') ||
        lowerTitle.contains('sắp đến hạn') ||
        lowerContent.contains('sắp đến hạn chót') ||
        lowerContent.contains('24 giờ') ||
        lowerContent.contains('24 hours') ||
        lowerContent.contains('24h');
  }

  /// [US-47] Kiểm tra xem thông báo này có phải cảnh báo leo thang công việc quá hạn 12H tới Trưởng chi
  bool get isTaskOverdue12HEscalation {
    if (metadata?['alertLevel'] == 'OverdueAlert12H' ||
        metadata?['isOverdue12H'] == true) {
      return true;
    }
    final lowerTitle = title.toLowerCase();
    final lowerContent = content.toLowerCase();
    return lowerTitle.contains(appTr('quá hạn 12h')) ||
        lowerTitle.contains(appTr('trễ hạn 12h')) ||
        lowerTitle.contains('overduealert12h') ||
        (category == NotificationCategoryEnum.task &&
            (lowerTitle.contains(appTr('quá hạn')) ||
                lowerTitle.contains(appTr('trễ'))) &&
            (lowerContent.contains(appTr('12 giờ')) ||
                lowerContent.contains('12h') ||
                lowerContent.contains(appTr('trưởng chi'))));
  }

  /// Kiểm tra xem thông báo này có phải nhắc ngày giỗ (US-40)
  bool get isDeathAnniversaryReminder {
    final lowerRef = referenceType?.toLowerCase() ?? '';
    if (lowerRef.contains('death_anniversary') ||
        lowerRef.contains('anniversary')) {
      return true;
    }
    if (metadata?['isDeathAnniversary'] == true) {
      return true;
    }
    if (category == NotificationCategoryEnum.event) {
      final lowerTitle = title.toLowerCase();
      final lowerContent = content.toLowerCase();
      return lowerTitle.contains(appTr('ngày giỗ')) ||
          lowerTitle.contains(appTr('đám giỗ')) ||
          lowerTitle.contains(appTr('nhắc nhở ngày giỗ')) ||
          lowerTitle.contains(appTr('giỗ')) ||
          lowerContent.contains(appTr('ngày giỗ')) ||
          lowerContent.contains(appTr('đám giỗ'));
    }
    return false;
  }

  /// Tên tiền nhân / người mất
  String get deceasedName {
    if (metadata?['deceasedName'] != null &&
        (metadata!['deceasedName'] as String).trim().isNotEmpty) {
      return (metadata!['deceasedName'] as String).trim();
    }
    final titleMatch = RegExp(
      r'(Cụ\s+[^(\n,]+)',
      caseSensitive: false,
    ).firstMatch(title);
    if (titleMatch != null) {
      return titleMatch.group(1)!.trim();
    }
    return appTr('Cụ Thế hệ trước');
  }

  /// Ngày giỗ Âm lịch
  String get deathDateLunar {
    if (metadata?['deathDateLunar'] != null &&
        (metadata!['deathDateLunar'] as String).trim().isNotEmpty) {
      return (metadata!['deathDateLunar'] as String).trim();
    }
    if (metadata?['lunarDate'] != null &&
        (metadata!['lunarDate'] as String).trim().isNotEmpty) {
      return (metadata!['lunarDate'] as String).trim();
    }
    final lunarMatch = RegExp(
      r'(\d{1,2}/\d{1,2}(?:\s*Âm lịch|\s*ÂL)?)',
      caseSensitive: false,
    ).firstMatch(content);
    if (lunarMatch != null) {
      return lunarMatch.group(1)!.trim();
    }
    return appTr('15/02 Âm lịch');
  }

  /// Ngày Dương lịch năm nay
  DateTime get deathDateSolar {
    if (metadata?['deathDateSolar'] != null) {
      final parsed = DateTime.tryParse(metadata!['deathDateSolar'].toString());
      if (parsed != null) return parsed;
    }
    if (metadata?['solarDate'] != null) {
      final parsed = DateTime.tryParse(metadata!['solarDate'].toString());
      if (parsed != null) return parsed;
    }
    return DateTime.now().add(const Duration(days: 14));
  }

  /// Địa điểm tổ chức gợi ý
  String? get suggestedLocation {
    if (metadata?['location'] != null) {
      return metadata!['location'] as String;
    }
    if (metadata?['suggestedLocation'] != null) {
      return metadata!['suggestedLocation'] as String;
    }
    return null;
  }

  /// Dự toán ngân sách gợi ý
  double? get suggestedBudget {
    if (metadata?['suggestedBudget'] != null) {
      return (metadata!['suggestedBudget'] as num).toDouble();
    }
    if (metadata?['budget'] != null) {
      return (metadata!['budget'] as num).toDouble();
    }
    return null;
  }

  /// Ghi chú / kế hoạch chi tiết gợi ý
  String? get suggestedDescription {
    if (metadata?['description'] != null) {
      return metadata!['description'] as String;
    }
    return appTr(
      'Lễ tưởng niệm và cúng giỗ $deceasedName ngày $deathDateLunar. Con cháu tề tựu dâng hương tưởng nhớ công đức thế hệ trước.',
    );
  }

  NotificationModel copyWith({
    String? notificationId,
    String? clanId,
    NotificationCategoryEnum? category,
    String? title,
    String? content,
    String? referenceType,
    String? referenceId,
    bool? isRead,
    DateTime? readAt,
    DateTime? createdAt,
    Map<String, dynamic>? metadata,
  }) {
    return NotificationModel(
      notificationId: notificationId ?? this.notificationId,
      clanId: clanId ?? this.clanId,
      category: category ?? this.category,
      title: title ?? this.title,
      content: content ?? this.content,
      referenceType: referenceType ?? this.referenceType,
      referenceId: referenceId ?? this.referenceId,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt ?? this.createdAt,
      metadata: metadata ?? this.metadata,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final catStr = json['category'] as String?;
    final category =
        NotificationCategoryEnum.fromCode(catStr) ??
        NotificationCategoryEnum.task;

    DateTime createdAtDate = DateTime.now();
    if (json['createdAt'] != null) {
      createdAtDate =
          (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
              .toLocal();
    }

    DateTime? readAtDate;
    if (json['readAt'] != null) {
      readAtDate = DateTime.tryParse(json['readAt'].toString())?.toLocal();
    }

    Map<String, dynamic>? meta;
    if (json['metadata'] is Map<String, dynamic>) {
      meta = json['metadata'] as Map<String, dynamic>;
    }

    return NotificationModel(
      notificationId: (json['notificationId'] as String?) ?? '',
      clanId: (json['clanId'] as String?) ?? '',
      category: category,
      title: (json['title'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      referenceType: json['referenceType'] as String?,
      referenceId: json['referenceId'] as String?,
      isRead: (json['isRead'] as bool?) ?? false,
      readAt: readAtDate,
      createdAt: createdAtDate,
      metadata: meta,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'notificationId': notificationId,
      'clanId': clanId,
      'category': category.code,
      'title': title,
      'content': content,
      'referenceType': referenceType,
      'referenceId': referenceId,
      'isRead': isRead,
      'readAt': readAt?.toUtc().toIso8601String(),
      'createdAt': createdAt.toUtc().toIso8601String(),
      if (metadata != null) 'metadata': metadata,
    };
  }
}

/// DTO đếm số lượng thông báo chưa đọc theo danh mục (UnreadCountResponse)
@immutable
class UnreadCountModel {
  final int total;
  final int eventCount;
  final int taskCount;
  final int financeCount;
  final int totalAll;
  final int totalEventCount;
  final int totalTaskCount;
  final int totalFinanceCount;

  const UnreadCountModel({
    this.total = 0,
    this.eventCount = 0,
    this.taskCount = 0,
    this.financeCount = 0,
    this.totalAll = 0,
    this.totalEventCount = 0,
    this.totalTaskCount = 0,
    this.totalFinanceCount = 0,
  });

  bool get hasUnread => total > 0;
  bool get hasUnreadTasks => taskCount > 0;

  factory UnreadCountModel.fromJson(Map<String, dynamic> json) {
    final total = (json['total'] as num?)?.toInt() ?? 0;
    int ev = 0;
    int tk = 0;
    int fn = 0;

    if (json['byCategory'] is Map) {
      final byCat = json['byCategory'] as Map<String, dynamic>;
      ev =
          (byCat['event'] ?? byCat['Event'] ?? byCat['eventCount'] as num?)
              ?.toInt() ??
          0;
      tk =
          (byCat['task'] ?? byCat['Task'] ?? byCat['taskCount'] as num?)
              ?.toInt() ??
          0;
      fn =
          (byCat['finance'] ??
                  byCat['Finance'] ??
                  byCat['financeCount'] as num?)
              ?.toInt() ??
          0;
    } else {
      ev =
          ((json['eventCount'] ?? json['event'] ?? json['Event']) as num?)
              ?.toInt() ??
          0;
      tk =
          ((json['taskCount'] ?? json['task'] ?? json['Task']) as num?)
              ?.toInt() ??
          0;
      fn =
          ((json['financeCount'] ?? json['finance'] ?? json['Finance']) as num?)
              ?.toInt() ??
          0;
    }

    final totalAll = (json['totalAll'] as num?)?.toInt() ?? total;
    int totalEv = ev;
    int totalTk = tk;
    int totalFn = fn;
    if (json['totalByCategory'] is Map) {
      final tByCat = json['totalByCategory'] as Map<String, dynamic>;
      totalEv = (tByCat['event'] ?? tByCat['Event'] as num?)?.toInt() ?? ev;
      totalTk = (tByCat['task'] ?? tByCat['Task'] as num?)?.toInt() ?? tk;
      totalFn = (tByCat['finance'] ?? tByCat['Finance'] as num?)?.toInt() ?? fn;
    }

    return UnreadCountModel(
      total: total,
      eventCount: ev,
      taskCount: tk,
      financeCount: fn,
      totalAll: totalAll,
      totalEventCount: totalEv,
      totalTaskCount: totalTk,
      totalFinanceCount: totalFn,
    );
  }
}
