import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/chat_service.dart';

class CreateRoomDialog extends ConsumerStatefulWidget {
  final String userPhone;

  const CreateRoomDialog({super.key, required this.userPhone});

  @override
  ConsumerState<CreateRoomDialog> createState() => _CreateRoomDialogState();
}

class _CreateRoomDialogState extends ConsumerState<CreateRoomDialog> {
  final roomNameController = TextEditingController();
  bool isGroup = false;
  bool isLoading = false;

  @override
  void dispose() {
    roomNameController.dispose();
    super.dispose();
  }

  void createRoom() async {
    if (roomNameController.text.trim().isEmpty && isGroup) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Room name is required for groups')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final chatService = ChatService();
      final room = await chatService.createRoom(
        createdByPhone: widget.userPhone,
        name:
            roomNameController.text.isEmpty
                ? null
                : roomNameController.text.trim(),
        isGroup: isGroup,
      );

      if (mounted) {
        Navigator.pop(context, room);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error creating room: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Start a Conversation'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CheckboxListTile(
              title: const Text('Group Chat'),
              value: isGroup,
              onChanged: (value) => setState(() => isGroup = value ?? false),
            ),
            const SizedBox(height: 16),
            if (isGroup)
              TextField(
                controller: roomNameController,
                decoration: InputDecoration(
                  labelText: 'Room Name',
                  hintText: 'e.g., Project Team',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  enabled: !isLoading,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: isLoading ? null : createRoom,
          child:
              isLoading
                  ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                  : const Text('Create'),
        ),
      ],
    );
  }
}
