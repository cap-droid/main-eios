import 'package:eios/data/models/test_profile.dart';

class TestSessionResult {
  const TestSessionResult({
    this.sessionId,
    this.testProfile,
    this.sessionStartDateTime,
    this.sessionFinishDateTime,
    this.result,
    this.isReportAvalible,
  });

  final int? sessionId;
  final TestProfile? testProfile;
  final String? sessionStartDateTime;
  final String? sessionFinishDateTime;
  final num? result;
  final bool? isReportAvalible;

  factory TestSessionResult.fromJson(Map<String, dynamic> json) {
    return TestSessionResult(
      sessionId: json['SessionId'] as int?,
      testProfile: json['TestProfile'] != null
          ? TestProfile.fromJson(json['TestProfile'] as Map<String, dynamic>)
          : null,
      sessionStartDateTime: json['SessionStartDateTime'] as String?,
      sessionFinishDateTime: json['SessionFinishDateTime'] as String?,
      result: json['Result'] as num?,
      isReportAvalible: json['IsReportAvalible'] as bool?,
    );
  }
}
