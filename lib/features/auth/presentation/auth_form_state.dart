import 'package:bornocode_task/core/network/api_exception.dart';

/// What the student has typed on the login or registration page.
class AuthFormState {
  const AuthFormState({
    required this.isRegister,
    this.name = '',
    this.email = '',
    this.password = '',
    this.showPassword = false,
    this.isBusy = false,
    this.wasSubmitted = false,
    this.error,
  });

  final bool isRegister;
  final String name;
  final String email;
  final String password;
  final bool showPassword;
  final bool isBusy;

  /// Input problems are shown only after the first try, not while typing.
  final bool wasSubmitted;
  final ApiException? error;

  String? get _nameProblem =>
      isRegister && name.trim().isEmpty ? 'Enter your name' : null;

  String? get _emailProblem =>
      email.trim().contains('@') ? null : 'Enter a valid email';

  String? get _passwordProblem {
    if (password.isEmpty) return 'Enter your password';
    return isRegister && password.length < 8
        ? 'Use at least 8 characters'
        : null;
  }

  bool get isValid =>
      _nameProblem == null && _emailProblem == null && _passwordProblem == null;

  String? get nameError =>
      (wasSubmitted ? _nameProblem : null) ?? error?.fieldErrors['name'];

  String? get emailError =>
      (wasSubmitted ? _emailProblem : null) ?? error?.fieldErrors['email'];

  String? get passwordError =>
      (wasSubmitted ? _passwordProblem : null) ??
      error?.fieldErrors['password'];

  /// An error that belongs to the whole form instead of one field.
  String? get formError =>
      error == null || error!.fieldErrors.isNotEmpty ? null : error!.message;

  AuthFormState copyWith({
    String? name,
    String? email,
    String? password,
    bool? showPassword,
    bool? isBusy,
    bool? wasSubmitted,
    ApiException? Function()? error,
  }) => AuthFormState(
    isRegister: isRegister,
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    showPassword: showPassword ?? this.showPassword,
    isBusy: isBusy ?? this.isBusy,
    wasSubmitted: wasSubmitted ?? this.wasSubmitted,
    error: error == null ? this.error : error(),
  );
}
