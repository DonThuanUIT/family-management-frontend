import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/event_models.dart';
import '../../data/repositories/event_repository_impl.dart';
import '../providers/event_providers.dart';
import 'event_personnel_fields.dart';

import '../../../../core/l10n/app_translator.dart';

class AssignPersonnelDialog extends ConsumerStatefulWidget {
  final EventModel event;

  const AssignPersonnelDialog({super.key, required this.event});

  @override
  ConsumerState<AssignPersonnelDialog> createState() =>
      _AssignPersonnelDialogState();
}

class _AssignPersonnelDialogState extends ConsumerState<AssignPersonnelDialog> {
  late Future<EventModel> _eventDetail;
  String? _selectedHead;
  String? _selectedTreasurer;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _eventDetail = _loadEventDetail();
  }

  Future<EventModel> _loadEventDetail() async {
    final detail = await ref
        .read(eventRepositoryProvider)
        .getEventDetail(widget.event.eventId);
    _selectedHead = detail.headOfOrganizer?.memberId;
    _selectedTreasurer = detail.eventTreasurer?.memberId;
    return detail;
  }

  Future<void> _submitAssignment(EventModel event) async {
    setState(() => _isSubmitting = true);

    final request = AssignPersonnelRequestDto(
      personnel: [
        for (final member in event.personnel)
          if (member.eventRole != 'HeadOfOrganizer' &&
              member.eventRole != 'EventTreasurer')
            (memberId: member.memberId, role: member.eventRole),
        if (_selectedHead case final String memberId)
          (memberId: memberId, role: 'HeadOfOrganizer'),
        if (_selectedTreasurer case final String memberId)
          (memberId: memberId, role: 'EventTreasurer'),
      ],
    );
    final ok = await ref
        .read(eventListProvider.notifier)
        .assignPersonnel(event.eventId, request);

    if (mounted) {
      setState(() => _isSubmitting = false);
      final messenger = ScaffoldMessenger.of(context);
      if (ok) Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? appTr('Đã lưu chỉ định nhân sự sự kiện.')
                : appTr('Có lỗi xảy ra khi lưu chỉ định nhân sự'),
          ),
          backgroundColor: ok ? const Color(0xFF1B5E20) : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<EventModel>(
      future: _eventDetail,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Dialog(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: LinearProgressIndicator(),
            ),
          );
        }
        final event = snapshot.data;
        if (event == null) {
          return AlertDialog(
            title: Text(appTr('Phân Định Nhân Sự Sự kiện')),
            content: Text(appTr('Không thể tải nhân sự hiện tại của sự kiện.')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(appTr('Đóng')),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _eventDetail = _loadEventDetail()),
                child: Text(appTr('Thử lại')),
              ),
            ],
          );
        }
        return _buildDialog(context, event);
      },
    );
  }

  Widget _buildDialog(BuildContext context, EventModel event) {
    final isClosed = event.isClosed;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: const BoxConstraints(maxWidth: 450),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBEBEB),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Color(0xFF7A1518),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Phân Định Nhân Sự Sự kiện'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2B1810),
                        ),
                      ),
                      Text(
                        appTr('Phân công nhân sự phụ trách theo từng sự kiện'),
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF8A7A70),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const Divider(height: 20),

            if (isClosed)
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3E0),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFFE0B2)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: Color(0xFFE65100),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        appTr(
                          'Sự kiện đã Đóng Sổ. Quyền hạn đã tự động chuyển sang chế độ Chỉ Đọc (chỉ xem).',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFE65100),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            EventPersonnelFields(
              headOfOrganizer: _selectedHead,
              treasurer: _selectedTreasurer,
              onHeadChanged: (value) => setState(() => _selectedHead = value),
              onTreasurerChanged: (value) =>
                  setState(() => _selectedTreasurer = value),
              enabled: !isClosed && !_isSubmitting,
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(appTr('Đóng')),
                  ),
                ),
                if (!isClosed) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed:
                          _isSubmitting ||
                              (_selectedHead == null &&
                                  _selectedTreasurer == null)
                          ? null
                          : () => _submitAssignment(event),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7A1518),
                        foregroundColor: Colors.white,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(appTr('Lưu Chỉ Định')),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
