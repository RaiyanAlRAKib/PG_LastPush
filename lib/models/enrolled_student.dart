class EnrolledStudent {
  final String studentId;
  final String fullName;
  final String email;
  final DateTime enrolledAt;
  final double? amountPaid;

  EnrolledStudent({
    required this.studentId,
    required this.fullName,
    required this.email,
    required this.enrolledAt,
    required this.amountPaid,
  });

  factory EnrolledStudent.fromMap(Map<String, dynamic> map) {
    return EnrolledStudent(
      studentId: map['student_id'] as String,
      fullName: (map['full_name'] as String?) ?? 'Student',
      email: (map['email'] as String?) ?? '',
      enrolledAt: DateTime.parse(map['enrolled_at'] as String),
      amountPaid: (map['amount_paid'] as num?)?.toDouble(),
    );
  }
}