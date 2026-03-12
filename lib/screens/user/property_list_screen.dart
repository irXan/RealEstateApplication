import 'package:flutter/material.dart';
import 'package:realestate_app/screens/user/base_screen.dart';
import 'package:realestate_app/screens/user/property_details_screen.dart';
import 'package:realestate_app/screens/user/user_property_card.dart';
import 'package:realestate_app/services/property_service.dart';
import '../../../../models/property_model.dart';

class PropertyListScreen extends StatefulWidget {
  const PropertyListScreen({super.key});

  @override
  State<PropertyListScreen> createState() => _PropertyListScreenState();
}

class _PropertyListScreenState extends State<PropertyListScreen> {
  final TextEditingController _searchController = TextEditingController();

  String selectedCategory = '';
  String selectedSubCategory = '';
  String selectedType = '';

  final List<String> categories = ['', 'Residential', 'Commercial'];

  final List<String> subCategories = ['', 'Simple', 'Luxury'];

  final List<String> propertyTypes = ['', 'House', 'Apartment', 'Plot', 'Shop'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  DropdownButtonFormField<String> _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      value: value.isEmpty ? null : value,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: items
          .where((e) => e.isNotEmpty)
          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
          .toList(),
      onChanged: onChanged,
      isExpanded: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return BaseScreen(
      currentIndex: 1,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 80, left: 20, right: 20),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: "Search property...",
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(100),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(100),
                  borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),

          // 🎛 FILTERS
          Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 20),
            child: Column(
              children: [
                _buildDropdown(
                  label: 'Category',
                  value: selectedCategory,
                  items: categories,
                  onChanged: (v) {
                    setState(() => selectedCategory = v ?? '');
                  },
                ),
                const SizedBox(height: 10),
                _buildDropdown(
                  label: 'Sub Category',
                  value: selectedSubCategory,
                  items: subCategories,
                  onChanged: (v) {
                    setState(() => selectedSubCategory = v ?? '');
                  },
                ),
                const SizedBox(height: 10),
                _buildDropdown(
                  label: 'Property Type',
                  value: selectedType,
                  items: propertyTypes,
                  onChanged: (v) {
                    setState(() => selectedType = v ?? '');
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // 🏠 PROPERTY LIST
          Expanded(
            child: StreamBuilder<List<Property>>(
              stream: PropertyService().getFilteredProperties(
                category: selectedCategory,
                subCategory: selectedSubCategory,
                type: selectedType,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('No properties found'));
                }

                final filtered = snapshot.data!
                    .where(
                      (p) => p.title.toLowerCase().contains(
                        _searchController.text.toLowerCase(),
                      ),
                    )
                    .toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('No matching properties'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final property = filtered[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  PropertyDetailsPage(property: property),
                            ),
                          );
                        },
                        child: PropertyCard(property: property),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
