import 'package:flutter/material.dart';

class RatingModal extends StatefulWidget {
  final void Function(int rating) onSubmit;

  const RatingModal({super.key, required this.onSubmit});

  @override
  State<RatingModal> createState() => _RatingModalState();
}

class _RatingModalState extends State<RatingModal> {
  int _selectedRating = 0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Title
            const Text(
              "Rate Seller",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 12),

            const Text(
              "How was your experience with this seller?",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),

            const SizedBox(height: 20),

            // ── Stars
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starIndex = index + 1;

                return IconButton(
                  onPressed: () {
                    setState(() {
                      _selectedRating = starIndex;
                    });
                  },
                  icon: Icon(
                    _selectedRating >= starIndex
                        ? Icons.star
                        : Icons.star_border,
                    size: 34,
                    color: Colors.amber,
                  ),
                );
              }),
            ),

            const SizedBox(height: 20),

            // ── Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Cancel"),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _selectedRating == 0
                        ? null
                        : () {
                            widget.onSubmit(_selectedRating);
                            Navigator.pop(context);
                          },
                    child: const Text("Submit"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
