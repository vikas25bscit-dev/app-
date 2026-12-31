abstract final class SurveyDraftValidators {
  static const categories = <String>[
    'Community',
    'Safety',
    'Parks',
    'Transport',
    'Other',
  ];

  static String? title(String? value) {
    final text = value?.trim() ?? '';
    if (text.length < 3) return 'Enter a title with at least 3 characters.';
    if (text.length > 160) return 'Title must be 160 characters or fewer.';
    return null;
  }

  static String? description(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a short description for this survey.';
    if (text.length > 5000) {
      return 'Description must be 5000 characters or fewer.';
    }
    return null;
  }

  static String? category(String? value) =>
      categories.contains(value) ? null : 'Choose a survey category.';

  static String? deadline(DateTime? value, DateTime today) {
    if (value == null) return null;
    final date = DateTime(value.year, value.month, value.day);
    final currentDay = DateTime(today.year, today.month, today.day);
    if (!date.isAfter(currentDay)) return 'Choose a future deadline.';
    return null;
  }
}
