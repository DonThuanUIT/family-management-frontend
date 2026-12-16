class MemberDemographicsRequest {
  final String fullName;
  final DateTime? dateOfBirth;
  final String gender;
  final int generation;
  final String? parentMemberId;
  final bool includeParentMemberId;

  const MemberDemographicsRequest({
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    required this.generation,
    this.parentMemberId,
    this.includeParentMemberId = false,
  });

  Map<String, dynamic> toJson() => {
    'fullName': fullName.trim(),
    'dateOfBirth': dateOfBirth == null
        ? null
        : '${dateOfBirth!.year.toString().padLeft(4, '0')}-${dateOfBirth!.month.toString().padLeft(2, '0')}-${dateOfBirth!.day.toString().padLeft(2, '0')}',
    'gender': gender,
    'generation': generation,
    if (includeParentMemberId)
      'parentMemberId':
          (parentMemberId == null || parentMemberId!.trim().isEmpty)
          ? null
          : parentMemberId!.trim(),
  };
}

class DemographicsException implements Exception {
  final String message;
  final Map<String, String> fields;
  const DemographicsException(this.message, [this.fields = const {}]);
  @override
  String toString() => message;
}

class MemberContactRequest {
  final String? phoneNumber;
  final String? email;
  const MemberContactRequest({this.phoneNumber, this.email});
  Map<String, dynamic> toJson() => {
    'phoneNumber': phoneNumber == null || phoneNumber!.trim().isEmpty
        ? null
        : phoneNumber!.trim(),
    'email': email == null || email!.trim().isEmpty ? null : email!.trim(),
  };
}

class CreateMemberProfileRequest {
  final String fullName;
  final String gender;
  final int generation;
  final String? dateOfBirth;
  final String? phoneNumber;
  final String? email;
  final String? parentMemberId;
  const CreateMemberProfileRequest({
    required this.fullName,
    required this.gender,
    required this.generation,
    this.dateOfBirth,
    this.phoneNumber,
    this.email,
    this.parentMemberId,
  });
  Map<String, dynamic> toJson() => {
    'fullName': fullName.trim(),
    'gender': gender,
    'generation': generation,
    if (dateOfBirth != null && dateOfBirth!.isNotEmpty)
      'dateOfBirth': dateOfBirth,
    if (parentMemberId != null && parentMemberId!.trim().isNotEmpty)
      'parentMemberId': parentMemberId!.trim(),
    ...MemberContactRequest(phoneNumber: phoneNumber, email: email).toJson(),
  };
}
