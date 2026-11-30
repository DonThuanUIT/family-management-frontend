class MemberDemographicsRequest {
  final String fullName;
  final DateTime? dateOfBirth;
  final String gender;
  final int generation;

  const MemberDemographicsRequest({
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    required this.generation,
  });

  Map<String, dynamic> toJson() => {
    'fullName': fullName.trim(),
    'dateOfBirth': dateOfBirth == null
        ? null
        : '${dateOfBirth!.year.toString().padLeft(4, '0')}-${dateOfBirth!.month.toString().padLeft(2, '0')}-${dateOfBirth!.day.toString().padLeft(2, '0')}',
    'gender': gender,
    'generation': generation,
  };
}

class DemographicsException implements Exception {
  final String message;
  final Map<String, String> fields;
  const DemographicsException(this.message, [this.fields = const {}]);
  @override
  String toString() => message;
}
