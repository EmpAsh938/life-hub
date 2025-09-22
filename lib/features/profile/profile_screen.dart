import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifehub/core/theme/app_theme.dart';
import 'package:lifehub/core/utils/hive_service.dart';
import 'package:hive/hive.dart';
import 'package:lifehub/core/constants/app_constants.dart';
import 'package:lifehub/shared/providers/currency_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:lifehub/features/notifications/notifications_screen.dart';

final themeProvider = StateNotifierProvider<ThemeNotifier, bool>((ref) {
  return ThemeNotifier();
});

final notificationProvider = StateNotifierProvider<NotificationNotifier, bool>((
  ref,
) {
  return NotificationNotifier();
});

class ThemeNotifier extends StateNotifier<bool> {
  ThemeNotifier() : super(false) {
    _loadTheme();
  }

  void _loadTheme() {
    final isDark = HiveService.settingsBox.get(
      'isDarkMode',
      defaultValue: false,
    );
    state = isDark;
  }

  void toggleTheme() {
    state = !state;
    HiveService.settingsBox.put('isDarkMode', state);
  }
}

class NotificationNotifier extends StateNotifier<bool> {
  NotificationNotifier() : super(true) {
    _loadNotificationSettings();
  }

  void _loadNotificationSettings() {
    final enabled = HiveService.settingsBox.get(
      'notificationsEnabled',
      defaultValue: true,
    );
    state = enabled;
  }

  void toggleNotifications() {
    state = !state;
    HiveService.settingsBox.put('notificationsEnabled', state);
  }
}

Future<void> clearUserDataFromSupabase() async {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) return;
  final tables = [
    'user_settings',
    'budget_categories',
    'financial_plans',
    'tasks',
    'habits',
    'journal_entries',
    'finance_entries',
    // Add any other user-specific tables here
  ];
  for (final table in tables) {
    await Supabase.instance.client.from(table).delete().eq('user_id', user.id);
  }
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  File? _profileImage;
  bool _isUploading = false;
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    final isDarkMode = ref.watch(themeProvider);
    final notificationsEnabled = ref.watch(notificationProvider);
    final selectedCurrency = ref.watch(currencyProvider);
    final user = Supabase.instance.client.auth.currentUser;
    final userMetadata = user?.userMetadata ?? {};
    final profileImageUrl = userMetadata['profile_image_url'] as String?;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProfileCard(context, profileImageUrl),
            const SizedBox(height: 16),
            _buildSettingsSection('Appearance', [
              _buildSettingTile(
                context,
                'Dark Mode',
                'Toggle between light and dark theme',
                Icons.dark_mode,
                Switch(
                  value: isDarkMode,
                  onChanged: (value) {
                    ref.read(themeProvider.notifier).toggleTheme();
                    _showSnackBar(
                      context,
                      value ? 'Dark mode enabled' : 'Light mode enabled',
                    );
                  },
                ),
              ),
              _buildSettingTile(
                context,
                'Currency',
                'Select your preferred currency',
                Icons.attach_money,
                DropdownButton<String>(
                  value: selectedCurrency,
                  items: AppConstants.currencyList
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      ref.read(currencyProvider.notifier).setCurrency(value);
                      _showSnackBar(context, 'Currency set to $value');
                    }
                  },
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _buildSettingsSection('Notifications', [
              // _buildSettingTile(
              //   context,
              //   'Enable Notifications',
              //   'Receive reminders for tasks and habits',
              //   Icons.notifications,
              //   Switch(
              //     value: notificationsEnabled,
              //     onChanged: (value) {
              //       ref
              //           .read(notificationProvider.notifier)
              //           .toggleNotifications();
              //       _showSnackBar(
              //         context,
              //         value
              //             ? 'Notifications enabled'
              //             : 'Notifications disabled',
              //       );
              //     },
              //   ),
              // ),
              _buildSettingTile(
                context,
                'Notifications',
                'View all scheduled notifications',
                Icons.notifications_active,
                const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => NotificationsScreen(),
                    ),
                  );
                },
              ),
            ]),
            const SizedBox(height: 16),
            _buildSettingsSection('Data Management', [
              // _buildSettingTile(
              //   context,
              //   'Export Data',
              //   'Export your data as JSON file',
              //   Icons.download,
              //   const Icon(Icons.chevron_right),
              //   onTap: () => _showExportDialog(context),
              // ),
              // _buildSettingTile(
              //   context,
              //   'Import Data',
              //   'Import data from JSON file',
              //   Icons.upload,
              //   const Icon(Icons.chevron_right),
              //   onTap: () => _showImportDialog(context),
              // ),
              _buildSettingTile(
                context,
                'Clear All Data',
                'Delete all your data permanently',
                Icons.delete_forever,
                const Icon(Icons.chevron_right),
                onTap: () => _showClearDataDialog(context),
              ),
            ]),
            const SizedBox(height: 16),
            _buildSettingsSection('About', [
              _buildSettingTile(
                context,
                'App Version',
                'LifeHub v1.0.0',
                Icons.info,
                const SizedBox.shrink(),
              ),
              _buildSettingTile(
                context,
                'Privacy Policy',
                'Read our privacy policy',
                Icons.privacy_tip,
                const Icon(Icons.chevron_right),
                onTap: () => _showPrivacyPolicy(context),
              ),
              _buildSettingTile(
                context,
                'Terms of Service',
                'Read our terms of service',
                Icons.description,
                const Icon(Icons.chevron_right),
                onTap: () => _showTermsOfService(context),
              ),
            ]),
            const SizedBox(height: 32),
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.logout),
                label: const Text('Sign Out'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 14,
                  ),
                  textStyle: const TextStyle(fontWeight: FontWeight.bold),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  if (context.mounted) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Signed out successfully')),
                    );
                  }
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: Colors.white70,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withOpacity(0.3),
    );
  }

  Widget _buildProfileActionButton(
    BuildContext context,
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1),
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsSection(String title, List<Widget> children) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context,
    String title,
    String subtitle,
    IconData icon,
    Widget trailing, {
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.darkPrimaryColor),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing,
      onTap: onTap,
    );
  }

  Widget _buildProfileCard(BuildContext context, String? profileImageUrl) {
    final user = Supabase.instance.client.auth.currentUser;
    final userEmail = user?.email ?? 'user@example.com';
    final userName = user?.userMetadata?['name'] ?? 'LifeHub User';
    final userBio = user?.userMetadata?['bio'] ?? '';
    final userPhone = user?.userMetadata?['phone'] ?? '';
    final userInitials = _getUserInitials(userName);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              children: [
                Stack(
                  children: [
                    _isUploading
                        ? const SizedBox(
                            width: 80,
                            height: 80,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        : profileImageUrl != null && profileImageUrl.isNotEmpty
                        ? CircleAvatar(
                            radius: 40,
                            backgroundImage: NetworkImage(profileImageUrl),
                            backgroundColor: Colors.white.withOpacity(0.2),
                          )
                        : Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.3),
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                userInitials,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _isUploading
                            ? null
                            : () => _pickAndUploadProfileImage(context),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          padding: const EdgeInsets.all(6),
                          child: const Icon(
                            Icons.camera_alt,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Animated name
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 600),
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(20 * (1 - value), 0),
                            child: Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Animated email
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: 1),
                        duration: const Duration(milliseconds: 800),
                        builder: (context, value, child) => Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(20 * (1 - value), 0),
                            child: Text(
                              userEmail,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Bio or Member since
                      if (userBio.isNotEmpty) ...[
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1000),
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(20 * (1 - value), 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Text(
                                  userBio,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 1000),
                          builder: (context, value, child) => Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(20 * (1 - value), 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Member since  ${_getMemberSince()}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Edit button
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1200),
                  builder: (context, value, child) => Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: value,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          onPressed: () => _showEditProfileDialog(context),
                          icon: const Icon(
                            Icons.edit,
                            color: Colors.white,
                            size: 20,
                          ),
                          tooltip: 'Edit Profile',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final currentName = user?.userMetadata?['name'] ?? '';
    final currentEmail = user?.email ?? '';
    final currentProfileImageUrl =
        user?.userMetadata?['profile_image_url'] as String?;

    final nameController = TextEditingController(text: currentName);
    final bioController = TextEditingController(
      text: user?.userMetadata?['bio'] ?? '',
    );
    final phoneController = TextEditingController(
      text: user?.userMetadata?['phone'] ?? '',
    );
    File? modalProfileImage;
    String? modalProfileImageUrl = currentProfileImageUrl;
    bool isUploading = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Row(
              children: [
                Icon(
                  Icons.edit,
                  color: Theme.of(context).colorScheme.primary,
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Text('Edit Profile'),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile Picture Section
                  Center(
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            if (isUploading)
                              const SizedBox(
                                width: 100,
                                height: 100,
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else if (modalProfileImage != null)
                              CircleAvatar(
                                radius: 50,
                                backgroundImage: FileImage(modalProfileImage!),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.1),
                              )
                            else if ((modalProfileImageUrl ?? '').isNotEmpty)
                              CircleAvatar(
                                radius: 50,
                                backgroundImage: NetworkImage(
                                  modalProfileImageUrl ?? '',
                                ),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.1),
                              )
                            else
                              Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.primary.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary.withOpacity(0.3),
                                    width: 3,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    _getUserInitials(
                                      nameController.text.isNotEmpty
                                          ? nameController.text
                                          : 'User',
                                    ),
                                    style: TextStyle(
                                      fontSize: 36,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: GestureDetector(
                                onTap: isUploading
                                    ? null
                                    : () async {
                                        final pickedFile = await _picker
                                            .pickImage(
                                              source: ImageSource.gallery,
                                            );
                                        if (pickedFile == null) return;
                                        setState(() {
                                          isUploading = true;
                                        });
                                        final file = File(pickedFile.path);
                                        final fileName =
                                            '${user?.id}/profile.jpg';
                                        try {
                                          final storage = Supabase
                                              .instance
                                              .client
                                              .storage
                                              .from('profile');
                                          await storage.upload(
                                            fileName,
                                            file,
                                            fileOptions: const FileOptions(
                                              upsert: true,
                                            ),
                                          );
                                          final publicUrl = storage
                                              .getPublicUrl(fileName);
                                          setState(() {
                                            modalProfileImage = file;
                                            modalProfileImageUrl = publicUrl;
                                            isUploading = false;
                                          });
                                        } catch (e) {
                                          setState(() {
                                            isUploading = false;
                                          });
                                          _showSnackBar(
                                            context,
                                            'Failed to upload photo: $e',
                                          );
                                        }
                                      },
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  child: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap to change photo',
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Name Field
                  Text(
                    'Full Name',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(
                      hintText: 'Enter your full name',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Name is required';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Email Field (Read-only for now)
                  Text(
                    'Email',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    initialValue: currentEmail,
                    enabled: false,
                    decoration: InputDecoration(
                      hintText: 'Email address',
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(
                        context,
                      ).colorScheme.surface.withOpacity(0.5),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Email cannot be changed from this screen',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Phone Field
                  Text(
                    'Phone Number',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: phoneController,
                    decoration: InputDecoration(
                      hintText: 'Enter your phone number',
                      prefixIcon: const Icon(Icons.phone),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),

                  // Bio Field
                  Text(
                    'Bio',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: bioController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Tell us about yourself...',
                      prefixIcon: const Icon(Icons.info),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface,
                    ),
                    maxLength: 200,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${bioController.text.length}/200 characters',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) {
                    _showSnackBar(context, 'Name is required');
                    return;
                  }

                  try {
                    // If a new profile image was uploaded, update metadata
                    String? newProfileImageUrl = modalProfileImageUrl;
                    final user = Supabase.instance.client.auth.currentUser;
                    final updatedMetadata = {
                      ...?user?.userMetadata,
                      'name': nameController.text.trim(),
                      'bio': bioController.text.trim(),
                      'phone': phoneController.text.trim(),
                      'updated_at': DateTime.now().toIso8601String(),
                      if (newProfileImageUrl != null)
                        'profile_image_url': newProfileImageUrl,
                    };
                    await Supabase.instance.client.auth.updateUser(
                      UserAttributes(data: updatedMetadata),
                    );
                    await _updateUserProfile(
                      name: nameController.text.trim(),
                      bio: bioController.text.trim(),
                      phone: phoneController.text.trim(),
                    );
                    Navigator.of(context).pop();
                    _showSnackBar(context, 'Profile updated successfully!');
                  } catch (e) {
                    _showSnackBar(
                      context,
                      'Failed to update profile: ${e.toString()}',
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _updateUserProfile({
    required String name,
    required String bio,
    required String phone,
  }) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    // Update user metadata
    final updatedMetadata = {
      ...user.userMetadata ?? {},
      'name': name,
      'bio': bio,
      'phone': phone,
      'updated_at': DateTime.now().toIso8601String(),
    };

    // Update user profile in Supabase Auth
    final response = await Supabase.instance.client.auth.updateUser(
      UserAttributes(data: updatedMetadata),
    );

    if (response.user == null) {
      throw Exception('Failed to update user profile');
    }

    // Trigger UI refresh
    setState(() {});

    // Optionally, you can also update a separate user_profiles table
    // await Supabase.instance.client.from('user_profiles').upsert({
    //   'user_id': user.id,
    //   'name': name,
    //   'bio': bio,
    //   'phone': phone,
    //   'updated_at': DateTime.now().toIso8601String(),
    // });
  }

  void _showImagePickerDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Change Profile Photo'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Profile photo feature coming soon!'),
            SizedBox(height: 8),
            Text(
              'This will allow you to upload and crop a profile picture.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Profile photo feature coming soon!');
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAndUploadProfileImage(BuildContext context) async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile == null) return;
    setState(() {
      _isUploading = true;
    });
    final file = File(pickedFile.path);
    final fileName = '${user.id}/profile.jpg';
    try {
      final storage = Supabase.instance.client.storage.from('profile');
      await storage.upload(
        fileName,
        file,
        fileOptions: const FileOptions(upsert: true),
      );
      final publicUrl = storage.getPublicUrl(fileName);
      // Update user metadata
      final updatedMetadata = {
        ...?user.userMetadata,
        'profile_image_url': publicUrl,
      };
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: updatedMetadata),
      );
      setState(() {
        _isUploading = false;
      });
      // Refresh UI
      setState(() {});
      _showSnackBar(context, 'Profile photo updated!');
    } catch (e) {
      setState(() {
        _isUploading = false;
      });
      _showSnackBar(context, 'Failed to upload photo: $e');
    }
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Export Data'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Data export feature coming soon!'),
            SizedBox(height: 8),
            Text(
              'This will allow you to export all your tasks, habits, journal entries, and financial data as a JSON file.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Export feature coming soon!');
            },
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Import Data'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Data import feature coming soon!'),
            SizedBox(height: 8),
            Text(
              'This will allow you to import data from a previously exported JSON file.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _showSnackBar(context, 'Import feature coming soon!');
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }

  void _showClearDataDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Clear All Data'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning, color: Colors.orange, size: 48),
            SizedBox(height: 16),
            Text(
              'Are you sure you want to delete all your data?',
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              'This action cannot be undone. All your tasks, habits, journal entries, and financial data will be permanently deleted.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await clearUserDataFromSupabase();
              Navigator.of(context).pop();
              await Hive.close();
              await Hive.deleteFromDisk();
              Future.microtask(() async {
                final rootContext = Navigator.of(
                  context,
                  rootNavigator: true,
                ).context;
                if (rootContext.mounted) {
                  await showDialog(
                    context: rootContext,
                    builder: (ctx) => AlertDialog(
                      title: const Text('All Data Cleared'),
                      content: const Text(
                        'All data cleared. If you still see data, please close and reopen the app.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                }
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Privacy Policy'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'LifeHub Privacy Policy',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'Your privacy is important to us. LifeHub stores all your data locally on your device. We do not collect, store, or transmit any of your personal information to external servers.',
              ),
              SizedBox(height: 16),
              Text(
                'Data Storage:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('• All data is stored locally using Hive database'),
              Text('• No cloud synchronization (yet)'),
              Text('• No data is sent to external servers'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showTermsOfService(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Terms of Service'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'LifeHub Terms of Service',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text('By using LifeHub, you agree to these terms:'),
              SizedBox(height: 16),
              Text('• Use the app responsibly'),
              Text('• Keep your data secure'),
              Text('• Report any bugs or issues'),
              Text('• Respect the app\'s intended purpose'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  String _getUserInitials(String name) {
    final words = name.trim().split(' ');
    if (words.isEmpty) return 'U';
    if (words.length == 1) return words[0][0].toUpperCase();
    return '${words[0][0]}${words[1][0]}'.toUpperCase();
  }

  String _getMemberSince() {
    final now = DateTime.now();
    final months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[now.month - 1]} ${now.year}';
  }

  void _showStatsDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Your Statistics'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Detailed statistics feature coming soon!'),
            SizedBox(height: 8),
            Text(
              'This will show your detailed progress, achievements, and insights across all features.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _scrollToSettings(BuildContext context) {
    // This would scroll to the settings section
    // For now, just show a snackbar
    _showSnackBar(context, 'Settings section');
  }
}
