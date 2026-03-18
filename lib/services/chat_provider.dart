import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'chat_service.dart';
import 'profile_service.dart';

final chatServiceProvider = Provider((ref) => ChatService());

final profileServiceProvider = Provider((ref) => ProfileService());

// Current chat room being viewed
final currentRoomIdProvider = StateProvider<String?>((ref) => null);

// User's chat rooms list
final userRoomsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      userPhone,
    ) async {
      final chatService = ref.watch(chatServiceProvider);
      return chatService.getUserRooms(userPhone);
    });

// Auto-refresh user rooms every 5 seconds
final userRoomsWatchProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      userPhone,
    ) async* {
      final chatService = ref.watch(chatServiceProvider);
      while (true) {
        yield await chatService.getUserRooms(userPhone);
        await Future.delayed(const Duration(seconds: 5));
      }
    });

// Room detail
final roomDetailProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, roomId) async {
    final chatService = ref.watch(chatServiceProvider);
    return chatService.getRoomDetail(roomId);
  },
);

// Room messages (current)
final roomMessagesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      roomId,
    ) async {
      final chatService = ref.watch(chatServiceProvider);
      return chatService.getRoomMessages(roomId);
    });

// Stream room messages for real-time updates
final roomMessagesStreamProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, roomId) {
      final chatService = ref.watch(chatServiceProvider);
      return chatService.streamRoomMessages(roomId);
    });

// Room members
final roomMembersProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      roomId,
    ) async {
      final chatService = ref.watch(chatServiceProvider);
      return chatService.getRoomMembers(roomId);
    });

// Send message
final sendMessageProvider = FutureProvider.family<
  Map<String, dynamic>,
  ({String roomId, String senderPhone, String content})
>((ref, params) async {
  final chatService = ref.watch(chatServiceProvider);
  return chatService.sendMessage(
    roomId: params.roomId,
    senderPhone: params.senderPhone,
    content: params.content,
  );
});
