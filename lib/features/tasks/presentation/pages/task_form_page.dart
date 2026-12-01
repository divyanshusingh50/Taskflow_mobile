import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/task_form_bloc.dart';

class TaskFormPage extends StatefulWidget {
  const TaskFormPage({
    super.key,
    this.taskId,
    this.initialProjectId,
  });

  final String? taskId;
  final String? initialProjectId;

  bool get isEditMode => taskId != null;

  @override
  State<TaskFormPage> createState() => _TaskFormPageState();
}

class _TaskFormPageState extends State<TaskFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();

  String? _selectedProjectId;
  String? _selectedAssigneeId;
  TaskPriority _priority = TaskPriority.medium;
  TaskStatus _status = TaskStatus.todo;
  DateTime? _dueDate;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    context.read<TaskFormBloc>().add(
          TaskFormInitialized(
            taskId: widget.taskId,
            initialProjectId: widget.initialProjectId,
          ),
        );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedProjectId == null || _selectedProjectId!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a project')),
      );
      return;
    }
    final tags = _tagsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    final createdBy = context.read<AuthBloc>().currentUser?.id ?? '';

    context.read<TaskFormBloc>().add(
          TaskFormSubmitted(
            taskId: widget.taskId,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            projectId: _selectedProjectId!,
            createdBy: createdBy,
            assignedTo: _selectedAssigneeId,
            priority: _priority,
            status: _status,
            dueDate: _dueDate,
            tags: tags,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Task' : 'Create Task'),
      ),
      body: BlocConsumer<TaskFormBloc, TaskFormState>(
        listener: (context, state) {
          if (state.status == TaskFormStatus.ready && !_prefilled) {
            _prefilled = true;
            _selectedProjectId = state.selectedProjectId;
            final existing = state.existingTask;
            if (existing != null) {
              _titleController.text = existing.title;
              _descriptionController.text = existing.description ?? '';
              _tagsController.text = existing.tags.join(', ');
              _selectedAssigneeId = existing.assignedTo?.id;
              _priority = existing.priority == TaskPriority.unknown
                  ? TaskPriority.medium
                  : existing.priority;
              _status = existing.status == TaskStatus.unknown
                  ? TaskStatus.todo
                  : existing.status;
              _dueDate = existing.dueDate?.toLocal();
            }
          } else if (state.status == TaskFormStatus.saved) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(widget.isEditMode ? 'Task updated' : 'Task created'),
              ),
            );
            context.pop(true);
          } else if (state.errorMessage != null &&
              state.status != TaskFormStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.status == TaskFormStatus.loading) {
            return const AppLoader(message: 'Loading form...');
          }
          if (state.status == TaskFormStatus.failure) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load form data.',
              onRetry: () => context.read<TaskFormBloc>().add(
                    TaskFormInitialized(
                      taskId: widget.taskId,
                      initialProjectId: widget.initialProjectId,
                    ),
                  ),
            );
          }
          if (state.projects.isEmpty) {
            return const EmptyStateView(
              title: 'No active projects',
              message: 'Create a project first before adding tasks.',
            );
          }

          final isSubmitting = state.status == TaskFormStatus.submitting;
          // Ensure selected assignee still exists in current project's assignable users
          final validUserIds =
              state.assignableUsers.map((u) => u.id).toSet();
          final effectiveAssignee = validUserIds.contains(_selectedAssigneeId)
              ? _selectedAssigneeId
              : null;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    controller: _titleController,
                    label: 'Task title',
                    hint: 'Implement login flow',
                    validator: Validators.taskTitle,
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _descriptionController,
                    label: 'Description (optional)',
                    maxLines: 4,
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedProjectId,
                    decoration: const InputDecoration(labelText: 'Project'),
                    items: state.projects
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: widget.isEditMode || isSubmitting
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _selectedProjectId = value;
                                _selectedAssigneeId = null;
                              });
                              context
                                  .read<TaskFormBloc>()
                                  .add(TaskFormProjectSelected(value));
                            }
                          },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String?>(
                    initialValue: effectiveAssignee,
                    decoration: const InputDecoration(labelText: 'Assignee'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Unassigned'),
                      ),
                      ...state.assignableUsers.map(
                        (u) => DropdownMenuItem(
                          value: u.id,
                          child: Text(u.name),
                        ),
                      ),
                    ],
                    onChanged: isSubmitting
                        ? null
                        : (value) => setState(() => _selectedAssigneeId = value),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<TaskPriority>(
                          initialValue: _priority,
                          decoration:
                              const InputDecoration(labelText: 'Priority'),
                          items: const [
                            DropdownMenuItem(
                              value: TaskPriority.low,
                              child: Text('Low'),
                            ),
                            DropdownMenuItem(
                              value: TaskPriority.medium,
                              child: Text('Medium'),
                            ),
                            DropdownMenuItem(
                              value: TaskPriority.high,
                              child: Text('High'),
                            ),
                          ],
                          onChanged: isSubmitting
                              ? null
                              : (v) {
                                  if (v != null) setState(() => _priority = v);
                                },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<TaskStatus>(
                          initialValue: _status,
                          decoration: const InputDecoration(labelText: 'Status'),
                          items: const [
                            DropdownMenuItem(
                              value: TaskStatus.todo,
                              child: Text('To do'),
                            ),
                            DropdownMenuItem(
                              value: TaskStatus.inProgress,
                              child: Text('In progress'),
                            ),
                            DropdownMenuItem(
                              value: TaskStatus.completed,
                              child: Text('Completed'),
                            ),
                          ],
                          onChanged: isSubmitting
                              ? null
                              : (v) {
                                  if (v != null) setState(() => _status = v);
                                },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_today_outlined),
                      title: Text(
                        _dueDate == null
                            ? 'Due date (optional)'
                            : 'Due: ${DateFormatter.formatDate(_dueDate)}',
                      ),
                      trailing: _dueDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: isSubmitting
                                  ? null
                                  : () => setState(() => _dueDate = null),
                            )
                          : const Icon(Icons.chevron_right),
                      onTap: isSubmitting ? null : _pickDueDate,
                    ),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _tagsController,
                    label: 'Tags (comma-separated)',
                    hint: 'flutter, authentication',
                    enabled: !isSubmitting,
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: widget.isEditMode ? 'Save Changes' : 'Create Task',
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
