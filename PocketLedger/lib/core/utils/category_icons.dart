import 'package:material_ui/material_ui.dart';

/// Maps string icon keys stored in Firestore to Material icons.
class CategoryIcons {
  CategoryIcons._();

  static const Map<String, IconData> icons = {
    'work': Icons.work_rounded,
    'laptop': Icons.laptop_mac_rounded,
    'store': Icons.storefront_rounded,
    'trending_up': Icons.trending_up_rounded,
    'gift': Icons.card_giftcard_rounded,
    'wallet': Icons.account_balance_wallet_rounded,
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'school': Icons.school_rounded,
    'home': Icons.home_rounded,
    'receipt': Icons.receipt_long_rounded,
    'medical': Icons.medical_services_rounded,
    'movie': Icons.movie_rounded,
    'flight': Icons.flight_rounded,
    'category': Icons.category_rounded,
    'fitness': Icons.fitness_center_rounded,
    'coffee': Icons.local_cafe_rounded,
    'phone': Icons.phone_android_rounded,
    'pets': Icons.pets_rounded,
    'savings': Icons.savings_rounded,
    'music': Icons.music_note_rounded,
  };

  static IconData byKey(String key) => icons[key] ?? Icons.category_rounded;

  static List<String> get availableKeys => icons.keys.toList();
}
