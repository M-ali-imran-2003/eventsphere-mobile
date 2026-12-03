import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../providers/organization_provider.dart';
import '../../providers/profile_provider.dart';
import '../../utils/api_error.dart';
import '../../utils/app_message.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/app_card.dart';
import '../../widgets/error_view.dart';
import '../../theme/app_colors.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(profileProvider);
    ref.invalidate(myOrganizationProvider);
    try {
      await ref.read(profileProvider.future);
    } catch (_) {
      // The error is shown by the screen itself.
    }
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppMessage.confirm(
      context,
      title: 'Sign out?',
      message: 'You will need to sign in again to manage your events.',
      confirmText: 'Sign out',
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(authControllerProvider.notifier).logout();
    // The router redirects to the login screen automatically.
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final profileAsync = ref.watch(profileProvider);
    final org = ref.watch(myOrganizationProvider).valueOrNull;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            profileAsync.when(
              skipLoadingOnReload: true,
              loading: () => const AppCard(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
              error: (e, _) => AppCard(
                child: ErrorView(
                  message: apiErrorMessage(e),
                  onRetry: () => _refresh(ref),
                ),
              ),
              data: (profile) => AppCard(
                child: Column(
                  children: [
                    AppAvatar(
                      imageUrl: profile.profilePic,
                      fallbackIcon: Icons.person_rounded,
                      radius: 44,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      profile.name,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text('@${profile.username}', style: textTheme.bodyMedium),
                    const SizedBox(height: 16),
                    _InfoRow(icon: Icons.email_outlined, text: profile.email),
                    if (profile.phoneNo != null && profile.phoneNo!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _InfoRow(icon: Icons.phone_outlined, text: profile.phoneNo!),
                    ],
                  ],
                ),
              ),
            ),
            if (org != null) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Row(
                  children: [
                    AppAvatar(
                      imageUrl: org.imageUrl,
                      fallbackIcon: Icons.business_rounded,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            org.name,
                            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text('Organization', style: textTheme.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _logout(context, ref),
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: AppColors.brand600),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}