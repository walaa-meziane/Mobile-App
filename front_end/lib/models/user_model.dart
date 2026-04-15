// Data models matching the Django API responses.

// ── USER ──────────────────────────────────────────────────────────────────────

class UserProfile {
  final String username;
  final String email;
  final int? age;
  final double? weight;
  final double? height;
  final String? gender;

  const UserProfile({
    required this.username,
    required this.email,
    this.age,
    this.weight,
    this.height,
    this.gender,
  });

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        username: j['username'] ?? '',
        email: j['email'] ?? '',
        age: j['age'],
        weight: (j['weight'] as num?)?.toDouble(),
        height: (j['height'] as num?)?.toDouble(),
        gender: j['gender'],
      );

  bool get isComplete =>
      age != null && weight != null && gender != null;
}
