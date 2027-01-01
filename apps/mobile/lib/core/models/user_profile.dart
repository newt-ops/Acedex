class UserProfile {
  final String id;
  final String acedexId;
  final String displayName;
  final String? phone;
  final String? email;
  final String? avatarUrl;
  final String? gender;
  final int? grade;
  final String? stream;
  final String role;
  final List<String> roles;
  final String status;

  const UserProfile({
    required this.id,
    required this.acedexId,
    required this.displayName,
    this.phone,
    this.email,
    this.avatarUrl,
    this.gender,
    this.grade,
    this.stream,
    required this.role,
    this.roles = const [],
    required this.status,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final primaryRole = json['role'] as String? ?? 'student';
    final rawRoles = (json['roles'] as List<dynamic>?)
        ?.map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final effectiveRoles = (rawRoles != null && rawRoles.isNotEmpty)
        ? rawRoles
        : [primaryRole];
    return UserProfile(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      acedexId: json['acedexId'] as String? ?? '',
      displayName: json['displayName'] as String? ?? 'Student',
      phone: json['phone'] as String?,
      email: json['email'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      gender: json['gender'] as String?,
      grade: (json['grade'] as num?)?.toInt(),
      stream: json['stream'] as String?,
      role: primaryRole,
      roles: effectiveRoles,
      status: json['status'] as String? ?? 'active',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'acedexId': acedexId,
    'displayName': displayName,
    if (phone != null) 'phone': phone,
    if (email != null) 'email': email,
    if (avatarUrl != null) 'avatarUrl': avatarUrl,
    if (gender != null) 'gender': gender,
    if (grade != null) 'grade': grade,
    if (stream != null) 'stream': stream,
    'role': role,
    'roles': roles.isNotEmpty ? roles : [role],
    'status': status,
  };

  bool get isBetaTester => role == 'beta_tester' || roles.contains('beta_tester');

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? avatarUrl,
    String? gender,
    int? grade,
    String? stream,
  }) =>
      UserProfile(
        id: id,
        acedexId: acedexId,
        displayName: displayName ?? this.displayName,
        phone: phone,
        email: email ?? this.email,
        avatarUrl: avatarUrl ?? this.avatarUrl,
        gender: gender ?? this.gender,
        grade: grade ?? this.grade,
        stream: stream ?? this.stream,
        role: role,
        roles: roles,
        status: status,
      );

  String get gradeLabel {
    if (grade == null) return 'High School';
    if (stream != null && stream!.isNotEmpty) {
      final formattedStream = stream![0].toUpperCase() + stream!.substring(1);
      return 'Grade $grade • $formattedStream';
    }
    return 'Grade $grade';
  }
}
