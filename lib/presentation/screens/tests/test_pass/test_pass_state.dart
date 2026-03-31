import 'package:eios/data/models/session_question.dart';
import 'package:eios/data/models/session_question_answer.dart';
import 'package:eios/data/models/test_profile_for_pass.dart';
import 'package:eios/data/models/test_session.dart';
import 'package:eios/data/models/test_session_result.dart';

enum TestPassStatus {
  initial,
  loading,
  ready,
  saving,
  finishing,
  finished,
  error,
}

class TestPassState {
  const TestPassState({
    this.status = TestPassStatus.initial,
    required this.test,
    this.session,
    this.questionOrder = const [],
    this.questionCache = const {},
    this.currentIndex = 0,
    this.errorMessage,
    this.result,
    this.remainingSeconds,
    this.startedAt,
  });

  final TestPassStatus status;
  final TestProfileForPass test;
  final TestSession? session;
  final List<int> questionOrder;
  final Map<int, SessionQuestion> questionCache;
  final int currentIndex;
  final String? errorMessage;
  final TestSessionResult? result;
  final int? remainingSeconds;
  final DateTime? startedAt;

  bool get isLoading =>
      status == TestPassStatus.loading ||
      status == TestPassStatus.saving ||
      status == TestPassStatus.finishing;

  bool get canGoPrevious => currentIndex > 0;
  bool get canGoNext => currentIndex < questionOrder.length - 1;
  bool get isLastQuestion =>
      questionOrder.isNotEmpty && currentIndex == questionOrder.length - 1;

  int? get currentQuestionId =>
      questionOrder.isEmpty ? null : questionOrder[currentIndex];

  SessionQuestion? get currentQuestion {
    final id = currentQuestionId;
    if (id == null) return null;
    return questionCache[id];
  }

  bool isAnsweredAt(int index) {
    if (index < 0 || index >= questionOrder.length) return false;
    final question = questionCache[questionOrder[index]];
    return _isQuestionAnswered(question);
  }

  static bool _isQuestionAnswered(SessionQuestion? question) {
    if (question == null) return false;
    if ((question.shortAnswer ?? '').trim().isNotEmpty) return true;
    if ((question.selectedStars ?? 0) > 0) return true;
    return question.sessionQuestionAnswers.any(
      (SessionQuestionAnswer answer) =>
          answer.selected == true || answer.order != null,
    );
  }

  TestPassState copyWith({
    TestPassStatus? status,
    TestProfileForPass? test,
    TestSession? session,
    List<int>? questionOrder,
    Map<int, SessionQuestion>? questionCache,
    int? currentIndex,
    String? errorMessage,
    TestSessionResult? result,
    int? remainingSeconds,
    DateTime? startedAt,
    bool clearError = false,
  }) {
    return TestPassState(
      status: status ?? this.status,
      test: test ?? this.test,
      session: session ?? this.session,
      questionOrder: questionOrder ?? this.questionOrder,
      questionCache: questionCache ?? this.questionCache,
      currentIndex: currentIndex ?? this.currentIndex,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      result: result ?? this.result,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}
