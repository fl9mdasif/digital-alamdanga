import 'package:flutter/material.dart';

import '../theme.dart';
import '../models.dart';
import '../directory_service.dart';
import 'detail_screen.dart';

class CategoryListScreen extends StatefulWidget {
  final int categoryId;
  final String title;
  const CategoryListScreen({super.key, required this.categoryId, required this.title});

  @override
  State<CategoryListScreen> createState() => _CategoryListScreenState();
}

class _CategoryListScreenState extends State<CategoryListScreen> {
  late Future<List<Listing>> _listings;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _listings = DirectoryService.listingsByCategory(widget.categoryId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (v) => setState(() => _query = v.trim()),
              decoration: InputDecoration(
                hintText: 'এই তালিকায় খুঁজুন…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Listing>>(
              future: _listings,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('ত্রুটি: ${snap.error}'));
                }
                final all = snap.data ?? [];
                final items = _query.isEmpty
                    ? all
                    : all
                        .where((l) =>
                            l.displayName.contains(_query) ||
                            l.mobile.contains(_query))
                        .toList();
                if (items.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('কোনো তথ্য পাওয়া যায়নি।',
                          style: TextStyle(color: AppColors.muted)),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _ListingCard(listing: items[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ListingCard extends StatelessWidget {
  final Listing listing;
  const _ListingCard({required this.listing});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(listing.displayName,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: listing.fullAddress != null
            ? Text(listing.fullAddress!,
                maxLines: 1, overflow: TextOverflow.ellipsis)
            : null,
        trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => DetailScreen(listing: listing),
        )),
      ),
    );
  }
}
