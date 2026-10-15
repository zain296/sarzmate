/// Each function returns an error message, or null when the value is fine.
String? validateEmail(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Enter your email address';
  final looksValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  if (!looksValid) return 'Enter a valid email address';
  return null;
}

String? validatePassword(String value) {
  if (value.isEmpty) return 'Enter your password';
  if (value.length < 6) return 'Use at least 6 characters';
  return null;
}
String? validateName(String value) {
  if (value.trim().length < 2) return 'Enter your full name';
  return null;
}

String? validateConfirm(String password, String confirm) {
  if (confirm.isEmpty) return 'Confirm your password';
  if (password != confirm) return "Passwords don't match";
  return null;
}