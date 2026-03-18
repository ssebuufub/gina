import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileService {
  final supabase = Supabase.instance.client;

  Future<Map<String, dynamic>?> getProfile(String phone) async {
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .eq('phone', phone)
          .single()
          .catchError((_) => null);
      return response;
    } catch (e) {
      debugPrint('Error fetching profile: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> registerProfile({
    required String phone,
    required String name,
    String? displayName,
  }) async {
    try {
      final response =
          await supabase
              .from('profiles')
              .insert({
                'phone': phone,
                'name': name,
                'display_name': displayName ?? name,
              })
              .select()
              .single();
      return response;
    } catch (e) {
      debugPrint('Error registering profile: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String phone,
    String? name,
    String? displayName,
    String? avatarUrl,
  }) async {
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (displayName != null) updates['display_name'] = displayName;
      if (avatarUrl != null) updates['avatar_url'] = avatarUrl;

      final response =
          await supabase
              .from('profiles')
              .update(updates)
              .eq('phone', phone)
              .select()
              .single();
      return response;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      rethrow;
    }
  }
}
