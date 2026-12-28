import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_state_provider.dart';
import '../../features/event/presentation/providers/event_providers.dart';
import '../../features/shared/presentation/widgets/heritage_nav_bar.dart';
import '../l10n/app_translator.dart';
import '../security/rbac_models.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'heritage_bronze_drum_background.dart';
import 'heritage_shell_scope.dart';

class _SidebarEntry {
  final String label;
  final String route;
  final IconData icon;
  final List<String> activePrefixes;

  const _SidebarEntry({
    required this.label,
    required this.route,
    required this.icon,
    this.activePrefixes = const [],
  });

  bool matches(String location) {
    if (location == route) return true;
    if (location == '/members/import' && route == '/home') return false;
    for (final prefix in activePrefixes) {
      if (location.startsWith(prefix)) return true;
    }
    return false;
  }
}

class _SidebarSection {
  final String id;
  final String title;
  final IconData icon;
  final List<_SidebarEntry> entries;

  const _SidebarSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.entries,
  });

  bool containsRoute(String location) =>
      entries.any((entry) => entry.matches(location));
}

/// Khung điều hướng thích ứng toàn hệ thống ("Sơn Mài & Hoàng Kim"):
/// - Desktop (`width >= 900px`): Sidebar gỗ gụ tối chia nhóm + Top Bar 60px + nội dung.
/// - Mobile (`width < 900px`): Top Bar gọn + Drawer đầy đủ phân hệ + Bottom Bar 5 tab.
class HeritageAppShell extends ConsumerStatefulWidget {
  final String location;
  final Widget child;

  const HeritageAppShell({
    super.key,
    required this.location,
    required this.child,
  });

  @override
  ConsumerState<HeritageAppShell> createState() => _HeritageAppShellState();
}

class _HeritageAppShellState extends ConsumerState<HeritageAppShell> {
  String? _preloadedEventRolesSessionKey;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      if (!mounted) return;
      await ref.read(authStateProvider.notifier).restoreSessionIfStored();
      if (!mounted) return;
      _maybePreloadEventRoles();
    });
  }

  void _maybePreloadEventRoles() {
    final authState = ref.read(authStateProvider);
    if (!authState.isAuthenticated) {
      _preloadedEventRolesSessionKey = null;
      return;
    }
    final accountId = authState.user?.accountId.trim() ?? '';
    final memberId = authState.user?.memberId?.trim() ?? '';
    if (accountId.isEmpty || memberId.isEmpty) return;

    final sessionKey = '$accountId:$memberId';
    if (_preloadedEventRolesSessionKey == sessionKey) return;

    final eventState = ref.read(eventListProvider);
    if (eventState.isLoading) {
      _preloadedEventRolesSessionKey = sessionKey;
      return;
    }
    _preloadedEventRolesSessionKey = sessionKey;
    ref.read(eventListProvider.notifier).loadEvents();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (_, next) {
      if (next.isAuthenticated) {
        Future.microtask(() {
          if (mounted) _maybePreloadEventRoles();
        });
      } else {
        _preloadedEventRolesSessionKey = null;
      }
    });
    final session = ref.watch(dualRbacSessionProvider);
    final authState = ref.watch(authStateProvider);
    final fullName = authState.user?.fullName.isNotEmpty == true
        ? authState.user!.fullName
        : session.fullName;
    final l10n = context.l10n;
    final resolvedClanName =
        (authState.user?.clanName?.trim().isNotEmpty == true)
        ? authState.user!.clanName!.trim()
        : session.clanName.trim();
    final clanSubtitle = (session.isAdmin && session.memberId.isEmpty)
        ? l10n.navAdminPortalSubtitle
        : (resolvedClanName.isNotEmpty
              ? resolvedClanName.toUpperCase()
              : (fullName.startsWith('Nguyễn')
                    ? '${l10n.navClanSubtitlePrefix} NGUYỄN ${l10n.navClanSubtitleSuffix}'
                    : (fullName.startsWith('Lê')
                          ? '${l10n.navClanSubtitlePrefix} LÊ ${l10n.navClanSubtitleSuffix}'
                          : l10n.navDefaultClanSubtitle)));

    final isDesktop = MediaQuery.sizeOf(context).width >= 900;
    final eventState = ref.watch(eventListProvider);
    final hasEventContributionRole =
        session.memberId.isNotEmpty &&
        eventState.events.any(
          (event) => event.personnel.any(
            (p) =>
                p.memberId == session.memberId &&
                (p.roleEnum == EventContextualRole.eventTreasurer ||
                    p.roleEnum == EventContextualRole.headOfOrganizer),
          ),
        );
    final hasEventTreasurerRole =
        session.memberId.isNotEmpty &&
        eventState.events.any(
          (event) => event.personnel.any(
            (p) =>
                p.memberId == session.memberId &&
                p.roleEnum == EventContextualRole.eventTreasurer,
          ),
        );
    final hasEventOverdueAdvanceRole =
        session.memberId.isNotEmpty &&
        eventState.events.any(
          (event) => event.personnel.any(
            (p) =>
                p.memberId == session.memberId &&
                (p.roleEnum == EventContextualRole.eventTreasurer ||
                    p.roleEnum == EventContextualRole.headOfOrganizer ||
                    p.roleEnum == EventContextualRole.organizerMember),
          ),
        );
    final sections = _buildSections(
      context,
      session,
      canAccessContributionDesk:
          session.canAccessContributionDesk || hasEventContributionRole,
      canProposeCommonFundDisbursement:
          session.canProposeCommonFundDisbursement || hasEventTreasurerRole,
      canAccessOverdueAdvances:
          session.canAccessOverdueAdvancesMenu || hasEventOverdueAdvanceRole,
    );
    final themedChild = HeritageBronzeDrumBackground.forRoute(
      route: widget.location,
      child: Theme(
        data: Theme.of(context)
            .copyWith(scaffoldBackgroundColor: Colors.transparent),
        child: widget.child,
      ),
    );

    return HeritageShellScope(
      isInsideShell: true,
      child: isDesktop
          ? Scaffold(
              backgroundColor: AppColors.canvas,
              body: Row(
                children: [
                  _MahoganySidebar(
                    location: widget.location,
                    clanSubtitle: clanSubtitle,
                    sections: sections,
                    isDrawer: false,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        HeritageNavBar(
                          currentRoute: widget.location,
                          shellTopBarMode: true,
                        ),
                        Expanded(child: themedChild),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : Scaffold(
              backgroundColor: AppColors.canvas,
              drawer: Drawer(
                backgroundColor: AppColors.sidebarBg,
                child: _MahoganySidebar(
                  location: widget.location,
                  clanSubtitle: clanSubtitle,
                  sections: sections,
                  isDrawer: true,
                ),
              ),
              appBar: HeritageNavBar(
                currentRoute: widget.location,
                shellTopBarMode: true,
              ),
              body: themedChild,
              bottomNavigationBar: HeritageBottomNavBar(
                currentRoute: widget.location,
                isShellOwner: true,
              ),
            ),
    );
  }

  List<_SidebarSection> _buildSections(
    BuildContext context,
    DualRbacSession session, {
    required bool canAccessContributionDesk,
    required bool canProposeCommonFundDisbursement,
    required bool canAccessOverdueAdvances,
  }) {
    final l10n = context.l10n;
    return [
      if (session.isAdmin)
        _SidebarSection(
          id: 'system_admin',
          title: l10n.navSystemAdmin,
          icon: Icons.admin_panel_settings_outlined,
          entries: [
            _SidebarEntry(
              label: l10n.navAdminDashboard,
              route: '/admin/dashboard',
              icon: Icons.dashboard_outlined,
            ),
            _SidebarEntry(
              label: l10n.navAdminClans,
              route: '/admin/clans',
              icon: Icons.assured_workload_outlined,
            ),
            _SidebarEntry(
              label: l10n.navAdminAccounts,
              route: '/admin/accounts',
              icon: Icons.manage_accounts_outlined,
            ),
            _SidebarEntry(
              label: l10n.navAdminBackups,
              route: '/admin/backups',
              icon: Icons.backup_outlined,
            ),
          ],
        ),
      _SidebarSection(
        id: 'genealogy',
        title: l10n.navGenealogy,
        icon: Icons.account_tree_outlined,
        entries: [
          _SidebarEntry(
            label: l10n.navFamilyTree,
            route: '/home',
            icon: Icons.account_tree_outlined,
            activePrefixes: const ['/members/', '/branches/', '/genealogy/'],
          ),
          if (session.canReviewBranchJoinRequests)
            _SidebarEntry(
              label: l10n.navImportMembers,
              route: '/members/import',
              icon: Icons.upload_file_outlined,
            ),
          if (session.canManageInvitations)
            _SidebarEntry(
              label: l10n.navInviteCodes,
              route: '/clan-invites',
              icon: Icons.qr_code_2_outlined,
            ),
          if (session.canReviewBranchJoinRequests)
            _SidebarEntry(
              label: l10n.navJoinRequests,
              route: '/join-requests',
              icon: Icons.how_to_reg_outlined,
            ),
          _SidebarEntry(
            label: l10n.navClanInfo,
            route: '/clan-info',
            icon: Icons.assured_workload_outlined,
            activePrefixes: const ['/clan-settings', '/clan-profile'],
          ),
        ],
      ),
      _SidebarSection(
        id: 'events',
        title: l10n.navEventsAndContributions,
        icon: Icons.celebration_outlined,
        entries: [
          _SidebarEntry(
            label: l10n.navClanEvents,
            route: '/events',
            icon: Icons.celebration_outlined,
            activePrefixes: const ['/events/'],
          ),
          _SidebarEntry(
            label: l10n.navDeathAnniversaries,
            route: '/death-anniversaries',
            icon: Icons.event_note_outlined,
          ),
          if (canAccessContributionDesk)
            _SidebarEntry(
              label: l10n.navReceiveContributions,
              route: '/contributions',
              icon: Icons.receipt_long_outlined,
              activePrefixes: const [
                '/contributions/reconcile',
                '/bank-reconciliation',
              ],
            ),
          _SidebarEntry(
            label: l10n.navMyContributionHistory,
            route: '/contributions/my-history',
            icon: Icons.history_edu_outlined,
            activePrefixes: const ['/my-contributions'],
          ),
          _SidebarEntry(
            label: l10n.navOnlineContribution,
            route: '/contributions/online',
            icon: Icons.qr_code_scanner_outlined,
            activePrefixes: const ['/online-contributions'],
          ),
          _SidebarEntry(
            label: l10n.navClanAssets,
            route: '/clan-assets',
            icon: Icons.inventory_2_outlined,
          ),
        ],
      ),
      _SidebarSection(
        id: 'finance',
        title: l10n.navFinanceAndReports,
        icon: Icons.account_balance_wallet_outlined,
        entries: [
          _SidebarEntry(
            label: l10n.navCommonFundLedger,
            route: '/finance/ledger',
            icon: Icons.verified_user_outlined,
            activePrefixes: const [
              '/finance/ledger/annual-audit',
              '/finance/ledger/propose-adjustment',
            ],
          ),
          if (canProposeCommonFundDisbursement)
            _SidebarEntry(
              label: l10n.navProposeDisbursement,
              route: '/finance/disbursements/propose',
              icon: Icons.outbox_outlined,
            ),
          if (session.canReviewCommonFundDisbursement)
            _SidebarEntry(
              label: l10n.navReviewDisbursement,
              route: '/finance/disbursements/review',
              icon: Icons.approval_outlined,
            ),
          if (session.canApproveLedgerAdjustment)
            _SidebarEntry(
              label: l10n.navReviewAdjustments,
              route: '/finance/ledger/review-adjustments',
              icon: Icons.fact_check_outlined,
            ),
          if (canAccessOverdueAdvances)
            _SidebarEntry(
              label: l10n.navOverdueAdvances,
              route: '/finance/overdue-advances',
              icon: Icons.assignment_late_outlined,
            ),
          _SidebarEntry(
            label: l10n.navReports,
            route: '/reports',
            icon: Icons.assessment_outlined,
            activePrefixes: const ['/reports/'],
          ),
        ],
      ),
      _SidebarSection(
        id: 'admin',
        title: session.hasAdminNavigationItems
            ? l10n.navAdminAndPersonal
            : l10n.navPersonal,
        icon: Icons.tune_outlined,
        entries: [
          if (session.canManageRoles)
            _SidebarEntry(
              label: l10n.navRoleManagement,
              route: '/roles',
              icon: Icons.admin_panel_settings_outlined,
            ),
          _SidebarEntry(
            label: l10n.navNotificationCenter,
            route: '/notifications',
            icon: Icons.notifications_active_outlined,
          ),
          if (session.canViewAuditLogs)
            _SidebarEntry(
              label: l10n.navAuditLogs,
              route: '/audit-logs',
              icon: Icons.history_edu_outlined,
            ),
          _SidebarEntry(
            label: l10n.navPersonalProfile,
            route: '/profile',
            icon: Icons.person_outline,
          ),
          _SidebarEntry(
            label: l10n.navPrivacySettings,
            route: '/privacy-settings',
            icon: Icons.shield_outlined,
          ),
          _SidebarEntry(
            label: l10n.navSettings,
            route: '/settings',
            icon: Icons.settings_outlined,
          ),
        ],
      ),
    ];
  }
}

class _MahoganySidebar extends StatefulWidget {
  final String location;
  final String clanSubtitle;
  final List<_SidebarSection> sections;
  final bool isDrawer;

  const _MahoganySidebar({
    required this.location,
    required this.clanSubtitle,
    required this.sections,
    required this.isDrawer,
  });

  @override
  State<_MahoganySidebar> createState() => _MahoganySidebarState();
}

class _MahoganySidebarState extends State<_MahoganySidebar> {
  String? _expandedSectionId;

  String? _findActiveSectionId(String location) {
    for (final section in widget.sections) {
      if (section.containsRoute(location)) {
        return section.id;
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _expandedSectionId =
        _findActiveSectionId(widget.location) ??
        (widget.sections.isNotEmpty ? widget.sections.first.id : null);
  }

  @override
  void didUpdateWidget(covariant _MahoganySidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final hasExpanded =
        _expandedSectionId != null &&
        widget.sections.any((s) => s.id == _expandedSectionId);
    if (widget.location != oldWidget.location || !hasExpanded) {
      final activeId = _findActiveSectionId(widget.location);
      if (activeId != null) {
        _expandedSectionId = activeId;
      } else if (!hasExpanded) {
        _expandedSectionId = widget.sections.isNotEmpty
            ? widget.sections.first.id
            : null;
      }
    }
  }

  void _toggleSection(String sectionId) {
    setState(() {
      _expandedSectionId = _expandedSectionId == sectionId ? null : sectionId;
    });
  }

  Widget _buildAccordionGroup(BuildContext context, _SidebarSection section) {
    final isExpanded = _expandedSectionId == section.id;
    final hasActiveEntry = section.containsRoute(widget.location);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SidebarSectionHeader(
          section: section,
          isExpanded: isExpanded,
          hasActiveEntry: hasActiveEntry,
          onTap: () => _toggleSection(section.id),
        ),
        ClipRect(
          child: AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Container(
                    margin: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
                    padding: const EdgeInsets.only(left: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: hasActiveEntry
                              ? AppColors.goldBright.withValues(alpha: 0.32)
                              : AppColors.sidebarBorder,
                          width: 1.2,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final entry in section.entries)
                          _SidebarNavTile(
                            entry: entry,
                            isActive: entry.matches(widget.location),
                            onTap: () {
                              if (widget.isDrawer) {
                                Navigator.of(context).pop();
                              }
                              if (widget.location != entry.route) {
                                context.go(entry.route);
                              }
                            },
                          ),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 256,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBg,
        border: Border(
          right: BorderSide(color: AppColors.sidebarBorder, width: 1),
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Brand Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
              child: InkWell(
                onTap: () {
                  if (widget.isDrawer) Navigator.of(context).pop();
                  context.go('/home');
                },
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryHover],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.goldBright,
                          width: 1.3,
                        ),
                      ),
                      child: const Icon(
                        Icons.account_balance,
                        color: AppColors.goldBright,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'FamilyFund',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.sidebarText,
                            ),
                          ),
                          Text(
                            widget.clanSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.mono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.sidebarMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(color: AppColors.sidebarBorder, height: 1),

            // Scrollable Accordion Grouped Nav
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      int sIdx = 0;
                      sIdx < widget.sections.length;
                      sIdx++
                    ) ...[
                      if (sIdx > 0) const SizedBox(height: 6),
                      _buildAccordionGroup(context, widget.sections[sIdx]),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SidebarSectionHeader extends StatelessWidget {
  final _SidebarSection section;
  final bool isExpanded;
  final bool hasActiveEntry;
  final VoidCallback onTap;

  const _SidebarSectionHeader({
    required this.section,
    required this.isExpanded,
    required this.hasActiveEntry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final highlight = isExpanded || hasActiveEntry;
    return Material(
      color: highlight ? AppColors.sidebarSurface : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: AppColors.sidebarSurface,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9.5),
          decoration: hasActiveEntry && !isExpanded
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.goldBright.withValues(alpha: 0.35),
                  ),
                )
              : null,
          child: Row(
            children: [
              Icon(
                section.icon,
                size: 16,
                color: highlight
                    ? AppColors.goldBright
                    : AppColors.sidebarMuted,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.65,
                    color: highlight
                        ? AppColors.sidebarText
                        : AppColors.sidebarMuted,
                  ),
                ),
              ),
              if (hasActiveEntry && !isExpanded) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.goldBright,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              AnimatedRotation(
                turns: isExpanded ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOutCubic,
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: highlight
                      ? AppColors.goldBright
                      : AppColors.sidebarMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  final _SidebarEntry entry;
  final bool isActive;
  final VoidCallback onTap;

  const _SidebarNavTile({
    required this.entry,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: isActive ? AppColors.sidebarActiveBg : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          hoverColor: AppColors.sidebarSurface,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9.5),
            decoration: isActive
                ? const BoxDecoration(
                    border: Border(
                      left: BorderSide(color: AppColors.goldBright, width: 3),
                    ),
                  )
                : null,
            child: Row(
              children: [
                Icon(
                  entry.icon,
                  size: 17,
                  color: isActive
                      ? AppColors.goldBright
                      : AppColors.sidebarMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive
                          ? AppColors.sidebarActiveText
                          : AppColors.sidebarMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
