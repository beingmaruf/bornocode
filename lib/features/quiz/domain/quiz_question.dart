class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.text,
    required this.options,
    required this.isMultiple,
    required this.correct,
    required this.explanation,
  });

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
    id: json['id'] as String,
    text: json['text'] as String,
    options: (json['options'] as List).cast<String>(),
    isMultiple: json['isMultiple'] as bool,
    correct: (json['correct'] as List?)?.cast<int>().toSet(),
    explanation: json['explanation'] as String?,
  );

  final String id;
  final String text;
  final List<String> options;
  final bool isMultiple;

  /// Null while answering, and when the server keeps the solution hidden.
  final Set<int>? correct;
  final String? explanation;
}
