import 'package:supabase_flutter/supabase_flutter.dart';

class TeacherVerification {
  final String status; // pending | approved | rejected
  final String? subject;
  final String? experience;
  final String? qualification;
  final String? proofLink;
  final DateTime? submittedAt;
  final String? note;

  TeacherVerification({
    required this.status,
    this.subject,
    this.experience,
    this.qualification,
    this.proofLink,
    this.submittedAt,
    this.note,
  });

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get hasSubmitted => submittedAt != null;

  factory TeacherVerification.fromMap(Map<String, dynamic> map) {
    final submitted = map['verification_submitted_at'] as String?;
    return TeacherVerification(
      status: (map['verification_status'] as String?) ?? 'pending',
      subject: map['verification_subject'] as String?,
      experience: map['verification_experience'] as String?,
      qualification: map['verification_qualification'] as String?,
      proofLink: map['verification_proof_link'] as String?,
      submittedAt: submitted == null ? null : DateTime.parse(submitted),
      note: map['verification_note'] as String?,
    );
  }
}

class VerificationService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<TeacherVerification> fetchMine() async {
    final userId = _client.auth.currentUser!.id;
    final data = await _client
        .from('profiles')
        .select(
          'verification_status, verification_subject, verification_experience, '
          'verification_qualification, verification_proof_link, '
          'verification_submitted_at, verification_note',
        )
        .eq('id', userId)
        .single();
    return TeacherVerification.fromMap(data);
  }

  Future<void> submit({
    required String subject,
    required String experience,
    required String qualification,
    required String proofLink,
  }) async {
    await _client.rpc('submit_teacher_verification', params: {
      'p_subject': subject,
      'p_experience': experience,
      'p_qualification': qualification,
      'p_proof_link': proofLink,
    });
  }
}