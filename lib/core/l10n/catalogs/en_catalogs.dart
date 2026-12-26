import 'admin_audit_backup_en.dart';
import 'auth_en.dart';
import 'contribution_en.dart';
import 'core_shared_home_en.dart';
import 'event_task_en.dart';
import 'finance_en.dart';
import 'genealogy_media_en.dart';
import 'invitation_role_notif_en.dart';
import 'report_en.dart';

/// Merged exact Vietnamese → English translation catalog for all UI strings.
final Map<String, String> kEnTranslations = Map.unmodifiable({
  ...kCoreSharedHomeEn,
  ...kAuthEn,
  ...kGenealogyMediaEn,
  ...kInvitationRoleNotifEn,
  ...kEventTaskEn,
  ...kFinanceEn,
  ...kContributionEn,
  ...kReportEn,
  ...kAdminAuditBackupEn,
});
