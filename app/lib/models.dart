class Category {
  final int id;
  final String sector;
  final String nameBn;
  final String nameEn;
  final String? icon;
  final String? color;
  final bool showOnHome;

  Category({
    required this.id,
    required this.sector,
    required this.nameBn,
    required this.nameEn,
    this.icon,
    this.color,
    required this.showOnHome,
  });

  factory Category.fromJson(Map<String, dynamic> j) => Category(
        id: j['id'] as int,
        sector: j['sector'] as String,
        nameBn: (j['name_bn'] ?? '') as String,
        nameEn: (j['name_en'] ?? '') as String,
        icon: j['icon'] as String?,
        color: j['color'] as String?,
        showOnHome: (j['show_on_home'] ?? false) as bool,
      );
}

class Listing {
  final String id;
  final String? nameBn;
  final String? nameEn;
  final String mobile;
  final String? whatsapp;
  final String? fullAddress;
  final String? mapsLink;
  final String? openingHours;
  final String? description;

  Listing({
    required this.id,
    this.nameBn,
    this.nameEn,
    required this.mobile,
    this.whatsapp,
    this.fullAddress,
    this.mapsLink,
    this.openingHours,
    this.description,
  });

  String get displayName => (nameBn?.isNotEmpty ?? false) ? nameBn! : (nameEn ?? '');

  factory Listing.fromJson(Map<String, dynamic> j) => Listing(
        id: j['id'] as String,
        nameBn: j['name_bn'] as String?,
        nameEn: j['name_en'] as String?,
        mobile: (j['mobile'] ?? '') as String,
        whatsapp: j['whatsapp'] as String?,
        fullAddress: j['full_address'] as String?,
        mapsLink: j['maps_link'] as String?,
        openingHours: j['opening_hours'] as String?,
        description: j['description'] as String?,
      );
}
