class SessionQuestionAnswer {
  const SessionQuestionAnswer({
    this.id,
    this.htmlText,
    this.selected,
    this.order,
  });

  final int? id;
  final String? htmlText;
  final bool? selected;
  final int? order;

  SessionQuestionAnswer copyWith({
    int? id,
    String? htmlText,
    bool? selected,
    int? order,
  }) {
    return SessionQuestionAnswer(
      id: id ?? this.id,
      htmlText: htmlText ?? this.htmlText,
      selected: selected ?? this.selected,
      order: order ?? this.order,
    );
  }

  factory SessionQuestionAnswer.fromJson(Map<String, dynamic> json) {
    return SessionQuestionAnswer(
      id: json['Id'] as int?,
      htmlText: json['HtmlText'] as String?,
      selected: json['Selected'] as bool?,
      order: json['Order'] as int?,
    );
  }

  Map<String, dynamic> toPassJson() {
    return {
      'Id': id,
      if (selected != null) 'Selected': selected,
      if (order != null) 'Order': order,
    };
  }
}
