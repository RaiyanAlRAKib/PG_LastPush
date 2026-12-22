/// The logged-in user's own basic details (name, email, phone, photo).
class MyProfile {
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;

  const MyProfile({
    required this.fullName,
    required this.email,
    required this.phone,
    this.avatarUrl,
  });
}