import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_x.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/loading_button.dart';
import '../../../../injection_container.dart';
import '../bloc/auth_form_bloc.dart';
import '../widgets/auth_layout.dart';

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<AuthFormBloc>(),
      child: const _ForgotPasswordView(),
    );
  }
}

class _ForgotPasswordView extends StatefulWidget {
  const _ForgotPasswordView();

  @override
  State<_ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<_ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    context.read<AuthFormBloc>().add(
      PasswordResetSubmitted(_emailController.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthFormBloc, AuthFormState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == AuthFormStatus.failure) {
          context.showSnack(state.errorMessage!, isError: true);
        }
      },
      builder: (context, state) {
        if (state.status == AuthFormStatus.success) {
          return AuthLayout(
            icon: Icons.mark_email_read_outlined,
            title: 'Check your email',
            subtitle:
                'If an account exists for ${_emailController.text.trim()}, '
                'you will receive a link to reset your password.',
            showBackButton: true,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to log in'),
            ),
          );
        }

        final busy = state.isSubmitting;
        return AuthLayout(
          icon: Icons.lock_reset_rounded,
          title: 'Forgot password?',
          subtitle: "Enter your email and we'll send you a reset link.",
          showBackButton: true,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  controller: _emailController,
                  label: 'Email',
                  prefixIcon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  onFieldSubmitted: (_) => _submit(),
                  enabled: !busy,
                ),
                const SizedBox(height: 24),
                LoadingButton(
                  label: 'Send reset link',
                  isLoading: busy,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
