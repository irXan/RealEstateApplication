import 'package:flutter/material.dart';

class TutorialScreen extends StatelessWidget {
  const TutorialScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("App Tutorial")),
      body: const Center(
        child: Text("Tutorial coming soon...", style: TextStyle(fontSize: 18)),
      ),
    );
  }
}
