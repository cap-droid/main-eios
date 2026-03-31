import 'package:eios/data/models/session_question.dart';

abstract class TestPassEvent {
  const TestPassEvent();
}

class TestPassStarted extends TestPassEvent {
  const TestPassStarted();
}

class TestPassTicked extends TestPassEvent {
  const TestPassTicked();
}

class TestPassJumpPressed extends TestPassEvent {
  const TestPassJumpPressed(this.index);

  final int index;
}

class TestPassNextPressed extends TestPassEvent {
  const TestPassNextPressed();
}

class TestPassPreviousPressed extends TestPassEvent {
  const TestPassPreviousPressed();
}

class TestPassFinishPressed extends TestPassEvent {
  const TestPassFinishPressed();
}

class TestPassQuestionPatched extends TestPassEvent {
  const TestPassQuestionPatched(this.question);

  final SessionQuestion question;
}

class TestPassSaveFailed extends TestPassEvent {
  const TestPassSaveFailed(this.message);

  final String message;
}
