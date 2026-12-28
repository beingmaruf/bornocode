import 'package:bornocode_task/features/auth/presentation/auth_form_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Login, and account creation when [register] is true.
class AuthScreen extends ConsumerWidget {
  const AuthScreen({
    required this.register,
    required this.onSwitchMode,
    super.key,
  });

  final bool register;
  final VoidCallback onSwitchMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final form = ref.watch(authFormProvider(register));
    final notifier = ref.read(authFormProvider(register).notifier);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      register ? 'Create your account' : 'Welcome back',
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Keep learning, even when the internet does not.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    if (register) ...[
                      TextField(
                        onChanged: notifier.setName,
                        autofillHints: const [AutofillHints.name],
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: 'Name',
                          errorText: form.nameError,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      key: const Key('email'),
                      onChanged: notifier.setEmail,
                      autofillHints: const [AutofillHints.email],
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        errorText: form.emailError,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('password'),
                      onChanged: notifier.setPassword,
                      onSubmitted: (_) => notifier.submit(),
                      obscureText: !form.showPassword,
                      autofillHints: [
                        register
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: register ? 'At least 8 characters' : null,
                        errorText: form.passwordError,
                        suffixIcon: IconButton(
                          tooltip: form.showPassword
                              ? 'Hide password'
                              : 'Show password',
                          icon: Icon(
                            form.showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: notifier.togglePassword,
                        ),
                      ),
                    ),
                    if (form.formError != null) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          form.formError!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: form.isBusy ? null : notifier.submit,
                      child: form.isBusy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(register ? 'Create account' : 'Log in'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: form.isBusy ? null : onSwitchMode,
                      child: Text(
                        register
                            ? 'I already have an account'
                            : 'Create a new account',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
