import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/profile_photo.dart';
import '../widgets/profile_photo_avatar.dart';
import 'subscription_plans_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode>? onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;
  bool _updatingPhoto = false;
  bool _updatingName = false;

  Future<void> _editAccountName(String currentName) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _updatingName) return;

    final controller = TextEditingController(
      text: currentName == 'Add your name' ? '' : currentName,
    );
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'Full name',
            hintText: 'Enter your name',
            prefixIcon: Icon(Icons.person_outline),
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Save name'),
          ),
        ],
      ),
    );
    controller.dispose();

    final name = result?.trim();
    if (name == null || !mounted) return;
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a name with at least 2 letters.')),
      );
      return;
    }

    setState(() => _updatingName = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'name': name},
      );
      try {
        await user.updateDisplayName(name);
      } catch (error) {
        debugPrint('OPTIMAL auth display name update failed: $error');
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Name updated. Open your enrolled class to sync the roster.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update your name: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingName = false);
    }
  }

  Future<void> _changeProfilePhoto({required bool remove}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _updatingPhoto) return;

    ProfilePhoto? photo;
    if (!remove) {
      try {
        photo = await ProfilePhoto.pick();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.toString().replaceFirst('Bad state: ', '')),
          ),
        );
        return;
      }
      if (photo == null) return;
    }

    setState(() => _updatingPhoto = true);
    try {
      final changes = remove
          ? {
              'profilePhotoBase64': FieldValue.delete(),
              'profilePhotoContentType': FieldValue.delete(),
            }
          : {
              'profilePhotoBase64': photo!.base64,
              'profilePhotoContentType': photo.contentType,
            };
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update(changes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            remove ? 'Profile picture removed.' : 'Profile picture updated.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update profile picture: $error')),
      );
    } finally {
      if (mounted) setState(() => _updatingPhoto = false);
    }
  }

  Future<void> _confirmSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of OPTIMAL?'),
        content: const Text(
          'You can sign back in or create another account after signing out.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );

    if (shouldSignOut != true || !mounted) return;
    setState(() => _signingOut = true);
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Could not sign out.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary.withValues(alpha: .18),
                  colorScheme.secondary.withValues(alpha: .10),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: .18),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    color: colorScheme.primary,
                    size: 25,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Make OPTIMAL yours',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Manage your look, profile, and sign-in.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          _SettingsSectionHeader(
            icon: Icons.workspace_premium_outlined,
            title: 'Subscription',
            subtitle: 'Choose an OPTIMAL learning plan.',
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.credit_card_outlined),
              title: const Text('Plans and billing'),
              subtitle: const Text('Explore Student Plus and Premium access'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => const SubscriptionPlansScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
          _SettingsSectionHeader(
            icon: Icons.palette_outlined,
            title: 'Appearance',
            subtitle: 'Choose how OPTIMAL looks on this device.',
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Choose your theme', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Use light or dark mode, or follow your device setting.',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.settings_suggest_outlined),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {widget.themeMode},
                      onSelectionChanged: widget.onThemeModeChanged == null
                          ? null
                          : (selection) {
                              if (selection.isNotEmpty) {
                                widget.onThemeModeChanged!(selection.first);
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 26),
          _SettingsSectionHeader(
            icon: Icons.account_circle_outlined,
            title: 'Your account',
            subtitle: 'Your profile details and picture.',
          ),
          const SizedBox(height: 12),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: user == null
                ? null
                : FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .snapshots(),
            builder: (context, snapshot) {
              final profile =
                  snapshot.data?.data() ?? const <String, dynamic>{};
              final photoBase64 = profile['profilePhotoBase64'] as String?;
              final savedName = (profile['name'] as String?)?.trim();
              final authName = user?.displayName?.trim();
              final accountName = savedName?.isNotEmpty == true
                  ? savedName!
                  : authName?.isNotEmpty == true
                  ? authName!
                  : 'Add your name';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(
                            alpha: .56,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            ProfilePhotoAvatar(
                              radius: 32,
                              photoBase64: photoBase64,
                              backgroundColor: colorScheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              iconColor: colorScheme.primary,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    accountName,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                          color: accountName == 'Add your name'
                                              ? colorScheme.primary
                                              : null,
                                        ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    user?.email ?? 'No email available',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _updatingName
                              ? null
                              : () => _editAccountName(accountName),
                          icon: _updatingName
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.edit_outlined, size: 17),
                          label: Text(
                            _updatingName ? 'Saving name…' : 'Edit full name',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _updatingPhoto
                                  ? null
                                  : () => _changeProfilePhoto(remove: false),
                              icon: _updatingPhoto
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.photo_camera_outlined),
                              label: Text(
                                photoBase64 == null
                                    ? 'Add picture'
                                    : 'Change picture',
                              ),
                            ),
                          ),
                          if (photoBase64 != null) ...[
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Remove picture',
                              onPressed: _updatingPhoto
                                  ? null
                                  : () => _changeProfilePhoto(remove: true),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ],
                      ),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'JPG, PNG, or WebP • up to 500 KB',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                      if (snapshot.hasError)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'Could not load the saved profile picture.',
                            style: TextStyle(color: Colors.orange),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 26),
          _SettingsSectionHeader(
            icon: Icons.security_outlined,
            title: 'Session',
            subtitle: 'Manage the account signed in on this device.',
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.logout, color: colorScheme.error),
              title: Text(
                _signingOut ? 'Signing out…' : 'Sign out',
                style: TextStyle(color: colorScheme.error),
              ),
              subtitle: const Text('Switch to another account on this device'),
              trailing: _signingOut
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right),
              onTap: _signingOut ? null : _confirmSignOut,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionHeader extends StatelessWidget {
  const _SettingsSectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: .11),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: theme.colorScheme.primary, size: 20),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(subtitle, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
