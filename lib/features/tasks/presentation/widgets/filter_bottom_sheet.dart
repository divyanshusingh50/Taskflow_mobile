import 'package:flutter/material.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/features/projects/data/models/project_model.dart';
import 'package:taskflow_mobile/features/tasks/presentation/bloc/tasks_bloc.dart';

class FilterBottomSheet extends StatefulWidget {
  const FilterBottomSheet({
    super.key,
    required this.initialFilters,
    required this.projects,
  });

  final TaskFilterOptions initialFilters;
  final List<ProjectModel> projects;

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  late TaskFilterOptions _filters;
  late TextEditingController _tagsController;

  @override
  void initState() {
    super.initState();
    _filters = widget.initialFilters;
    _tagsController = TextEditingController(
      text: widget.initialFilters.tags.join(', '),
    );
  }

  @override
  void dispose() {
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickDueRange() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      initialDateRange: _filters.dueAfter != null && _filters.dueBefore != null
          ? DateTimeRange(start: _filters.dueAfter!, end: _filters.dueBefore!)
          : null,
    );
    if (range != null) {
      setState(() {
        _filters = _filters.copyWith(
          dueAfter: range.start,
          dueBefore: range.end,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter & Sort Tasks',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(const TaskFilterOptions());
                  },
                  child: const Text('Reset'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.projects.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                initialValue: _filters.projectId,
                decoration: const InputDecoration(labelText: 'Project'),
                items: [
                  const DropdownMenuItem(value: null, child: Text('All projects')),
                  ...widget.projects.map(
                    (p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (value) {
                  setState(() {
                    _filters = _filters.copyWith(
                      projectId: value,
                      clearProjectId: value == null,
                    );
                  });
                },
              ),
              const SizedBox(height: 12),
            ],
            const Text('Status', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filters.status == null,
                  onSelected: (_) => setState(
                    () => _filters = _filters.copyWith(clearStatus: true),
                  ),
                ),
                ...[TaskStatus.todo, TaskStatus.inProgress, TaskStatus.completed]
                    .map(
                  (s) => FilterChip(
                    label: Text(s.label),
                    selected: _filters.status == s,
                    onSelected: (_) => setState(
                      () => _filters = _filters.copyWith(status: s),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('Priority', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterChip(
                  label: const Text('All'),
                  selected: _filters.priority == null,
                  onSelected: (_) => setState(
                    () => _filters = _filters.copyWith(clearPriority: true),
                  ),
                ),
                ...[TaskPriority.low, TaskPriority.medium, TaskPriority.high]
                    .map(
                  (p) => FilterChip(
                    label: Text(p.label),
                    selected: _filters.priority == p,
                    onSelected: (_) => setState(
                      () => _filters = _filters.copyWith(priority: p),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Overdue tasks only'),
              value: _filters.overdueOnly,
              onChanged: (value) => setState(
                () => _filters = _filters.copyWith(overdueOnly: value),
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.date_range_outlined),
              title: Text(
                _filters.dueAfter != null && _filters.dueBefore != null
                    ? '${DateFormatter.formatDate(_filters.dueAfter)} - ${DateFormatter.formatDate(_filters.dueBefore)}'
                    : 'Due date range (optional)',
              ),
              trailing: _filters.dueAfter != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(
                        () => _filters = _filters.copyWith(
                          clearDueAfter: true,
                          clearDueBefore: true,
                        ),
                      ),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _pickDueRange,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _tagsController,
              decoration: const InputDecoration(
                labelText: 'Tags (comma-separated)',
                hintText: 'flutter, auth',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _filters.sort,
              decoration: const InputDecoration(labelText: 'Sort by'),
              items: const [
                DropdownMenuItem(value: 'newest', child: Text('Newest')),
                DropdownMenuItem(value: 'oldest', child: Text('Oldest')),
                DropdownMenuItem(value: 'dueDate', child: Text('Due date')),
                DropdownMenuItem(value: 'priority', child: Text('Priority')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _filters = _filters.copyWith(sort: value));
                }
              },
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Apply Filters',
              onPressed: () {
                final tags = _tagsController.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                Navigator.of(context).pop(_filters.copyWith(tags: tags));
              },
            ),
          ],
        ),
      ),
    );
  }
}
