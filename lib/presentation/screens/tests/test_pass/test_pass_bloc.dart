import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/models/session_question.dart';
import 'package:eios/data/repositories/tests_repository.dart';

import 'test_pass_event.dart';
import 'test_pass_state.dart';

class TestPassBloc extends Bloc<TestPassEvent, TestPassState> {
  TestPassBloc({
    required TestsRepository repository,
    required TestPassState initialState,
  }) : _repository = repository,
       super(initialState) {
    on<TestPassStarted>(_onStarted);
    on<TestPassTicked>(_onTicked);
    on<TestPassQuestionPatched>(_onQuestionPatched);
    on<TestPassJumpPressed>(_onJumpPressed);
    on<TestPassNextPressed>(_onNextPressed);
    on<TestPassPreviousPressed>(_onPreviousPressed);
    on<TestPassFinishPressed>(_onFinishPressed);
    on<TestPassSaveFailed>(_onSaveFailed);
  }

  final TestsRepository _repository;
  Timer? _timer;

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }

  Future<void> _onStarted(
    TestPassStarted event,
    Emitter<TestPassState> emit,
  ) async {
    final startedAt = DateTime.now();
    emit(
      state.copyWith(
        status: TestPassStatus.loading,
        clearError: true,
        startedAt: startedAt,
      ),
    );

    try {
      final activeSessionId = state.test.activeSessionId;
      final profileId = state.test.testProfile?.id;
      if (activeSessionId == null && profileId == null) {
        throw Exception('Не найден профиль тестирования');
      }

      final session = activeSessionId != null
          ? await _repository.getSession(sessionId: activeSessionId)
          : await _repository.createSession(profileId: profileId!);

      final questionOrder = session.sessionQuestionsId;
      final questionCache = <int, SessionQuestion>{};
      int? remainingSeconds = _initialRemainingSeconds(startedAt);

      if (questionOrder.isNotEmpty) {
        final firstQuestion = await _repository.getSessionQuestion(
          questionId: questionOrder.first,
        );
        questionCache[questionOrder.first] = firstQuestion;
        remainingSeconds = _mergeRemainingSeconds(
          remainingSeconds,
          firstQuestion.secondsLeft,
        );
      }

      emit(
        state.copyWith(
          status: TestPassStatus.ready,
          session: session,
          questionOrder: questionOrder,
          questionCache: questionCache,
          currentIndex: 0,
          startedAt: startedAt,
          remainingSeconds: remainingSeconds,
        ),
      );
      _startTimer();
    } catch (error) {
      emit(
        state.copyWith(
          status: TestPassStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  void _onTicked(
    TestPassTicked event,
    Emitter<TestPassState> emit,
  ) {
    final remaining = state.remainingSeconds;
    if (remaining == null) return;
    if (remaining <= 1) {
      emit(state.copyWith(remainingSeconds: 0));
      add(const TestPassFinishPressed());
      return;
    }
    emit(state.copyWith(remainingSeconds: remaining - 1));
  }

  Future<void> _onQuestionPatched(
    TestPassQuestionPatched event,
    Emitter<TestPassState> emit,
  ) async {
    final questionId = event.question.id;
    if (questionId == null) return;

    final updatedCache = Map<int, SessionQuestion>.from(state.questionCache);
    updatedCache[questionId] = event.question;

    emit(
      state.copyWith(
        questionCache: updatedCache,
        status: TestPassStatus.ready,
        clearError: true,
      ),
    );

    // Temporary backend workaround: keep answers only locally until PUT is fixed.
  }

  void _onSaveFailed(
    TestPassSaveFailed event,
    Emitter<TestPassState> emit,
  ) {
    emit(
      state.copyWith(
        status: TestPassStatus.ready,
        errorMessage: event.message,
      ),
    );
  }

  Future<void> _onJumpPressed(
    TestPassJumpPressed event,
    Emitter<TestPassState> emit,
  ) async {
    if (event.index < 0 || event.index >= state.questionOrder.length) return;
    try {
      await _openQuestionAt(emit, event.index);
    } catch (error) {
      emit(
        state.copyWith(
          status: TestPassStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _onNextPressed(
    TestPassNextPressed event,
    Emitter<TestPassState> emit,
  ) async {
    if (!state.canGoNext) return;
    try {
      await _openQuestionAt(emit, state.currentIndex + 1);
    } catch (error) {
      emit(
        state.copyWith(
          status: TestPassStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _onPreviousPressed(
    TestPassPreviousPressed event,
    Emitter<TestPassState> emit,
  ) async {
    if (!state.canGoPrevious) return;
    try {
      await _openQuestionAt(emit, state.currentIndex - 1);
    } catch (error) {
      emit(
        state.copyWith(
          status: TestPassStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _onFinishPressed(
    TestPassFinishPressed event,
    Emitter<TestPassState> emit,
  ) async {
    final sessionId = state.session?.id;
    if (sessionId == null || state.status == TestPassStatus.finishing) return;

    _timer?.cancel();

    try {
      emit(state.copyWith(status: TestPassStatus.finishing, clearError: true));
      final result = await _repository.finishSession(sessionId: sessionId);
      emit(state.copyWith(status: TestPassStatus.finished, result: result));
    } catch (error) {
      emit(
        state.copyWith(
          status: TestPassStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> _openQuestionAt(
    Emitter<TestPassState> emit,
    int newIndex,
  ) async {
    final questionId = state.questionOrder[newIndex];
    final updatedCache = Map<int, SessionQuestion>.from(state.questionCache);

    if (!updatedCache.containsKey(questionId)) {
      final question = await _repository.getSessionQuestion(
        questionId: questionId,
      );
      updatedCache[questionId] = question;
      emit(
        state.copyWith(
          remainingSeconds: _mergeRemainingSeconds(
            state.remainingSeconds,
            question.secondsLeft,
          ),
        ),
      );
    }

    emit(
      state.copyWith(
        status: TestPassStatus.ready,
        currentIndex: newIndex,
        questionCache: updatedCache,
      ),
    );
  }

  int? _initialRemainingSeconds(DateTime startedAt) {
    final durationMinutes = state.test.durationInMinutes;
    if (durationMinutes == null || durationMinutes <= 0) return null;
    final endAt = startedAt.add(Duration(minutes: durationMinutes));
    final diff = endAt.difference(DateTime.now()).inSeconds;
    return diff < 0 ? 0 : diff;
  }

  int? _mergeRemainingSeconds(int? localSeconds, int? serverSeconds) {
    if (serverSeconds != null && serverSeconds > 0) {
      return localSeconds == null ? serverSeconds : serverSeconds < localSeconds
          ? serverSeconds
          : localSeconds;
    }
    return localSeconds;
  }

  void _startTimer() {
    _timer?.cancel();
    if (state.remainingSeconds == null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(const TestPassTicked());
      }
    });
  }
}
