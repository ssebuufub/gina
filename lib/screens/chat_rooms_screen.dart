import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../services/chat_provider.dart';
import '../services/session_provider.dart';
import 'chat_detail_screen.dart';
import 'create_room_dialog.dart';
import 'search_users_screen.dart';

class ChatRoomsScreen extends ConsumerWidget {
  const ChatRoomsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userSessionAsync = ref.watch(userSessionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Messages'), elevation: 0),
      body: userSessionAsync.when(
        data: (userPhone) {
          if (userPhone == null) {
            return const Center(child: Text('Not logged in'));
          }

          final roomsAsync = ref.watch(userRoomsWatchProvider(userPhone));

          return roomsAsync.when(
            data: (rooms) {
              if (rooms.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text('No conversations yet'),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed:
                            () => showDialog(
                              context: context,
                              builder:
                                  (context) =>
                                      CreateRoomDialog(userPhone: userPhone),
                            ),
                        icon: const Icon(Icons.add),
                        label: const Text('Start a conversation'),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: rooms.length,
                itemBuilder: (context, index) {
                  final room = rooms[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                      vertical: 4.0,
                    ),
                    child: Card(
                      elevation: 0,
                      color: Theme.of(context).cardColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: Colors.grey.withValues(alpha: 0.2),
                          width: 1,
                        ),
                      ),
                      child: ChatRoomTile(
                        room: room,
                        userPhone: userPhone,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder:
                                  (context) => ChatDetailScreen(
                                    roomId: room['id'],
                                    userPhone: userPhone,
                                  ),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          final userPhone = userSessionAsync.value;
          if (userPhone != null) {
            showModalBottomSheet(
              context: context,
              builder:
                  (context) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.person_search),
                        title: const Text('New Direct Message'),
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SearchUsersScreen(),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.group_add),
                        title: const Text('New Group'),
                        onTap: () {
                          Navigator.pop(context);
                          showDialog(
                            context: context,
                            builder:
                                (context) =>
                                    CreateRoomDialog(userPhone: userPhone),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class ChatRoomTile extends ConsumerWidget {
  final Map<String, dynamic> room;
  final String userPhone;
  final VoidCallback onTap;

  const ChatRoomTile({
    super.key,
    required this.room,
    required this.userPhone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomId = room['id'] as String;
    final roomName = room['name'] as String?;
    final isGroup = room['is_group'] as bool;

    final messagesAsync = ref.watch(roomMessagesStreamProvider(roomId));

    return messagesAsync.when(
      data: (messages) {
        final lastMessage = messages.isNotEmpty ? messages.last : null;
        final lastMessageText =
            lastMessage != null
                ? lastMessage['content'] as String
                : 'No messages yet';

        return ListTile(
          onTap: onTap,
          leading: CircleAvatar(
            child: Icon(isGroup ? Icons.groups : Icons.person),
          ),
          title: Text(roomName ?? (isGroup ? 'Group Chat' : 'Direct Message')),
          subtitle: Text(
            lastMessageText.length > 50
                ? '${lastMessageText.substring(0, 50)}...'
                : lastMessageText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          trailing:
              lastMessage != null
                  ? Text(
                    _formatTime(
                      DateTime.parse(lastMessage['created_at'] as String),
                    ),
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                  : null,
        );
      },
      loading: () => const ListTile(title: Text('Loading...')),
      error:
          (err, stack) => ListTile(
            title: const Text('Error loading messages'),
            subtitle: Text(err.toString()),
          ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final messageDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (messageDate == today) {
      return DateFormat('HH:mm').format(dateTime);
    } else if (messageDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    } else if (now.difference(messageDate).inDays < 7) {
      return DateFormat('EEEE').format(dateTime);
    } else {
      return DateFormat('MMM d, yyyy').format(dateTime);
    }
  }
}
