import 'package:eios/data/models/test_profile.dart';
import 'package:eios/data/models/test_profile_for_pass_control_dot.dart';

class TestProfileForPass {
  const TestProfileForPass({
    this.type,
    this.durationInMinutes,
    this.questionsCount,
    this.attemptsCount,
    this.attemptsUsedCount,
    this.result,
    this.canStartSession,
    this.controlDot,
    this.testProfile,
    this.availableDatetimeStart,
    this.availableDatetimeEnd,
    this.activeSessionId,
  });

  final int? type;
  final int? durationInMinutes;
  final int? questionsCount;
  final int? attemptsCount;
  final int? attemptsUsedCount;
  final num? result;
  final bool? canStartSession;
  final TestProfileForPassControlDot? controlDot;
  final TestProfile? testProfile;
  final String? availableDatetimeStart;
  final String? availableDatetimeEnd;
  final int? activeSessionId;

  String get title => testProfile?.testTitle?.trim().isNotEmpty == true
      ? testProfile!.testTitle!
      : 'Без названия';

  String? get creatorName => testProfile?.creator?.fio;

  bool get hasActiveSession => activeSessionId != null && activeSessionId! > 0;

  factory TestProfileForPass.fromJson(Map<String, dynamic> json) {
    return TestProfileForPass(
      type: json['Type'] as int?,
      durationInMinutes: json['DurationInMinutes'] as int?,
      questionsCount: json['QuestionsCount'] as int?,
      attemptsCount: json['AttemptsCount'] as int?,
      attemptsUsedCount: json['AttemptsUsedCount'] as int?,
      result: json['Result'] as num?,
      canStartSession: json['CanStartSession'] as bool?,
      controlDot: json['ControlDot'] != null
          ? TestProfileForPassControlDot.fromJson(
              json['ControlDot'] as Map<String, dynamic>,
            )
          : null,
      testProfile: json['TestProfile'] != null
          ? TestProfile.fromJson(json['TestProfile'] as Map<String, dynamic>)
          : null,
      availableDatetimeStart: json['AvalibleDatetimeStart'] as String?,
      availableDatetimeEnd: json['AvalibleDatetimeEnd'] as String?,
      activeSessionId: json['ActiveSessionId'] as int?,
    );
  }
}
