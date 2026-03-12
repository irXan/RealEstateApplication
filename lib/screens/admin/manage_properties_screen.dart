import 'package:flutter/material.dart';
import 'package:realestate_app/screens/admin/admin_property_service.dart';

class ManagePropertiesScreen extends StatefulWidget {
  const ManagePropertiesScreen({super.key});

  @override
  _ManagePropertiesScreenState createState() => _ManagePropertiesScreenState();
}

class _ManagePropertiesScreenState extends State<ManagePropertiesScreen> {
  final AdminPropertyService _propertyService = AdminPropertyService();
  String _selectedStatus = 'all';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Properties'),
        actions: [
          // Status filter dropdown
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: DropdownButton<String>(
              value: _selectedStatus,
              items: const [
                DropdownMenuItem(value: 'all', child: Text('All Properties')),
                DropdownMenuItem(value: 'pending', child: Text('Pending')),
                DropdownMenuItem(value: 'approved', child: Text('Approved')),
                DropdownMenuItem(value: 'rejected', child: Text('Rejected')),
                DropdownMenuItem(value: 'blocked', child: Text('Blocked')),
                DropdownMenuItem(value: 'sold', child: Text('Sold')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStatus = value);
                }
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search properties...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),

          // Property list
          Expanded(child: _buildPropertyList()),
        ],
      ),
    );
  }

  Widget _buildPropertyList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _selectedStatus == 'all'
          ? _propertyService.getAllProperties()
          : _propertyService.getPropertiesByStatus(_selectedStatus),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final properties = snapshot.data ?? [];
        final filteredProperties = _searchController.text.isEmpty
            ? properties
            : properties
                  .where(
                    (property) => property['title']
                        .toString()
                        .toLowerCase()
                        .contains(_searchController.text.toLowerCase()),
                  )
                  .toList();

        if (filteredProperties.isEmpty) {
          return const Center(child: Text('No properties found'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: filteredProperties.length,
          itemBuilder: (context, index) {
            final property = filteredProperties[index];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: ListTile(
                leading:
                    property['imageUrls'] != null &&
                        property['imageUrls'].isNotEmpty
                    ? Image.network(
                        property['imageUrls'][0],
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                      )
                    : const Icon(Icons.home, size: 40),
                title: Text(property['title'] ?? 'No Title'),
                subtitle: Text(property['status']?.toUpperCase() ?? 'UNKNOWN'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (property['status'] == 'pending') ...[
                      IconButton(
                        icon: const Icon(Icons.check, color: Colors.green),
                        onPressed: () =>
                            _updateStatus(property['id'], 'approved'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () =>
                            _updateStatus(property['id'], 'rejected'),
                      ),
                    ],
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteProperty(property['id']),
                    ),
                  ],
                ),
                onTap: () => _showPropertyDetails(property),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _updateStatus(String propertyId, String status) async {
    try {
      await _propertyService.updatePropertyStatus(propertyId, status: status);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Property $status successfully')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to update status: $e')));
    }
  }

  Future<void> _deleteProperty(String propertyId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Property'),
        content: const Text('Are you sure you want to delete this property?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _propertyService.deleteProperty(propertyId);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Property deleted successfully')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete property: $e')),
        );
      }
    }
  }

  void _showPropertyDetails(Map<String, dynamic> property) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, controller) => SingleChildScrollView(
          controller: controller,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[400],
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                if (property['imageUrls'] != null &&
                    property['imageUrls'].isNotEmpty)
                  SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: Image.network(
                      property['imageUrls'][0],
                      fit: BoxFit.cover,
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  property['title'] ?? 'No Title',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Status: ${property['status']?.toUpperCase() ?? 'UNKNOWN'}',
                  style: TextStyle(
                    color: _getStatusColor(property['status']),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(property['description'] ?? 'No description'),
                const SizedBox(height: 16),
                Text('Price: \$${property['price'] ?? 'N/A'}'),
                Text('Location: ${property['location'] ?? 'N/A'}'),
                Text('Bedrooms: ${property['bedrooms'] ?? 'N/A'}'),
                Text('Bathrooms: ${property['bathrooms'] ?? 'N/A'}'),
                if (property['rejectionReason'] != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Rejection Reason: ${property['rejectionReason']}',
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      case 'blocked':
        return Colors.grey;
      default:
        return Colors.black;
    }
  }
}
