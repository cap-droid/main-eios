abstract class TestsEvent {
  const TestsEvent();
}

class TestsStarted extends TestsEvent {
  const TestsStarted();
}

class TestsSectionChanged extends TestsEvent {
  const TestsSectionChanged(this.section);

  final TestsSection section;
}

class TestsRefreshed extends TestsEvent {
  const TestsRefreshed();
}

enum TestsSection { available, archive }
