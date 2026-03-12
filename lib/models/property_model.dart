import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Property {
  final String? id;
  final String title;
  final List<String> imageUrls;
  final String description;
  final double price;
  final String location;
  final String status;
  final int bedrooms;
  final int bathrooms;
  final double area;
  final String propertyType;
  final String category;
  final String subcategory;
  final String? sellerId;
  final DateTime? createdAt;
  final double rating;
  final String backgroundColorHex; // Stored as hex string

  Property({
    this.id,
    required this.title,
    required this.imageUrls,
    required this.description,
    required this.price,
    this.location = '',
    this.status = 'For Sale',
    this.bedrooms = 0,
    this.bathrooms = 0,
    this.area = 0.0,
    this.propertyType = 'House',
    this.category = 'Residential',
    this.subcategory = 'Simple',
    this.sellerId,
    this.createdAt, // DO NOT override → let Firestore handle
    this.rating = 0.0,
    this.backgroundColorHex = "#2196F3", // Default (blue)
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'imageUrls': imageUrls,
      'description': description,
      'price': price,
      'location': location,
      'status': status,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'area': area,
      'propertyType': propertyType,
      'category': category,
      'subcategory': subcategory,
      'sellerId': sellerId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'rating': rating,
      'backgroundColorHex': backgroundColorHex,
    };
  }

  factory Property.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return Property(
      id: doc.id,
      title: data['title'] ?? 'No Title',
      imageUrls: data['imageUrls'] != null
          ? List<String>.from(data['imageUrls'])
          : ['https://via.placeholder.com/400x300?text=Property+Image'],
      description: data['description'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0.0,
      location: data['location'] ?? '',
      status: data['status'] ?? 'For Sale',
      bedrooms: data['bedrooms'] ?? 0,
      bathrooms: data['bathrooms'] ?? 0,
      area: (data['area'] as num?)?.toDouble() ?? 0.0,
      propertyType: data['propertyType'] ?? 'House',
      category: data['category'] ?? 'Residential',
      subcategory: data['subcategory'] ?? 'Simple',
      sellerId: data['sellerId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      backgroundColorHex: data['backgroundColorHex'] ?? "#2196F3",
    );
  }

  Color get backgroundColor =>
      Color(int.parse(backgroundColorHex.replaceFirst('#', '0xFF')));

  Property copyWith({
    String? id,
    String? title,
    List<String>? imageUrls,
    String? description,
    double? price,
    String? location,
    String? status,
    int? bedrooms,
    int? bathrooms,
    double? area,
    String? propertyType,
    String? category,
    String? subcategory,
    String? sellerId,
    DateTime? createdAt,
    double? rating,
    String? backgroundColorHex,
  }) {
    return Property(
      id: id ?? this.id,
      title: title ?? this.title,
      imageUrls: imageUrls ?? this.imageUrls,
      description: description ?? this.description,
      price: price ?? this.price,
      location: location ?? this.location,
      status: status ?? this.status,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      area: area ?? this.area,
      propertyType: propertyType ?? this.propertyType,
      category: category ?? this.category,
      subcategory: subcategory ?? this.subcategory,
      sellerId: sellerId ?? this.sellerId,
      createdAt: createdAt ?? this.createdAt,
      rating: rating ?? this.rating,
      backgroundColorHex: backgroundColorHex ?? this.backgroundColorHex,
    );
  }
}
