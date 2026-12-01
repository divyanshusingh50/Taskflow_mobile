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
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';

class RegisterOrganisationPage extends StatefulWidget {
  const RegisterOrganisationPage({super.key});

  @override
  State<RegisterOrganisationPage> createState() =>
      _RegisterOrganisationPageState();
}

class _RegisterOrganisationPageState extends State<RegisterOrganisationPage> {
  final _formKey = GlobalKey<FormState>();
  final _orgNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _industryController = TextEditingController();
  final _websiteController = TextEditingController();
  final _orgEmailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _countryController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _adminEmailController = TextEditingController();
  final _adminPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  WorkType _workType = WorkType.itSoftware;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  @override
  void dispose() {
    _orgNameController.dispose();
    _descriptionController.dispose();
    _industryController.dispose();
    _websiteController.dispose();
    _orgEmailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _adminPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final website = _websiteController.text.trim();
    final orgEmail = _orgEmailController.text.trim();
    final address = _addressController.text.trim();

    context.read<AuthBloc>().add(
          OrganisationRegistrationSubmitted(
            OrganisationRegisterRequest(
              name: _orgNameController.text.trim(),
              description: _descriptionController.text.trim(),
              location: LocationModel(
                address: address.isEmpty ? null : address,
                city: _cityController.text.trim(),
                state: _stateController.text.trim(),
                country: _countryController.text.trim(),
              ),
              workType: _workType,
              industry: _industryController.text.trim(),
              website: website.isEmpty ? null : website,
              email: orgEmail.isEmpty ? null : orgEmail.toLowerCase(),
              admin: OrganisationAdminPayload(
                name: _adminNameController.text.trim(),
                email: _adminEmailController.text.trim().toLowerCase(),
                password: _adminPasswordController.text,
              ),
            ),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final selectableWorkTypes = WorkType.selectableValues;

    return Scaffold(
      appBar: AppBar(title: const Text('Register Organisation')),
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
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Set up a new organisation workspace and its initial administrator account.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontSize: 13,
                              ),
                        ),
                        const SizedBox(height: 20),
                        _SectionHeader(title: 'Organisation Details'),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _orgNameController,
                          label: 'Organisation Name',
                          hint: 'Acme Corporation',
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.business_outlined),
                          validator: (v) => Validators.requiredField(
                            v,
                            label: 'Organisation name',
                          ),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _descriptionController,
                          label: 'Description',
                          hint: 'What does your organisation work on?',
                          maxLines: 2,
                          textInputAction: TextInputAction.next,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        DropdownButtonFormField<WorkType>(
                          initialValue: _workType,
                          decoration: const InputDecoration(
                            labelText: 'Work Type',
                            prefixIcon: Icon(Icons.category_outlined),
                          ),
                          items: selectableWorkTypes
                              .map(
                                (w) => DropdownMenuItem(
                                  value: w,
                                  child: Text(w.label),
                                ),
                              )
                              .toList(),
                          onChanged: isSubmitting
                              ? null
                              : (val) {
                                  if (val != null) {
                                    setState(() => _workType = val);
                                  }
                                },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _industryController,
                          label: 'Industry',
                          hint: 'Enterprise SaaS',
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.work_outline),
                          validator: (v) =>
                              Validators.requiredField(v, label: 'Industry'),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _websiteController,
                          label: 'Website (optional)',
                          hint: 'https://acme.com',
                          keyboardType: TextInputType.url,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.language_outlined),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _orgEmailController,
                          label: 'Organisation Email (optional)',
                          hint: 'contact@acme.com',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.alternate_email),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return null;
                            return Validators.email(v);
                          },
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 22),
                        _SectionHeader(title: 'Location'),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _addressController,
                          label: 'Street Address (optional)',
                          hint: '123 Tech Park',
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.location_on_outlined),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                controller: _cityController,
                                label: 'City',
                                hint: 'Bengaluru',
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                    Validators.requiredField(v, label: 'City'),
                                enabled: !isSubmitting,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: AppTextField(
                                controller: _stateController,
                                label: 'State',
                                hint: 'Karnataka',
                                textInputAction: TextInputAction.next,
                                validator: (v) =>
                                    Validators.requiredField(v, label: 'State'),
                                enabled: !isSubmitting,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _countryController,
                          label: 'Country',
                          hint: 'India',
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              Validators.requiredField(v, label: 'Country'),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 22),
                        _SectionHeader(title: 'Organisation Admin Account'),
                        const SizedBox(height: 12),
                        AppTextField(
                          controller: _adminNameController,
                          label: 'Admin Full Name',
                          hint: 'Jane Doe',
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.person_outline),
                          validator: Validators.name,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _adminEmailController,
                          label: 'Admin Email',
                          hint: 'jane@acme.com',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          prefixIcon: const Icon(Icons.email_outlined),
                          validator: Validators.email,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _adminPasswordController,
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
                          validator: Validators.password,
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _confirmPasswordController,
                          label: 'Confirm Password',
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
                            _adminPasswordController.text,
                          ),
                          enabled: !isSubmitting,
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: 'Register Organisation',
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
    );
  }
}
