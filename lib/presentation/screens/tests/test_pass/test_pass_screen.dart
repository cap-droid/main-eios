import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import 'package:eios/data/models/session_question.dart';
import 'package:eios/data/models/session_question_answer.dart';
import 'package:eios/data/models/test_profile_for_pass.dart';
import 'package:eios/data/models/test_session_result.dart';
import 'package:eios/data/repositories/tests_repository.dart';

import 'test_pass_bloc.dart';
import 'test_pass_event.dart';
import 'test_pass_state.dart';

class TestPassScreen extends StatelessWidget {
  const TestPassScreen({super.key, required this.test});

  final TestProfileForPass test;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TestPassBloc(
        repository: context.read<TestsRepository>(),
        initialState: TestPassState(test: test),
      )..add(const TestPassStarted()),
      child: const _TestPassView(),
    );
  }
}

class _TestPassView extends StatelessWidget {
  const _TestPassView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: const Text('Тестирование'),
      ),
      body: BlocConsumer<TestPassBloc, TestPassState>(
        listenWhen: (prev, curr) =>
            prev.errorMessage != curr.errorMessage ||
            prev.status != curr.status,
        listener: (context, state) {
          if (state.errorMessage != null) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(state.errorMessage!)));
          }
        },
        builder: (context, state) {
          if (state.status == TestPassStatus.loading &&
              state.currentQuestion == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == TestPassStatus.finished && state.result != null) {
            return _FinishView(result: state.result!);
          }

          final question = state.currentQuestion;
          if (question == null) {
            return const Center(child: Text('Вопросы не найдены'));
          }

          return Column(
            children: [
              _TopPanel(state: state),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: _QuestionCard(question: question),
                ),
              ),
              _BottomActions(state: state),
            ],
          );
        },
      ),
    );
  }
}

class _TopPanel extends StatelessWidget {
  const _TopPanel({required this.state});

  final TestPassState state;

  @override
  Widget build(BuildContext context) {
    final total = state.questionOrder.length;
    final current = total == 0 ? 0 : state.currentIndex + 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            state.test.title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.timer_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _formatRemaining(state.remainingSeconds),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: total == 0
                      ? null
                      : () => _showQuestionsGrid(context, state),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.grid_view_rounded, size: 16),
                  label: const Text('Вопросы'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.75),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.help_outline, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Вопрос $current из $total',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuestionsGrid(BuildContext blocContext, TestPassState state) {
    showModalBottomSheet<void>(
      context: blocContext,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Все вопросы',
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: state.questionOrder.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          childAspectRatio: 1,
                        ),
                    itemBuilder: (gridContext, index) {
                      final isCurrent = index == state.currentIndex;
                      final isAnswered = state.isAnsweredAt(index);
                      final colorScheme = Theme.of(gridContext).colorScheme;

                      return InkWell(
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          blocContext.read<TestPassBloc>().add(
                            TestPassJumpPressed(index),
                          );
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          decoration: BoxDecoration(
                            color: isCurrent
                                ? colorScheme.primary
                                : isAnswered
                                ? colorScheme.primary.withValues(alpha: 0.14)
                                : colorScheme.surfaceVariant.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              width: isCurrent ? 2 : 1,
                              color: isCurrent
                                  ? colorScheme.primary
                                  : isAnswered
                                  ? colorScheme.primary.withValues(alpha: 0.45)
                                  : colorScheme.outlineVariant,
                            ),
                            boxShadow: isCurrent
                                ? [
                                    BoxShadow(
                                      color: colorScheme.primary.withValues(alpha: 0.28),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ]
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: isCurrent
                                  ? colorScheme.onPrimary
                                  : colorScheme.onSurface,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatRemaining(int? seconds) {
    if (seconds == null) {
      return 'Без ограничения';
    }
    final duration = Duration(seconds: seconds);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$secs' : '$minutes:$secs';
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.question});

  final SessionQuestion question;

  @override
  Widget build(BuildContext context) {
    final type = question.questionType ?? -1;
    final imageUrl = _extractImageUrl(question.htmlText);
    final plainQuestionText = _plainText(question.htmlText);

    return Card(
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.72),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (plainQuestionText.isNotEmpty)
                Text(
                  plainQuestionText,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              if (plainQuestionText.isNotEmpty) const SizedBox(height: 8),
              if (imageUrl != null) ...[
                _QuestionImage(imageUrl: imageUrl),
              ],
              if ((question.scaleExplanation ?? '').isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  _plainText(question.scaleExplanation),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 10),
              if ((question.questionTypeName ?? '').isNotEmpty) ...[
                Text(
                  question.questionTypeName!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (type == 0)
                _SingleChoiceQuestion(question: question)
              else if (type == 1)
                _MultipleChoiceQuestion(question: question)
              else if (type == 4)
                _ShortAnswerQuestion(question: question)
              else if (type == 10)
                _StarsQuestion(question: question)
              else
                _OrderingQuestion(question: question),
            ],
          ),
        ),
      ),
    );
  }

  static String? _extractImageUrl(String? value) {
    if (value == null || value.isEmpty) return null;
    final match = RegExp(r'<img[^>]+src="([^"]+)"', caseSensitive: false)
        .firstMatch(value);
    return match?.group(1);
  }

  static String _plainText(String? value) {
    if (value == null || value.isEmpty) return '';
    return value
        .replaceAll(RegExp(r'<img[^>]*>', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String formatSeconds(int value) {
    final duration = Duration(seconds: value);
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

class _QuestionImage extends StatelessWidget {
  const _QuestionImage({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => _FullscreenImageScreen(imageUrl: imageUrl),
          ),
        );
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined, size: 48),
                ),
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(),
                  );
                },
              ),
            ),
            Positioned(
              right: 10,
              bottom: 10,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.open_in_full_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullscreenImageScreen extends StatelessWidget {
  const _FullscreenImageScreen({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Изображение'),
      ),
      body: InteractiveViewer(
        minScale: 0.8,
        maxScale: 4,
        child: Center(
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              size: 72,
              color: Colors.white54,
            ),
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return const Center(child: CircularProgressIndicator());
            },
          ),
        ),
      ),
    );
  }
}

class _SingleChoiceQuestion extends StatelessWidget {
  const _SingleChoiceQuestion({required this.question});

  final SessionQuestion question;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: question.sessionQuestionAnswers.map((answer) {
        final isSelected = answer.selected ?? false;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _AnswerTile(
            title: _QuestionCard._plainText(answer.htmlText),
            selected: isSelected,
            leading: Radio<int>(
              value: answer.id ?? -1,
              groupValue: question.sessionQuestionAnswers
                  .firstWhere(
                    (item) => item.selected == true,
                    orElse: () => const SessionQuestionAnswer(),
                  )
                  .id,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              onChanged: (value) {
                final updatedAnswers = question.sessionQuestionAnswers
                    .map((item) => item.copyWith(selected: item.id == value))
                    .toList();
                context.read<TestPassBloc>().add(
                  TestPassQuestionPatched(
                    question.copyWith(sessionQuestionAnswers: updatedAnswers),
                  ),
                );
              },
            ),
            onTap: () {
              final updatedAnswers = question.sessionQuestionAnswers
                  .map((item) => item.copyWith(selected: item.id == answer.id))
                  .toList();
              context.read<TestPassBloc>().add(
                TestPassQuestionPatched(
                  question.copyWith(sessionQuestionAnswers: updatedAnswers),
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }
}

class _MultipleChoiceQuestion extends StatelessWidget {
  const _MultipleChoiceQuestion({required this.question});

  final SessionQuestion question;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: question.sessionQuestionAnswers.map((answer) {
        final isSelected = answer.selected ?? false;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _AnswerTile(
            title: _QuestionCard._plainText(answer.htmlText),
            selected: isSelected,
            leading: Checkbox(
              value: isSelected,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              onChanged: (value) {
                final updatedAnswers = question.sessionQuestionAnswers
                    .map(
                      (item) => item.id == answer.id
                          ? item.copyWith(selected: value ?? false)
                          : item,
                    )
                    .toList();
                context.read<TestPassBloc>().add(
                  TestPassQuestionPatched(
                    question.copyWith(sessionQuestionAnswers: updatedAnswers),
                  ),
                );
              },
            ),
            onTap: () {
              final updatedAnswers = question.sessionQuestionAnswers
                  .map(
                    (item) => item.id == answer.id
                        ? item.copyWith(selected: !(item.selected ?? false))
                        : item,
                  )
                  .toList();
              context.read<TestPassBloc>().add(
                TestPassQuestionPatched(
                  question.copyWith(sessionQuestionAnswers: updatedAnswers),
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }
}

class _ShortAnswerQuestion extends StatefulWidget {
  const _ShortAnswerQuestion({required this.question});

  final SessionQuestion question;

  @override
  State<_ShortAnswerQuestion> createState() => _ShortAnswerQuestionState();
}

class _ShortAnswerQuestionState extends State<_ShortAnswerQuestion> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.question.shortAnswer ?? '');
  }

  @override
  void didUpdateWidget(covariant _ShortAnswerQuestion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.shortAnswer != widget.question.shortAnswer) {
      _controller.text = widget.question.shortAnswer ?? '';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      maxLines: 3,
      minLines: 2,
      style: Theme.of(context).textTheme.bodyMedium,
      decoration: InputDecoration(
        filled: true,
        fillColor: Theme.of(context).colorScheme.surfaceVariant.withValues(alpha: 0.24),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        hintText: 'Введите ответ',
      ),
      onChanged: (value) {
        context.read<TestPassBloc>().add(
          TestPassQuestionPatched(widget.question.copyWith(shortAnswer: value)),
        );
      },
    );
  }
}

class _StarsQuestion extends StatelessWidget {
  const _StarsQuestion({required this.question});

  final SessionQuestion question;

  @override
  Widget build(BuildContext context) {
    final maxStars = question.maxStars ?? 5;
    final selectedStars = question.selectedStars ?? 0;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(maxStars, (index) {
        final stars = index + 1;
        final selected = stars <= selectedStars;
        return ChoiceChip(
          selected: selected,
          label: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(selected ? Icons.star : Icons.star_border, size: 18),
              const SizedBox(width: 4),
              Text('$stars'),
            ],
          ),
          onSelected: (_) {
            context.read<TestPassBloc>().add(
              TestPassQuestionPatched(question.copyWith(selectedStars: stars)),
            );
          },
        );
      }),
    );
  }
}

class _OrderingQuestion extends StatelessWidget {
  const _OrderingQuestion({required this.question});

  final SessionQuestion question;

  @override
  Widget build(BuildContext context) {
    final answers = question.sessionQuestionAnswers;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Для этого типа вопроса доступен базовый режим ответа.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        ...answers.map((answer) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(_QuestionCard._plainText(answer.htmlText)),
                ),
                const SizedBox(width: 12),
                DropdownButton<int?>(
                  value: answer.order,
                  hint: const Text('Порядок'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('-')),
                    ...List.generate(
                      answers.length,
                      (index) => DropdownMenuItem<int?>(
                        value: index + 1,
                        child: Text('${index + 1}'),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    final updatedAnswers = answers
                        .map(
                          (item) => item.id == answer.id
                              ? item.copyWith(order: value)
                              : item,
                        )
                        .toList();
                    context.read<TestPassBloc>().add(
                      TestPassQuestionPatched(
                        question.copyWith(sessionQuestionAnswers: updatedAnswers),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}

class _AnswerTile extends StatelessWidget {
  const _AnswerTile({
    required this.title,
    required this.selected,
    required this.leading,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
              : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            leading,
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.state});

  final TestPassState state;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: state.canGoPrevious
                    ? () => context.read<TestPassBloc>().add(
                        const TestPassPreviousPressed(),
                      )
                    : null,
                child: const Text('Назад'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade700),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => _confirmFinish(context),
                child: const Text('Завершить'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: state.canGoNext
                    ? () {
                        context.read<TestPassBloc>().add(
                          const TestPassNextPressed(),
                        );
                      }
                    : null,
                child: const Text('Далее'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmFinish(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Text('Завершить тестирование?'),
          content: const Text(
            'Вы уверены, что хотите завершить тестирование сейчас?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Завершить'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && context.mounted) {
      context.read<TestPassBloc>().add(const TestPassFinishPressed());
    }
  }
}

class _FinishView extends StatelessWidget {
  const _FinishView({required this.result});

  final TestSessionResult result;

  @override
  Widget build(BuildContext context) {
    final start = _parse(result.sessionStartDateTime);
    final end = _parse(result.sessionFinishDateTime);
    final duration = (start != null && end != null) ? end.difference(start) : null;
    final percent = ((result.result ?? 0).toDouble().clamp(0, 100)).toDouble();

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                children: [
                  Text(
                    'Результат тестирования',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result.testProfile?.testTitle ?? 'Тест завершен',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 22),
                  _ResultMeter(percent: percent),
                  const SizedBox(height: 18),
                  _ResultInfoCard(
                    children: [
                      _ResultRow(
                        title: 'Начало тестирования',
                        value: _format(start) ?? '-',
                      ),
                      const SizedBox(height: 10),
                      _ResultRow(
                        title: 'Завершение тестирования',
                        value: _format(end) ?? '-',
                      ),
                      const SizedBox(height: 10),
                      _ResultRow(
                        title: 'Продолжительность тестирования',
                        value: _formatDuration(duration),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  DateTime? _parse(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return DateTime.parse(value).toLocal();
    } catch (_) {
      return null;
    }
  }

  String? _format(DateTime? value) {
    if (value == null) return null;
    return DateFormat('dd.MM.yyyy HH:mm:ss').format(value);
  }

  String _formatDuration(Duration? value) {
    if (value == null) return '-';
    final hours = value.inHours;
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }
}

class _ResultMeter extends StatelessWidget {
  const _ResultMeter({required this.percent});

  final double percent;

  @override
  Widget build(BuildContext context) {
    final fraction = (percent / 100).clamp(0.0, 1.0).toDouble();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
            Theme.of(context).colorScheme.primary.withValues(alpha: 0.04),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.14),
        ),
      ),
      child: Column(
        children: [
          Text(
            '${percent.toStringAsFixed(percent.truncateToDouble() == percent ? 0 : 1)}%',
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Итоговый результат',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 12,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.surface.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultInfoCard extends StatelessWidget {
  const _ResultInfoCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
