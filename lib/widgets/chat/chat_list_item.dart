// lib/widgets/chat_list_item.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ChatListItem extends StatelessWidget {
  final String id;
  final String title;
  final String subtitle;
  final String? lastMessage;
  final DateTime? timestamp;
  final bool isUnread;
  final String? avatarUrl;
  final VoidCallback onTap;

  const ChatListItem({
    super.key,
    required this.id,
    required this.title,
    required this.subtitle,
    this.lastMessage,
    this.timestamp,
    this.isUnread = false,
    this.avatarUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      tileColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isUnread
              ? Colors.blue.withValues(alpha: 0.5)
              : Colors.grey.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      leading: CircleAvatar(
        backgroundColor: isUnread ? Colors.blue[100] : Colors.grey[200],
        backgroundImage: avatarUrl != null && avatarUrl!.isNotEmpty
            ? NetworkImage(avatarUrl!)
            : null,
        child: (avatarUrl == null || avatarUrl!.isEmpty)
            ? Text(
                title.isNotEmpty ? title[0].toUpperCase() : '?',
                style: TextStyle(
                  color: isUnread ? Colors.blue[800] : Colors.grey[600],
                  fontWeight: isUnread ? FontWeight.bold : FontWeight.normal,
                ),
              )
            : null,
      ),

      title: Text(
        title,
        style: GoogleFonts.poppins(
          fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
          color: isUnread ? Colors.blue[900] : Colors.black87,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          if (subtitle.isNotEmpty) ...[
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[700]),
            ),
            const SizedBox(height: 4),
          ],
          if (lastMessage != null) ...[
            Text(
              lastMessage!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
            ),
            const SizedBox(height: 4),
          ],
          if (timestamp != null)
            Text(
              _formatDate(timestamp!),
              style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[400]),
            ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
    );
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return '$months ${months == 1 ? 'month' : 'months'} ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} ${difference.inDays == 1 ? 'day' : 'days'} ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} ${difference.inHours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} ${difference.inMinutes == 1 ? 'min' : 'mins'} ago';
    } else {
      return 'Just now';
    }
  }
}
