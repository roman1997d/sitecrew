import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/parsing.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../../widgets/fullscreen_gallery.dart';
import '../jobs/company_screen.dart';
import 'edit_profile_screen.dart';
import 'saved_posts_screen.dart';
import 'trade_interests_screen.dart';
import 'worker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Session _session;
  var _started = false;
  List<FollowRow> _following = const [];
  List<FollowRow> _followers = const [];
  String? _workingAt;
  var _savingStatus = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _session = SessionScope.of(context);
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _session.api.get('/api/follows/me'),
        _session.api.get('/api/applications/me'),
      ]);
      final accepted = asMapList(results[1]['applications']).where((row) => row['status'] == 'accepted').toList();
      if (!mounted) return;
      setState(() {
        _following = asMapList(results[0]['following']).map(FollowRow.following).toList();
        _followers = asMapList(results[0]['followers']).map(FollowRow.follower).toList();
        _workingAt = accepted.isEmpty ? null : accepted.first['company_name']?.toString();
      });
    } catch (_) {}
  }

  Future<void> _setStatus(String status) async {
    if (_savingStatus || status == _session.profile?.availability) return;
    setState(() => _savingStatus = true);
    try {
      await _session.setAvailability(status);
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _savingStatus = false);
    }
  }

  Future<void> _changePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Photo library'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final file = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 85);
    if (file == null || !mounted) return;
    try {
      await _session.uploadPhoto(file.path);
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  Future<void> _verify() async {
    try {
      final message = await _session.requestVerification();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (mounted) showError(context, error);
    }
  }

  void _openFollow(FollowRow row) {
    final screen = row.role == 'company'
        ? CompanyScreen(companyId: row.userId)
        : WorkerScreen(workerId: row.userId);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final profile = _session.profile;
    if (profile == null) return const Scaffold(body: LoadingView());
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: () async {
          await _session.refreshProfile();
          await _load();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: () {
                        final photo = resolveMediaUrl(profile.photo);
                        if (photo == null) {
                          _changePhoto();
                          return;
                        }
                        openFullscreenImages(context, [photo]);
                      },
                      child: CrewAvatar(name: profile.fullName, url: profile.photo, radius: 40, verified: profile.verified),
                    ),
                    TextButton(onPressed: _changePhoto, child: const Text('Change photo')),
                    const SizedBox(height: 10),
                    Text(profile.fullName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    Text(profile.tradeLabel, style: const TextStyle(color: AppColors.muted)),
                    if ((profile.city ?? '').isNotEmpty)
                      Text('${profile.city}${profile.postcode == null ? '' : ' ${profile.postcode}'}'),
                    if ((profile.expectedRate ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('Expected rate ${profile.expectedRate}'),
                      ),
                    const SizedBox(height: 12),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Availability', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final status in const ['Available Now', 'Available Soon', 'Busy'])
                          ChoiceChip(
                            label: Text(status),
                            selected: profile.availability == status,
                            selectedColor: availabilityColor(status).withValues(alpha: 0.22),
                            avatar: Icon(Icons.circle, size: 12, color: availabilityColor(status)),
                            onSelected: _savingStatus ? null : (_) => _setStatus(status),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(_workingAt == null ? 'Self employed' : 'Working at $_workingAt'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if ((profile.bio ?? '').isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(profile.bio!),
                ),
              ),
            const SizedBox(height: 12),
            _ActionTile(
              icon: Icons.edit_outlined,
              title: 'Edit profile',
              onTap: () async {
                final current = _session.profile;
                if (current == null || !mounted) return;
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EditProfileScreen(profile: current)),
                );
                if (mounted) _load();
              },
            ),
            _ActionTile(
              icon: Icons.construction,
              title: 'Trade interests',
              subtitle: profile.tradeInterests.isEmpty ? 'Choose trades you want to see' : profile.tradeInterests.join(', '),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TradeInterestsScreen())),
            ),
            _ActionTile(
              icon: Icons.verified_outlined,
              title: profile.verified
                  ? 'Profile verified'
                  : profile.verificationPending
                      ? 'Verification requested'
                      : 'Request verification',
              onTap: profile.verified || profile.verificationPending ? null : _verify,
            ),
            _ActionTile(
              icon: Icons.bookmark_outline,
              title: 'Saved posts',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SavedPostsScreen())),
            ),
            const SizedBox(height: 16),
            Text('Following ${_following.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
            if (_following.isEmpty) const Text('You are not following anyone yet.'),
            for (final row in _following)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CrewAvatar(name: row.name, url: row.avatar),
                title: Text(row.name),
                subtitle: Text(row.role),
                onTap: () => _openFollow(row),
              ),
            const SizedBox(height: 8),
            Text('Followers ${_followers.length}', style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => _session.logout(),
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.title, required this.onTap, this.subtitle});

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: AppColors.navy),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: onTap == null ? null : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
