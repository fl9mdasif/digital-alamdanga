import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme.dart';
import '../models.dart';

class DetailScreen extends StatelessWidget {
  final Listing listing;
  const DetailScreen({super.key, required this.listing});

  Future<void> _call() async {
    final uri = Uri(scheme: 'tel', path: listing.mobile);
    await launchUrl(uri);
  }

  Future<void> _whatsapp() async {
    final num = (listing.whatsapp ?? listing.mobile).replaceAll(RegExp(r'[^0-9]'), '');
    await launchUrl(Uri.parse('https://wa.me/$num'),
        mode: LaunchMode.externalApplication);
  }

  Future<void> _map() async {
    if (listing.mapsLink != null && listing.mapsLink!.isNotEmpty) {
      await launchUrl(Uri.parse(listing.mapsLink!),
          mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(listing.displayName),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(listing.displayName,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _Row(Icons.phone, listing.mobile),
          if (listing.fullAddress != null) _Row(Icons.location_on, listing.fullAddress!),
          if (listing.openingHours != null) _Row(Icons.schedule, listing.openingHours!),
          if (listing.description != null) ...[
            const SizedBox(height: 12),
            Text(listing.description!,
                style: const TextStyle(color: AppColors.text, height: 1.4)),
          ],
          const SizedBox(height: 20),
          if (listing.mapsLink != null && listing.mapsLink!.isNotEmpty)
            OutlinedButton.icon(
              onPressed: _map,
              icon: const Icon(Icons.map),
              label: const Text('ম্যাপে দেখুন'),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _whatsapp,
            icon: const Icon(Icons.chat),
            label: const Text('WhatsApp'),
          ),
        ],
      ),
      // Call is the hero action.
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 54,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _call,
              icon: const Icon(Icons.call, size: 24),
              label: const Text('কল করুন',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Row(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: AppColors.muted),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
          ],
        ),
      );
}
