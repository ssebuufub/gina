import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ChatService {
  final supabase = Supabase.instance.client;

  // Chat Rooms
  Future<List<Map<String, dynamic>>> getUserRooms(String userPhone) async {
    try {
      final response = await supabase
          .from('chat_rooms')
          .select(
            'id, name, is_group, created_by_phone, created_at, updated_at, chat_room_members(user_phone, role)',
          )
          .eq('chat_room_members.user_phone', userPhone);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching rooms: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getRoomDetail(String roomId) async {
    try {
      final response =
          await supabase.from('chat_rooms').select().eq('id', roomId).single();
      return response;
    } catch (e) {
      debugPrint('Error fetching room: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> createRoom({
    required String createdByPhone,
    String? name,
    bool isGroup = false,
  }) async {
    try {
      final response =
          await supabase
              .from('chat_rooms')
              .insert({
                'created_by_phone': createdByPhone,
                'name': name,
                'is_group': isGroup,
              })
              .select()
              .single();

      // Add creator as owner
      await supabase.from('chat_room_members').insert({
        'room_id': response['id'],
        'user_phone': createdByPhone,
        'role': 'owner',
      });

      return response;
    } catch (e) {
      debugPrint('Error creating room: $e');
      rethrow;
    }
  }

  Future<void> addRoomMember({
    required String roomId,
    required String userPhone,
    String role = 'member',
  }) async {
    try {
      await supabase.from('chat_room_members').insert({
        'room_id': roomId,
        'user_phone': userPhone,
        'role': role,
      });
    } catch (e) {
      debugPrint('Error adding member: $e');
      rethrow;
    }
  }

  // Search users by phone or name
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.isEmpty) return [];
    try {
      final response = await supabase
          .from('profiles')
          .select()
          .or(
            'phone.ilike.%$query%,name.ilike.%$query%,display_name.ilike.%$query%',
          )
          .limit(20);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error searching users: $e');
      return [];
    }
  }

  // Get or Create direct message room
  Future<Map<String, dynamic>> getOrCreateDirectRoom(
    String currentUserPhone,
    String targetUserPhone,
  ) async {
    if (currentUserPhone == targetUserPhone) {
      throw Exception('Cannot start a chat with yourself');
    }

    try {
      // Find existing 1-on-1 room between these two users
      // This is a bit tricky with Supabase standard queries.
      // We look for rooms that are not groups where current user is a member
      final currentRoomsResp = await supabase
          .from('chat_rooms')
          .select('id, chat_room_members(user_phone)')
          .eq('is_group', false)
          .eq('chat_room_members.user_phone', currentUserPhone);

      for (var r in (currentRoomsResp as List)) {
        final roomId = r['id'];
        // Fetch all members of this specific room
        final membersResp = await supabase
            .from('chat_room_members')
            .select('user_phone')
            .eq('room_id', roomId);

        final memberPhones =
            (membersResp as List)
                .map((m) => m['user_phone'] as String)
                .toList();

        if (memberPhones.length == 2 &&
            memberPhones.contains(targetUserPhone)) {
          // Found the room! Fetch complete room detail and return
          return await getRoomDetail(roomId as String) ?? {};
        }
      }

      // If not found, create a new 1-on-1 room
      final newRoom = await createRoom(
        createdByPhone: currentUserPhone,
        isGroup: false,
      );

      // Add the other user
      await addRoomMember(
        roomId: newRoom['id'],
        userPhone: targetUserPhone,
        role: 'member',
      );

      return newRoom;
    } catch (e) {
      debugPrint('Error in getOrCreateDirectRoom: $e');
      rethrow;
    }
  }

  // Messages
  Future<List<Map<String, dynamic>>> getRoomMessages(String roomId) async {
    try {
      final response = await supabase
          .from('chat_messages')
          .select()
          .eq('room_id', roomId)
          .order('created_at', ascending: false)
          .limit(50);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching messages: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> sendMessage({
    required String roomId,
    required String senderPhone,
    required String content,
    String messageType = 'text',
  }) async {
    try {
      final response =
          await supabase
              .from('chat_messages')
              .insert({
                'room_id': roomId,
                'sender_phone': senderPhone,
                'content': content,
                'message_type': messageType,
              })
              .select()
              .single();
      return response;
    } catch (e) {
      debugPrint('Error sending message: $e');
      rethrow;
    }
  }

  Future<void> deleteMessage(String messageId) async {
    try {
      await supabase.from('chat_messages').delete().eq('id', messageId);
    } catch (e) {
      debugPrint('Error deleting message: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> streamRoomMessages(String roomId) {
    return supabase
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: true)
        .map((data) => List<Map<String, dynamic>>.from(data));
  }

  // Room Members
  Future<List<Map<String, dynamic>>> getRoomMembers(String roomId) async {
    try {
      final response = await supabase
          .from('chat_room_members')
          .select(
            'user_phone, role, joined_at, profiles(name, display_name, avatar_url)',
          )
          .eq('room_id', roomId);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching members: $e');
      return [];
    }
  }
}
