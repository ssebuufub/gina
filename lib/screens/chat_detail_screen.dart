import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../services/chat_provider.dart';
import 'public_profile_screen.dart';

class ChatDetailScreen extends ConsumerStatefulWidget {
  final String roomId;
  final String userPhone;

  const ChatDetailScreen({
    super.key,
    required this.roomId,
    required this.userPhone,
  });

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final messageController = TextEditingController();
  late ScrollController scrollController;

  @override
  void initState() {
    super.initState();
    scrollController = ScrollController();
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void sendMessage() async {
    if (messageController.text.trim().isEmpty) return;

    final chatService = ref.read(chatServiceProvider);
    final content = messageController.text.trim();
    messageController.clear();

    try {
      await chatService.sendMessage(
        roomId: widget.roomId,
        senderPhone: widget.userPhone,
        content: content,
      );
      // Scroll to bottom
      Future.delayed(const Duration(milliseconds: 100), () {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error sending message: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomAsync = ref.watch(roomDetailProvider(widget.roomId));
    final messagesAsync = ref.watch(roomMessagesStreamProvider(widget.roomId));
    final membersAsync = ref.watch(roomMembersProvider(widget.roomId));

    return Scaffold(
      appBar: AppBar(
        title: roomAsync.when(
          data: (room) => Text(room?['name'] ?? 'Chat'),
          loading: () => const Text('Loading...'),
          error: (err, stack) => const Text('Error'),
        ),
        actions: [
          membersAsync.when(
            data:
                (members) => Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Center(child: Text('${members.length} members')),
                ),
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
              data: (messages) {
                if (messages.isEmpty) {
                  return const Center(
                    child: Text('No messages yet. Start the conversation!'),
                  );
                }

                // Reverse to show newest at bottom
                final reversedMessages = messages.reversed.toList();

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (scrollController.hasClients) {
                    scrollController.jumpTo(
                      scrollController.position.maxScrollExtent,
                    );
                  }
                });

                return ListView.builder(
                  controller: scrollController,
                  itemCount: reversedMessages.length,
                  itemBuilder: (context, index) {
                    return MessageBubble(
                      message: reversedMessages[index],
                      userPhone: widget.userPhone,
                      profileNameFetcher: (phone) async {
                        final profileService = ref.read(profileServiceProvider);
                        final profile = await profileService.getProfile(phone);
                        return profile?['display_name'] ??
                            profile?['name'] ??
                            phone;
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Center(child: Text('Error: $err')),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    decoration: InputDecoration(
                      hintText: 'Type a message...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white),
                    onPressed: sendMessage,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MessageBubble extends ConsumerWidget {
  final Map<String, dynamic> message;
  final String userPhone;
  final Future<String> Function(String) profileNameFetcher;

  const MessageBubble({
    super.key,
    required this.message,
    required this.userPhone,
    required this.profileNameFetcher,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwnMessage = message['sender_phone'] == userPhone;
    final content = message['content'] as String;
    final senderPhone = message['sender_phone'] as String;
    final createdAt = DateTime.parse(message['created_at'] as String);

    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          crossAxisAlignment:
              isOwnMessage ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isOwnMessage)
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder:
                          (context) => PublicProfileScreen(phone: senderPhone),
                    ),
                  );
                },
                child: FutureBuilder<String>(
                  future: profileNameFetcher(senderPhone),
                  builder: (context, snapshot) {
                    return Padding(
                      padding: const EdgeInsets.only(left: 8, bottom: 4),
                      child: Text(
                        snapshot.data ?? senderPhone,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    );
                  },
                ),
              ),
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.7,
              ),
              decoration: BoxDecoration(
                color:
                    isOwnMessage
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isOwnMessage ? 16 : 4),
                  bottomRight: Radius.circular(isOwnMessage ? 4 : 16),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    content,
                    style: TextStyle(
                      color:
                          isOwnMessage
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurface,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('HH:mm').format(createdAt),
                    style: TextStyle(
                      fontSize: 11,
                      color:
                          isOwnMessage
                              ? Colors.white70
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
