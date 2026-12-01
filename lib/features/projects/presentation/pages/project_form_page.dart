import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/core/constants/app_constants.dart';
import 'package:taskflow_mobile/core/errors/failure.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/color_utils.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/projects/data/repositories/projects_repository.dart';
import 'package:taskflow_mobile/features/projects/presentation/bloc/projects_bloc.dart';

class ProjectFormPage extends StatefulWidget {
  const ProjectFormPage({super.key, this.projectId});

  final String? projectId;

  bool get isEditMode => projectId != null;

  @override
  State<ProjectFormPage> createState() => _ProjectFormPageState();
}

class _ProjectFormPageState extends State<ProjectFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _selectedColor = AppConstants.projectColorSwatches.first;
  bool _isLoadingInitial = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    if (widget.isEditMode) {
      _loadProject();
    }
  }

  Future<void> _loadProject() async {
    setState(() {
      _isLoadingInitial = true;
      _loadError = null;
    });
    try {
      final project =
          await sl<ProjectsRepository>().getProjectById(widget.projectId!);
      if (mounted) {
        setState(() {
          _nameController.text = project.name;
          _descriptionController.text = project.description ?? '';
          _selectedColor =
              project.color ?? AppConstants.projectColorSwatches.first;
          _isLoadingInitial = false;
        });
      }
    } on Failure catch (f) {
      if (mounted) {
        setState(() {
          _loadError = f.message;
          _isLoadingInitial = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ownerId = context.read<AuthBloc>().currentUser?.id;
    context.read<ProjectsBloc>().add(
          ProjectSaved(
            projectId: widget.projectId,
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            ownerId: ownerId,
            color: _selectedColor,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Project' : 'Create Project'),
      ),
      body: _isLoadingInitial
          ? const AppLoader(message: 'Loading project...')
          : _loadError != null
              ? ErrorStateView(message: _loadError!, onRetry: _loadProject)
              : BlocConsumer<ProjectsBloc, ProjectsState>(
                  listener: (context, state) {
                    if (state.status == ProjectsLoadStatus.submitted &&
                        state.lastSavedProject != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            widget.isEditMode
                                ? 'Project updated'
                                : 'Project created',
                          ),
                        ),
                      );
                      context.pop(true);
                    } else if (state.status == ProjectsLoadStatus.failure &&
                        state.errorMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(state.errorMessage!),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  },
                  builder: (context, state) {
                    final isSubmitting =
                        state.status == ProjectsLoadStatus.submitting;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AppTextField(
                              controller: _nameController,
                              label: 'Project name',
                              hint: 'Mobile App Revamp',
                              validator: Validators.projectName,
                              enabled: !isSubmitting,
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _descriptionController,
                              label: 'Description (optional)',
                              hint: 'What is this project about?',
                              maxLines: 4,
                              enabled: !isSubmitting,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Project color',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: AppConstants.projectColorSwatches
                                  .map((hex) {
                                final isSelected = _selectedColor == hex;
                                final color = ColorUtils.fromHex(hex);
                                return GestureDetector(
                                  onTap: isSubmitting
                                      ? null
                                      : () => setState(
                                            () => _selectedColor = hex,
                                          ),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: isSelected
                                          ? Border.all(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                              width: 3,
                                            )
                                          : null,
                                    ),
                                    child: isSelected
                                        ? const Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 20,
                                          )
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 28),
                            PrimaryButton(
                              label: widget.isEditMode
                                  ? 'Save Changes'
                                  : 'Create Project',
                              isLoading: isSubmitting,
                              onPressed: _submit,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
