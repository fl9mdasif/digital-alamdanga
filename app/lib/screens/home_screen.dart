import 'package:flutter/material.dart';

import '../theme.dart';
import '../models.dart';
import '../icons.dart';
import '../directory_service.dart';
import 'category_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Category>> _categories;

  @override
  void initState() {
    super.initState();
    _categories = DirectoryService.homeCategories();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            setState(() => _categories = DirectoryService.homeCategories());
            await _categories;
          },
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const _Header(),
              const SizedBox(height: 16),
              _SectionTitle('সেবাসমূহ'),
              FutureBuilder<List<Category>>(
                future: _categories,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(40),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snap.hasError) {
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('লোড করা যায়নি: ${snap.error}',
                          style: const TextStyle(color: AppColors.danger)),
                    );
                  }
                  final cats = snap.data ?? [];
                  // Fixed govt tile first, then the home-flagged private categories.
                  final tiles = <_Tile>[
                    _Tile(
                      label: 'সরকারি সেবা',
                      icon: Icons.account_balance,
                      color: AppColors.primary,
                      onTap: () => _openSector(context),
                    ),
                    ...cats.map((c) => _Tile(
                          label: c.nameBn,
                          icon: iconFor(c.icon),
                          color: colorFromHex(c.color),
                          onTap: () => _openCategory(context, c),
                        )),
                  ];
                  return _Grid(tiles: tiles);
                },
              ),
              const SizedBox(height: 24),
              _SectionTitle('জনপ্রিয় সেবা'),
              const _EmptyHint('ডেটা যুক্ত হলে এখানে দেখা যাবে।'),
              const SizedBox(height: 16),
              _SectionTitle('ভাড়া (To-Let)'),
              const _EmptyHint('শীঘ্রই আসছে।'),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  void _openCategory(BuildContext context, Category c) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CategoryListScreen(categoryId: c.id, title: c.nameBn),
    ));
  }

  void _openSector(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('সরকারি সেবা তালিকা শীঘ্রই')),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primary, Color(0xFF145A32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Digital Alamdanga',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          const Text('পুরো আলমডাঙ্গা, এক প্ল্যাটফর্মে।',
              style: TextStyle(color: Colors.white70, fontSize: 13)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const TextField(
              decoration: InputDecoration(
                hintText: 'সেবা বা প্রতিষ্ঠান খুঁজুন…',
                border: InputBorder.none,
                icon: Icon(Icons.search, color: AppColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Text(text,
            style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: AppColors.text)),
      );
}

class _Tile {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  _Tile({required this.label, required this.icon, required this.color, required this.onTap});
}

class _Grid extends StatelessWidget {
  final List<_Tile> tiles;
  const _Grid({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 4,
        childAspectRatio: 0.85,
        children: tiles
            .map((t) => InkWell(
                  onTap: t.onTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: t.color.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(t.icon, color: t.color, size: 26),
                      ),
                      const SizedBox(height: 6),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          t.label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.text, height: 1.2),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(text,
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ),
      );
}
