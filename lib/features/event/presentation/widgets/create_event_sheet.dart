import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/death_anniversary_models.dart';
import '../../data/models/event_models.dart';
import '../providers/event_providers.dart';
import 'event_personnel_fields.dart';

import '../../../../core/l10n/app_translator.dart';

class CreateEventSheet extends ConsumerStatefulWidget {
  final String? initialEventName;
  final String? initialLunarDate;
  final DateTime? initialSolarDate;
  final String? initialLocation;
  final String? initialDescription;
  final double? initialEstimatedBudget;
  final bool fromAnniversaryReminder;

  const CreateEventSheet({
    super.key,
    this.initialEventName,
    this.initialLunarDate,
    this.initialSolarDate,
    this.initialLocation,
    this.initialDescription,
    this.initialEstimatedBudget,
    this.fromAnniversaryReminder = false,
  });

  factory CreateEventSheet.fromDeathAnniversary(
    DeathAnniversaryDto anniversary, {
    Key? key,
  }) {
    final suggestion = anniversary.suggestion;
    final proposedName =
        (suggestion != null && suggestion.eventName.trim().isNotEmpty)
        ? suggestion.eventName.trim()
        : appTr('Lễ Đám Giỗ ${anniversary.memberFullName}');
    final proposedLunar =
        (suggestion?.eventDateLunar?.trim().isNotEmpty == true)
        ? suggestion!.eventDateLunar!.trim()
        : anniversary.deathDateLunar;
    final proposedSolar =
        suggestion?.eventDatetime?.toLocal() ?? anniversary.anniversaryDate;
    final proposedLocation = (suggestion?.location?.trim().isNotEmpty == true)
        ? suggestion!.location!.trim()
        : anniversary.branchName;
    final proposedDescription =
        (suggestion?.description?.trim().isNotEmpty == true)
        ? suggestion!.description!.trim()
        : appTr(
            'Lễ tưởng niệm và cúng giỗ ${anniversary.memberFullName} (${anniversary.deathDateLunar ?? ''}).',
          );

    return CreateEventSheet(
      key: key,
      initialEventName: proposedName,
      initialLunarDate: proposedLunar,
      initialSolarDate: proposedSolar,
      initialLocation: proposedLocation,
      initialDescription: proposedDescription,
      initialEstimatedBudget: suggestion?.estimatedBudget,
      fromAnniversaryReminder: true,
    );
  }

  @override
  ConsumerState<CreateEventSheet> createState() => _CreateEventSheetState();
}

class _CreateEventSheetState extends ConsumerState<CreateEventSheet> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _lunarController;
  late final TextEditingController _budgetController;
  late final TextEditingController _descController;
  late final TextEditingController _maxCapacityController;

  late DateTime _selectedDate;
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 30);
  DateTime? _registrationDeadline;

  String? _selectedHeadOfOrganizer;
  String? _selectedTreasurer;

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialEventName ?? '',
    );
    _locationController = TextEditingController(
      text: widget.initialLocation ?? '',
    );
    _lunarController = TextEditingController(
      text: widget.initialLunarDate ?? '',
    );
    _budgetController = TextEditingController(
      text:
          widget.initialEstimatedBudget != null &&
              widget.initialEstimatedBudget! > 0
          ? NumberFormat('#,###', 'vi_VN').format(widget.initialEstimatedBudget)
          : '',
    );
    _descController = TextEditingController(
      text: widget.initialDescription ?? '',
    );
    _maxCapacityController = TextEditingController();

    _selectedDate =
        widget.initialSolarDate ?? DateTime.now().add(const Duration(days: 14));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _lunarController.dispose();
    _budgetController.dispose();
    _descController.dispose();
    _maxCapacityController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    );
    final firstDate = today.isBefore(selectedDay) ? today : selectedDay;
    final picked = await showDatePicker(
      context: context,
      locale: Localizations.maybeLocaleOf(context) ?? const Locale('vi', 'VN'),
      initialDate: _selectedDate,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() => _selectedTime = picked);
    }
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final initialDate =
        _registrationDeadline ?? now.add(const Duration(days: 7));
    final pickedDate = await showDatePicker(
      context: context,
      locale: Localizations.maybeLocaleOf(context) ?? const Locale('vi', 'VN'),
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365 * 2)),
    );
    if (pickedDate == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: _registrationDeadline != null
          ? TimeOfDay.fromDateTime(_registrationDeadline!)
          : const TimeOfDay(hour: 23, minute: 59),
    );
    if (pickedTime == null || !mounted) return;
    setState(() {
      _registrationDeadline = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFB71C1C),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final now = DateTime.now();
    final eventDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    if (eventDateTime.isBefore(now)) {
      _showValidationError(
        appTr('Thời gian tổ vai trò kiện không được ở trong quá khứ.'),
      );
      return;
    }
    if (_registrationDeadline != null) {
      if (_registrationDeadline!.isBefore(now)) {
        _showValidationError(appTr('Hãy chọn hạn đăng ký từ hiện tại trở đi.'));
        return;
      }
      if (!_registrationDeadline!.isBefore(eventDateTime)) {
        _showValidationError(
          appTr('Hạn đăng ký phải trước khi sự kiện bắt đầu.'),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);

    final budget =
        double.tryParse(
          _budgetController.text.replaceAll(',', '').replaceAll('.', '').trim(),
        ) ??
        0.0;

    final maxCapacityText = _maxCapacityController.text.trim();
    final maxCapacity = maxCapacityText.isNotEmpty
        ? int.tryParse(maxCapacityText)
        : null;

    final request = CreateEventRequestDto(
      eventName: _nameController.text.trim(),
      description: _descController.text.trim(),
      eventDatetime: eventDateTime,
      eventDateLunar: _lunarController.text.trim().isNotEmpty
          ? _lunarController.text.trim()
          : null,
      location: _locationController.text.trim(),
      estimatedBudget: budget,
      registrationDeadline: _registrationDeadline,
      maxCapacity: maxCapacity,
    );

    final personnel = [
      if (_selectedHeadOfOrganizer case final String memberId)
        (memberId: memberId, role: 'HeadOfOrganizer'),
      if (_selectedTreasurer case final String memberId)
        (memberId: memberId, role: 'EventTreasurer'),
    ];
    final result = await ref
        .read(eventListProvider.notifier)
        .createEvent(
          request,
          personnel: personnel.isEmpty
              ? null
              : AssignPersonnelRequestDto(personnel: personnel),
        );

    if (mounted) {
      setState(() => _isSubmitting = false);
      if (result != EventCreationResult.failed) {
        final personnelFailed =
            result == EventCreationResult.createdWithoutPersonnel;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              personnelFailed
                  ? appTr(
                      'Đã tạo sự kiện. Không thể lưu nhân sự. Mở Chỉ định nhân sự của sự kiện để thử lại.',
                    )
                  : widget.fromAnniversaryReminder
                  ? appTr('Khởi tạo kế hoạch tổ chức Đám giỗ thành công!')
                  : appTr('Khởi tạo sự kiện mới thành công (bản nháp)!'),
            ),
            backgroundColor: personnelFailed
                ? const Color(0xFF8A4B08)
                : const Color(0xFF1B5E20),
          ),
        );
      } else {
        final errMsg = ref.read(eventListProvider.notifier).lastMutationError;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errMsg ?? appTr('Không thể tạo sự kiện. Vui lòng thử lại!'),
            ),
            backgroundColor: const Color(0xFFB71C1C),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 680),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Thanh kéo drag handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4C8BE),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Tiêu đề Sheet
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
                      Icons.menu_book_outlined,
                      color: Color(0xFF7A1518),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Tạo kế hoạch sự kiện'),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2B1810),
                          ),
                        ),
                        Text(
                          appTr(
                            'Khởi tạo sự kiện và thiết lập nhân sự ban tổ chức',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF7A6A60),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                    color: const Color(0xFF8A7A70),
                  ),
                ],
              ),
              const Divider(height: 24),

              // Banner tự động điền từ ngày giỗ (US-40)
              if (widget.fromAnniversaryReminder) ...[
                Container(
                  key: const Key('anniversary_prefill_banner'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF9ED),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFF5DCB7),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        color: Color(0xFFB45309),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              appTr('Tự động điền từ Thông báo Nhắc Ngày Giỗ'),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7A1518),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              appTr(
                                'Hệ thống đã tự động điền sẵn tên điển lễ, ngày giỗ âm/dương lịch và địa điểm. Ban tổ chức vui lòng kiểm tra và xác nhận.',
                              ),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.amber.shade900,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // 1. Tên sự kiện
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: appTr('Tên Điển Lễ / Sự Kiện *'),
                  hintText: appTr('VD: Lễ giỗ tổ Chi 2'),
                  prefixIcon: Icon(Icons.celebration_outlined, size: 20),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return appTr('Vui lòng nhập tên sự kiện');
                  }
                  if (val.trim().length > 100) {
                    return appTr('Tên sự kiện tối đa 100 ký tự');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 2. Ngày Dương Lịch & Giờ
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: appTr('Ngày Dương *'),
                          prefixIcon: Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                          ),
                        ),
                        child: Text(
                          DateFormat('dd/MM/yyyy').format(_selectedDate),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: _pickTime,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: appTr('Giờ Khai Lễ *'),
                          prefixIcon: Icon(Icons.access_time, size: 18),
                        ),
                        child: Text(
                          _selectedTime.format(context),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. Ngày Âm Lịch Đối Chiếu
              TextFormField(
                controller: _lunarController,
                decoration: InputDecoration(
                  labelText: appTr('Ngày Âm Lịch Đối Chiếu'),
                  hintText: appTr('VD: 10/03 Giáp Thìn'),
                  prefixIcon: Icon(Icons.auto_stories_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 14),

              // 4. Địa Điểm Tổ Chức
              TextFormField(
                controller: _locationController,
                decoration: InputDecoration(
                  labelText: appTr('Địa Điểm Tổ Chức *'),
                  hintText: appTr('VD: Từ đường Chi 2, Xã Kim Liên'),
                  prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return appTr('Vui lòng nhập địa điểm tổ chức');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // 5. Dự Toán Ngân Sách
              TextFormField(
                controller: _budgetController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: appTr('Dự Toán Ngân Sách (VNĐ)'),
                  hintText: '50000000',
                  prefixIcon: Icon(Icons.payments_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 14),

              // 5b. Cấu hình Hạn chót đăng ký & Sức chứa tối đa cho BTC (US-43)
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: InkWell(
                      key: const Key('create_event_deadline_picker'),
                      onTap: _pickDeadline,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: appTr('Hạn đăng ký tham dự'),
                          prefixIcon: const Icon(
                            Icons.timer_outlined,
                            size: 18,
                          ),
                          suffixIcon: _registrationDeadline != null
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 16),
                                  onPressed: () => setState(
                                    () => _registrationDeadline = null,
                                  ),
                                )
                              : null,
                        ),
                        child: Text(
                          _registrationDeadline != null
                              ? DateFormat('dd/MM/yyyy HH:mm')
                                    .format(_registrationDeadline!)
                              : appTr('Không giới hạn'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _registrationDeadline != null
                                ? const Color(0xFF2B1810)
                                : const Color(0xFF8A7A70),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      key: const Key('create_event_max_capacity_input'),
                      controller: _maxCapacityController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: appTr('Số người tham dự tối đa'),
                        hintText: appTr('Để trống nếu không giới hạn'),
                        prefixIcon: Icon(Icons.groups_outlined, size: 18),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return null;
                        final parsed = int.tryParse(val.trim());
                        if (parsed == null || parsed < 1) {
                          return appTr('Nhập ít nhất 1 người.');
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 6. Contextual RBAC: Ban tổ chức & Thủ quỹ
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF9ED),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFF5DCB7)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            appTr('Chỉ Định Nhân Sự Sự Kiện'),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF7A1518),
                            ),
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          appTr('Trưởng tộc phân công'),
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFF8A7A70),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    EventPersonnelFields(
                      headOfOrganizer: _selectedHeadOfOrganizer,
                      treasurer: _selectedTreasurer,
                      onHeadChanged: (value) =>
                          setState(() => _selectedHeadOfOrganizer = value),
                      onTreasurerChanged: (value) =>
                          setState(() => _selectedTreasurer = value),
                      enabled: !_isSubmitting,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 7. Ghi Chú & Kế Hoạch Chi Tiết
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: appTr('Ghi Chú / Nội Dung Kế Hoạch'),
                  hintText: appTr('Nghi thức dâng hương, thứ tự đón rước...'),
                ),
              ),
              const SizedBox(height: 20),

              // 8. Submit Button
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7A1518),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.fromAnniversaryReminder
                            ? appTr('Xác Nhận & Tổ Chức Đám Giỗ')
                            : appTr('Ban Hành & Lưu Kế Hoạch'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
