import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/config.dart';
import '../core/theme.dart';

void showError(BuildContext context, Object error) {
  final message = switch (error) {
    ApiException(:final message) => message,
    Exception() when error.toString().startsWith('Exception: ') =>
      error.toString().replaceFirst('Exception: ', ''),
    _ => 'Something went wrong. Try again.',
  };
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class CrewAvatar extends StatelessWidget {
  const CrewAvatar({
    super.key,
    required this.name,
    this.url,
    this.radius = 22,
    this.verified = false,
  });

  final String name;
  final String? url;
  final double radius;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveMediaUrl(url);
    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0].toUpperCase()).join();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: AppColors.navyMid,
          backgroundImage: resolved == null ? null : NetworkImage(resolved),
          child: resolved == null
              ? Text(initials, style: TextStyle(color: Colors.white, fontSize: radius * 0.7))
              : null,
        ),
        if (verified)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.verified, color: AppColors.blue, size: 16),
            ),
          ),
      ],
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.icon, required this.message, this.action});

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 42, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyView(
      icon: Icons.cloud_off,
      message: message,
      action: FilledButton(onPressed: onRetry, child: const Text('Try again')),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class AppTitle extends StatelessWidget {
  const AppTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text.rich(
      TextSpan(
        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
        children: [
          TextSpan(text: 'SiteCrew '),
          TextSpan(text: 'Trader', style: TextStyle(color: AppColors.orange)),
        ],
      ),
    );
  }
}
