/// Form validators. Each returns an error message, or `null` when valid,
/// which is exactly what `TextFormField.validator` expects.
abstract final class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[\w.+\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$',
  );

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Email is required';
    if (!_emailRegex.hasMatch(email)) return 'Enter a valid email address';
    return null;
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.isEmpty) return 'Password is required';
    if (password.length < 8) return 'Use at least 8 characters';
    if (!password.contains(RegExp('[A-Za-z]')) ||
        !password.contains(RegExp('[0-9]'))) {
      return 'Use both letters and numbers';
    }
    return null;
  }

  /// Login only checks presence: rules may have changed since sign-up.
  static String? loginPassword(String? value) {
    if ((value ?? '').isEmpty) return 'Password is required';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if ((value ?? '').isEmpty) return 'Please confirm your password';
      if (value != original()) return 'Passwords do not match';
      return null;
    };
  }

  static String? fullName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Name is required';
    if (name.length < 2) return 'Name is too short';
    if (name.length > 100) return 'Name is too long';
    return null;
  }

  static String? todoTitle(String? value) {
    final title = value?.trim() ?? '';
    if (title.isEmpty) return 'Title is required';
    if (title.length > 200) return 'Title must be 200 characters or fewer';
    return null;
  }

  static String? todoDescription(String? value) {
    if ((value ?? '').length > 2000) {
      return 'Description must be 2000 characters or fewer';
    }
    return null;
  }
}
