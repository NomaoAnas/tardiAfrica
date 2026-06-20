// lib/features/profile/presentation/screens/my_profile_screen.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../providers/profile_providers.dart';

class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authNotifierProvider).user;
      if (user != null) {
        ref.read(myProfileNotifierProvider.notifier).loadProfile(user.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(myProfileNotifierProvider);
    final profile = profileState.profile;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mon profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: profile == null ? null : () => context.push('/edit-profile'),
          ),
        ],
      ),
      body: profileState.isLoading && profile == null
          ? const Center(child: CircularProgressIndicator())
          : profile == null
              ? Center(child: Text(profileState.errorMessage ?? "Erreur de chargement"))
              : ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 50,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage: profile.avatarUrl != null
                            ? CachedNetworkImageProvider(profile.avatarUrl!)
                            : null,
                        child: profile.avatarUrl == null
                            ? Text(
                                profile.fullName.isNotEmpty ? profile.fullName[0].toUpperCase() : '?',
                                style: const TextStyle(fontSize: 32),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Text(profile.fullName, style: Theme.of(context).textTheme.headlineMedium),
                    ),
                    Center(
                      child: Text(
                        '@${profile.publicId}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    if (profile.isVerified)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Chip(
                            avatar: Icon(Icons.verified, size: 16, color: Colors.white),
                            label: Text('Vérifié', style: TextStyle(color: Colors.white)),
                            backgroundColor: Colors.green,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.star, color: Colors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text('${profile.ratingAvg.toStringAsFixed(1)} (${profile.ratingCount} avis)'),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _InfoTile(icon: Icons.email_outlined, label: 'Email', value: profile.email),
                    if (profile.phone != null)
                      _InfoTile(icon: Icons.phone_outlined, label: 'Téléphone', value: profile.phone!),
                    if (profile.country != null)
                      _InfoTile(icon: Icons.flag_outlined, label: 'Pays', value: profile.country!),
                    if (profile.city != null)
                      _InfoTile(icon: Icons.location_city_outlined, label: 'Ville', value: profile.city!),
                  ],
                ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: Theme.of(context).textTheme.bodyMedium),
      subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}