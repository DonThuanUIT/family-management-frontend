typedef ReportQuery = ({
  String kind,
  String? branchId,
  String groupBy,
  String? eventId,
  String? status,
});

class ReportPerson {
  final String id, name, branch, status;
  final int? generation;
  const ReportPerson(
    this.id,
    this.name,
    this.branch,
    this.status,
    this.generation,
  );
  factory ReportPerson.fromJson(Map<String, dynamic> j) => ReportPerson(
    j['memberId'] as String,
    j['fullName'] as String,
    j['branchName'] as String,
    j['status'] as String,
    (j['generation'] as num?)?.toInt(),
  );
}

class ReportBranch {
  final String id, name;
  final int? generation;
  final List<ReportPerson> members;
  final List<ReportBranch> children;
  const ReportBranch(
    this.id,
    this.name,
    this.generation,
    this.members,
    this.children,
  );
  factory ReportBranch.fromJson(Map<String, dynamic> j) => ReportBranch(
    j['branchId'] as String,
    j['branchName'] as String,
    (j['generationLevel'] as num?)?.toInt(),
    (j['members'] as List)
        .map((p) => ReportPerson.fromJson(p as Map<String, dynamic>))
        .toList(),
    (j['children'] as List)
        .map((b) => ReportBranch.fromJson(b as Map<String, dynamic>))
        .toList(),
  );
}

class ReportMemberGroup {
  final String label;
  final int total, living, deceased;
  final List<ReportPerson> members;
  const ReportMemberGroup(
    this.label,
    this.total,
    this.living,
    this.deceased,
    this.members,
  );
  factory ReportMemberGroup.fromJson(Map<String, dynamic> j) =>
      ReportMemberGroup(
        j['label'] as String,
        (j['total'] as num).toInt(),
        (j['living'] as num).toInt(),
        (j['deceased'] as num).toInt(),
        (j['members'] as List)
            .map((p) => ReportPerson.fromJson(p as Map<String, dynamic>))
            .toList(),
      );
}

class GenealogyReportModel {
  final int total, living, deceased;
  final List<ReportBranch> branches;
  final List<ReportMemberGroup> groups;
  const GenealogyReportModel(
    this.total,
    this.living,
    this.deceased,
    this.branches,
    this.groups,
  );
  factory GenealogyReportModel.fromJson(Map<String, dynamic> j) =>
      GenealogyReportModel(
        (j['total'] as num).toInt(),
        (j['living'] as num).toInt(),
        (j['deceased'] as num).toInt(),
        (j['branches'] as List)
            .map((b) => ReportBranch.fromJson(b as Map<String, dynamic>))
            .toList(),
        (j['groups'] as List)
            .map((g) => ReportMemberGroup.fromJson(g as Map<String, dynamic>))
            .toList(),
      );
}

class ProgressReportTask {
  final String name, status, assignee, note;
  final int? progress, delay;
  final DateTime? deadline, completedAt;
  const ProgressReportTask(
    this.name,
    this.status,
    this.assignee,
    this.note,
    this.progress,
    this.delay,
    this.deadline,
    this.completedAt,
  );
  factory ProgressReportTask.fromJson(Map<String, dynamic> j) =>
      ProgressReportTask(
        j['taskName'] as String,
        j['status'] as String,
        [
          j['assignedMemberName'] ?? j['assignedMemberId'],
          j['assignedBranchName'] ?? j['assignedBranchId'],
        ].whereType<String>().join(' / '),
        j['progressNote'] as String? ?? '',
        (j['progressPercent'] as num?)?.toInt(),
        (j['delayMinutes'] as num?)?.toInt(),
        DateTime.tryParse(j['deadline'] as String? ?? '')?.toLocal(),
        DateTime.tryParse(j['completedAt'] as String? ?? '')?.toLocal(),
      );
}

class TaskProgressReportModel {
  final String eventName;
  final int total, completed, overdue, knownProgress;
  final double? averageProgress;
  final List<ProgressReportTask> tasks;
  const TaskProgressReportModel(
    this.eventName,
    this.total,
    this.completed,
    this.overdue,
    this.knownProgress,
    this.averageProgress,
    this.tasks,
  );
  factory TaskProgressReportModel.fromJson(Map<String, dynamic> j) =>
      TaskProgressReportModel(
        j['eventName'] as String,
        (j['total'] as num).toInt(),
        (j['completed'] as num).toInt(),
        (j['overdue'] as num).toInt(),
        (j['knownProgress'] as num).toInt(),
        (j['averageProgress'] as num?)?.toDouble(),
        (j['tasks'] as List)
            .map((t) => ProgressReportTask.fromJson(t as Map<String, dynamic>))
            .toList(),
      );
}

Map<String, dynamic> reportParameters(ReportQuery q) => {
  if (q.branchId != null) 'branchId': q.branchId,
  if (q.kind == 'members') 'groupBy': q.groupBy,
  if (q.eventId != null) 'eventId': q.eventId,
  if (q.status != null) 'status': q.status,
};
