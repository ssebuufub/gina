import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_service.dart';

final profileServiceProvider = Provider((ref) => ProfileService());

final currentUserPhoneProvider = StateProvider<String?>((ref) => null);

final currentUserProfileProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, phone) async {
      if (phone.isEmpty) return null;
      final profileService = ref.watch(profileServiceProvider);
      return profileService.getProfile(phone);
    });

final userSessionProvider = FutureProvider<String?>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('current_user_phone');
});

Future<void> saveUserSession(String phone) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('current_user_phone', phone);
}

Future<void> clearUserSession() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove('current_user_phone');
}
