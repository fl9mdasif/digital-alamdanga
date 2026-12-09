import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

class DirectoryService {
  static final _db = Supabase.instance.client;

  /// Categories flagged for the home grid, ordered.
  static Future<List<Category>> homeCategories() async {
    final rows = await _db
        .from('categories')
        .select()
        .eq('show_on_home', true)
        .order('sort_order');
    return (rows as List).map((e) => Category.fromJson(e)).toList();
  }

  static Future<List<Category>> categoriesBySector(String sector) async {
    final rows = await _db
        .from('categories')
        .select()
        .eq('sector', sector)
        .order('sort_order');
    return (rows as List).map((e) => Category.fromJson(e)).toList();
  }

  /// Approved listings for a category (RLS already hides non-approved).
  static Future<List<Listing>> listingsByCategory(int categoryId) async {
    final rows = await _db
        .from('listings')
        .select()
        .eq('category_id', categoryId)
        .eq('status', 'approved')
        .order('name_bn');
    return (rows as List).map((e) => Listing.fromJson(e)).toList();
  }
}
