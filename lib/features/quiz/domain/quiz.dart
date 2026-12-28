class Quiz {
  const Quiz({
    required this.id,
    required this.title,
    required this.description,
    required this.timeLimitSeconds,
    required this.passPercent,
    required this.maxAttempts,
    required this.questionCount,
    required this.attemptsUsed,
    required this.bestPercent,
    required this.passed,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) => Quiz(
    id: json['id'] as String,
    title: json['title'] as String,
    description: json['description'] as String? ?? '',
    timeLimitSeconds: json['timeLimitSeconds'] as int?,
    passPercent: json['passPercent'] as int,
    maxAttempts: json['maxAttempts'] as int?,
    questionCount: json['questionCount'] as int,
    attemptsUsed: json['attemptsUsed'] as int,
    bestPercent: json['bestPercent'] as int?,
    passed: json['passed'] as bool? ?? false,
  );

  final String id;
  final String title;
  final String description;

  /// Null when there is no time limit.
  final int? timeLimitSeconds;
  final int passPercent;

  /// Null when the quiz can be repeated without limit.
  final int? maxAttempts;
  final int questionCount;
  final int attemptsUsed;
  final int? bestPercent;
  final bool passed;
}
