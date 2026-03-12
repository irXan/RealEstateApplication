import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:realestate_app/models/booking_model.dart';
import 'package:realestate_app/services/booking_service.dart';
import '../../config/app_theme.dart';

class BookingScreen extends StatefulWidget {
  final String? propertyId;
  final String? sellerId;
  final String? propertyTitle;
  final String? propertyImage;
  final double? price;
  final String? propertyStatus;

  const BookingScreen({
    super.key,
    this.propertyId,
    this.sellerId,
    this.propertyTitle,
    this.propertyImage,
    this.price,
    this.propertyStatus,
  });

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  final BookingService _bookingService = BookingService();

  static const List<String> _plans = [
    "6 Months",
    "12 Months",
    "18 Months",
    "Permanent Buying",
  ];

  String _duration = _plans.first;
  bool _isLoading = false;

  bool get _isAlreadySold =>
      (widget.propertyStatus ?? '').toLowerCase().contains('sold');

  int? get _selectedMonths {
    if (_duration == "Permanent Buying") return null;
    return int.tryParse(_duration.split(' ').first);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_outlined,
            color: Colors.black,
          ),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.pushReplacementNamed(context, '/home');
            }
          },
        ),
        title: Text(
          "Booking",
          style: GoogleFonts.orbitron(
            color: AppTheme.primaryColor,
            fontWeight: FontWeight.bold,
            fontSize: 22,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.propertyTitle != null) ...[
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 5,
                  margin: const EdgeInsets.all(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child:
                              (widget.propertyImage != null &&
                                  widget.propertyImage!.isNotEmpty)
                              ? Image.network(
                                  widget.propertyImage!,
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 180,
                                      width: double.infinity,
                                      color: Colors.grey[300],
                                      child: const Icon(
                                        Icons.image_not_supported,
                                        size: 50,
                                        color: Colors.grey,
                                      ),
                                    );
                                  },
                                )
                              : Container(
                                  height: 180,
                                  width: double.infinity,
                                  color: Colors.grey[300],
                                  child: const Icon(
                                    Icons.image_not_supported,
                                    size: 50,
                                    color: Colors.grey,
                                  ),
                                ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          widget.propertyTitle ?? 'Unknown Property',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        const SizedBox(height: 6),

                        if (widget.price != null)
                          Text(
                            "\$${widget.price!.toStringAsFixed(0)}",
                            style: GoogleFonts.montserrat(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],

              _buildTextField(
                _nameController,
                "Full Name",
                "Please enter your name",
              ),
              _buildTextField(
                _emailController,
                "Email",
                "Please enter your email",
                keyboardType: TextInputType.emailAddress,
              ),
              _buildTextField(
                _phoneController,
                "Phone Number",
                "Please enter your phone number",
                keyboardType: TextInputType.phone,
              ),

              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now().add(const Duration(days: 1)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setState(() {
                      _dateController.text = "${picked.toLocal()}".split(
                        " ",
                      )[0];
                    });
                  }
                },
                child: AbsorbPointer(
                  child: _buildTextField(
                    _dateController,
                    "Move-in Date",
                    "Please select a date",
                  ),
                ),
              ),

              // Duration Dropdown
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _duration,
                items: _plans.map((d) {
                  return DropdownMenuItem(value: d, child: Text(d));
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    _duration = val!;
                  });
                },
                decoration: _inputDecoration("Duration"),
              ),

              if (_isAlreadySold)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    "This property is already sold out and cannot be booked again.",
                    style: GoogleFonts.poppins(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

              const SizedBox(height: 30),

              // Confirm Booking Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (_isLoading || _isAlreadySold) ? null : _confirmBooking,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          "Confirm Booking",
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
      ),
    );
  }

  InputDecoration _inputDecoration(String hintText) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: GoogleFonts.poppins(color: Colors.black38),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String hintText,
    String validatorText, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return validatorText;
          }
          return null;
        },
        decoration: _inputDecoration(hintText),
        style: GoogleFonts.poppins(color: Colors.black87),
      ),
    );
  }

  Future<void> _confirmBooking() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please login first.")));
      return;
    }

    if (widget.propertyId == null || widget.sellerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Property booking data is incomplete.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final moveInDate = DateTime.tryParse(_dateController.text.trim());
      if (moveInDate == null) {
        throw Exception("Invalid move-in date.");
      }

      final booking = BookingModel(
        propertyId: widget.propertyId!,
        propertyTitle: widget.propertyTitle ?? "Property",
        propertyImage: widget.propertyImage,
        sellerId: widget.sellerId!,
        buyerId: uid,
        buyerName: _nameController.text.trim(),
        buyerEmail: _emailController.text.trim(),
        buyerPhone: _phoneController.text.trim(),
        moveInDate: moveInDate,
        plan: _duration,
        months: _selectedMonths,
        isPermanent: _duration == "Permanent Buying",
      );

      await _bookingService.createBookingAndLockProperty(booking);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Booking confirmed and property marked sold out."),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Booking failed: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateController.dispose();
    super.dispose();
  }
}
