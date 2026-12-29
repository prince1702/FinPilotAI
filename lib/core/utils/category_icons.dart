import 'package:material_ui/material_ui.dart';

/// Maps stable database `iconKey` strings to Material icons.
abstract final class CategoryIcons {
  static IconData fromKey(String key) {
    return switch (key) {
      'shopping_cart' => Icons.shopping_cart_outlined,
      'restaurant' => Icons.restaurant_outlined,
      'directions_car' => Icons.directions_car_outlined,
      'bolt' => Icons.bolt_outlined,
      'home' => Icons.home_outlined,
      'shopping_bag' => Icons.shopping_bag_outlined,
      'medical_services' => Icons.medical_services_outlined,
      'account_balance' => Icons.account_balance_outlined,
      'work' => Icons.work_outline_rounded,
      'card_giftcard' => Icons.card_giftcard_outlined,
      'trending_up' => Icons.trending_up_rounded,
      'savings' => Icons.savings_outlined,
      _ => Icons.category_outlined,
    };
  }
}
