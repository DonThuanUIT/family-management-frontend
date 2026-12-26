import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/security/rbac_models.dart';
import '../../data/models/event_models.dart';
import '../providers/event_providers.dart';
import 'registration_change_form.dart';

import '../../../../core/l10n/app_translator.dart';

bool canReviewRegistration(DualRbacSession session, EventModel event) =>
    session.accountId.isNotEmpty &&
    (event.status == 'RegistrationOpen' ||
        event.status == 'RegistrationClosed') &&
    session.canOperateEvent(personnel: event.personnel);

class RegistrationReviewDialog extends ConsumerWidget {
  const RegistrationReviewDialog(this.eventId, {super.key});
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(eventDetailsProvider(eventId));
    final session = ref.watch(dualRbacSessionProvider);
    final provider = pendingRegistrationsProvider(eventId);
    void reload() {
      ref.invalidate(eventDetailsProvider(eventId));
      ref.invalidate(provider);
    }

    Widget problem(Object error, StackTrace _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          error is ForbiddenFailure
              ? appTr('Bạn không có quyền xem yêu cầu.')
              : appTr('Không tải được yêu cầu. Hãy nhấn nút làm mới.'),
        ),
      ),
    );
    Widget loading() => const Center(child: CircularProgressIndicator());
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780, maxHeight: 660),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      appTr('Yêu cầu chờ duyệt'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: appTr('Tải lại yêu cầu'),
                    onPressed: reload,
                    icon: const Icon(Icons.refresh),
                  ),
                  IconButton(
                    tooltip: appTr('Đóng'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            Expanded(
              child: event.when(
                skipLoadingOnRefresh: false,
                loading: loading,
                error: problem,
                data: (detail) {
                  if (!canReviewRegistration(session, detail)) {
                    return Center(
                      child: Text(
                        appTr(
                          'Bạn không thể xét duyệt yêu cầu của sự kiện này.',
                        ),
                      ),
                    );
                  }
                  return ref
                      .watch(provider)
                      .when(
                        skipLoadingOnRefresh: false,
                        loading: loading,
                        error: problem,
                        data: (items) {
                          if (items.isEmpty) {
                            return Center(
                              child: Text(appTr('Không có yêu cầu chờ duyệt.')),
                            );
                          }
                          return ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: items.length,
                            itemBuilder: (_, i) => _RequestCard(items[i]),
                          );
                        },
                      );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard(this.row);
  final RegistrationModel row;

  @override
  Widget build(BuildContext context) {
    final cancel = row.status == 'PendingCancellation';
    Widget values(bool proposed) {
      final total = proposed ? row.proposedTotalAttendees : row.totalAttendees;
      final veg = proposed ? row.proposedVegetarianMeals : row.vegetarianMeals;
      final savory = proposed ? row.proposedSavoryMeals : row.savoryMeals;
      final diet = proposed
          ? row.proposedDietaryRequirements ?? row.dietaryRequirements
          : row.dietaryRequirements;
      final transport = proposed
          ? row.proposedTransportationNotes ?? row.transportationNotes
          : row.transportationNotes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            proposed ? appTr('Đề xuất') : appTr('Hiện tại'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          Text(appTr('$total người · $veg chay · $savory mặn')),
          Text(appTr('Ăn uống: ${diet?.isNotEmpty == true ? diet : "—"}')),
          Text(
            appTr(
              'Phương tiện: ${transport?.isNotEmpty == true ? transport : "—"}',
            ),
          ),
        ],
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              row.representativeMemberName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(cancel ? appTr('Hủy đăng ký') : appTr('Chỉnh sửa đăng ký')),
            const Divider(),
            LayoutBuilder(
              builder: (_, constraints) {
                if (cancel) return values(false);
                return constraints.maxWidth >= 520
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: values(false)),
                          Expanded(child: values(true)),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          values(false),
                          const SizedBox(height: 10),
                          values(true),
                        ],
                      );
              },
            ),
            const SizedBox(height: 10),
            Text(appTr('Lý do: ${row.modificationReason ?? "—"}')),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              children: [
                OutlinedButton(
                  onPressed: () =>
                      showChangeForm(context, row, RegistrationAction.reject),
                  child: Text(appTr('Từ chối')),
                ),
                FilledButton(
                  onPressed: () =>
                      showChangeForm(context, row, RegistrationAction.approve),
                  child: Text(appTr('Phê duyệt')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
