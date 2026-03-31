import 'package:eios/data/models/session_question_answer.dart';

class SessionQuestion {
  const SessionQuestion({
    this.id,
    this.questionType,
    this.questionTypeName,
    this.htmlText,
    this.scaleExplanation,
    this.maxStars,
    this.selectedStars,
    this.shortAnswer,
    this.secondsLeft,
    this.sessionQuestionAnswers = const [],
  });

  final int? id;
  final int? questionType;
  final String? questionTypeName;
  final String? htmlText;
  final String? scaleExplanation;
  final int? maxStars;
  final int? selectedStars;
  final String? shortAnswer;
  final int? secondsLeft;
  final List<SessionQuestionAnswer> sessionQuestionAnswers;

  SessionQuestion copyWith({
    int? id,
    int? questionType,
    String? questionTypeName,
    String? htmlText,
    String? scaleExplanation,
    int? maxStars,
    int? selectedStars,
    String? shortAnswer,
    int? secondsLeft,
    List<SessionQuestionAnswer>? sessionQuestionAnswers,
  }) {
    return SessionQuestion(
      id: id ?? this.id,
      questionType: questionType ?? this.questionType,
      questionTypeName: questionTypeName ?? this.questionTypeName,
      htmlText: htmlText ?? this.htmlText,
      scaleExplanation: scaleExplanation ?? this.scaleExplanation,
      maxStars: maxStars ?? this.maxStars,
      selectedStars: selectedStars ?? this.selectedStars,
      shortAnswer: shortAnswer ?? this.shortAnswer,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      sessionQuestionAnswers:
          sessionQuestionAnswers ?? this.sessionQuestionAnswers,
    );
  }

  factory SessionQuestion.fromJson(Map<String, dynamic> json) {
    return SessionQuestion(
      id: json['Id'] as int?,
      questionType: json['QuestionType'] as int?,
      questionTypeName: json['QuestionTypeName'] as String?,
      htmlText: json['HtmlText'] as String?,
      scaleExplanation: json['ScaleExplanation'] as String?,
      maxStars: json['MaxStars'] as int?,
      selectedStars: json['SelectedStars'] as int?,
      shortAnswer: json['ShortAnswer'] as String?,
      secondsLeft: json['SecondsLeft'] as int?,
      sessionQuestionAnswers:
          (json['SessionQuestionAnswers'] as List<dynamic>? ?? const [])
              .map(
                (item) => SessionQuestionAnswer.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList(),
    );
  }

  Map<String, dynamic> toPassJson() {
    return {
      'Id': id,
      if (selectedStars != null) 'SelectedStars': selectedStars,
      if (shortAnswer != null) 'ShortAnswer': shortAnswer,
      if (sessionQuestionAnswers.isNotEmpty)
        'SessionQuestionAnswers':
            sessionQuestionAnswers.map((item) => item.toPassJson()).toList(),
    };
  }
}
