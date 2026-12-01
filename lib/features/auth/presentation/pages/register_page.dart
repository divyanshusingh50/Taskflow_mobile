import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    this.organisationRepository,
    this.initialOrganisations,
  });

  final OrganisationRepository? organisationRepository;
  final List<OrganisationModel>? initialOrganisations;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _orgSearchController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _acceptedTerms = true;
  UserRole _selectedRole = UserRole.user;

  List<OrganisationModel> _organisations = const [];
  OrganisationModel? _selectedOrganisation;
  bool _loadingOrganisations = false;
  String? _orgLoadError;
  Timer? _searchDebounce;

  OrganisationRepository? get _orgRepo {
    if (widget.organisationRepository != null) {
      return widget.organisationRepository;
    }
    if (sl.isRegistered<OrganisationRepository>()) {
      return sl<OrganisationRepository>();
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialOrganisations != null) {
      _organisations = widget.initialOrganisations!;
    } else {
      _fetchOrganisations();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _orgSearchController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrganisations({String? search}) async {
    final repo = _orgRepo;
    if (repo == null) return;
    setState(() {
      _loadingOrganisations = true;
      _orgLoadError = null;
    });
    try {
      final list = await repo.getPublicOrganisations(search: search);
      if (!mounted) return;
      setState(() {
        _organisations = list;
        _loadingOrganisations = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingOrganisations = false;
        _orgLoadError = 'Unable to load organisations. Tap retry.';
      });
    }
  }

  void _onOrgSearchChanged(String query) {
    _searchDebounce?.cancel();
    if (_orgRepo == null) {
      setState(() {});
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _fetchOrganisations(search: query);
    });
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
    if (_selectedOrganisation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an organisation'),
        ),
      );
      return;
    }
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
            organisationId: _selectedOrganisation!.id,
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
                          'Organisation *',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        FormField<OrganisationModel>(
                          initialValue: _selectedOrganisation,
                          validator: (_) => _selectedOrganisation == null
                              ? (backendError('organisationId') ??
                                  'Please select an organisation')
                              : null,
                          builder: (fieldState) {
                            final q = _orgSearchController.text
                                .trim()
                                .toLowerCase();
                            final visibleOrgs = q.isEmpty || _orgRepo != null
                                ? _organisations
                                : _organisations.where((o) {
                                    return o.name.toLowerCase().contains(q) ||
                                        o.location.formatted
                                            .toLowerCase()
                                            .contains(q) ||
                                        o.workType.label
                                            .toLowerCase()
                                            .contains(q);
                                  }).toList();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (_selectedOrganisation != null)
                                  Card(
                                    color: AppColors.primaryLight,
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        child: Text(
                                          _selectedOrganisation!
                                              .name.characters.first
                                              .toUpperCase(),
                                        ),
                                      ),
                                      title: Text(
                                        _selectedOrganisation!.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        [
                                          if (_selectedOrganisation!
                                              .location.formatted.isNotEmpty)
                                            _selectedOrganisation!
                                                .location.formatted,
                                          _selectedOrganisation!.workType.label,
                                        ].join(' • '),
                                      ),
                                      trailing: IconButton(
                                        tooltip: 'Change organisation',
                                        icon: const Icon(Icons.close),
                                        onPressed: isSubmitting
                                            ? null
                                            : () {
                                                setState(() {
                                                  _selectedOrganisation = null;
                                                });
                                                fieldState.didChange(null);
                                              },
                                      ),
                                    ),
                                  )
                                else ...[
                                  AppTextField(
                                    controller: _orgSearchController,
                                    label: 'Search Organisations',
                                    hint: 'Search by name or city...',
                                    prefixIcon: const Icon(Icons.search),
                                    onChanged: _onOrgSearchChanged,
                                    enabled: !isSubmitting,
                                  ),
                                  const SizedBox(height: 8),
                                  if (_loadingOrganisations)
                                    const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    )
                                  else if (_orgLoadError != null)
                                    Card(
                                      child: ListTile(
                                        title: Text(_orgLoadError!),
                                        trailing: TextButton(
                                          onPressed: () => _fetchOrganisations(
                                            search: _orgSearchController.text,
                                          ),
                                          child: const Text('Retry'),
                                        ),
                                      ),
                                    )
                                  else if (visibleOrgs.isEmpty)
                                    Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const Text(
                                              'No organisations found.',
                                            ),
                                            const SizedBox(height: 6),
                                            TextButton(
                                              onPressed: isSubmitting
                                                  ? null
                                                  : () => context.push(
                                                        RoutePaths
                                                            .registerOrganisation,
                                                      ),
                                              child: const Text(
                                                'Register a new organisation',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  else
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxHeight: 200,
                                      ),
                                      child: Card(
                                        clipBehavior: Clip.antiAlias,
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          itemCount: visibleOrgs.length,
                                          separatorBuilder: (_, _) =>
                                              const Divider(height: 1),
                                          itemBuilder: (_, index) {
                                            final org = visibleOrgs[index];
                                            return ListTile(
                                              dense: true,
                                              leading: const Icon(
                                                Icons.business_outlined,
                                                color: AppColors.primary,
                                              ),
                                              title: Text(
                                                org.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              subtitle: Text(
                                                [
                                                  if (org.location.formatted
                                                      .isNotEmpty)
                                                    org.location.formatted,
                                                  org.workType.label,
                                                ].join(' • '),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              onTap: isSubmitting
                                                  ? null
                                                  : () {
                                                      setState(() {
                                                        _selectedOrganisation =
                                                            org;
                                                      });
                                                      fieldState.didChange(org);
                                                    },
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                ],
                                if (fieldState.hasError)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: 6,
                                      left: 12,
                                    ),
                                    child: Text(
                                      fieldState.errorText!,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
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
                                  child: RadioListTile<UserRole>(
                                    value: UserRole.user,
                                    enabled: !isSubmitting,
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    title: const Text('User'),
                                  ),
                                ),
                                Expanded(
                                  child: RadioListTile<UserRole>(
                                    value: UserRole.admin,
                                    enabled: !isSubmitting,
                                    dense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    title: const Text('Admin'),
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
