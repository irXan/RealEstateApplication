import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:realestate_app/models/property_model.dart';
import 'package:realestate_app/widgets/common/fav_button.dart';

class PropertyCard extends StatelessWidget {
  final Property? property;
  final String? imagePath;
  final String? title;
  final String? stockStatus;
  final String? status;

  const PropertyCard({
    super.key,
    this.property,
    this.imagePath,
    this.title,
    this.stockStatus,
    this.status,
  }) : assert(
         property != null || (imagePath != null && title != null),
         'Either property or both imagePath and title must be provided',
       );

  Widget _buildImage() {
    if (property != null && property!.imageUrls.isNotEmpty) {
      return Image.network(
        property!.imageUrls.first,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => Container(
          color: Colors.grey[300],
          child: const Center(child: Icon(Icons.broken_image, size: 50)),
        ),
      );
    } else if (imagePath != null) {
      return Image.asset(imagePath!, fit: BoxFit.cover);
    } else {
      return Container(
        color: Colors.grey[300],
        child: const Center(child: Icon(Icons.home, size: 50)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = property?.title ?? title ?? 'No Title';
    final displayStatus = property?.status ?? status ?? 'Available';
    final isSoldOut = displayStatus.toLowerCase().contains('sold');

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 5,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 180,
            width: double.infinity,
            child: Stack(
              children: [
                _buildImage(),

                // ❤️ FAVORITE BUTTON (TOP RIGHT)
                if (property?.id != null)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: FavoriteButton(propertyId: property!.id!),
                  ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 4),

                if (displayStatus.isNotEmpty)
                  Text(
                    displayStatus,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: isSoldOut ? Colors.red[700] : Colors.green[700],
                      fontWeight: FontWeight.w500,
                    ),
                  ),

                const SizedBox(height: 8),

                if (property != null) ...[
                  Text(
                    "\$${property!.price.toStringAsFixed(0)}",
                    style: GoogleFonts.montserrat(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),

                  const SizedBox(height: 10),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _iconText(Icons.bed, "${property!.bedrooms} Beds"),
                      _iconText(Icons.bathtub, "${property!.bathrooms} Baths"),
                      _iconText(
                        Icons.square_foot,
                        "${property!.area.toStringAsFixed(0)} sqft",
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconText(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.black54),
        const SizedBox(width: 4),
        Text(text),
      ],
    );
  }
}
