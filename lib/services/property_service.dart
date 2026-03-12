import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

import '../models/property_model.dart';

class PropertyService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ===== CLOUDINARY CONFIG =====
  final String cloudName = "dgqgnccj2";
  final String uploadPreset = "flutter_upload";

  // ⚠️ REQUIRED ONLY FOR IMAGE DELETE
  final String apiKey = "YOUR_CLOUDINARY_API_KEY";
  final String apiSecret = "YOUR_CLOUDINARY_API_SECRET";

  String? get currentUserId => _auth.currentUser?.uid;

  // ================= MULTI IMAGE UPLOAD =================
  Future<List<String>> uploadImages(List<dynamic> images) async {
    List<String> urls = [];

    final uri = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/upload",
    );

    for (var image in images) {
      var request = http.MultipartRequest("POST", uri)
        ..fields['upload_preset'] = uploadPreset;

      if (kIsWeb && image is Uint8List) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            image,
            filename: "property_image.jpg",
          ),
        );
      } else if (!kIsWeb && image is XFile) {
        request.files.add(
          await http.MultipartFile.fromPath('file', image.path),
        );
      } else {
        throw Exception("Invalid image type");
      }

      final response = await request.send();
      final responseData = await http.Response.fromStream(response);

      if (response.statusCode == 200) {
        final body = responseData.body;
        final String url = body.split('"secure_url":"')[1].split('"')[0];
        urls.add(url);
      } else {
        throw Exception("Cloudinary upload failed");
      }
    }

    return urls;
  }

  // ================= ADD PROPERTY =================
  Future<void> addProperty(
    Map<String, dynamic> data, {
    required List<dynamic> images,
  }) async {
    final sellerId = currentUserId;
    if (sellerId == null) throw Exception('No seller logged in');

    data['sellerId'] = sellerId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['imageUrls'] = images.isNotEmpty ? await uploadImages(images) : [];

    await _firestore.collection('properties').add(data);
  }

  // ================= UPDATE PROPERTY =================
  Future<void> updateProperty(
    String propertyId,
    Map<String, dynamic> data, {
    List<dynamic>? newImages,
  }) async {
    if (newImages != null && newImages.isNotEmpty) {
      data['imageUrls'] = await uploadImages(newImages);
    }

    await _firestore.collection('properties').doc(propertyId).update(data);
  }

  // ================= DELETE PROPERTY =================
  Future<void> deleteProperty(String propertyId) async {
    await _firestore.collection('properties').doc(propertyId).delete();
  }

  // ================= DELETE SINGLE IMAGE (NEW) =================
  Future<void> deleteImageFromCloudinary(String imageUrl) async {
    // Extract public_id from URL
    final uri = Uri.parse(imageUrl);
    final segments = uri.pathSegments;

    final filename = segments.last;
    final publicId = filename.split('.').first;

    final deleteUrl = Uri.parse(
      "https://api.cloudinary.com/v1_1/$cloudName/image/destroy",
    );

    final auth = base64Encode(utf8.encode("$apiKey:$apiSecret"));

    final response = await http.post(
      deleteUrl,
      headers: {'Authorization': 'Basic $auth'},
      body: {'public_id': publicId},
    );

    if (response.statusCode != 200) {
      throw Exception("Failed to delete image from Cloudinary");
    }
  }

  // ================= SELLER PROPERTIES =================
  Stream<List<Property>> getPropertiesBySeller(String sellerId) {
    return _firestore
        .collection('properties')
        .where('sellerId', isEqualTo: sellerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Property.fromFirestore(d)).toList());
  }

  // ================= ALL PROPERTIES =================
  Stream<List<Property>> getAllProperties() {
    return _firestore
        .collection('properties')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => Property.fromFirestore(d)).toList());
  }

  // ================= FILTERED PROPERTIES =================
  Stream<List<Property>> getFilteredProperties({
    required String category,
    required String subCategory,
    required String type,
  }) {
    Query query = _firestore.collection('properties');

    if (category.isNotEmpty) {
      query = query.where('category', isEqualTo: category);
    }
    if (subCategory.isNotEmpty) {
      query = query.where('subcategory', isEqualTo: subCategory);
    }
    if (type.isNotEmpty) {
      query = query.where('propertyType', isEqualTo: type);
    }

    return query.snapshots().map(
      (s) => s.docs.map((d) => Property.fromFirestore(d)).toList(),
    );
  }

  Future<String> uploadSingleImage(dynamic image) async {
    final urls = await uploadImages([image]);
    return urls.first;
  }
}
