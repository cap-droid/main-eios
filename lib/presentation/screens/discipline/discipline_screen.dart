import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/models/discipline.dart';
import 'package:eios/data/models/record_book.dart';
import 'package:eios/data/repositories/brs_repository.dart';
import 'package:eios/data/repositories/timetable_repository.dart';
import 'package:eios/presentation/screens/rating_plan/rating_plan_screen.dart';

import 'bloc/discipline_list_bloc.dart';
import 'bloc/discipline_list_event.dart';
import 'bloc/discipline_list_state.dart';

class DisciplineListScreen extends StatelessWidget {
  const DisciplineListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => DisciplineListBloc(
        brsRepository: context.read<BrsRepository>(),
        timetableRepository: context.read<TimetableRepository>(),
      )..add(DisciplineListStarted()),
      child: const _DisciplineListView(),
    );
  }
}

class _DisciplineListView extends StatefulWidget {
  const _DisciplineListView();

  @override
  State<_DisciplineListView> createState() => _DisciplineListViewState();
}

class _DisciplineListViewState extends State<_DisciplineListView> {
  static const _accent = Color(0xFF6C3F99);

  bool _isLoadingDialogVisible = false;

  void _showLoadingDialog() {
    if (_isLoadingDialogVisible) {
      return;
    }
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
    if (!_isLoadingDialogVisible || !mounted) {
      return;
    }
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  void dispose() {
    _hideLoadingDialog();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<DisciplineListBloc, DisciplineListState>(
          listenWhen: (prev, curr) => curr.snackBarMessage != null,
          listener: (context, state) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.snackBarMessage!)));
            context.read<DisciplineListBloc>().add(
              DisciplineListSnackBarDismissed(),
            );
          },
        ),
        BlocListener<DisciplineListBloc, DisciplineListState>(
          listenWhen: (prev, curr) =>
              prev.isLoadingRatingPlan != curr.isLoadingRatingPlan,
          listener: (context, state) {
            if (state.isLoadingRatingPlan) {
              _showLoadingDialog();
            } else {
              _hideLoadingDialog();
            }
          },
        ),
        BlocListener<DisciplineListBloc, DisciplineListState>(
          listenWhen: (prev, curr) => curr.ratingPlanToNavigate != null,
          listener: (context, state) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RatingPlanScreen(
                  plan: state.ratingPlanToNavigate!,
                  disciplineId: state.ratingPlanDisciplineId,
                  disciplineTitle:
                      state.ratingPlanDisciplineTitle ?? 'Дисциплина',
                ),
              ),
            );
            context.read<DisciplineListBloc>().add(
              DisciplineListNavigationHandled(),
            );
          },
        ),
      ],
      child: BlocBuilder<DisciplineListBloc, DisciplineListState>(
        builder: (context, state) {
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              toolbarHeight: 54,
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              elevation: 0,
              title: const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Успеваемость',
                  style: TextStyle(color: Colors.black),
                ),
              ),
              bottom: state.isSemestersLoading
                  ? null
                  : const PreferredSize(
                      preferredSize: Size.fromHeight(68),
                      child: _Selectors(),
                    ),
            ),
            body: state.isSemestersLoading
                ? const Center(child: CircularProgressIndicator())
                : state.recordBooks.isEmpty && !state.isLoadingDisciplines
                ? const Center(child: Text('Дисциплины не найдены'))
                : RefreshIndicator(
                    color: _accent,
                    onRefresh: () async {
                      context.read<DisciplineListBloc>().add(
                        DisciplineListRefreshed(),
                      );
                    },
                    child: _RecordBooksList(recordBooks: state.recordBooks),
                  ),
          );
        },
      ),
    );
  }
}

class _Selectors extends StatelessWidget {
  const _Selectors();

  static const _accent = Color(0xFF6C3F99);
  static const _accentDark = Color(0xFF3A2D71);
  static const _surfaceTint = Color(0xFFF7F2FB);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DisciplineListBloc, DisciplineListState>(
      buildWhen: (prev, curr) =>
          prev.selectedYear != curr.selectedYear ||
          prev.selectedPeriod != curr.selectedPeriod ||
          prev.availableSemesters != curr.availableSemesters,
      builder: (context, state) {
        final years = state.availableYears;
        final periods = state.availablePeriods;

        return Container(
          color: Colors.white,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: state.selectedYear,
                  decoration: InputDecoration(
                    labelText: 'Год',
                    labelStyle: const TextStyle(color: _accentDark),
                    isDense: true,
                    filled: true,
                    fillColor: _surfaceTint,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: _accent.withValues(alpha: 0.22),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _accent, width: 1.5),
                    ),
                  ),
                  dropdownColor: Colors.white,
                  items: years
                      .map(
                        (year) => DropdownMenuItem(
                          value: year,
                          child: Text(year ?? ''),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      context.read<DisciplineListBloc>().add(
                        DisciplineListYearChanged(value),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: state.selectedPeriod,
                  decoration: InputDecoration(
                    labelText: 'Семестр',
                    labelStyle: const TextStyle(color: _accentDark),
                    isDense: true,
                    filled: true,
                    fillColor: _surfaceTint,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: _accent.withValues(alpha: 0.22),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: _accent, width: 1.5),
                    ),
                  ),
                  dropdownColor: Colors.white,
                  items: periods
                      .map(
                        (period) => DropdownMenuItem(
                          value: period,
                          child: Text(period.toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      context.read<DisciplineListBloc>().add(
                        DisciplineListPeriodChanged(value),
                      );
                    }
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecordBooksList extends StatelessWidget {
  const _RecordBooksList({required this.recordBooks});

  final List<RecordBook> recordBooks;

  @override
  Widget build(BuildContext context) {
    if (recordBooks.length == 1) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
        itemCount: recordBooks.first.disciplines?.length ?? 0,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          return _DisciplineCard(
            discipline: recordBooks.first.disciplines![index],
          );
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
      itemCount: recordBooks.length,
      itemBuilder: (context, index) {
        return _RecordBookSection(recordBook: recordBooks[index]);
      },
    );
  }
}

class _RecordBookSection extends StatelessWidget {
  const _RecordBookSection({required this.recordBook});

  static const _accent = Color(0xFF6C3F99);
  static const _surfaceTint = Color(0xFFF7F2FB);

  final RecordBook recordBook;

  @override
  Widget build(BuildContext context) {
    final disciplines = recordBook.disciplines ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _accent.withValues(alpha: 0.14)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            childrenPadding: const EdgeInsets.only(bottom: 8),
            leading: CircleAvatar(
              backgroundColor: _surfaceTint,
              radius: 18,
              child: const Icon(
                Icons.book_outlined,
                size: 18,
                color: _accent,
              ),
            ),
            title: Text(
              recordBook.displayName,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            subtitle: Text(
              '${disciplines.length} дисциплин(ы)',
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
            children: disciplines
                .map(
                  (discipline) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    child: _DisciplineCard(discipline: discipline),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _DisciplineCard extends StatelessWidget {
  const _DisciplineCard({required this.discipline});

  static const _accent = Color(0xFF6C3F99);
  static const _accentDark = Color(0xFF3A2D71);
  static const _surfaceTint = Color(0xFFF7F2FB);

  final Discipline discipline;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          context.read<DisciplineListBloc>().add(
            DisciplineListRatingPlanRequested(discipline),
          );
        },
        child: Ink(
          decoration: BoxDecoration(
            color: _surfaceTint.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _accent.withValues(alpha: 0.14)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    discipline.title ?? 'Без названия',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: _accentDark,
                      height: 1.25,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _TrailingIndicator(count: discipline.unreadedCount),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TrailingIndicator extends StatelessWidget {
  const _TrailingIndicator({required this.count});

  final int? count;

  @override
  Widget build(BuildContext context) {
    if (count == null || count == 0) {
      return Icon(Icons.chevron_right_rounded, color: Colors.grey.shade500);
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.red.shade700,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Icon(Icons.chevron_right_rounded, color: Colors.grey.shade500),
      ],
    );
  }
}
