import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'FamilyFund • Quản Lý Gia Phả & Quỹ Dòng Họ'**
  String get appTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tùy chỉnh ngôn ngữ hiển thị và truy cập nhanh cài đặt tài khoản.'**
  String get settingsSubtitle;

  /// No description provided for @settingsLanguageSectionTitle.
  ///
  /// In vi, this message translates to:
  /// **'Ngôn ngữ hiển thị'**
  String get settingsLanguageSectionTitle;

  /// No description provided for @settingsLanguageSectionDesc.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ngôn ngữ giao diện cho ứng dụng. Thay đổi áp dụng ngay lập tức.'**
  String get settingsLanguageSectionDesc;

  /// No description provided for @settingsLanguageViTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Việt'**
  String get settingsLanguageViTitle;

  /// No description provided for @settingsLanguageViSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Việt Nam — Mặc định'**
  String get settingsLanguageViSubtitle;

  /// No description provided for @settingsLanguageEnTitle.
  ///
  /// In vi, this message translates to:
  /// **'English'**
  String get settingsLanguageEnTitle;

  /// No description provided for @settingsLanguageEnSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Tiếng Anh (Hoa Kỳ)'**
  String get settingsLanguageEnSubtitle;

  /// No description provided for @settingsFormatNoteTitle.
  ///
  /// In vi, this message translates to:
  /// **'Định dạng tiền tệ & ngày tháng'**
  String get settingsFormatNoteTitle;

  /// No description provided for @settingsFormatNoteDesc.
  ///
  /// In vi, this message translates to:
  /// **'Đơn vị tiền tệ (đ / VND) và định dạng ngày tháng (dd/MM/yyyy) được giữ nguyên khi chuyển ngôn ngữ.'**
  String get settingsFormatNoteDesc;

  /// No description provided for @settingsQuickLinksTitle.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản & quyền riêng tư'**
  String get settingsQuickLinksTitle;

  /// No description provided for @settingsProfileTitle.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ cá nhân'**
  String get settingsProfileTitle;

  /// No description provided for @settingsProfileSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Xem thông tin gia phả, cập nhật liên hệ và đổi mật khẩu'**
  String get settingsProfileSubtitle;

  /// No description provided for @settingsPrivacyTitle.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư'**
  String get settingsPrivacyTitle;

  /// No description provided for @settingsPrivacySubtitle.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý quyền hiển thị ngày sinh, số điện thoại và email'**
  String get settingsPrivacySubtitle;

  /// No description provided for @navSettings.
  ///
  /// In vi, this message translates to:
  /// **'Cài đặt'**
  String get navSettings;

  /// No description provided for @navSystemAdmin.
  ///
  /// In vi, this message translates to:
  /// **'QUẢN TRỊ HỆ THỐNG'**
  String get navSystemAdmin;

  /// No description provided for @navAdminDashboard.
  ///
  /// In vi, this message translates to:
  /// **'Tổng quan hệ thống'**
  String get navAdminDashboard;

  /// No description provided for @navAdminClans.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý dòng họ'**
  String get navAdminClans;

  /// No description provided for @navAdminAccounts.
  ///
  /// In vi, this message translates to:
  /// **'Quản lý tài khoản'**
  String get navAdminAccounts;

  /// No description provided for @navAdminBackups.
  ///
  /// In vi, this message translates to:
  /// **'Sao lưu dữ liệu'**
  String get navAdminBackups;

  /// No description provided for @navGenealogy.
  ///
  /// In vi, this message translates to:
  /// **'GIA PHẢ'**
  String get navGenealogy;

  /// No description provided for @navFamilyTree.
  ///
  /// In vi, this message translates to:
  /// **'Cây gia phả'**
  String get navFamilyTree;

  /// No description provided for @navFamilyTreeShort.
  ///
  /// In vi, this message translates to:
  /// **'Gia phả'**
  String get navFamilyTreeShort;

  /// No description provided for @navImportMembers.
  ///
  /// In vi, this message translates to:
  /// **'Nhập Excel/CSV'**
  String get navImportMembers;

  /// No description provided for @navInviteCodes.
  ///
  /// In vi, this message translates to:
  /// **'Cấp mã mời'**
  String get navInviteCodes;

  /// No description provided for @navInviteCodesShort.
  ///
  /// In vi, this message translates to:
  /// **'Mã mời'**
  String get navInviteCodesShort;

  /// No description provided for @navJoinRequests.
  ///
  /// In vi, this message translates to:
  /// **'Đơn gia nhập'**
  String get navJoinRequests;

  /// No description provided for @navClanInfo.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin dòng họ'**
  String get navClanInfo;

  /// No description provided for @navClanInfoAndBank.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin dòng họ & ngân hàng'**
  String get navClanInfoAndBank;

  /// No description provided for @navEventsAndContributions.
  ///
  /// In vi, this message translates to:
  /// **'SỰ KIỆN & ĐÓNG GÓP'**
  String get navEventsAndContributions;

  /// No description provided for @navClanEvents.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện dòng họ'**
  String get navClanEvents;

  /// No description provided for @navClanEventsShort.
  ///
  /// In vi, this message translates to:
  /// **'Sự kiện'**
  String get navClanEventsShort;

  /// No description provided for @navDeathAnniversaries.
  ///
  /// In vi, this message translates to:
  /// **'Lịch ngày giỗ âm lịch'**
  String get navDeathAnniversaries;

  /// No description provided for @navReceiveContributions.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp nhận đóng góp'**
  String get navReceiveContributions;

  /// No description provided for @navReceiveContributionsShort.
  ///
  /// In vi, this message translates to:
  /// **'Thu quỹ'**
  String get navReceiveContributionsShort;

  /// No description provided for @navMyContributionHistory.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử đóng góp'**
  String get navMyContributionHistory;

  /// No description provided for @navOnlineContribution.
  ///
  /// In vi, this message translates to:
  /// **'Đóng góp VietQR'**
  String get navOnlineContribution;

  /// No description provided for @navClanAssets.
  ///
  /// In vi, this message translates to:
  /// **'Tài sản chung'**
  String get navClanAssets;

  /// No description provided for @navClanAssetsShort.
  ///
  /// In vi, this message translates to:
  /// **'Tài sản'**
  String get navClanAssetsShort;

  /// No description provided for @navFinanceAndReports.
  ///
  /// In vi, this message translates to:
  /// **'QUỸ CHUNG & BÁO CÁO'**
  String get navFinanceAndReports;

  /// No description provided for @navCommonFundLedger.
  ///
  /// In vi, this message translates to:
  /// **'Sổ quỹ chung'**
  String get navCommonFundLedger;

  /// No description provided for @navProposeDisbursement.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất chi quỹ chung'**
  String get navProposeDisbursement;

  /// No description provided for @navReviewDisbursement.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt chi quỹ chung'**
  String get navReviewDisbursement;

  /// No description provided for @navReviewAdjustments.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt điều chỉnh sổ quỹ'**
  String get navReviewAdjustments;

  /// No description provided for @navOverdueAdvances.
  ///
  /// In vi, this message translates to:
  /// **'Tạm ứng quá hạn'**
  String get navOverdueAdvances;

  /// No description provided for @navReports.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get navReports;

  /// No description provided for @navAdminAndPersonal.
  ///
  /// In vi, this message translates to:
  /// **'QUẢN TRỊ & CÁ NHÂN'**
  String get navAdminAndPersonal;

  /// No description provided for @navPersonal.
  ///
  /// In vi, this message translates to:
  /// **'CÁ NHÂN'**
  String get navPersonal;

  /// No description provided for @navRoleManagement.
  ///
  /// In vi, this message translates to:
  /// **'Phân quyền & vai trò'**
  String get navRoleManagement;

  /// No description provided for @navNotificationCenter.
  ///
  /// In vi, this message translates to:
  /// **'Trung tâm thông báo'**
  String get navNotificationCenter;

  /// No description provided for @navAuditLogs.
  ///
  /// In vi, this message translates to:
  /// **'Lịch sử thao tác'**
  String get navAuditLogs;

  /// No description provided for @navPersonalProfile.
  ///
  /// In vi, this message translates to:
  /// **'Hồ sơ cá nhân'**
  String get navPersonalProfile;

  /// No description provided for @navPrivacySettings.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư'**
  String get navPrivacySettings;

  /// No description provided for @navPrivacySettingsFull.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư cá nhân'**
  String get navPrivacySettingsFull;

  /// No description provided for @navNotificationsTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Trung tâm thông báo & Cảnh báo tiến độ'**
  String get navNotificationsTooltip;

  /// No description provided for @navAccountTooltip.
  ///
  /// In vi, this message translates to:
  /// **'Tài khoản & Điều hướng'**
  String get navAccountTooltip;

  /// No description provided for @navLogout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng Xuất Dòng Họ'**
  String get navLogout;

  /// No description provided for @navAdminPortalSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'CỔNG QUẢN TRỊ HỆ THỐNG'**
  String get navAdminPortalSubtitle;

  /// No description provided for @navDefaultClanSubtitle.
  ///
  /// In vi, this message translates to:
  /// **'GIA TỘC VIỆT NAM'**
  String get navDefaultClanSubtitle;

  /// No description provided for @navClanSubtitlePrefix.
  ///
  /// In vi, this message translates to:
  /// **'DÒNG HỌ'**
  String get navClanSubtitlePrefix;

  /// No description provided for @navClanSubtitleSuffix.
  ///
  /// In vi, this message translates to:
  /// **'VIỆT NAM'**
  String get navClanSubtitleSuffix;

  /// No description provided for @roleAdmin.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị hệ thống'**
  String get roleAdmin;

  /// No description provided for @roleClanHead.
  ///
  /// In vi, this message translates to:
  /// **'Trưởng tộc'**
  String get roleClanHead;

  /// No description provided for @roleBranchHead.
  ///
  /// In vi, this message translates to:
  /// **'Trưởng chi'**
  String get roleBranchHead;

  /// No description provided for @roleMember.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên / Con cháu'**
  String get roleMember;

  /// No description provided for @eventRoleHeadOfOrganizer.
  ///
  /// In vi, this message translates to:
  /// **'Trưởng Ban Tổ Chức'**
  String get eventRoleHeadOfOrganizer;

  /// No description provided for @eventRoleTreasurer.
  ///
  /// In vi, this message translates to:
  /// **'Thủ Quỹ Sự Kiện'**
  String get eventRoleTreasurer;

  /// No description provided for @eventRoleOrganizerMember.
  ///
  /// In vi, this message translates to:
  /// **'Thành Viên Ban Tổ Chức'**
  String get eventRoleOrganizerMember;

  /// No description provided for @eventStatusDraft.
  ///
  /// In vi, this message translates to:
  /// **'Bản nháp'**
  String get eventStatusDraft;

  /// No description provided for @eventStatusRegistrationOpen.
  ///
  /// In vi, this message translates to:
  /// **'Đang mở đăng ký'**
  String get eventStatusRegistrationOpen;

  /// No description provided for @eventStatusRegistrationClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã chốt danh sách'**
  String get eventStatusRegistrationClosed;

  /// No description provided for @eventStatusOngoing.
  ///
  /// In vi, this message translates to:
  /// **'Đang diễn ra'**
  String get eventStatusOngoing;

  /// No description provided for @eventStatusEnded.
  ///
  /// In vi, this message translates to:
  /// **'Đã kết thúc'**
  String get eventStatusEnded;

  /// No description provided for @eventStatusClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã khóa sổ'**
  String get eventStatusClosed;

  /// No description provided for @workspaceMember.
  ///
  /// In vi, this message translates to:
  /// **'Thành viên / Con cháu'**
  String get workspaceMember;

  /// No description provided for @workspaceManagement.
  ///
  /// In vi, this message translates to:
  /// **'Quản trị / Trưởng tộc & BTC'**
  String get workspaceManagement;

  /// No description provided for @commonClose.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get commonClose;

  /// No description provided for @commonCancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get commonSave;

  /// No description provided for @commonConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get commonConfirm;

  /// No description provided for @commonRetry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get commonRetry;

  /// No description provided for @commonSearch.
  ///
  /// In vi, this message translates to:
  /// **'Tìm kiếm'**
  String get commonSearch;

  /// No description provided for @commonBack.
  ///
  /// In vi, this message translates to:
  /// **'Quay lại'**
  String get commonBack;

  /// No description provided for @commonActive.
  ///
  /// In vi, this message translates to:
  /// **'Đang áp dụng'**
  String get commonActive;

  /// No description provided for @commonSelected.
  ///
  /// In vi, this message translates to:
  /// **'Đang chọn'**
  String get commonSelected;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
