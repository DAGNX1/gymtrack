extension StringExtensions on String {
  bool get isValidEmail => contains('@') && contains('.');

  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}