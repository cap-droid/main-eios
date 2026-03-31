import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:eios/data/models/control_dot.dart';
import 'package:eios/data/models/rating_plan_section.dart';
import 'package:eios/data/models/student_rating_plan.dart';
import 'package:eios/data/repositories/timetable_repository.dart';

class RatingPlanScreen extends StatefulWidget {
  const RatingPlanScreen({
    super.key,
    required this.plan,
    required this.disciplineTitle,
    required this.disciplineId,
  });

  static const _accent = Color(0xFF6C3F99);

  final StudentRatingPlan plan;
  final String disciplineTitle;
  final int? disciplineId;

  @override
  State<RatingPlanScreen> createState() => _RatingPlanScreenState();
}

class _RatingPlanScreenState extends State<RatingPlanScreen> {
  late StudentRatingPlan _plan;

  @override
  void initState() {
    super.initState();
    _plan = widget.plan;
  }

  Future<void> _refreshPlan() async {
    final disciplineId = widget.disciplineId;
    if (disciplineId == null) {
      return;
    }

    try {
      final refreshedPlan = await context.read<TimetableRepository>()
          .getRatingPlan(disciplineId)
          .timeout(const Duration(seconds: 15));

      if (!mounted) {
        return;
      }

      setState(() {
        _plan = refreshedPlan;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось обновить рейтинг-план: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final sections = [...?_plan.sections];
    sections.sort((a, b) {
      final aFinal = (a.sectionType ?? 0) > 10;
      final bFinal = (b.sectionType ?? 0) > 10;
      if (aFinal != bFinal) {
        return aFinal ? 1 : -1;
      }
      return (a.order ?? 0).compareTo(b.order ?? 0);
    });

    final currentSections = sections.where((s) => (s.sectionType ?? 0) <= 10);
    final finalSections = sections.where((s) => (s.sectionType ?? 0) > 10);
    final hasContent = sections.isNotEmpty || _plan.markZeroSession != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 52,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            'Рейтинг-план',
            style: TextStyle(color: Colors.black),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: RatingPlanScreen._accent,
        onRefresh: _refreshPlan,
        child: hasContent
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                children: [
                  if (_plan.markZeroSession != null)
                    _ZeroSessionCard(score: _plan.markZeroSession!.ball),
                  if (currentSections.isNotEmpty)
                    _SectionGroup(
                      title: 'Текущий контроль',
                      sections: currentSections.toList(),
                    ),
                  if (finalSections.isNotEmpty)
                    _SectionGroup(
                      title: null,
                      sections: finalSections.toList(),
                      isFinalGroup: true,
                    ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.7,
                    child: _EmptyPlan(title: widget.disciplineTitle),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ZeroSessionCard extends StatelessWidget {
  const _ZeroSessionCard({required this.score});

  static const _accent = Color(0xFF6C3F99);
  static const _surfaceTint = Color(0xFFF7F2FB);

  final double? score;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _surfaceTint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Допуск (нулевая сессия)',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          _ScoreBadge(score: score ?? 0, maxScore: null),
        ],
      ),
    );
  }
}

class _SectionGroup extends StatelessWidget {
  const _SectionGroup({
    required this.title,
    required this.sections,
    this.isFinalGroup = false,
  });

  static const _accent = Color(0xFF6C3F99);

  final String? title;
  final List<RatingPlanSection> sections;
  final bool isFinalGroup;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 10),
              child: Text(
                title!,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _accent,
                ),
              ),
            ),
          ...sections.map(
            (section) => _SectionCard(
              section: section,
              isFinalSection: isFinalGroup,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    this.isFinalSection = false,
  });

  static const _accent = Color(0xFF6C3F99);

  final RatingPlanSection section;
  final bool isFinalSection;

  @override
  Widget build(BuildContext context) {
    final controlDots = [...?section.controlDots];
    final totalScore = controlDots.fold<double>(
      0,
      (sum, item) => sum + (item.mark?.ball ?? 0),
    );
    final maxScore = controlDots.fold<double>(
      0,
      (sum, item) => sum + (item.maxBall ?? 0),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isFinalSection
            ? _accent.withValues(alpha: 0.08)
            : Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isFinalSection
              ? _accent.withValues(alpha: 0.28)
              : Theme.of(
                  context,
                ).colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
        boxShadow: isFinalSection
            ? [
                BoxShadow(
                  color: _accent.withValues(alpha: 0.1),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: Text(
            section.title?.trim().isNotEmpty == true
                ? section.title!.trim()
                : 'Раздел без названия',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              height: 1.05,
            ),
          ),
          trailing: controlDots.isEmpty
              ? null
              : _ScoreBadge(
                  score: totalScore,
                  maxScore: maxScore,
                ),
          children: controlDots.isEmpty
              ? const [
                  Padding(
                    padding: EdgeInsets.only(top: 2, bottom: 8),
                    child: Text(
                      'Нет контрольных точек',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ]
              : controlDots.map((dot) => _ControlDotTile(dot: dot)).toList(),
        ),
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({
    required this.score,
    required this.maxScore,
  });

  static const _accent = Color(0xFF6C3F99);
  static const _surfaceTint = Color(0xFFF7F2FB);

  final double score;
  final double? maxScore;

  @override
  Widget build(BuildContext context) {
    final text = maxScore == null
        ? score.toStringAsFixed(1)
        : '${score.toStringAsFixed(1)} / ${maxScore!.toStringAsFixed(0)}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: _surfaceTint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _accent,
        ),
      ),
    );
  }
}

class _ControlDotTile extends StatelessWidget {
  const _ControlDotTile({required this.dot});

  static const _surfaceTint = Color(0xFFF7F2FB);

  final ControlDot dot;

  @override
  Widget build(BuildContext context) {
    final score = dot.mark?.ball ?? 0;
    final maxScore = dot.maxBall ?? 0;
    final formattedDate = _formatDate(dot.date);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _surfaceTint.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dot.title?.trim().isNotEmpty == true
                      ? dot.title!.trim()
                      : 'Контрольная точка',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                if (formattedDate != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Срок: $formattedDate',
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${score.toStringAsFixed(1)} / ${maxScore.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  String? _formatDate(dynamic date) {
    if (date == null) {
      return null;
    }

    final parsed = DateTime.tryParse(date.toString());
    if (parsed == null) {
      return null;
    }

    return '${parsed.day.toString().padLeft(2, '0')}.${parsed.month.toString().padLeft(2, '0')}.${parsed.year}';
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 60,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Для этой дисциплины рейтинг-план пока не загружен',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
