import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:realestate_app/models/booking_model.dart';
import 'package:realestate_app/services/notification_sender.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> createBookingAndLockProperty(BookingModel booking) async {
    final propertyRef = _firestore.collection('properties').doc(booking.propertyId);
    final bookingRef = _firestore.collection('bookings').doc();

    await _firestore.runTransaction((tx) async {
      final propertySnap = await tx.get(propertyRef);
      if (!propertySnap.exists) {
        throw Exception('Property not found');
      }

      final propertyData = propertySnap.data() ?? <String, dynamic>{};
      final status = (propertyData['status'] ?? '').toString().toLowerCase();
      final alreadyBooked = status.contains('sold');
      if (alreadyBooked) {
        throw Exception('This property is already sold out.');
      }

      tx.set(bookingRef, {
        ...booking.toMap(),
        'id': bookingRef.id,
      });

      final soldOutStatus = booking.isPermanent
          ? 'Sold Out (Permanent)'
          : 'Sold Out (${booking.months} Months)';

      tx.update(propertyRef, {
        'status': soldOutStatus,
        'isBooked': true,
        'bookedAt': FieldValue.serverTimestamp(),
        'bookedBy': booking.buyerId,
        'bookingType': booking.plan,
        'bookingMonths': booking.months,
      });
    });

    final bookingText = booking.isPermanent
        ? 'Your property "${booking.propertyTitle}" has been permanently bought.'
        : 'Your property "${booking.propertyTitle}" has been booked for ${booking.months} month(s).';

    await NotificationSender.sendPush(
      receiverId: booking.sellerId,
      title: 'Property Booked',
      message: bookingText,
    );
  }
}
