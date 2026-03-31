import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/models/test_profile_for_pass.dart';
import 'package:eios/data/repositories/tests_repository.dart';

import 'tests_event.dart';
import 'tests_state.dart';

class TestsBloc extends Bloc<TestsEvent, TestsState> {
  TestsBloc({required TestsRepository repository})
    : _repository = repository,
      super(const TestsState()) {
    on<TestsStarted>(_onStarted);
    on<TestsSectionChanged>(_onSectionChanged);
    on<TestsRefreshed>(_onRefreshed);
  }

  final TestsRepository _repository;

  Future<void> _onStarted(TestsStarted event, Emitter<TestsState> emit) async {
    await _loadSection(
      emit,
      section: state.selectedSection,
      forceRefresh: true,
      updateSelectedSection: false,
    );
  }

  Future<void> _onSectionChanged(
    TestsSectionChanged event,
    Emitter<TestsState> emit,
  ) async {
    final isAvailable = event.section == TestsSection.available;
    final isLoading = isAvailable
        ? state.isLoadingAvailable
        : state.isLoadingArchive;
    final alreadyLoaded = isAvailable
        ? state.availableLoaded
        : state.archiveLoaded;

    if (event.section == state.selectedSection && (isLoading || alreadyLoaded)) {
      return;
    }

    emit(
      state.copyWith(
        selectedSection: event.section,
        status: TestsStatus.loaded,
        clearError: true,
      ),
    );

    if (alreadyLoaded) {
      return;
    }

    await _loadSection(
      emit,
      section: event.section,
      forceRefresh: false,
      updateSelectedSection: false,
    );
  }

  Future<void> _onRefreshed(
    TestsRefreshed event,
    Emitter<TestsState> emit,
  ) async {
    await _loadSection(
      emit,
      section: state.selectedSection,
      forceRefresh: true,
      updateSelectedSection: false,
    );
  }

  Future<void> _loadSection(
    Emitter<TestsState> emit, {
    required TestsSection section,
    required bool forceRefresh,
    required bool updateSelectedSection,
  }) async {
    final isAvailable = section == TestsSection.available;
    final alreadyLoaded = isAvailable ? state.availableLoaded : state.archiveLoaded;
    if (alreadyLoaded && !forceRefresh) {
      return;
    }

    emit(
      state.copyWith(
        status: TestsStatus.loading,
        selectedSection:
            updateSelectedSection ? section : state.selectedSection,
        isLoadingAvailable: isAvailable ? true : state.isLoadingAvailable,
        isLoadingArchive: isAvailable ? state.isLoadingArchive : true,
        clearError: true,
      ),
    );

    try {
      final tests = await _repository.getTestsForPass(archive: !isAvailable);
      final preparedTests = isAvailable ? tests : _sortArchiveTests(tests);
      emit(
        state.copyWith(
          status: TestsStatus.loaded,
          availableTests: isAvailable ? tests : state.availableTests,
          archiveTests: isAvailable ? state.archiveTests : preparedTests,
          isLoadingAvailable: isAvailable ? false : state.isLoadingAvailable,
          isLoadingArchive: isAvailable ? state.isLoadingArchive : false,
          availableLoaded: isAvailable ? true : state.availableLoaded,
          archiveLoaded: isAvailable ? state.archiveLoaded : true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: TestsStatus.error,
          isLoadingAvailable: isAvailable ? false : state.isLoadingAvailable,
          isLoadingArchive: isAvailable ? state.isLoadingArchive : false,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  List<TestProfileForPass> _sortArchiveTests(List<TestProfileForPass> tests) {
    final sorted = [...tests];
    sorted.sort((a, b) {
      final aDate = _parseArchiveDate(a);
      final bDate = _parseArchiveDate(b);

      if (aDate == null && bDate == null) {
        return a.title.toLowerCase().compareTo(b.title.toLowerCase());
      }
      if (aDate == null) return 1;
      if (bDate == null) return -1;
      return bDate.compareTo(aDate);
    });
    return sorted;
  }

  DateTime? _parseArchiveDate(TestProfileForPass test) {
    final raw = test.availableDatetimeEnd ?? test.availableDatetimeStart;
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      return DateTime.parse(raw);
    } catch (_) {
      return null;
    }
  }
}
