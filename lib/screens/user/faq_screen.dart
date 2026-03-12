import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:expansion_tile_card/expansion_tile_card.dart';

class FaqPage extends StatelessWidget {
  const FaqPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: IconButton(
          icon: const Icon(Icons.home_outlined, color: Color(0xFFD4AF37)),
          onPressed: () {
            Navigator.pushReplacementNamed(context, '/home');
          },
        ),
        title: Text(
          "FAQ's",
          style: GoogleFonts.poppins(
            color: const Color(0xFFD4AF37),
            fontSize: 20,
            fontWeight: FontWeight.w500,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              "Buying a Lx.Watch",
              style: GoogleFonts.poppins(
                color: const Color(0xFFD4AF37),
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),

          buildFaqCard(
            'How do I order a watch?',
            'Select your desired watch, add it to your cart, and proceed to checkout. You’ll receive a confirmation via email after placing the order.',
          ),
          buildFaqCard(
            'What payment methods do you accept?',
            'We accept all major credit and debit cards along with PayPal, providing secure and hassle-free transactions for your orders.',
          ),
          buildFaqCard(
            'How can I look after my Watch?',
            'Keep your watch clean, avoid exposing it to extreme heat or water, and have it serviced occasionally for best performance.',
          ),

          Padding(
            padding: const EdgeInsets.only(top: 30, bottom: 16),
            child: Text(
              "Caring for your Watch",
              style: GoogleFonts.poppins(
                color: const Color(0xFFD4AF37),
                fontSize: 22,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),

          buildFaqCard(
            'Can my watch be polished?',
            'Yes, your watch can be polished to restore its shine, but it’s recommended to have it done by a professional to avoid wear.',
          ),
          buildFaqCard(
            "How do I set or use specific function on WatchHub's Luxury Watches?",
            'Refer to the user manual provided with your watch for detailed instructions on setting time and using specific features.',
          ),
          buildFaqCard(
            "Do WatchHub's watches have Batteries?",
            'Yes, most WatchHub’s quartz models have batteries, while mechanical and automatic watches are powered by movement.',
          ),
        ],
      ),
    );
  }

  Widget buildFaqCard(String question, String answer) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ExpansionTileCard(
        elevation: 3,
        baseColor: Colors.white,
        expandedColor: Colors.grey[100],
        leading: const Icon(Icons.question_answer, color: Color(0xFFD4AF37)),
        title: Text(
          question,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.w500,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              answer,
              style: GoogleFonts.poppins(
                color: Colors.black87,
                fontSize: 15,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
