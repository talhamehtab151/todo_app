import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../injection_container.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_form_bloc.dart';
import '../widgets/auth_layout.dart';

/// Lets the user choose a new password. Used in two places:
/// * after opening a password-reset email link (AuthGate shows it), and
/// * from Settings → Change password ([fromSettings] = true).
class UpdatePasswordScreen extends StatelessWidget {
  const UpdatePasswordScreen({super.key, this.fromSettings = false});

  final bool fromSettings;

  static Route<void> route() => MaterialPageRoute(
    builder: (_) => const UpdatePasswordScreen(fromSettings: true),
  );

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthFormBloc>(),
      child: _UpdatePasswordView(fromSettings: fromSettings),
    );
  }
}

class _UpdatePasswordView extends StatefulWidget {
  const _UpdatePasswordView({required this.fromSettings});

  final bool fromSettings;

  @override
  State<_UpdatePasswordView> createState() => _UpdatePasswordViewState();
}

class _UpdatePasswordViewState extends State<_UpdatePasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthFormBloc>().add(
      PasswordUpdateSubmitted(_passwordController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthFormBloc, AuthFormState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case AuthFormStatus.failure:
            context.showSnack(state.errorMessage!, isError: true);
          case AuthFormStatus.success:
            context.showSnack('Password updated.');
            if (widget.fromSettings) Navigator.of(context).pop();
          // From a reset link: Supabase emits "user updated", AuthBloc
          // switches to authenticated, and AuthGate shows Home.
          case AuthFormStatus.initial || AuthFormStatus.submitting:
            break;
        }
      },
      builder: (context, state) {
        final busy = state.isSubmitting;
        return AuthLayout(
          icon: Icons.password_rounded,
          title: 'Set a new password',
          subtitle: 'Choose a strong password you have not used before.',
          showBackButton: widget.fromSettings,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  controller: _passwordController,
                  label: 'New password',
                  validator: Validators.password,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !busy,
                ),
                const SizedBox(height: 16),
                PasswordField(
                  controller: _confirmController,
                  label: 'Confirm new password',
                  validator: Validators.confirmPassword(
                    () => _passwordController.text,
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !busy,
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Update password',
                  isLoading: busy,
                  onPressed: _submit,
                ),
                if (!widget.fromSettings) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.read<AuthBloc>().add(
                            const AuthLogoutRequested(),
                          ),
                    child: const Text('Cancel and log out'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
