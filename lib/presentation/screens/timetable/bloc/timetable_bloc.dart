import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:eios/data/repositories/timetable_repository.dart';

import 'timetable_event.dart';
import 'timetable_state.dart';

class TimetableBloc extends Bloc<TimetableEvent, TimetableState> {
  final TimetableRepository _repository;
  Future<void> _loadQueue = Future<void>.value();

  TimetableBloc({TimetableRepository? repository})
    : _repository = repository ?? TimetableRepository(),
      super(
        TimetableState(selectedDay: DateTime.now(), focusedDay: DateTime.now()),
      ) {
    on<TimetableStarted>(_onStarted);
    on<TimetableDateSelected>(_onDateSelected);
    on<TimetableFormatChanged>(_onFormatChanged);
    on<TimetablePageChanged>(_onPageChanged);
    on<TimetableRatingPlanRequested>(_onRatingPlanRequested);
    on<TimetableSnackBarDismissed>(_onSnackBarDismissed);
    on<TimetableNavigationHandled>(_onNavigationHandled);
  }

  String _formatDate(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  Future<void> _runLoadSequentially(Future<void> Function() action) {
    final future = _loadQueue.then((_) => action());
    _loadQueue = future.catchError((_) {});
    return future;
  }

  Future<void> _loadForSelectedDay(Emitter<TimetableState> emit, DateTime day) async {
    try {
      final data = await _repository.getStudentTimeTable(
        date: _formatDate(day),
      );
      emit(state.copyWith(status: TimetableStatus.loaded, timetableData: data));
    } catch (e) {
      emit(
        state.copyWith(
          status: TimetableStatus.loaded,
          clearTimetable: true,
          snackBarMessage: 'Ошибка загрузки: $e',
        ),
      );
    }
  }

  Future<void> _onStarted(
    TimetableStarted event,
    Emitter<TimetableState> emit,
  ) async {
    await _runLoadSequentially(() async {
      emit(state.copyWith(status: TimetableStatus.loading));
      await _loadForSelectedDay(emit, state.selectedDay);
    });
  }

  Future<void> _onDateSelected(
    TimetableDateSelected event,
    Emitter<TimetableState> emit,
  ) async {
    await _runLoadSequentially(() async {
      emit(
        state.copyWith(
          status: TimetableStatus.loading,
          selectedDay: event.selectedDay,
          focusedDay: event.focusedDay,
        ),
      );
      await _loadForSelectedDay(emit, event.selectedDay);
    });
  }

  void _onFormatChanged(
    TimetableFormatChanged event,
    Emitter<TimetableState> emit,
  ) {
    emit(
      state.copyWith(
        calendarFormat: event.format,
        focusedDay: state.selectedDay,
      ),
    );
  }

  Future<void> _onPageChanged(
    TimetablePageChanged event,
    Emitter<TimetableState> emit,
  ) async {
    await _runLoadSequentially(() async {
      final selectedDay = _shiftSelectedDay(
        currentSelectedDay: state.selectedDay,
        newFocusedDay: event.focusedDay,
        format: state.calendarFormat,
      );

      emit(
        state.copyWith(
          status: TimetableStatus.loading,
          focusedDay: event.focusedDay,
          selectedDay: selectedDay,
        ),
      );
      await _loadForSelectedDay(emit, selectedDay);
    });
  }

  DateTime _shiftSelectedDay({
    required DateTime currentSelectedDay,
    required DateTime newFocusedDay,
    required CalendarFormat format,
  }) {
    if (format == CalendarFormat.week) {
      final currentWeekdayOffset =
          currentSelectedDay.weekday - DateTime.monday;
      final monday = newFocusedDay.subtract(
        Duration(days: newFocusedDay.weekday - DateTime.monday),
      );
      return DateTime(
        monday.year,
        monday.month,
        monday.day + currentWeekdayOffset,
      );
    }

    final targetDay = currentSelectedDay.day;
    final lastDayOfMonth = DateTime(
      newFocusedDay.year,
      newFocusedDay.month + 1,
      0,
    ).day;

    return DateTime(
      newFocusedDay.year,
      newFocusedDay.month,
      targetDay > lastDayOfMonth ? lastDayOfMonth : targetDay,
    );
  }

  Future<void> _onRatingPlanRequested(
    TimetableRatingPlanRequested event,
    Emitter<TimetableState> emit,
  ) async {
    final d = event.discipline;
    if (d.id == null) return;

    emit(state.copyWith(isLoadingRatingPlan: true));

    try {
      final ratingPlan = await _repository.getRatingPlan(d.id!);

      emit(
        state.copyWith(
          isLoadingRatingPlan: false,
          ratingPlanToNavigate: ratingPlan,
          ratingPlanDisciplineTitle: d.title ?? 'Дисциплина',
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoadingRatingPlan: false,
          snackBarMessage: 'Не удалось загрузить план: $e',
        ),
      );
    }
  }

  void _onSnackBarDismissed(
    TimetableSnackBarDismissed event,
    Emitter<TimetableState> emit,
  ) {
    emit(state.copyWith(clearSnackBar: true));
  }

  void _onNavigationHandled(
    TimetableNavigationHandled event,
    Emitter<TimetableState> emit,
  ) {
    emit(state.copyWith(clearNavigation: true));
  }
}
