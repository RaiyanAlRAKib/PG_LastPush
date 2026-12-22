/// One enrolled student's line in the teacher's submissions list.
/// If the student has not submitted, [submittedAt] is null.
class SubmissionEntry {
  final String studentId;
  final String studentName;
  final String? textAnswer;
  final String? filePath;
  final String? fileName;
  final DateTime? submittedAt;

  const SubmissionEntry({
    required this.studentId,
    required this.studentName,
    this.textAnswer,
    this.filePath,
    this.fileName,
    this.submittedAt,
  });

  bool get hasSubmitted => submittedAt != null;

  factory SubmissionEntry.fromMap(Map<String, dynamic> map) {
    final submitted = map['submitted_at'] as String?;
    return SubmissionEntry(
      studentId: map['student_id'] as String,
      studentName: (map['student_name'] as String?) ?? 'Student',
      textAnswer: map['text_answer'] as String?,
      filePath: map['file_path'] as String?,
      fileName: map['file_name'] as String?,
      submittedAt: submitted == null ? null : DateTime.parse(submitted).toLocal(),
    );
  }
}