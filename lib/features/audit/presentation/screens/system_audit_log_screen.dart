import 'dart:convert';
import 'dart:math' as math;

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show Uint8List, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../../data/models/audit_log_models.dart';
import '../providers/audit_providers.dart';
import '../widgets/diff_viewer_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Nhật Ký Thao Tác Hệ Thống (System Audit Log & Diff Viewer)
/// Thiết kế chuẩn mực theo DESIGN.md (Warm Editorial Heritage):
/// - Thích ứng đa nền tảng: Bảng dữ liệu chuẩn mực trên Desktop & Thẻ sự kiện trên Mobile.
/// - Kết nối trực tiếp API Backend Spring Boot (/api/v1/audit-logs).
class SystemAuditLogScreen extends ConsumerStatefulWidget {
  final Future<void> Function(
    Uint8List bytes,
    String name,
    String extension,
    MimeType mimeType,
  )?
  onSaveFile;

  const SystemAuditLogScreen({super.key, this.onSaveFile});

  @override
  ConsumerState<SystemAuditLogScreen> createState() =>
      _SystemAuditLogScreenState();
}

class _SystemAuditLogScreenState extends ConsumerState<SystemAuditLogScreen> {
  final TextEditingController _searchController = TextEditingController();
  final DateFormat _dateFormat = DateFormat('dd/MM/yyyy HH:mm:ss');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(auditFilterProvider);
    final auditLogsAsync = ref.watch(auditLogsProvider);
    final stats = ref.watch(auditStatsProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        const HeritageNavBar(currentRoute: '/audit-logs'),
      ),
      bottomNavigationBar: const HeritageBottomNavBar(
        currentRoute: '/audit-logs',
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= 900;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 16,
              vertical: isDesktop ? 24 : 16,
            ),
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 1400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Breadcrumb
                    _buildBreadcrumb(context),
                    const SizedBox(height: 16),

                    // 2. Tiêu đề trang & Các nút tác vụ nhanh
                    _buildPageHeader(context, isDesktop),
                    const SizedBox(height: 20),

                    // 4. Thống kê nhanh 4 chỉ số (Stat Cards)
                    _buildStatCards(stats, isDesktop),
                    const SizedBox(height: 24),

                    // 5. Bộ lọc & Tìm kiếm nhật ký (Filter Panel)
                    _buildFilterPanel(context, filter),
                    const SizedBox(height: 24),

                    // 6. Danh sách nhật ký (Bảng Desktop hoặc Card Stack Mobile)
                    HeritageCard(
                      padding: EdgeInsets.zero,
                      borderRadius: AppRadius.lg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header của Card danh sách
                          _buildListHeader(auditLogsAsync, isDesktop),
                          const Divider(height: 1, color: AppColors.border),

                          // Danh sách dữ liệu
                          auditLogsAsync.when(
                            loading: () => const Padding(
                              padding: EdgeInsets.all(48.0),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            error: (err, stack) => Padding(
                              padding: const EdgeInsets.all(40.0),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: AppColors.danger,
                                    size: 40,
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    appTr('Lỗi kết nối máy chủ: $err'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  OutlinedButton(
                                    onPressed: () =>
                                        ref.invalidate(auditLogsProvider),
                                    child: Text(appTr('Thử lại')),
                                  ),
                                ],
                              ),
                            ),
                            data: (pageData) {
                              if (pageData.items.isEmpty) {
                                return Padding(
                                  padding: EdgeInsets.all(48.0),
                                  child: Center(
                                    child: Text(
                                      appTr(
                                        'Không tìm thấy bản ghi nhật ký phù hợp với bộ lọc.',
                                      ),
                                      style: TextStyle(
                                        fontFamily: AppTypography.sans,
                                        color: AppColors.inkSecondary,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              if (isDesktop) {
                                return _buildDesktopAuditTable(pageData.items);
                              } else {
                                return _buildMobileAuditCardStack(
                                  pageData.items,
                                );
                              }
                            },
                          ),

                          const Divider(height: 1, color: AppColors.border),
                          // Phân trang
                          _buildPaginationBar(auditLogsAsync),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // 1. Breadcrumb
  Widget _buildBreadcrumb(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 4,
      children: [
        Text(
          appTr('Trang chủ'),
          style: TextStyle(color: AppColors.inkSecondary, fontSize: 13.5),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '/',
            style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
          ),
        ),
        Text(
          appTr('Quản trị hệ thống'),
          style: TextStyle(color: AppColors.inkSecondary, fontSize: 13.5),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '/',
            style: TextStyle(color: AppColors.inkSecondary, fontSize: 12),
          ),
        ),
        Text(
          appTr('Nhật ký thao tác'),
          style: TextStyle(
            color: AppColors.ink,
            fontWeight: FontWeight.bold,
            fontSize: 13.5,
          ),
        ),
      ],
    );
  }

  String _csvCell(String? value) {
    final normalized = (value ?? '')
        .replaceAll('\r', ' ')
        .replaceAll('\n', ' ');
    final escaped = normalized.replaceAll('"', '""');
    return '"$escaped"';
  }

  Future<void> _exportAuditCsv(BuildContext context) async {
    final items = ref.read(auditLogsProvider).value?.items ?? const [];
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Không có bản ghi nhật ký nào để xuất tệp CSV.')),
        ),
      );
      return;
    }
    try {
      final buffer = StringBuffer('\uFEFF');
      buffer.writeln(
        appTr(
          'Thời gian,Mã kiểm toán,Hành động,Phân hệ,Mã đối tượng,Người thực hiện,Đối tượng liên quan,Mô tả,Địa chỉ IP',
        ),
      );
      for (final item in items) {
        buffer.writeln(
          [
            _csvCell(_dateFormat.format(item.createdAt.toLocal())),
            _csvCell(item.auditId),
            _csvCell(item.actionDisplayName),
            _csvCell(item.entityTypeDisplayName),
            _csvCell(item.entityId),
            _csvCell(item.actorFullName ?? item.actorAccountId),
            _csvCell(item.targetMemberFullName ?? item.targetMemberId),
            _csvCell(item.description),
            _csvCell(item.ipAddress),
          ].join(','),
        );
      }
      final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final fileName = 'nhat-ky-he-thong-$stamp';
      if (widget.onSaveFile != null) {
        await widget.onSaveFile!(bytes, fileName, 'csv', MimeType.csv);
      } else if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
      } else {
        await FileSaver.instance.saveAs(
          name: fileName,
          bytes: bytes,
          fileExtension: 'csv',
          mimeType: MimeType.csv,
        );
      }
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr('Đã xuất ${items.length} bản ghi ra $fileName.csv'),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(formatErrorMessage(e)),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  // 2. Tiêu đề trang & Nút hành động
  Widget _buildPageHeader(BuildContext context, bool isDesktop) {
    final actions = Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        if (isDesktop)
          OutlinedButton.icon(
            onPressed: () => _exportAuditCsv(context),
            icon: const Icon(Icons.download, size: 18),
            label: Text(appTr('Xuất Báo Cáo CSV')),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: const BorderSide(color: AppColors.primary, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              minimumSize: const Size(140, 44),
            ),
          ),
        ElevatedButton.icon(
          onPressed: () => ref.invalidate(auditLogsProvider),
          icon: const Icon(Icons.refresh, size: 18),
          label: Text(appTr('Làm Mới Dữ Liệu')),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            minimumSize: Size(isDesktop ? 150 : 0, isDesktop ? 44 : 40),
          ),
        ),
      ],
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history_edu, color: AppColors.primary, size: 30),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                appTr('Nhật Ký Thao Tác Quan Trọng'),
                style: TextStyle(
                  fontFamily: AppTypography.serif,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.4,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          appTr(
            'Ghi nhận minh bạch mọi hành động phân quyền, duyệt gia nhập, sửa cây gia phả và điều chỉnh sự kiện',
          ),
          style: TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 14,
            color: AppColors.inkSecondary,
          ),
        ),
      ],
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: titleBlock),
          const SizedBox(width: 16),
          actions,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [titleBlock, const SizedBox(height: 12), actions],
    );
  }

  // 4. Stat Cards
  Widget _buildStatCards(AuditStatsSummary stats, bool isDesktop) {
    final cards = [
      _statCard(
        appTr('Tổng Thao Tác'),
        '${stats.totalCount}',
        Icons.assignment_outlined,
        AppColors.tealLedger,
      ),
      _statCard(
        appTr('Phân Quyền / Thu Hồi'),
        '${stats.assignCount}',
        Icons.key_outlined,
        AppColors.emerald,
      ),
      _statCard(
        appTr('Duyệt Gia Nhập'),
        '${stats.joinCount}',
        Icons.person_add_alt_1_outlined,
        AppColors.primary,
      ),
      _statCard(
        appTr('Thay đổi trên cây gia phả'),
        '${stats.genealogyCount}',
        Icons.park_outlined,
        AppColors.amber,
      ),
    ];

    if (isDesktop) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: cards[i]),
            ],
          ],
        ),
      );
    }

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 10),
              Expanded(child: cards[1]),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 10),
              Expanded(child: cards[3]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return HeritageCard(
      padding: const EdgeInsets.all(14),
      topAccentColor: color,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.4,
                    color: AppColors.inkSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: AppTypography.mono(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
        ],
      ),
    );
  }

  // 5. Filter Panel
  Widget _buildFilterPanel(BuildContext context, AuditLogFilter filter) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2A2A2A),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.filter_alt_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        appTr('Bộ Lọc & Tìm Kiếm Nhật Ký'),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  ref.read(auditFilterProvider.notifier).reset();
                },
                child: Text(
                  appTr('Đặt lại bộ lọc'),
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Ô tìm kiếm
          TextField(
            controller: _searchController,
            onChanged: (val) {
              ref
                  .read(auditFilterProvider.notifier)
                  .setFilter(filter.copyWith(keyword: val.trim()));
            },
            decoration: InputDecoration(
              hintText: appTr('Tìm theo mã đối tượng...'),
              hintStyle: const TextStyle(
                color: AppColors.inkSecondary,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search,
                color: AppColors.primary,
                size: 22,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref
                            .read(auditFilterProvider.notifier)
                            .setFilter(filter.copyWith(keyword: ''));
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.canvas,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Quick Filter Pills
          Wrap(
            runSpacing: 6,
            children: AuditCategory.values.map((cat) {
              final isSelected = filter.category == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  checkmarkColor: Colors.white,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        cat.icon,
                        size: 16,
                        color: isSelected
                            ? Colors.white
                            : AppColors.inkSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: Text(cat.label, maxLines: 2)),
                    ],
                  ),
                  selected: isSelected,
                  onSelected: (_) {
                    ref
                        .read(auditFilterProvider.notifier)
                        .setFilter(filter.copyWith(category: cat, page: 0));
                  },
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.canvas,
                  labelStyle: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                    color: isSelected ? Colors.white : AppColors.inkSecondary,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppColors.primary : AppColors.border,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // Header của khối danh sách

  Widget _buildListHeader(
    AsyncValue<AuditLogPageResponse> asyncValue,
    bool isDesktop,
  ) {
    final count = asyncValue.value?.items.length ?? 0;
    final total = asyncValue.value?.totalElements ?? 0;

    if (!isDesktop) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appTr('Hiển thị $count / $total bản ghi kiểm toán gần nhất'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.emerald, size: 15),
                SizedBox(width: 6),
                Flexible(
                  child: Text(
                    appTr(
                      'Dữ liệu bất biến chống sửa đổi (chỉ ghi thêm, không thể sửa/xóa)',
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emerald,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              appTr('Hiển thị $count / $total bản ghi kiểm toán gần nhất'),
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, color: AppColors.emerald, size: 16),
              SizedBox(width: 6),
              Text(
                appTr(
                  'Dữ liệu bất biến chống sửa đổi (chỉ ghi thêm, không thể sửa/xóa)',
                ),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 6A. Bảng Desktop (Data Table)
  Widget _buildDesktopAuditTable(List<AuditLogItemModel> items) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tableContent = SizedBox(
          width: math.max(920, constraints.maxWidth),
          child: Column(
            children: [
              // Table Header
              Container(
                color: AppColors.surfaceSubtle,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 150,
                      child: Text(
                        appTr('THỜI ĐIỂM'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: Text(
                        appTr('NGƯỜI THỰC HIỆN'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 140,
                      child: Text(
                        appTr('HÀNH ĐỘNG'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 150,
                      child: Text(
                        appTr('ĐỐI TƯỢNG'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        appTr('NỘI DUNG TÓM TẮT'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 110,
                      child: Text(
                        appTr('SO SÁNH'),
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.border),

              // Table Rows
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                separatorBuilder: (_, _) =>
                    const Divider(height: 1, color: AppColors.border),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return InkWell(
                    onTap: () =>
                        showDiffViewer(context: context, auditId: item.auditId),
                    hoverColor: AppColors.primary.withAlpha(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          // Thời điểm
                          SizedBox(
                            width: 150,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _getRelativeTime(item.createdAt),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13.5,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  _dateFormat.format(item.createdAt.toLocal()),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Người thực hiện
                          SizedBox(
                            width: 200,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppColors.primary,
                                  child: Text(
                                    _getInitials(
                                      item.actorFullName ?? appTr('Hệ thống'),
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.actorFullName ??
                                            item.actorAccountId ??
                                            appTr('Hệ thống'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: AppColors.ink,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        item.actorAccountId ??
                                            appTr('Ban đại diện'),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.inkSecondary,
                                          fontFamily: AppTypography.monoFamily,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Hành động Badge
                          SizedBox(
                            width: 140,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: item.actionColor.withAlpha(20),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: item.actionColor.withAlpha(60),
                                  ),
                                ),
                                child: Text(
                                  item.actionDisplayName,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: item.actionColor,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Đối tượng Chip
                          SizedBox(
                            width: 150,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Text(
                                  '${item.entityTypeDisplayName} • ${item.entityId ?? "-"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),

                          // Nội dung tóm tắt
                          Expanded(
                            child: Text(
                              item.description ?? '',
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: AppColors.ink,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                          // Nút Xem thay đổi
                          SizedBox(
                            width: 110,
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: OutlinedButton.icon(
                                onPressed: () => showDiffViewer(
                                  context: context,
                                  auditId: item.auditId,
                                ),
                                icon: const Icon(
                                  Icons.compare_arrows,
                                  size: 14,
                                ),
                                label: const Text('Xem thay đổi'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: const BorderSide(
                                    color: AppColors.primary,
                                  ),
                                  minimumSize: const Size(96, 36),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  textStyle: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: tableContent,
        );
      },
    );
  }

  // 6B. Thẻ Mobile (Card Stack)
  Widget _buildMobileAuditCardStack(List<AuditLogItemModel> items) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(14),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = items[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x082A2A2A),
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card: Avatar + Tên + Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary,
                          child: Text(
                            _getInitials(
                              item.actorFullName ?? appTr('Hệ thống'),
                            ),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.actorFullName ??
                                    item.actorAccountId ??
                                    appTr('Hệ thống'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                item.actorAccountId ?? appTr('Ban đại diện'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.mono(
                                  fontSize: 11,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 145),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: item.actionColor.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: item.actionColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        item.actionDisplayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: item.actionColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Thân Card: Mô tả
              Text(
                item.description ?? '',
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 14,
                  color: AppColors.ink,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),

              // Footer Card: Chip đối tượng & Thời gian
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        '${item.entityTypeDisplayName} • ${item.entityId ?? "-"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      _getRelativeTime(item.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Nút Xem thay đổi lớn chuẩn 48px trên Mobile
              OutlinedButton.icon(
                onPressed: () =>
                    showDiffViewer(context: context, auditId: item.auditId),
                icon: const Icon(Icons.compare_arrows, size: 18),
                label: Text(appTr('Xem chi tiết thay đổi')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 7. Phân trang
  Widget _buildPaginationBar(AsyncValue<AuditLogPageResponse> asyncValue) {
    final page = asyncValue.value?.page ?? 0;
    final totalPages = asyncValue.value?.totalPages ?? 0;
    if (totalPages <= 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            Text(
              'Trang ${page + 1} / $totalPages',
              style: AppTypography.mono(
                fontSize: 13,
                color: AppColors.inkSecondary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  onPressed: page > 0
                      ? () {
                          final filter = ref.read(auditFilterProvider);
                          ref
                              .read(auditFilterProvider.notifier)
                              .setFilter(filter.copyWith(page: page - 1));
                        }
                      : null,
                  icon: const Icon(Icons.chevron_left),
                  splashRadius: 18,
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${page + 1}',
                    style: AppTypography.mono(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: page < totalPages - 1
                      ? () {
                          final filter = ref.read(auditFilterProvider);
                          ref
                              .read(auditFilterProvider.notifier)
                              .setFilter(filter.copyWith(page: page + 1));
                        }
                      : null,
                  icon: const Icon(Icons.chevron_right),
                  splashRadius: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _getRelativeTime(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) {
      return appTr('${diff.inMinutes} phút trước');
    } else if (diff.inHours < 24) {
      return appTr('${diff.inHours} giờ trước');
    } else {
      return appTr('${diff.inDays} ngày trước');
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return 'NT';
  }
}
