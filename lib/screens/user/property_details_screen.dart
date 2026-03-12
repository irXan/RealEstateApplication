// lib/screens/property/property_details_page.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';

import '../../models/property_model.dart';
import '../../widgets/property/contact_seller_button.dart';

class PropertyDetailsPage extends StatelessWidget {
  final Property property;

  const PropertyDetailsPage({super.key, required this.property});

  @override
  Widget build(BuildContext context) {
    final isSoldOut = property.status.toLowerCase().contains('sold');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          property.title,
          style: GoogleFonts.orbitron(
            color: const Color(0xFF2C3E50),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C3E50)),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            /// Images
            CarouselSlider(
              options: CarouselOptions(
                height: 280,
                enlargeCenterPage: true,
                enableInfiniteScroll: true,
                viewportFraction: 0.9,
              ),
              items: property.imageUrls.isNotEmpty
                  ? property.imageUrls.map((imageUrl) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                        ),
                      );
                    }).toList()
                  : [
                      Container(
                        color: Colors.grey[300],
                        child: const Center(child: Icon(Icons.home, size: 50)),
                      ),
                    ],
            ),

            const SizedBox(height: 20),

            /// Title
            Text(
              property.title,
              style: GoogleFonts.poppins(
                color: const Color(0xFF2C3E50),
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            /// Rating
            if (property.rating > 0)
              RatingBarIndicator(
                rating: property.rating,
                itemBuilder: (context, _) =>
                    const Icon(Icons.star, color: Color(0xFFFFD700)),
                itemCount: 5,
                itemSize: 24.0,
              ),

            const SizedBox(height: 10),

            /// Price
            Text(
              '\$${property.price.toStringAsFixed(0)}',
              style: GoogleFonts.orbitron(
                color: const Color(0xFF009688),
                fontSize: 22,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 16),

            /// Features
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildFeature(Icons.bed, '${property.bedrooms} Beds'),
                _buildFeature(Icons.bathtub, '${property.bathrooms} Baths'),
                _buildFeature(Icons.square_foot, '${property.area} sqft'),
              ],
            ),

            const SizedBox(height: 16),

            /// Description
            Text(
              property.description,
              style: GoogleFonts.montserrat(
                color: Colors.grey[700],
                fontSize: 14,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 24),

            /// CONTACT SELLER (CHAT ENTRY POINT)
            if (property.id != null && property.sellerId != null)
              ContactSellerButton(
                propertyId: property.id!,
                sellerId: property.sellerId!,
                propertyTitle: property.title,
              ),

            const SizedBox(height: 24),

            /// Book Now
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isSoldOut
                    ? null
                    : () {
                        Navigator.pushNamed(
                          context,
                          '/booking',
                          arguments: property,
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSoldOut
                      ? Colors.grey
                      : const Color(0xFF02AA99),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 3,
                ),
                child: Text(
                  isSoldOut ? 'Sold Out' : 'Book Now',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeature(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF4F5CE6)),
        const SizedBox(height: 4),
        Text(
          text,
          style: GoogleFonts.poppins(
            color: const Color(0xFF2C3E50),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
