import 'package:flutter/material.dart';
import 'admin_user_service.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen>
    with SingleTickerProviderStateMixin {
  final AdminUserService _userService = AdminUserService();
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _search = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(
      () =>
          setState(() => _search = _searchController.text.trim().toLowerCase()),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Users'),
            Tab(text: 'Sellers'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search by name or email',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildList(isSeller: false),
                _buildList(isSeller: true),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList({required bool isSeller}) {
    final stream = isSeller
        ? _userService.fetchAllSellers()
        : _userService.fetchAllUsers();

    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));

        final items = snap.data ?? [];
        final filtered = _search.isEmpty
            ? items
            : items.where((u) {
                final name = (u['username'] as String?)?.toLowerCase() ?? '';
                final email = (u['email'] as String?)?.toLowerCase() ?? '';
                return name.contains(_search) || email.contains(_search);
              }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Text('No ${isSeller ? 'sellers' : 'users'} found'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: filtered.length,
          itemBuilder: (context, idx) {
            final user = filtered[idx];
            final username = user['username'] ?? 'No Name';
            final email = user['email'] ?? '';
            final isBlocked = (user['isBlocked'] ?? false) as bool;

            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  child: Text(
                    username.isNotEmpty ? username[0].toUpperCase() : 'U',
                  ),
                ),
                title: Text(username),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(email),
                    if (isBlocked)
                      Text(
                        'BLOCKED',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _showEditDialog(user),
                    ),
                    IconButton(
                      icon: Icon(
                        isBlocked ? Icons.lock_open : Icons.block,
                        color: isBlocked ? Colors.green : Colors.orange,
                      ),
                      onPressed: () => _toggleBan(user),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmDelete(user),
                    ),
                  ],
                ),
                onTap: () => _showDetails(user),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleBan(Map<String, dynamic> user) async {
    final id = user['id'] as String;
    final collection = user['collection'] as String;
    final currentlyBlocked = (user['isBlocked'] ?? false) as bool;

    try {
      if (collection == 'sellers') {
        await _userService.banUser(id, isBlocked: !currentlyBlocked);
      } else {
        await _userService.banUser(id, isBlocked: !currentlyBlocked);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(currentlyBlocked ? 'Unblocked' : 'Blocked')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update: $e')));
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> user) async {
    final id = user['id'] as String;
    final collection = user['collection'] as String;
    final isSeller = collection == 'sellers';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete ${isSeller ? 'Seller' : 'User'}'),
        content: Text(
          'Are you sure you want to delete this ${isSeller ? 'seller and their properties' : 'user'}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      if (isSeller) {
        await _userService.deleteSeller(id);
      } else {
        await _userService.deleteUser(id);
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Deleted successfully')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
    }
  }

  Future<void> _showEditDialog(Map<String, dynamic> user) async {
    final id = user['id'] as String;
    final collection = user['collection'] as String;
    final usernameController = TextEditingController(
      text: user['username'] ?? '',
    );
    final emailController = TextEditingController(text: user['email'] ?? '');

    final res = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: usernameController,
              decoration: const InputDecoration(labelText: 'Username'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
              enabled: false,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, {
              'username': usernameController.text.trim(),
            }),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (res != null) {
      try {
        await _userService.updateAccountDetails(
          id,
          collection: collection,
          username: res['username'],
        );
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Updated')));
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to update: $e')));
      }
    }
  }

  void _showDetails(Map<String, dynamic> user) {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              child: Text(
                (user['username'] as String?)?.substring(0, 1).toUpperCase() ??
                    'U',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user['username'] ?? 'No Name',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(user['email'] ?? ''),
            const SizedBox(height: 12),
            Text('Role: ${user['role'] ?? 'user'}'),
            const SizedBox(height: 6),
            Text(
              'Member Since: ${user['createdAt']?.toDate()?.toString().split(' ').first ?? 'Unknown'}',
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
