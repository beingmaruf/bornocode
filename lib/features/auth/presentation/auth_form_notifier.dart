import 'package:bornocode_task/core/network/api_exception.dart';
import 'package:bornocode_task/features/auth/data/auth_repository.dart';
import 'package:bornocode_task/features/auth/presentation/auth_form_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthFormNotifier extends Notifier<AuthFormState> {
  AuthFormNotifier(this.isRegister);

  final bool isRegister;

  @override
  AuthFormState build() => AuthFormState(isRegister: isRegister);

  void setName(String value) => state = state.copyWith(name: value);
  void setEmail(String value) => state = state.copyWith(email: value);
  void setPassword(String value) => state = state.copyWith(password: value);
  void togglePassword() =>
      state = state.copyWith(showPassword: !state.showPassword);

  Future<void> submit() async {
    if (state.isBusy) return;
    state = state.copyWith(wasSubmitted: true, error: () => null);
    if (!state.isValid) return;
    state = state.copyWith(isBusy: true);

    final repository = ref.read(authRepositoryProvider);
    final email = state.email.trim();
    ApiException? error;
    try {
      if (isRegister) {
        await repository.register(
          name: state.name.trim(),
          email: email,
          password: state.password,
        );
      } else {
        await repository.login(email: email, password: state.password);
      }
    } on ApiException catch (e) {
      error = e;
    } finally {
      // After a successful login this page is already gone.
      if (ref.mounted) {
        state = state.copyWith(isBusy: false, error: () => error);
      }
    }
  }
}

final authFormProvider = NotifierProvider.autoDispose
    .family<AuthFormNotifier, AuthFormState, bool>(AuthFormNotifier.new);
