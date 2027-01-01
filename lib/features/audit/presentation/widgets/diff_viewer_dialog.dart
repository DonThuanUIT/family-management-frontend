import 'dart:convert';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/audit_log_models.dart';
import '../providers/audit_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Phương thức tiện ích mở Diff Viewer thích ứng:
/// - Màn hình rộng (Desktop / Tablet >= 860px): Centered Modal Dialog
/// - Màn hình hẹp (Mobile < 860px): Draggable Bottom Sheet
void showDiffViewer({required BuildContext context, required String auditId}) {
  final isDesktop = MediaQuery.of(context).size.width >= 860;

  if (isDesktop) {
    showDialog(
      context: context,
      barrierColor: const Color(0xFF2A2A2A)
          .withAlpha(115), // rgba(42,42,42,0.45)
      builder: (_) => DiffViewerDialog(auditId: auditId, isDesktop: true),
    );
  } else {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0xFF2A2A2A).withAlpha(115),
      builder: (_) => DiffViewerDialog(auditId: auditId, isDesktop: false),
    );
  }
}

class DiffViewerDialog extends ConsumerStatefulWidget {
  final String auditId;
  final bool isDesktop;

  const DiffViewerDialog({
    super.key,
    required this.auditId,
    required this.isDesktop,
  });

  @override
  ConsumerState<DiffViewerDialog> createState() => _DiffViewerDialogState();
}

class _DiffViewerDialogState extends ConsumerState<DiffViewerDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _showUnchangedFields = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(auditDetailProvider(widget.auditId));

    final content = detailAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(48.0),
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                color: AppColors.danger,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                appTr('Không thể tải chi tiết kiểm toán: $err'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
      data: (detail) => _buildDetailContent(context, detail),
    );

    if (widget.isDesktop) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        elevation: 8,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 980, maxHeight: 850),
          child: content,
        ),
      );
    } else {
      return Container(
        height: MediaQuery.of(context).size.height * 0.90,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Column(
          children: [
            // Drag handle pill trên mobile
            Container(
              width: 44,
              height: 5,
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFD4D0CB),
                borderRadius: BorderRadius.circular(9999),
              ),
            ),
            Expanded(child: content),
          ],
        ),
      );
    }
  }

  Widget _buildDetailContent(BuildContext context, AuditLogDetailModel detail) {
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm:ss');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Header Hộp thoại
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 220),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: detail.actionColor.withAlpha(25),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: detail.actionColor.withAlpha(60),
                              ),
                            ),
                            child: Text(
                              detail.actionDisplayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: detail.actionColor,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          detail.description ??
                              appTr('Chi tiết thay đổi dữ liệu kiểm toán'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      appTr(
                        'Mã kiểm toán: ${detail.auditId} • ${dateFormat.format(detail.createdAt.toLocal())} • IP: ${detail.ipAddress ?? "N/A"}',
                      ),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(
                  Icons.close,
                  color: AppColors.inkSecondary,
                  size: 22,
                ),
                splashRadius: 20,
              ),
            ],
          ),
        ),

        // 2. Thân Hộp thoại (Scrollable)
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Thẻ thông tin ngữ cảnh (Metadata Box)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: widget.isDesktop
                      ? Row(
                          children: [
                            _metaField(
                              appTr('NGƯỜI THỰC HIỆN'),
                              detail.actorFullName ??
                                  detail.actorAccountId ??
                                  appTr('Hệ thống'),
                              mono: false,
                            ),
                            _metaField(
                              appTr('ĐỐI TƯỢNG TÁC ĐỘNG'),
                              '${detail.entityTypeDisplayName} • ${detail.entityId ?? "-"}',
                              mono: true,
                            ),
                            if (detail.targetMemberFullName != null)
                              _metaField(
                                appTr('THÀNH VIÊN LIÊN QUAN'),
                                detail.targetMemberFullName!,
                                mono: false,
                              ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _metaField(
                              appTr('NGƯỜI THỰC HIỆN'),
                              detail.actorFullName ??
                                  detail.actorAccountId ??
                                  appTr('Hệ thống'),
                              mono: false,
                              isFlex: false,
                            ),
                            const SizedBox(height: 10),
                            _metaField(
                              appTr('ĐỐI TƯỢNG TÁC ĐỘNG'),
                              '${detail.entityTypeDisplayName} • ${detail.entityId ?? "-"}',
                              mono: true,
                              isFlex: false,
                            ),
                            if (detail.targetMemberFullName != null) ...[
                              const SizedBox(height: 10),
                              _metaField(
                                appTr('THÀNH VIÊN LIÊN QUAN'),
                                detail.targetMemberFullName!,
                                mono: false,
                                isFlex: false,
                              ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 20),

                // Thanh điều khiển Tab So Sánh
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        isScrollable: true,
                        tabAlignment: TabAlignment.start,
                        labelPadding: widget.isDesktop
                            ? null
                            : const EdgeInsets.symmetric(horizontal: 10),
                        indicator: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x338B1E1E),
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        labelColor: Colors.white,
                        unselectedLabelColor: AppColors.inkSecondary,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: widget.isDesktop ? 13 : 12,
                        ),
                        tabs: [
                          Tab(text: appTr('So Sánh Trực Quan')),
                          Tab(text: appTr('{ } Dữ liệu gốc')),
                        ],
                      ),
                    ),
                    if (widget.isDesktop)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _legendItem(
                            AppColors.danger,
                            appTr('Giá trị cũ (Bị thay/Xóa)'),
                          ),
                          const SizedBox(width: 16),
                          _legendItem(
                            AppColors.emerald,
                            appTr('Giá trị mới (Áp dụng)'),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Nội dung 2 Tab
                SizedBox(
                  height: 380,
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Tab 1: So sánh trực quan
                      _buildVisualDiffView(detail),
                      // Tab 2: Raw JSON Split
                      _buildRawJsonDiffView(detail),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 3. Footer Bất biến & Nút Đóng
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(24),
              bottomRight: Radius.circular(24),
            ),
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: widget.isDesktop
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.verified_user,
                            color: AppColors.emerald,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              appTr(
                                'Bản ghi lịch sử cố định • Chống chỉnh sửa',
                              ),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.emerald,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(
                          color: AppColors.primary,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        minimumSize: const Size(120, 48),
                      ),
                      child: Text(
                        appTr('Đóng cửa sổ'),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user,
                          color: AppColors.emerald,
                          size: 16,
                        ),
                        SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            appTr('Bản ghi lịch sử cố định'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(
                            color: AppColors.primary,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: Text(
                          appTr('Đóng cửa sổ'),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _metaField(
    String label,
    String value, {
    bool mono = false,
    bool isFlex = true,
  }) {
    final col = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: AppColors.inkSecondary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
            fontFamily: mono ? AppTypography.monoFamily : null,
          ),
        ),
      ],
    );

    if (isFlex) {
      return Expanded(child: col);
    }
    return col;
  }

  Widget _legendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color.withAlpha(50),
            border: Border.all(color: color, width: 1.5),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.inkSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildVisualDiffView(AuditLogDetailModel detail) {
    final diffFields = detail.diffFields;

    if (diffFields.isEmpty) {
      return Center(
        child: Text(
          appTr('Bản ghi này không có dữ liệu trước và sau để so sánh.'),
          style: const TextStyle(color: AppColors.inkSecondary),
        ),
      );
    }

    final changedFields = diffFields.where((f) => !f.isUnchanged).toList();
    final unchangedFields = diffFields.where((f) => f.isUnchanged).toList();
    final visibleFields = (_showUnchangedFields || changedFields.isEmpty)
        ? diffFields
        : changedFields;

    Widget? toggleBar;
    if (unchangedFields.isNotEmpty && changedFields.isNotEmpty) {
      toggleBar = Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              setState(() => _showUnchangedFields = !_showUnchangedFields);
            },
            icon: Icon(
              _showUnchangedFields
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 16,
              color: AppColors.primary,
            ),
            label: Text(
              _showUnchangedFields
                  ? appTr('Ẩn ${unchangedFields.length} trường không thay đổi')
                  : appTr(
                      'Hiện thêm ${unchangedFields.length} trường không thay đổi',
                    ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      );
    }

    BoxDecoration oldBoxDecoration(DiffFieldComparison field) {
      if (field.isUnchanged || field.oldValue == null) {
        return BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(4),
          border: const Border(
            left: BorderSide(color: AppColors.border, width: 3),
          ),
        );
      }
      return BoxDecoration(
        color: AppColors.danger.withAlpha(15),
        borderRadius: BorderRadius.circular(4),
        border: const Border(
          left: BorderSide(color: AppColors.danger, width: 3),
        ),
      );
    }

    BoxDecoration newBoxDecoration(DiffFieldComparison field) {
      if (field.isUnchanged) {
        return BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(4),
          border: const Border(
            left: BorderSide(color: AppColors.border, width: 3),
          ),
        );
      }
      if (field.isRemoved) {
        return BoxDecoration(
          color: AppColors.danger.withAlpha(12),
          borderRadius: BorderRadius.circular(4),
          border: const Border(
            left: BorderSide(color: AppColors.danger, width: 3),
          ),
        );
      }
      return BoxDecoration(
        color: AppColors.emerald.withAlpha(20),
        borderRadius: BorderRadius.circular(4),
        border: const Border(
          left: BorderSide(color: AppColors.emerald, width: 3),
        ),
      );
    }

    String oldText(DiffFieldComparison field) => field.oldValue != null
        ? field.displayValue(field.oldValue)
        : appTr('(Trống / Chưa có)');

    String newText(DiffFieldComparison field) {
      if (field.newValue != null) return field.displayValue(field.newValue);
      return field.isUnchanged ? appTr('(Trống / Chưa có)') : appTr('(Đã xóa)');
    }

    Color oldTextColor(DiffFieldComparison field) {
      if (field.isUnchanged || field.oldValue == null) {
        return AppColors.inkSecondary;
      }
      return AppColors.danger;
    }

    Color newTextColor(DiffFieldComparison field) {
      if (field.isUnchanged) return AppColors.inkSecondary;
      if (field.isRemoved) return AppColors.danger;
      return AppColors.emerald;
    }

    if (widget.isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?toggleBar,
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ListView.separated(
                  itemCount: visibleFields.length + 1,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, color: AppColors.border),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Container(
                        color: AppColors.surfaceSubtle,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                appTr('TRƯỜNG THÔNG TIN'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                appTr('GIÁ TRỊ CŨ (TRƯỚC THAO TÁC)'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                appTr('GIÁ TRỊ MỚI (SAU THAO TÁC)'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final field = visibleFields[index - 1];
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 3,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  field.labelDisplayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                                if (field.labelDisplayName != field.fieldKey)
                                  Text(
                                    field.fieldKey,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.inkMuted,
                                      fontFamily: AppTypography.monoFamily,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: oldBoxDecoration(field),
                              child: Text(
                                oldText(field),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontFamily: AppTypography.monoFamily,
                                  color: oldTextColor(field),
                                  fontStyle: field.oldValue == null
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 4,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: newBoxDecoration(field),
                              child: Text(
                                newText(field),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: field.isUnchanged
                                      ? FontWeight.normal
                                      : FontWeight.w600,
                                  fontFamily: AppTypography.monoFamily,
                                  color: newTextColor(field),
                                  fontStyle: field.newValue == null
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      );
    } else {
      // Mobile Vertical Cards View
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?toggleBar,
          Expanded(
            child: ListView.separated(
              itemCount: visibleFields.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final field = visibleFields[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        field.labelDisplayName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: oldBoxDecoration(field),
                        child: Text(
                          appTr(
                            'Cũ: ${field.oldValue != null ? field.displayValue(field.oldValue) : "(Trống)"}',
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontFamily: AppTypography.monoFamily,
                            color: oldTextColor(field),
                            fontStyle: field.oldValue == null
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: newBoxDecoration(field),
                        child: Text(
                          appTr(
                            'Mới: ${field.newValue != null ? field.displayValue(field.newValue) : (field.isUnchanged ? "(Trống)" : "(Đã xóa)")}',
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: field.isUnchanged
                                ? FontWeight.normal
                                : FontWeight.bold,
                            fontFamily: AppTypography.monoFamily,
                            color: newTextColor(field),
                            fontStyle: field.newValue == null
                                ? FontStyle.italic
                                : FontStyle.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );
    }
  }

  Widget _buildRawJsonDiffView(AuditLogDetailModel detail) {
    const encoder = JsonEncoder.withIndent('  ');
    final oldJsonStr = detail.oldValue != null
        ? encoder.convert(detail.oldValue)
        : appTr('Không có dữ liệu trước thao tác');
    final newJsonStr = detail.newValue != null
        ? encoder.convert(detail.newValue)
        : appTr('Dữ liệu đã bị xóa');

    if (widget.isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _jsonPanel(
              context,
              appTr('DỮ LIỆU TRƯỚC THAY ĐỔI'),
              oldJsonStr,
              AppColors.danger,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _jsonPanel(
              context,
              appTr('DỮ LIỆU SAU THAY ĐỔI'),
              newJsonStr,
              AppColors.emerald,
            ),
          ),
        ],
      );
    } else {
      return SingleChildScrollView(
        child: Column(
          children: [
            _jsonPanel(
              context,
              appTr('DỮ LIỆU TRƯỚC THAY ĐỔI'),
              oldJsonStr,
              AppColors.danger,
            ),
            const SizedBox(height: 12),
            _jsonPanel(
              context,
              appTr('DỮ LIỆU SAU THAY ĐỔI'),
              newJsonStr,
              AppColors.emerald,
            ),
          ],
        ),
      );
    }
  }

  Widget _jsonPanel(
    BuildContext context,
    String title,
    String jsonContent,
    Color accentColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1C1D1C),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF3D3F3D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF2B2D2B),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
              border: Border(bottom: BorderSide(color: Color(0xFF3D3F3D))),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: accentColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          title,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFF1F1EE),
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: jsonContent));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          appTr('Đã sao chép dữ liệu vào bộ nhớ tạm!'),
                        ),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 14, color: AppColors.gold),
                  label: Text(
                    appTr('Sao chép'),
                    style: TextStyle(color: AppColors.gold, fontSize: 11.5),
                  ),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(60, 28),
                  ),
                ),
              ],
            ),
          ),
          if (widget.isDesktop)
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: SelectableText(
                  jsonContent,
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 12.5,
                    color: Color(0xFFEFEEEB),
                    height: 1.5,
                  ),
                ),
              ),
            )
          else
            Container(
              height: 200,
              padding: const EdgeInsets.all(12),
              child: SingleChildScrollView(
                child: SelectableText(
                  jsonContent,
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 12.5,
                    color: Color(0xFFEFEEEB),
                    height: 1.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
