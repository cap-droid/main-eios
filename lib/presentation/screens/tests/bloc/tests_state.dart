import 'package:eios/data/models/test_profile_for_pass.dart';

import 'tests_event.dart';

enum TestsStatus { initial, loading, loaded, error }

class TestsState {
  const TestsState({
    this.status = TestsStatus.initial,
    this.selectedSection = TestsSection.available,
    this.availableTests = const [],
    this.archiveTests = const [],
    this.isLoadingAvailable = false,
    this.isLoadingArchive = false,
    this.availableLoaded = false,
    this.archiveLoaded = false,
    this.errorMessage,
  });

  final TestsStatus status;
  final TestsSection selectedSection;
  final List<TestProfileForPass> availableTests;
  final List<TestProfileForPass> archiveTests;
  final bool isLoadingAvailable;
  final bool isLoadingArchive;
  final bool availableLoaded;
  final bool archiveLoaded;
  final String? errorMessage;

  bool get isLoadingCurrentSection {
    return selectedSection == TestsSection.available
        ? isLoadingAvailable
        : isLoadingArchive;
  }

  List<TestProfileForPass> get currentTests {
    return selectedSection == TestsSection.available
        ? availableTests
        : archiveTests;
  }

  TestsState copyWith({
    TestsStatus? status,
    TestsSection? selectedSection,
    List<TestProfileForPass>? availableTests,
    List<TestProfileForPass>? archiveTests,
    bool? isLoadingAvailable,
    bool? isLoadingArchive,
    bool? availableLoaded,
    bool? archiveLoaded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TestsState(
      status: status ?? this.status,
      selectedSection: selectedSection ?? this.selectedSection,
      availableTests: availableTests ?? this.availableTests,
      archiveTests: archiveTests ?? this.archiveTests,
      isLoadingAvailable: isLoadingAvailable ?? this.isLoadingAvailable,
      isLoadingArchive: isLoadingArchive ?? this.isLoadingArchive,
      availableLoaded: availableLoaded ?? this.availableLoaded,
      archiveLoaded: archiveLoaded ?? this.archiveLoaded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
