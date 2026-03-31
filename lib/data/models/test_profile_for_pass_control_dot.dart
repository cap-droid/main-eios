class TestProfileForPassControlDot {
  const TestProfileForPassControlDot({
    this.ratingPlanControlDotId,
    this.ratingPlanControlDotTitle,
    this.ratingPlanSectionId,
    this.ratingPlanSectionTitle,
    this.ratingPlanDisciplineId,
    this.ratingPlanDisciplineTitle,
    this.ratingPlanDisciplineLanguage,
  });

  final int? ratingPlanControlDotId;
  final String? ratingPlanControlDotTitle;
  final int? ratingPlanSectionId;
  final String? ratingPlanSectionTitle;
  final int? ratingPlanDisciplineId;
  final String? ratingPlanDisciplineTitle;
  final String? ratingPlanDisciplineLanguage;

  factory TestProfileForPassControlDot.fromJson(Map<String, dynamic> json) {
    return TestProfileForPassControlDot(
      ratingPlanControlDotId: json['RatingPlanControlDotId'] as int?,
      ratingPlanControlDotTitle: json['RatingPlanControlDotTitle'] as String?,
      ratingPlanSectionId: json['RatingPlanSectionId'] as int?,
      ratingPlanSectionTitle: json['RatingPlanSectionTitle'] as String?,
      ratingPlanDisciplineId: json['RatingPlanDisciplineId'] as int?,
      ratingPlanDisciplineTitle: json['RatingPlanDisciplineTitle'] as String?,
      ratingPlanDisciplineLanguage:
          json['RatingPlanDisciplineLanguage'] as String?,
    );
  }
}
