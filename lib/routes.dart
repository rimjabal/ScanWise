import 'package:flutter/material.dart';

import 'models/product.dart';
import 'screens/chat_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/food_search_screen.dart';
import 'screens/gym_profile_screen.dart';
import 'screens/gym_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/ingredient_photo_screen.dart';
import 'screens/login_screen.dart';
import 'screens/meal_plan_screen.dart';
import 'screens/product_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/register_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/stores_map_screen.dart';
import 'widgets/effects/perspective_route.dart';

/// All the named routes of the app.
/// Usage: `Navigator.pushNamed(context, AppRoutes.history);`
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const profileSetup = '/profile-setup';
  static const home = '/home';
  static const settings = '/settings';
  static const scanner = '/scanner';
  static const product = '/product';
  static const chat = '/chat';
  static const ingredientPhoto = '/ingredient-photo';
  static const history = '/history';
  static const favorites = '/favorites';
  static const storesMap = '/stores-map';
  static const foodSearch = '/food-search';
  static const gym = '/gym';
  static const gymProfile = '/gym-profile';
  static const mealPlan = '/meal-plan';

  /// Builds the screen for a route name.
  /// `settings.arguments` carries data for the screen (a barcode, a product…).
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final args = settings.arguments;
    final WidgetBuilder builder;

    switch (settings.name) {
      case login:
        builder = (_) => const LoginScreen();
      case register:
        builder = (_) => const RegisterScreen();
      case profileSetup:
        // `true` means we come from Settings to edit the profile.
        builder = (_) => ProfileSetupScreen(isEditing: args == true);
      case home:
        builder = (_) => const HomeScreen();
      case scanner:
        builder = (_) => const ScannerScreen();
      case product:
        builder = (_) => ProductScreen(barcode: args as String);
      case chat:
        // A product = chat about it; nothing = general nutrition chat.
        builder = (_) => ChatScreen(product: args as Product?);
      case ingredientPhoto:
        builder = (_) => const IngredientPhotoScreen();
      case storesMap:
        builder = (_) => const StoresMapScreen();
      case history:
        builder = (_) => const HistoryScreen();
      case favorites:
        builder = (_) => const FavoritesScreen();
      case foodSearch:
        builder = (_) => const FoodSearchScreen();
      case gym:
        builder = (_) => const GymScreen();
      case gymProfile:
        builder = (_) => const GymProfileScreen();
      case mealPlan:
        builder = (_) => const MealPlanScreen();
      case AppRoutes.settings:
        builder = (_) => const SettingsScreen();
      default:
        builder = (_) => const SplashScreen();
    }

    // Every screen uses our custom 3D perspective transition.
    return PerspectivePageRoute(builder: builder, settings: settings);
  }
}
