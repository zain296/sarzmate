
String? validateEmail(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Enter your email address';
  final looksValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v);
  if (!looksValid) return 'Enter a valid email address';
  return null;
}

String? validateEmailOrUsername(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Enter your email or username';
  if (v.contains('@')) return validateEmail(v);
  final clean = v.startsWith('@') ? v.substring(1).trim() : v;
  if (!RegExp(r'^[A-Za-z0-9_]{3,20}$').hasMatch(clean)) {
    return 'Enter a valid email or username';
  }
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