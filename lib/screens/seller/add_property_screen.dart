import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/property_model.dart';
import '../../services/property_service.dart';

class AddPropertyPage extends StatefulWidget {
  final Property? property;
  final String sellerId;

  const AddPropertyPage({super.key, this.property, required this.sellerId});

  @override
  State<AddPropertyPage> createState() => _AddPropertyPageState();
}

class _AddPropertyPageState extends State<AddPropertyPage> {
  final _formKey = GlobalKey<FormState>();
  final ImagePicker _picker = ImagePicker();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _locationController = TextEditingController();
  final _bedroomsController = TextEditingController();
  final _bathroomsController = TextEditingController();
  final _areaController = TextEditingController();

  final List<dynamic> _pickedImages = [];
  List<String> _existingImageUrls = [];

  bool _isLoading = false;

  String? _selectedCategory = "Residential";
  String? _selectedSubcategory = "Simple";
  String? _selectedPropertyType = "Plot";
  String? _selectedStatus = "For Sale";

  bool get _isEditMode => widget.property != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) _loadEditData();
  }

  void _loadEditData() {
    final p = widget.property!;

    _titleController.text = p.title;
    _descriptionController.text = p.description;
    _priceController.text = p.price.toString();
    _locationController.text = p.location;
    _bedroomsController.text = p.bedrooms.toString();
    _bathroomsController.text = p.bathrooms.toString();
    _areaController.text = p.area.toString();

    _selectedCategory = p.category;
    _selectedSubcategory = p.subcategory;
    _selectedPropertyType = p.propertyType;
    _selectedStatus = p.status;

    _existingImageUrls = List<String>.from(p.imageUrls);
  }

  Future<void> _pickImages() async {
    final images = await _picker.pickMultiImage(
      imageQuality: 70,
      maxWidth: 1200,
    );

    if (images.isEmpty) return;

    if (kIsWeb) {
      for (final img in images) {
        _pickedImages.add(await img.readAsBytes());
      }
    } else {
      _pickedImages.addAll(images); // 🔥 APPEND instead of CLEAR
    }

    setState(() {});
  }

  void _removePickedImage(int index) {
    setState(() {
      _pickedImages.removeAt(index);
    });
  }

  void _removeExistingImage(int index) {
    setState(() {
      _existingImageUrls.removeAt(index);
    });
  }

  Future<void> _saveProperty() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final service = PropertyService();

      List<String> finalImageUrls = List.from(_existingImageUrls);

      if (_pickedImages.isNotEmpty) {
        final newUrls = await service.uploadImages(_pickedImages);
        finalImageUrls.addAll(newUrls);
      }

      final data = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': double.parse(_priceController.text),
        'location': _locationController.text.trim(),
        'bedrooms': int.parse(_bedroomsController.text),
        'bathrooms': int.parse(_bathroomsController.text),
        'area': double.parse(_areaController.text),
        'category': _selectedCategory,
        'subcategory': _selectedSubcategory,
        'propertyType': _selectedPropertyType,
        'status': _selectedStatus,
        'imageUrls': finalImageUrls,
        'sellerId': widget.sellerId,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final ref = FirebaseFirestore.instance.collection('properties');

      if (_isEditMode) {
        await ref.doc(widget.property!.id).update(data);
      } else {
        data['createdAt'] = FieldValue.serverTimestamp();
        await ref.add(data);
      }

      if (!mounted) return;
      Navigator.pop(context, true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditMode ? 'Property updated!' : 'Property added!'),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _bedroomsController.dispose();
    _bathroomsController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditMode ? "Edit Property" : "Add Property",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _buildImagePicker(),
                    const SizedBox(height: 16),
                    _buildTextField(_titleController, "Title"),
                    _buildTextField(_descriptionController, "Description"),
                    _buildTextField(_priceController, "Price", isNumber: true),
                    _buildTextField(_locationController, "Location"),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            _bedroomsController,
                            "Bedrooms",
                            isNumber: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(
                            _bathroomsController,
                            "Bathrooms",
                            isNumber: true,
                          ),
                        ),
                      ],
                    ),
                    _buildTextField(
                      _areaController,
                      "Area (sq ft)",
                      isNumber: true,
                    ),

                    _buildDropdown(
                      "Category",
                      _selectedCategory,
                      ["Residential", "Commercial"],
                      (v) => setState(() => _selectedCategory = v),
                    ),

                    _buildDropdown(
                      "Subcategory",
                      _selectedSubcategory,
                      ["Simple", "Luxury"],
                      (v) => setState(() => _selectedSubcategory = v),
                    ),

                    _buildDropdown(
                      "Property Type",
                      _selectedPropertyType,
                      ["Apartment", "Plot"],
                      (v) => setState(() => _selectedPropertyType = v),
                    ),

                    // Status should appear ONLY in EDIT mode
                    if (_isEditMode)
                      _buildDropdown(
                        "Status",
                        _selectedStatus,
                        ["For Sale", "Sold", "Pending"],
                        (v) => setState(() => _selectedStatus = v),
                      ),

                    ElevatedButton(
                      onPressed: _saveProperty,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      child: Text(
                        _isEditMode ? "Update Property" : "Add Property",
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildImagePicker() {
    return GestureDetector(
      onTap: _pickImages,
      child: Container(
        height: 180,
        width: double.infinity,
        color: Colors.grey[300],
        child: (_pickedImages.isEmpty && _existingImageUrls.isEmpty)
            ? const Icon(Icons.camera_alt, size: 50)
            : ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  // ===== EXISTING IMAGES (EDIT MODE) =====
                  ..._existingImageUrls.asMap().entries.map((entry) {
                    final index = entry.key;
                    final url = entry.value;

                    return Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Image.network(
                            url,
                            width: 160,
                            fit: BoxFit.cover,
                          ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removeExistingImage(index),
                            child: const CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),

                  // ===== NEWLY PICKED IMAGES =====
                  ..._pickedImages.asMap().entries.map((entry) {
                    final index = entry.key;
                    final img = entry.value;

                    return Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: kIsWeb
                              ? Image.memory(
                                  img as Uint8List,
                                  width: 160,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  File((img as XFile).path),
                                  width: 160,
                                  fit: BoxFit.cover,
                                ),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: GestureDetector(
                            onTap: () => _removePickedImage(index),
                            child: const CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool isNumber = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: isNumber ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
        validator: (v) => v == null || v.isEmpty ? "Enter $label" : null,
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String? value,
    List<String> options,
    Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(labelText: label),
        items: options
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
