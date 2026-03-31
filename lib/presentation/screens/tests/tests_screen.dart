import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:eios/data/models/test_profile_for_pass.dart';
import 'package:eios/data/repositories/tests_repository.dart';
import 'package:eios/presentation/screens/tests/test_pass/test_pass_screen.dart';

import 'bloc/tests_bloc.dart';
import 'bloc/tests_event.dart';
import 'bloc/tests_state.dart';

class TestsScreen extends StatelessWidget {
  const TestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          TestsBloc(repository: context.read<TestsRepository>())
            ..add(const TestsStarted()),
      child: const _TestsView(),
    );
  }
}

class _TestsView extends StatefulWidget {
  const _TestsView();

  @override
  State<_TestsView> createState() => _TestsViewState();
}

class _TestsViewState extends State<_TestsView> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('Тесты'),
      ),
      body: Column(
        children: [
          const SizedBox(height: 8),
          BlocBuilder<TestsBloc, TestsState>(
            buildWhen: (prev, curr) =>
                prev.selectedSection != curr.selectedSection,
            builder: (context, state) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<TestsSection>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  style: ButtonStyle(
                    padding: WidgetStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                  segments: const [
                    ButtonSegment<TestsSection>(
                      value: TestsSection.available,
                      label: Text('Доступные'),
                    ),
                    ButtonSegment<TestsSection>(
                      value: TestsSection.archive,
                      label: Text('Архив'),
                    ),
                  ],
                  selected: {state.selectedSection},
                  onSelectionChanged: (selection) {
                    final section = selection.first;
                    _pageController.animateToPage(
                      section == TestsSection.available ? 0 : 1,
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                    );
                    context.read<TestsBloc>().add(TestsSectionChanged(section));
                  },
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Expanded(
            child: BlocBuilder<TestsBloc, TestsState>(
              builder: (context, state) {
                return PageView(
                  controller: _pageController,
                  onPageChanged: (page) {
                    context.read<TestsBloc>().add(
                      TestsSectionChanged(
                        page == 0
                            ? TestsSection.available
                            : TestsSection.archive,
                      ),
                    );
                  },
                  children: [
                    _TestsSectionList(
                      tests: state.availableTests,
                      isLoading: state.isLoadingAvailable,
                      errorMessage:
                          state.selectedSection == TestsSection.available
                          ? state.errorMessage
                          : null,
                      section: TestsSection.available,
                    ),
                    _TestsSectionList(
                      tests: state.archiveTests,
                      isLoading: state.isLoadingArchive,
                      errorMessage:
                          state.selectedSection == TestsSection.archive
                          ? state.errorMessage
                          : null,
                      section: TestsSection.archive,
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TestsSectionList extends StatelessWidget {
  const _TestsSectionList({
    required this.tests,
    required this.isLoading,
    required this.errorMessage,
    required this.section,
  });

  final List<TestProfileForPass> tests;
  final bool isLoading;
  final String? errorMessage;
  final TestsSection section;

  @override
  Widget build(BuildContext context) {
    if (tests.isEmpty && isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null && tests.isEmpty) {
      return _TestsError(
        message: errorMessage!,
        onRetry: () => context.read<TestsBloc>().add(const TestsRefreshed()),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        context.read<TestsBloc>().add(const TestsRefreshed());
      },
      child: Column(
        children: [
          Expanded(
            child: tests.isEmpty
                ? _TestsEmpty(section: section)
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: tests.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _TestCard(
                        test: tests[index],
                        isArchive: section == TestsSection.archive,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _TestCard extends StatefulWidget {
  const _TestCard({required this.test, required this.isArchive});

  final TestProfileForPass test;
  final bool isArchive;

  @override
  State<_TestCard> createState() => _TestCardState();
}

class _TestCardState extends State<_TestCard> {
  bool _isExpanded = false;

  TestProfileForPass get test => widget.test;

  String? get _disciplineTitle {
    final value = test.controlDot?.ratingPlanDisciplineTitle?.trim();
    if (value != null && value.isNotEmpty) {
      return value;
    }
    return null;
  }

  String? get _controlDotTitle {
    final value = test.controlDot?.ratingPlanControlDotTitle?.trim();
    if (value != null && value.isNotEmpty) {
      return value;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canOpenTest = test.hasActiveSession || (test.canStartSession ?? false);
    final actionLabel = test.hasActiveSession
        ? 'Продолжить тестирование'
        : widget.isArchive
        ? 'Повторить тестирование'
        : 'Начать тестирование';

    return Card(
      elevation: 2,
      shadowColor: theme.colorScheme.primary.withValues(alpha: 0.08),
      clipBehavior: Clip.antiAlias,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                test.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MetricChip(
                      icon: Icons.fact_check_outlined,
                      label: '${test.questionsCount ?? 0}',
                      tooltip: 'Количество заданий',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricChip(
                      icon: Icons.schedule_outlined,
                      label: test.durationInMinutes != null
                          ? '${test.durationInMinutes} мин'
                          : '-',
                      tooltip: 'Время на прохождение',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricChip(
                      icon: Icons.repeat_outlined,
                      label: test.attemptsCount != null
                          ? '${test.attemptsUsedCount ?? 0}/${test.attemptsCount}'
                          : '-',
                      tooltip: 'Использованные и доступные попытки',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if ((_disciplineTitle ?? '').isNotEmpty)
                _LabeledMetaRow(
                  label: 'Дисциплина',
                  text: _disciplineTitle!,
                ),
              if (test.availableDatetimeStart != null ||
                  test.availableDatetimeEnd != null)
                _MetaRow(
                  icon: Icons.event_outlined,
                  text: _buildAvailabilityText(),
                ),
              if (widget.isArchive && test.result != null)
                _MetaRow(
                  icon: Icons.bar_chart_outlined,
                  text: 'Результат: ${test.result}%',
                ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isExpanded ? 'Свернуть' : 'Подробнее',
                        style: TextStyle(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        _isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 180),
                crossFadeState: _isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: _ExpandedDetails(
                  test: test,
                  isArchive: widget.isArchive,
                ),
              ),
              if (canOpenTest) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _showStartDialog,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                    ),
                    child: Text(actionLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _buildAvailabilityText() {
    final start = test.availableDatetimeStart;
    final end = test.availableDatetimeEnd;

    if (start != null && end != null) {
      return '${_formatDate(start)} - ${_formatDate(end)}';
    }
    if (start != null) {
      return 'с ${_formatDate(start)}';
    }
    if (end != null) {
      return 'до ${_formatDate(end)}';
    }
    return 'Без ограничений по времени';
  }

  Future<void> _showStartDialog() async {
    final dialogAction = test.hasActiveSession
        ? 'продолжить'
        : widget.isArchive
        ? 'повторить'
        : 'начать';

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Перейти к тестированию?'),
          content: Text('Вы уверены, что хотите $dialogAction "${test.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              style: TextButton.styleFrom(
                foregroundColor: Colors.red.shade700,
              ),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(dialogCtx).pop();
                await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => TestPassScreen(test: test),
                  ),
                );
                if (!context.mounted) {
                  return;
                }
                context.read<TestsBloc>().add(const TestsRefreshed());
              },
              child: const Text('Перейти'),
            ),
          ],
        );
      },
    );
  }

  String _formatDate(String value) {
    try {
      final date = DateTime.parse(value).toLocal();
      return DateFormat('dd.MM.yyyy HH:mm').format(date);
    } catch (_) {
      return value;
    }
  }
}

class _ExpandedDetails extends StatelessWidget {
  const _ExpandedDetails({required this.test, required this.isArchive});

  final TestProfileForPass test;
  final bool isArchive;

  @override
  Widget build(BuildContext context) {
    final details = <Widget>[];

    final controlDotTitle = test.controlDot?.ratingPlanControlDotTitle?.trim();

    if ((controlDotTitle ?? '').isNotEmpty) {
      details.add(
        _LabeledMetaRow(
          label: 'Контрольная точка',
          text: controlDotTitle!,
        ),
      );
    }

    if ((test.controlDot?.ratingPlanSectionTitle ?? '').isNotEmpty) {
      details.add(
        _MetaRow(
          icon: Icons.view_list_outlined,
          text: test.controlDot!.ratingPlanSectionTitle!,
        ),
      );
    }

    if ((test.creatorName ?? '').isNotEmpty) {
      details.add(
        _CreatorRow(
          photoUrl: test.testProfile?.creator?.photo?.urlSmall,
          text: test.creatorName!,
        ),
      );
    }

    if (test.hasActiveSession) {
      details.add(
        const _MetaRow(
          icon: Icons.play_circle_outline,
          text: 'Есть незавершенная сессия',
        ),
      );
    }

    if (!isArchive && (test.canStartSession ?? false) == false) {
      details.add(
        const _MetaRow(
          icon: Icons.lock_outline,
          text: 'Новая сессия сейчас недоступна',
        ),
      );
    }

    if (details.isEmpty) {
      details.add(
        const _MetaRow(
          icon: Icons.info_outline,
          text: 'Дополнительной информации пока нет',
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Column(children: details),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.tooltip,
  });

  final IconData icon;
  final String label;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Tooltip(
      message: tooltip,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 2),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: Colors.grey[800]),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledMetaRow extends StatelessWidget {
  const _LabeledMetaRow({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: text),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: Colors.grey[700]),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _CreatorRow extends StatelessWidget {
  const _CreatorRow({required this.photoUrl, required this.text});

  final String? photoUrl;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.grey.shade300,
            backgroundImage:
                (photoUrl ?? '').isNotEmpty ? NetworkImage(photoUrl!) : null,
            child: (photoUrl ?? '').isEmpty
                ? Icon(Icons.person, size: 20, color: Colors.grey.shade700)
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _TestsEmpty extends StatelessWidget {
  const _TestsEmpty({required this.section});

  final TestsSection section;

  @override
  Widget build(BuildContext context) {
    final isArchive = section == TestsSection.archive;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        Icon(
          isArchive ? Icons.inventory_2_outlined : Icons.quiz_outlined,
          size: 72,
          color: Colors.grey[400],
        ),
        const SizedBox(height: 16),
        Text(
          isArchive ? 'Архив пуст' : 'Нет доступных тестов',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          isArchive
              ? 'Здесь будут отображаться завершенные и архивные тесты.'
              : 'Когда появятся доступные тесты, они отобразятся в этом разделе.',
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
        ),
      ],
    );
  }
}

class _TestsError extends StatelessWidget {
  const _TestsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 80),
        Icon(Icons.error_outline, size: 72, color: Colors.red[300]),
        const SizedBox(height: 16),
        Text(
          'Не удалось загрузить тесты',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
        ),
        const SizedBox(height: 24),
        Center(
          child: ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Повторить'),
          ),
        ),
      ],
    );
  }
}
