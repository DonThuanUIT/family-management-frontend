import 'dart:async';

import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/member_demographics_models.dart';
import 'package:familyfund_app/features/genealogy/data/repositories/genealogy_repository_impl.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/genealogy/presentation/widgets/edit_member_demographics_dialog.dart';
import 'package:familyfund_app/features/genealogy/presentation/widgets/branch_action_dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'member_demographics_test.dart' show DemographicsFake;

class ContactFake extends DemographicsFake {
  Completer<void>? pending;
  Completer<List<BranchMemberItem>>? fresh;
  bool fail = false;
  MemberContactRequest? contact;
  CreateMemberProfileRequest? created;
  int writes = 0;
  @override
  Future<void> updateContact(String id, MemberContactRequest request) async {
    writes++;
    await pending?.future;
    if (fail) throw const DemographicsException('Email đã được sử dụng');
    contact = request;
  }

  @override
  Future<void> createMember(
    String branch,
    CreateMemberProfileRequest request,
  ) async {
    writes++;
    await pending?.future;
    if (fail) throw const DemographicsException('Hồ sơ đã tồn tại');
    created = request;
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branch) async =>
      fresh == null ? [record()] : await fresh!.future;
  BranchMemberItem record() => BranchMemberItem(
    memberId: 'M',
    fullName: 'Fresh profile',
    generation: 3,
    gender: 'other',
    roleInBranch: 'Đời 3',
    phone: contact?.phoneNumber ?? '0912345678',
    email: contact?.email ?? 'fresh@example.test',
  );
}

const branch = BranchUiDetail(
  id: 'B',
  name: 'Test branch',
  badge: '',
  code: 'B',
  representative: '',
  representativeSubtext: '',
  memberCount: 1,
  activatedMemberCount: 0,
  fundAmount: '0',
  description: '',
);

Future<void> open(
  WidgetTester tester,
  ContactFake repo, {
  bool create = false,
  ProviderContainer? container,
}) async {
  final app = MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () {
            if (create) {
              AddMemberToBranchDialog.show(context, branch);
            } else {
              showDialog<bool>(
                context: context,
                barrierDismissible: false,
                builder: (_) => const EditMemberDemographicsDialog(
                  contactOnly: true,
                  memberId: 'M',
                  branchId: 'B',
                  branchName: 'Test branch',
                ),
              );
            }
          },
          child: const Text('Open'),
        ),
      ),
    ),
  );
  await tester.pumpWidget(
    container == null
        ? ProviderScope(
            overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
            child: app,
          )
        : UncontrolledProviderScope(container: container, child: app),
  );
  await tester.tap(find.text('Open'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets(
    'fresh contact form ignores retained cache and waits for its own fetch',
    (tester) async {
      final repo = ContactFake();
      final container = ProviderContainer(
        overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await container.read(branchMembersProvider('B').future);
      repo.fresh = Completer<List<BranchMemberItem>>();
      await open(tester, repo, container: container);
      expect(find.byType(TextFormField), findsNothing);
      repo.fresh!.complete([
        BranchMemberItem(
          memberId: 'M',
          fullName: 'Fresh profile',
          generation: 3,
          gender: 'other',
          roleInBranch: 'Đời 3',
          phone: '0982222222',
          email: 'latest@example.test',
        ),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('0982222222'), findsOneWidget);
      expect(find.text('0912345678'), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
    },
  );
  testWidgets(
    'in-flight PUT blocks back, outside tap and cancel; saved data is refreshed',
    (tester) async {
      final repo = ContactFake()..pending = Completer<void>();
      await open(tester, repo);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '0981111111');
      await tester.tap(find.text('Lưu'));
      await tester.pump();
      expect(repo.writes, 1);
      await tester.tapAt(const Offset(3, 3));
      await tester.pump();
      final context = tester.element(find.byType(EditMemberDemographicsDialog));
      await Navigator.of(context).maybePop();
      await tester.pump();
      expect(find.byType(EditMemberDemographicsDialog), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Hủy'))
            .onPressed,
        isNull,
      );
      repo.pending!.complete();
      await tester.pumpAndSettle();
      expect(repo.contact!.phoneNumber, '0981111111');
      expect(find.byType(EditMemberDemographicsDialog), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('contact error stays open and preserves input, retry succeeds', (
    tester,
  ) async {
    final repo = ContactFake()..fail = true;
    await open(tester, repo);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'changed@example.test',
    );
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(find.text('Email đã được sử dụng'), findsOneWidget);
    expect(find.text('changed@example.test'), findsOneWidget);
    expect(repo.contact, isNull);
    repo.fail = false;
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(repo.contact!.email, 'changed@example.test');
    expect(repo.writes, 2);
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('add member includes optional contacts at width $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = ContactFake();
      await open(tester, repo, create: true);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'New member');
      await tester.enterText(find.byType(TextFormField).at(2), '31/02/1990');
      await tester.ensureVisible(find.text('Thêm thành viên'));
      await tester.tap(find.text('Thêm thành viên'));
      await tester.pumpAndSettle();
      expect(repo.created, isNull);
      expect(find.text('Nhập ngày sinh theo mẫu 15/08/1990.'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(2), '15/08/1990');
      await tester.ensureVisible(find.byType(TextFormField).at(3));
      await tester.enterText(find.byType(TextFormField).at(3), '0982222222');
      await tester.enterText(
        find.byType(TextFormField).at(4),
        'new@example.test',
      );
      await tester.ensureVisible(find.text('Thêm thành viên'));
      await tester.tap(find.text('Thêm thành viên'));
      await tester.pumpAndSettle();
      expect(repo.created!.toJson()['dateOfBirth'], '1990-08-15');
      expect(repo.created!.toJson()['phoneNumber'], '0982222222');
      expect(repo.created!.toJson()['email'], 'new@example.test');
      expect(find.byType(AddMemberToBranchDialog), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
