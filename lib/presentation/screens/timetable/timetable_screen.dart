import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:table_calendar/table_calendar.dart';

import 'package:eios/data/models/time_table_lesson_discipline.dart';
import 'package:eios/data/repositories/timetable_repository.dart';

import 'bloc/timetable_bloc.dart';
import 'bloc/timetable_event.dart';
import 'bloc/timetable_state.dart';

final kToday = DateTime.now();
final kFirstDay = DateTime(kToday.year, kToday.month - 3, kToday.day);
final kLastDay = DateTime(kToday.year, kToday.month + 3, kToday.day);

class TimeTableScreen extends StatelessWidget {
  const TimeTableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TimetableBloc(
        repository: context.read<TimetableRepository>(),
      )..add(TimetableStarted()),
      child: const _TimetableView(),
    );
  }
}

class _TimetableView extends StatefulWidget {
  const _TimetableView();

  @override
  State<_TimetableView> createState() => _TimetableViewState();
}

class _TimetableViewState extends State<_TimetableView> {
  static const _calendarAccent = Color(0xFF6C3F99);
  static const _calendarSurface = Color(0xFFF7F2FB);

  static const List<String> _months = [
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ];

  static const List<String> _periodLesson = [
    '8:00 - 9:30',
    '9:45 - 11:15',
    '11:35 - 13:05',
    '13:20 - 14:50',
    '15:00 - 16:30',
    '16:40 - 18:10',
    '18:15 - 19:45',
    '19:50 - 21:20',
  ];

  static const List<String> _weekdays = [
    'Пн',
    'Вт',
    'Ср',
    'Чт',
    'Пт',
    'Сб',
    'Вс',
  ];

  bool _isLoadingDialogVisible = false;
  double? _calendarDragStartY;

  List<Map<String, dynamic>> _getFormattedLessons(TimetableState state) {
    final lessonsList = <Map<String, dynamic>>[];
    final timetableData = state.timetableData;
    if (timetableData == null) {
      return lessonsList;
    }

    for (final groupData in timetableData) {
      final lessons = groupData.timeTable?.lessons ?? [];
      final occupiedNumbers = <int>{};

      for (final lesson in lessons) {
        if (lesson.number != null && lesson.number! > 0) {
          occupiedNumbers.add(lesson.number!);
        }
        for (final discipline in lesson.disciplines ?? []) {
          lessonsList.add({
            'number': lesson.number,
            'discipline': discipline,
          });
        }
      }

      if (occupiedNumbers.isNotEmpty) {
        final sortedNumbers = occupiedNumbers.toList()..sort();
        final firstOccupied = sortedNumbers.first;

        for (var number = 1; number < firstOccupied; number++) {
          lessonsList.add({
            'number': number,
            'discipline': null,
          });
        }

        for (var index = 1; index < sortedNumbers.length; index++) {
          final previous = sortedNumbers[index - 1];
          final current = sortedNumbers[index];

          for (var number = previous + 1; number < current; number++) {
            lessonsList.add({
              'number': number,
              'discipline': null,
            });
          }
        }
      }
    }

    lessonsList.sort(
      (a, b) => (a['number'] as int).compareTo(b['number'] as int),
    );
    return lessonsList;
  }

  void _showLoadingDialog() {
    if (_isLoadingDialogVisible) return;
    _isLoadingDialogVisible = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    ).then((_) {
      _isLoadingDialogVisible = false;
    });
  }

  void _hideLoadingDialog() {
    if (!_isLoadingDialogVisible || !mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
  }

  void _handleCalendarVerticalSwipe(double deltaY, TimetableState state) {
    if (deltaY > 48 && state.calendarFormat == CalendarFormat.week) {
      context.read<TimetableBloc>().add(
        TimetableFormatChanged(CalendarFormat.month),
      );
      return;
    }

    if (deltaY < -48 && state.calendarFormat == CalendarFormat.month) {
      context.read<TimetableBloc>().add(
        TimetableFormatChanged(CalendarFormat.week),
      );
    }
  }

  void _changeCalendarPage(TimetableState state, int direction) {
    final focusedDay = state.focusedDay;
    final nextFocusedDay = state.calendarFormat == CalendarFormat.week
        ? focusedDay.add(Duration(days: 7 * direction))
        : DateTime(focusedDay.year, focusedDay.month + direction, focusedDay.day);

    context.read<TimetableBloc>().add(TimetablePageChanged(nextFocusedDay));
  }

  String _monthYear(DateTime day) {
    return '${_months[day.month - 1]} ${day.year}';
  }

  @override
  void dispose() {
    _hideLoadingDialog();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('Расписание'),
      ),
      body: MultiBlocListener(
        listeners: [
          BlocListener<TimetableBloc, TimetableState>(
            listenWhen: (prev, curr) => curr.snackBarMessage != null,
            listener: (context, state) {
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text(state.snackBarMessage!)));
              context.read<TimetableBloc>().add(TimetableSnackBarDismissed());
            },
          ),
        ],
        child: BlocBuilder<TimetableBloc, TimetableState>(
          builder: (context, state) {
            final lessonItems = _getFormattedLessons(state);

            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                  decoration: BoxDecoration(
                    color: _calendarSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _calendarAccent.withValues(alpha: 0.18),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _calendarAccent.withValues(alpha: 0.08),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                        child: Row(
                          children: [
                            IconButton(
                              onPressed: () => _changeCalendarPage(state, -1),
                              icon: const Icon(Icons.chevron_left_rounded),
                              tooltip: 'Назад',
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  _monthYear(state.selectedDay),
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => _changeCalendarPage(state, 1),
                              icon: const Icon(Icons.chevron_right_rounded),
                              tooltip: 'Вперед',
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
                        child: Row(
                          children: _weekdays
                              .map(
                                (day) => Expanded(
                                  child: Center(
                                    child: Text(
                                      day,
                                      style: Theme.of(context).textTheme.labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeInOutCubic,
                        alignment: Alignment.topCenter,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SizeTransition(
                                sizeFactor: animation,
                                axisAlignment: -1,
                                child: child,
                              ),
                            );
                          },
                          child: Listener(
                            key: ValueKey(
                              state.calendarFormat,
                            ),
                            behavior: HitTestBehavior.translucent,
                            onPointerDown: (event) {
                              _calendarDragStartY = event.position.dy;
                            },
                            onPointerUp: (event) {
                              final startY = _calendarDragStartY;
                              _calendarDragStartY = null;
                              if (startY == null) return;
                              _handleCalendarVerticalSwipe(
                                event.position.dy - startY,
                                state,
                              );
                            },
                            onPointerCancel: (_) {
                              _calendarDragStartY = null;
                            },
                            child: TableCalendar(
                              locale: 'ru_RU',
                              firstDay: kFirstDay,
                              lastDay: kLastDay,
                              focusedDay: state.focusedDay,
                              calendarFormat: state.calendarFormat,
                              headerVisible: false,
                              daysOfWeekVisible: false,
                              availableCalendarFormats: const {
                                CalendarFormat.week: 'Неделя',
                                CalendarFormat.month: 'Месяц',
                              },
                              startingDayOfWeek: StartingDayOfWeek.monday,
                              selectedDayPredicate: (day) =>
                                  isSameDay(state.selectedDay, day),
                              onDaySelected: (selectedDay, focusedDay) {
                                if (!isSameDay(state.selectedDay, selectedDay)) {
                                  context.read<TimetableBloc>().add(
                                    TimetableDateSelected(
                                      selectedDay: selectedDay,
                                      focusedDay: focusedDay,
                                    ),
                                  );
                                }
                              },
                              onPageChanged: (focusedDay) {
                                context.read<TimetableBloc>().add(
                                  TimetablePageChanged(focusedDay),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (state.isLoading)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  Expanded(
                    child: lessonItems.isEmpty
                        ? const Center(child: Text('Нет занятий'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            itemCount: lessonItems.length,
                            itemBuilder: (context, index) {
                              final item = lessonItems[index];
                              return _LessonCard(
                                number: item['number'] as int,
                                discipline:
                                    item['discipline']
                                        as TimeTableLessonDiscipline?,
                                periodLesson: _periodLesson,
                                onTap: () {},
                              );
                            },
                          ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({
    required this.number,
    required this.discipline,
    required this.periodLesson,
    required this.onTap,
  });

  final int number;
  final TimeTableLessonDiscipline? discipline;
  final List<String> periodLesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final lessonTime = (number > 0 && number <= periodLesson.length)
        ? periodLesson[number - 1]
        : 'Время не указано';
    final auditorium = discipline?.auditorium?.number?.trim();
    final campus = discipline?.auditorium?.campusTitle?.trim();
    final place = [
      if ((auditorium ?? '').isNotEmpty) auditorium,
      if ((campus ?? '').isNotEmpty) '(к. $campus)',
    ].join(' ');
    final teacherName = discipline?.teacher?.fio?.trim();
    final photoUrl = discipline?.teacher?.photo?.urlSmall;
    final hasDiscipline = discipline != null;
    final compactHeight = hasDiscipline ? 74.0 : 40.0;

    return Card(
      elevation: 1.5,
      margin: const EdgeInsets.symmetric(vertical: 2),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasDiscipline ? onTap : null,
        child: Container(
          padding: const EdgeInsets.fromLTRB(0, 0, 6, 0),
          child: hasDiscipline
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 24,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            bottomLeft: Radius.circular(12),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$number',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Center(
                        child: CircleAvatar(
                          radius: 26,
                          backgroundColor: Colors.grey.shade200,
                          backgroundImage:
                              photoUrl != null && photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl == null || photoUrl.isEmpty
                              ? const Icon(Icons.person_outline_rounded, size: 20)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              place.isNotEmpty
                                  ? '$lessonTime, $place'
                                  : lessonTime,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.15,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              discipline!.title?.trim().isNotEmpty == true
                                  ? discipline!.title!.trim()
                                  : 'Без названия дисциплины',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              (teacherName ?? '').isNotEmpty
                                  ? teacherName!
                                  : 'Преподаватель не указан',
                              maxLines: 2,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.onSurfaceVariant,
                                    height: 1.15,
                                  ),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 24,
                      height: compactHeight,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          bottomLeft: Radius.circular(12),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$number',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        place.isNotEmpty ? '$lessonTime, $place' : lessonTime,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
