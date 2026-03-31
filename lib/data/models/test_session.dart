class TestSession {
  const TestSession({
    this.id,
    this.profileId,
    this.sessionQuestionsId = const [],
  });

  final int? id;
  final int? profileId;
  final List<int> sessionQuestionsId;

  factory TestSession.fromJson(Map<String, dynamic> json) {
    return TestSession(
      id: json['Id'] as int?,
      profileId: json['ProfileId'] as int?,
      sessionQuestionsId: (json['SessionQuestionsId'] as List<dynamic>? ?? const [])
          .map((item) => item as int)
          .toList(),
    );
  }
}
