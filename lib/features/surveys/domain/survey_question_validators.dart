abstract final class SurveyQuestionValidators {
  static String? prompt(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter your question.';
    if (text.length > 2000) return 'Question must be 2000 characters or fewer.';
    return null;
  }

  static String? option(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter an answer option.';
    if (text.length > 500) return 'Option must be 500 characters or fewer.';
    return null;
  }

  static String? options(List<String> values, String questionType) {
    if (questionType == 'short_text') return null;
    if (values.length < 2) return 'Add at least two answer options.';
    final cleaned = values.map((value) => value.trim().toLowerCase()).toList();
    if (cleaned.any((value) => value.isEmpty)) {
      return 'Complete or remove each answer option.';
    }
    if (cleaned.toSet().length != cleaned.length) {
      return 'Answer options must be unique.';
    }
    return null;
  }
}
