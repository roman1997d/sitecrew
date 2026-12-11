import 'package:flutter/material.dart';

import 'parsing.dart';
import 'theme.dart';

String timeAgo(String? iso) {
  final date = DateTime.tryParse(iso ?? '')?.toLocal();
  if (date == null) return '';
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return shortDate(iso);
}

String shortDate(String? iso) {
  if (iso == null || iso.isEmpty) return '';
  final date = DateTime.tryParse(iso)?.toLocal();
  if (date == null) return iso;
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String todayIso() {
  final now = DateTime.now();
  final month = now.month.toString().padLeft(2, '0');
  final day = now.day.toString().padLeft(2, '0');
  return '${now.year}-$month-$day';
}

String money(dynamic value) {
  final amount = asDouble(value);
  if (amount == null) return '';
  if (amount == amount.roundToDouble()) return '£${amount.toStringAsFixed(0)}';
  return '£${amount.toStringAsFixed(2)}';
}

String postTypeLabel(String type) {
  switch (type) {
    case 'progress':
      return 'Progress';
    case 'skills':
      return 'Skills';
    case 'certification':
      return 'Certification';
    case 'company_update':
      return 'Company update';
    default:
      return 'Work completed';
  }
}

Color availabilityColor(String status) {
  switch (status) {
    case 'Available Soon':
      return AppColors.orange;
    case 'Busy':
      return const Color(0xFFEF4444);
    default:
      return AppColors.green;
  }
}

String applicationLabel(String status) {
  switch (status) {
    case 'accepted':
      return 'Accepted';
    case 'rejected':
      return 'Rejected';
    case 'withdrawn':
      return 'Withdrawn';
    case 'unhired':
      return 'Unhired';
    default:
      return 'Pending';
  }
}

Color applicationColor(String status) {
  switch (status) {
    case 'accepted':
      return AppColors.green;
    case 'rejected':
    case 'unhired':
      return const Color(0xFFEF4444);
    case 'withdrawn':
      return AppColors.muted;
    default:
      return AppColors.orange;
  }
}
