import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:taskflow_mobile/app/dependency_injection.dart';
import 'package:taskflow_mobile/app/route_paths.dart';
import 'package:taskflow_mobile/core/models/enums.dart';
import 'package:taskflow_mobile/core/theme/app_colors.dart';
import 'package:taskflow_mobile/core/utils/date_formatter.dart';
import 'package:taskflow_mobile/core/utils/validators.dart';
import 'package:taskflow_mobile/core/widgets/app_button.dart';
import 'package:taskflow_mobile/core/widgets/app_text_field.dart';
import 'package:taskflow_mobile/core/widgets/state_views.dart';
import 'package:taskflow_mobile/core/widgets/user_avatar.dart';
import 'package:taskflow_mobile/features/auth/data/models/user_model.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:taskflow_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:taskflow_mobile/features/organisations/data/models/organisation_model.dart';
import 'package:taskflow_mobile/features/organisations/data/repositories/organisation_repository.dart';
import 'package:taskflow_mobile/features/profile/data/repositories/profile_repository.dart';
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

  void _saveProfile(String uid) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final imageUrl = _imageUrlController.text.trim();
    context.read<ProfileBloc>().add(
          ProfileUpdateSubmitted(
            uid: uid,
            name: _nameController.text.trim(),
            profileImage: imageUrl.isEmpty ? null : imageUrl,
          ),
        );
  }

  Future<void> _showTeamDirectory() async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        maxChildSize: 0.9,
        builder: (context, scrollController) {
          return FutureBuilder<List<UserModel>>(
            future: sl<ProfileRepository>().getAllUsers(forceRefresh: true),
            builder: (context, snapshot) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Team Directory',
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Expanded(
                        child: AppLoader(message: 'Loading users...'),
                      )
                    else if (snapshot.hasError)
                      Expanded(
                        child: ErrorStateView(
                          message: snapshot.error.toString(),
                        ),
                      )
                    else if ((snapshot.data ?? []).isEmpty)
                      const Expanded(
                        child: EmptyStateView(
                          title: 'No users found',
                          message: 'No team members returned from /api/user.',
                        ),
                      )
                    else
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          itemCount: snapshot.data!.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, idx) {
                            final member = snapshot.data![idx];
                            return ListTile(
                              leading: UserAvatar(
                                name: member.name,
                                imageUrl: member.profileImage,
                              ),
                              title: Text(member.name),
                              subtitle: Text(member.email),
                              trailing: Chip(
                                label: Text(member.role.label),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showOrganisationDialog(UserModel user) async {
    final orgId = user.organisationId;
    if (orgId.isEmpty || !sl.isRegistered<OrganisationRepository>()) {
      return;
    }
    final orgRepo = sl<OrganisationRepository>();
    late final OrganisationModel org;
    try {
      org = await orgRepo.getOrganisationById(orgId);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load organisation details: $e')),
      );
      return;
    }
    if (!mounted) return;

    final nameCtrl = TextEditingController(text: org.name);
    final descCtrl = TextEditingController(text: org.description);
    final industryCtrl = TextEditingController(text: org.industry);
    final cityCtrl = TextEditingController(text: org.location.city);
    final stateCtrl = TextEditingController(text: org.location.state);
    final countryCtrl = TextEditingController(text: org.location.country);
    final formKey = GlobalKey<FormState>();
    var selectedWorkType =
        org.workType == WorkType.unknown ? WorkType.itSoftware : org.workType;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(sheetCtx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        user.isAdmin ? 'Organisation Details (Admin)' : 'Organisation',
                        style: Theme.of(sheetCtx)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: nameCtrl,
                        label: 'Name',
                        enabled: user.isAdmin && !saving,
                        validator: (v) =>
                            Validators.requiredField(v, label: 'Name'),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: descCtrl,
                        label: 'Description',
                        maxLines: 2,
                        enabled: user.isAdmin && !saving,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<WorkType>(
                        initialValue: selectedWorkType,
                        decoration:
                            const InputDecoration(labelText: 'Work Type'),
                        items: WorkType.values
                            .where((w) => w != WorkType.unknown)
                            .map(
                              (w) => DropdownMenuItem(
                                value: w,
                                child: Text(w.label),
                              ),
                            )
                            .toList(),
                        onChanged: user.isAdmin && !saving
                            ? (v) {
                                if (v != null) {
                                  setSheetState(() => selectedWorkType = v);
                                }
                              }
                            : null,
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: industryCtrl,
                        label: 'Industry',
                        enabled: user.isAdmin && !saving,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: cityCtrl,
                              label: 'City',
                              enabled: user.isAdmin && !saving,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppTextField(
                              controller: stateCtrl,
                              label: 'State',
                              enabled: user.isAdmin && !saving,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: countryCtrl,
                        label: 'Country',
                        enabled: user.isAdmin && !saving,
                      ),
                      if (user.isAdmin) ...[
                        const SizedBox(height: 18),
                        PrimaryButton(
                          label: 'Save Organisation',
                          isLoading: saving,
                          onPressed: () async {
                            if (!(formKey.currentState?.validate() ?? false)) {
                              return;
                            }
                            setSheetState(() => saving = true);
                            try {
                              await orgRepo.updateOrganisation(
                                orgId,
                                OrganisationUpdateRequest(
                                  name: nameCtrl.text.trim(),
                                  description: descCtrl.text.trim(),
                                  workType: selectedWorkType,
                                  industry: industryCtrl.text.trim(),
                                  location: LocationModel(
                                    address: org.location.address,
                                    city: cityCtrl.text.trim(),
                                    state: stateCtrl.text.trim(),
                                    country: countryCtrl.text.trim(),
                                  ),
                                ),
                              );
                              if (mounted) {
                                context
                                    .read<ProfileBloc>()
                                    .add(const ProfileRequested());
                              }
                              if (sheetCtx.mounted) {
                                Navigator.of(sheetCtx).pop();
                              }
                            } catch (e) {
                              setSheetState(() => saving = false);
                              if (sheetCtx.mounted) {
                                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                  SnackBar(content: Text('$e')),
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    descCtrl.dispose();
    industryCtrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    countryCtrl.dispose();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to log out of TaskFlow?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      context.read<AuthBloc>().add(const LogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final cachedUser = authState is AuthAuthenticated ? authState.user : null;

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
              padding: const EdgeInsets.all(16),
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
                              radius: 40,
                            ),
                            if (_isEditing)
                              IconButton.filled(
                                onPressed: _pickImage,
                                icon: const Icon(
                                  Icons.camera_alt_outlined,
                                  size: 18,
                                ),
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
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Member since ${DateFormatter.formatDate(user.createdAt)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            Chip(
                              avatar: Icon(
                                user.isAdmin
                                    ? Icons.admin_panel_settings_outlined
                                    : Icons.person_outline,
                                size: 16,
                              ),
                              label: Text(user.role.label),
                            ),
                            if (user.displayOrganisationName.isNotEmpty)
                              ActionChip(
                                avatar: (user.organisation?.logo != null &&
                                        user.organisation!.logo!.isNotEmpty)
                                    ? CircleAvatar(
                                        backgroundImage: NetworkImage(
                                          user.organisation!.logo!,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.business_outlined,
                                        size: 16,
                                      ),
                                label: Text(user.displayOrganisationName),
                                onPressed: () => _showOrganisationDialog(user),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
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
                            const SizedBox(height: 14),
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
                                        : () => setState(
                                              () => _isEditing = false,
                                            ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: PrimaryButton(
                                    label: 'Save',
                                    isLoading: state.status ==
                                        ProfileStatus.submitting,
                                    onPressed: () => _saveProfile(user.id),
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
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? AppColors.cardDark
                              : AppColors.primaryLight,
                      foregroundColor:
                          Theme.of(context).brightness == Brightness.dark
                              ? AppColors.bg
                              : AppColors.primary,
                      side: BorderSide(
                        color: Theme.of(context).brightness == Brightness.dark
                            ? AppColors.borderDark
                            : AppColors.border,
                      ),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () => setState(() => _isEditing = true),
                    child: const Text(
                      'Edit profile',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 14),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.group_outlined),
                        title: const Text('Team directory'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _showTeamDirectory,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.history),
                        title: const Text('Activity history'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(RoutePaths.activity),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.settings_outlined),
                        title: const Text('Settings'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.push(RoutePaths.settings),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.dark
                            ? AppColors.primary
                            : AppColors.dark,
                    foregroundColor: AppColors.bg,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _confirmLogout,
                  child: const Text(
                    'Log out',
                    style: TextStyle(fontWeight: FontWeight.w600),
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
