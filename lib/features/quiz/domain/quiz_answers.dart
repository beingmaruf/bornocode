/// Chosen option numbers by question id.
typedef QuizAnswers = Map<String, Set<int>>;

QuizAnswers quizAnswersFromJson(List<dynamic> json) => {
  for (final answer in json.cast<Map<String, dynamic>>())
    answer['questionId'] as String: (answer['selected'] as List)
        .cast<int>()
        .toSet(),
};

List<Map<String, dynamic>> quizAnswersToJson(QuizAnswers answers) => [
  for (final MapEntry(:key, :value) in answers.entries)
    {'questionId': key, 'selected': value.toList()..sort()},
];
