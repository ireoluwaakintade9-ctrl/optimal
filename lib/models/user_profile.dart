class UserProfile {
  final String name;
  final String email;
  final String phone;

  final String address;
  final String nationality;
  final String language;
  final String sex;

  final String educationLevel;
  final String institution;
  final String? fieldOfStudy;

  final String role;

  UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.nationality,
    required this.language,
    required this.sex,
    required this.educationLevel,
    required this.institution,
    this.fieldOfStudy,
    required this.role,
  });
}
