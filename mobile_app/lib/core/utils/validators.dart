class Validators {
  Validators._();

  static String? required(String? v, [String field = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$field is required' : null;

  static String? password(String? v) =>
      (v == null || v.length < 6) ? 'At least 6 characters' : null;

  static String? positiveNumber(String? v) {
    final n = num.tryParse(v ?? '');
    if (n == null || n <= 0) return 'Enter a number above 0';
    return null;
  }

  static String? number(String? v) =>
      num.tryParse(v ?? '') == null ? 'Enter a number' : null;
}
