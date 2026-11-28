import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/icon_tile.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/profile_cubit.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<ProfileCubit>()..load(),
      child: const ProfileView(),
    );
  }
}

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.logout_rounded),
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to take orders.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.logout();
  }

  Future<void> _confirmCrash(BuildContext context) async {
    final cubit = context.read<ProfileCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Crash the app?'),
        content: const Text(
          'This closes the app to test crash reporting. The report appears '
          'in Firebase Crashlytics after you reopen the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              minimumSize: const Size(96, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Crash'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) cubit.sendTestCrash();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = context.select((AuthBloc bloc) => bloc.state.user);

    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (p, c) => c.message != null,
      listener: (context, state) =>
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.message!))),
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Profile')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              _ProfileHeader(name: user?.name ?? '', email: user?.email ?? ''),
              const SizedBox(height: 24),
              _Section(
                title: 'Product data',
                children: [
                  ListTile(
                    leading: const IconTile(icon: Icons.sync_rounded, size: 40),
                    title: const Text('Sync products now'),
                    subtitle: Text(
                      state.lastSyncedAt == null
                          ? 'Not synced yet'
                          : 'Last synced ${Formatters.dateTime(state.lastSyncedAt!)}',
                    ),
                    trailing: state.isSyncing
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: state.isSyncing
                        ? null
                        : () => context.read<ProfileCubit>().syncNow(),
                  ),
                  const Divider(indent: 72),
                  ListTile(
                    leading: IconTile(
                      icon: Icons.schedule_rounded,
                      size: 40,
                      color: AppPalette.of(context).success,
                    ),
                    title: const Text('Background sync'),
                    subtitle: const Text(
                      'Refreshes the catalogue about every hour when online',
                    ),
                  ),
                ],
              ),
              // Crashlytics test tools are for development only; they are
              // left out of release builds so shop staff never see them.
              if (kDebugMode) ...[
                const SizedBox(height: 20),
                _Section(
                  title: 'Developer tools',
                  children: [
                    ListTile(
                      leading: IconTile(
                        icon: Icons.bug_report_outlined,
                        size: 40,
                        color: AppPalette.of(context).warning,
                      ),
                      title: const Text('Send test error'),
                      subtitle: const Text('Reports a non-fatal error'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => context.read<ProfileCubit>().sendTestError(),
                    ),
                    const Divider(indent: 72),
                    ListTile(
                      leading: IconTile(
                        icon: Icons.warning_amber_rounded,
                        size: 40,
                        color: theme.colorScheme.error,
                      ),
                      title: const Text('Send test crash'),
                      subtitle: const Text(
                        'Closes the app to test Crashlytics',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _confirmCrash(context),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 28),
              FilledButton.icon(
                key: const Key('logout_button'),
                onPressed: state.isLoggingOut
                    ? null
                    : () => _confirmLogout(context),
                icon: state.isLoggingOut
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout_rounded),
                label: const Text('Log out'),
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error.withValues(
                    alpha: 0.1,
                  ),
                  foregroundColor: theme.colorScheme.error,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const onGradient = Colors.white;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppPalette.of(context).brandGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg + 4),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: onGradient.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: onGradient.withValues(alpha: 0.35),
                width: 2,
              ),
            ),
            child: Text(
              initials.isEmpty ? '?' : initials,
              style: theme.textTheme.titleLarge?.copyWith(
                color: onGradient,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: onGradient,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: onGradient.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: onGradient.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Shop staff',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: onGradient,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }
}
