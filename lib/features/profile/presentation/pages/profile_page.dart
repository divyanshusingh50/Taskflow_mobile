import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/profile/presentation/bloc/profile_bloc.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _imageUrlController = TextEditingController();
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    context.read<ProfileBloc>().add(const ProfileRequested());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Image selected locally. Enter an image URL or configure backend upload support to persist.',
          ),
        ),
      );
    }
  }

  void _saveProfile() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final imageUrl = _imageUrlController.text.trim();
    context.read<ProfileBloc>().add(
          ProfileUpdateSubmitted(
            name: _nameController.text.trim(),
            profileImage: imageUrl.isEmpty ? null : imageUrl,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final cachedUser =
        authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(RoutePaths.settings),
          ),
        ],
      ),
      body: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (state.status == ProfileStatus.saved && state.user != null) {
            context.read<AuthBloc>().add(SessionUserUpdated(state.user!));
            setState(() => _isEditing = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile updated successfully')),
            );
          } else if (state.status == ProfileStatus.failure &&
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
          final user = state.user ?? cachedUser;
          if (state.status == ProfileStatus.loading && user == null) {
            return const AppLoader(message: 'Loading profile...');
          }
          if (state.status == ProfileStatus.failure && user == null) {
            return ErrorStateView(
              message: state.errorMessage ?? 'Unable to load profile',
              onRetry: () =>
                  context.read<ProfileBloc>().add(const ProfileRequested()),
            );
          }
          if (user == null) {
            return const EmptyStateView(
              title: 'No profile data',
              message: 'Please sign in again to view your profile.',
            );
          }

          if (!_isEditing) {
            _nameController.text = user.name;
            _imageUrlController.text = user.profileImage ?? '';
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<ProfileBloc>().add(const ProfileRequested());
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            UserAvatar(
                              name: user.name,
                              imageUrl: user.profileImage,
                              radius: 42,
                            ),
                            if (_isEditing)
                              IconButton.filled(
                                onPressed: _pickImage,
                                icon: const Icon(Icons.camera_alt_outlined,
                                    size: 18),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          user.name,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          user.email,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Chip(
                          label: Text(
                            'Role: ${user.role.name.toUpperCase()}',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Joined ${DateFormatter.formatDate(user.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isEditing)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Edit Profile',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _nameController,
                              label: 'Full name',
                              validator: Validators.name,
                              enabled: state.status != ProfileStatus.submitting,
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _imageUrlController,
                              label: 'Profile image URL (optional)',
                              hint: 'https://...',
                              keyboardType: TextInputType.url,
                              enabled: state.status != ProfileStatus.submitting,
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Cancel',
                                    onPressed: state.status ==
                                            ProfileStatus.submitting
                                        ? null
                                        : () => setState(() => _isEditing = false),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: PrimaryButton(
                                    label: 'Save',
                                    isLoading: state.status ==
                                        ProfileStatus.submitting,
                                    onPressed: _saveProfile,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  PrimaryButton(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    onPressed: () => setState(() => _isEditing = true),
                  ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.history),
                        title: const Text('Activity Log'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(RoutePaths.activity),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: const Text('Settings & Password'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(RoutePaths.settings),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
