import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = true;
  UserRole _selectedRole = UserRole.user;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  int _passwordScore(String password) {
    if (password.isEmpty) return 0;
    var score = 0;
    if (password.length >= 8) score++;
    if (RegExp(r'[A-Z]').hasMatch(password)) score++;
    if (RegExp(r'[0-9]').hasMatch(password)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(password)) score++;
    return score.clamp(1, 4);
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please agree to the Terms & Privacy Policy'),
        ),
      );
      return;
    }
    context.read<AuthBloc>().add(
          RegistrationSubmitted(
            name: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            role: _selectedRole,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: BlocConsumer<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthFailure) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.error,
                ),
              );
            } else if (state is AuthRegistrationCompleted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message)),
              );
              context.go(RoutePaths.login);
            }
          },
          builder: (context, state) {
            final isSubmitting = state is AuthSubmitting;
            final failure = state is AuthFailure ? state : null;
            String? backendError(String field) {
              if (failure == null) return null;
              for (final err in failure.fieldErrors) {
                if (err.field.toLowerCase() == field.toLowerCase()) {
                  return err.message;
                }
              }
              return null;
            }

            final score = _passwordScore(_passwordController.text);
            final strengthColor = switch (score) {
              1 => AppColors.error,
              2 => AppColors.warning,
              3 || 4 => AppColors.success,
              _ => AppColors.borderLight,
            };
            final strengthLabel = switch (score) {
              1 => 'Weak • min 8 chars',
              2 => 'Fair • add number or uppercase',
              3 => 'Good • min 8 chars, 1 number',
              4 => 'Strong password',
              _ => 'Use at least 8 characters',
            };

            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Join TaskFlow and start organizing',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                              ),
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          controller: _nameController,
                          label: 'Full name',
                          hint: 'Alex Morgan',
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.person_outline),
                          validator: (v) =>
                              Validators.name(v) ?? backendError('name'),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email',
                          hint: 'name@company.com',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.email_outlined),
                          validator: (v) =>
                              Validators.email(v) ?? backendError('email'),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        AppTextField(
                          controller: _passwordController,
                          label: 'Password',
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                          onChanged: (_) => setState(() {}),
                          validator: (v) =>
                              Validators.password(v) ??
                              backendError('password'),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: List.generate(4, (idx) {
                            final active = idx < score;
                            return Expanded(
                              child: Container(
                                height: 4,
                                margin: EdgeInsets.only(right: idx < 3 ? 6 : 0),
                                decoration: BoxDecoration(
                                  color: active
                                      ? strengthColor
                                      : AppColors.borderLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          strengthLabel,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _confirmController,
                          label: 'Confirm password',
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.done,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                          validator: (v) => Validators.confirmPassword(
                            v,
                            _passwordController.text,
                          ),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Role',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        RadioGroup<UserRole>(
                          groupValue: _selectedRole,
                          onChanged: isSubmitting
                              ? (_) {}
                              : (value) {
                                  if (value != null) {
                                    setState(() => _selectedRole = value);
                                  }
                                },
                          child: Card(
                            child: Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: isSubmitting
                                        ? null
                                        : () => setState(
                                              () =>
                                                  _selectedRole = UserRole.user,
                                            ),
                                    child: const Row(
                                      children: [
                                        Radio<UserRole>(value: UserRole.user),
                                        Text('User'),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    onTap: isSubmitting
                                        ? null
                                        : () => setState(
                                              () => _selectedRole =
                                                  UserRole.admin,
                                            ),
                                    child: const Row(
                                      children: [
                                        Radio<UserRole>(value: UserRole.admin),
                                        Text('Admin'),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        CheckboxListTile(
                          value: _acceptedTerms,
                          onChanged: isSubmitting
                              ? null
                              : (v) => setState(
                                    () => _acceptedTerms = v ?? false,
                                  ),
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            'I agree to the Terms & Privacy Policy',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 16),
                        PrimaryButton(
                          label: 'Create account',
                          isLoading: isSubmitting,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text('Already have an account?'),
                            TextButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => context.go(RoutePaths.login),
                              child: const Text('Sign in'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
