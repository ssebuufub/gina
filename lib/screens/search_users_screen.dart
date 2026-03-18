import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chat_service.dart';
import '../services/session_provider.dart';
import 'chat_detail_screen.dart';
import 'public_profile_screen.dart';

class SearchUsersScreen extends ConsumerStatefulWidget {
  const SearchUsersScreen({super.key});

  @override
  ConsumerState<SearchUsersScreen> createState() => _SearchUsersScreenState();
}

class _SearchUsersScreenState extends ConsumerState<SearchUsersScreen> {
  final TextEditingController searchController = TextEditingController();
  List<Map<String, dynamic>> searchResults = [];
  bool isLoading = false;

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void onSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        searchResults = [];
      });
      return;
    }

    setState(() {
      isLoading = true;
    });

    final chatService = ChatService();
    final results = await chatService.searchUsers(query.trim());

    setState(() {
      searchResults = results;
      isLoading = false;
    });
  }

  void startChat(String targetPhone) async {
    final userPhone =
        ref.read(currentUserPhoneProvider) ??
        await ref.read(userSessionProvider.future);

    if (userPhone == null) return;
    if (userPhone == targetPhone) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cannot chat with yourself')),
        );
      }
      return;
    }

    // Show loading
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
    }

    try {
      final chatService = ChatService();
      final room = await chatService.getOrCreateDirectRoom(
        userPhone,
        targetPhone,
      );

      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) =>
                    ChatDetailScreen(roomId: room['id'], userPhone: userPhone),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error starting chat: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: searchController,
          autofocus: true,
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: 'Search by name or phone...',
            hintStyle: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            fillColor: Colors.transparent,
          ),
          onChanged: onSearch,
        ),
      ),
      body:
          isLoading
              ? const Center(child: CircularProgressIndicator())
              : searchResults.isEmpty
              ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.search, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    Text(
                      searchController.text.isEmpty
                          ? 'Search for users to start chatting'
                          : 'No users found',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                ),
              )
              : ListView.builder(
                itemCount: searchResults.length,
                itemBuilder: (context, index) {
                  final user = searchResults[index];
                  final name = user['name'] ?? 'Unknown';
                  final phone = user['phone'] ?? '';
                  final avatarUrl = user['avatar_url'];

                  return ListTile(
                    leading: GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => PublicProfileScreen(phone: phone),
                          ),
                        );
                      },
                      child: CircleAvatar(
                        backgroundImage:
                            avatarUrl != null ? NetworkImage(avatarUrl) : null,
                        child:
                            avatarUrl == null
                                ? Text(name[0].toUpperCase())
                                : null,
                      ),
                    ),
                    title: Text(name),
                    subtitle: Text(phone),
                    trailing: IconButton(
                      icon: const Icon(Icons.info_outline),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder:
                                (context) => PublicProfileScreen(phone: phone),
                          ),
                        );
                      },
                    ),
                    onTap: () => startChat(phone),
                  );
                },
              ),
    );
  }
}
