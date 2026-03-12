import 'package:flutter/material.dart';
import 'package:flutter_onboarding_slider/flutter_onboarding_slider.dart';
import 'package:lottie/lottie.dart';
import '../config/app_theme.dart'; // Make sure this path is correct

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: OnBoardingSlider(
        finishButtonText: 'Discover the Collection',
        onFinish: () => Navigator.pushReplacementNamed(
          context,
          '/signup',
          // arguments: 'John Doe',
        ),
        finishButtonStyle: FinishButtonStyle(
          backgroundColor: AppTheme.secondaryTextColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        skipTextButton: Text(
          'SKIP',
          style: TextStyle(
            color: AppTheme.secondaryTextColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        trailing: Icon(Icons.arrow_forward, color: AppTheme.secondaryTextColor),
        controllerColor: AppTheme.secondaryTextColor,
        background: [
          Center(
            child: Center(
              child: Lottie.asset(
                'assets/animations/ob1.json',
                height: 300,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Center(
            child: Lottie.asset(
              'assets/animations/ob2.json',
              height: 300,
              fit: BoxFit.contain,
            ),
          ),
          Center(
            child: Lottie.asset(
              'assets/animations/ob.json',
              height: 300,
              fit: BoxFit.contain,
            ),
          ),
          Center(
            child: Lottie.asset(
              'assets/animations/ob4.json',
              height: 300,
              fit: BoxFit.contain,
            ),
          ),
        ],
        totalPage: 4,
        speed: 1.8,
        headerBackgroundColor: AppTheme.backgroundColor,
        pageBodies: [
          onboardingText(
            "Welcome to WatchHub",
            "Discover premium watches with ease.",
          ),
          onboardingText("Track Orders", "Keep an eye on your orders live."),
          onboardingText(
            "Explore Exclusive Collection",
            "Find the perfect watch from curated premium brands.",
          ),
          onboardingText(
            "24/7 Customer Support",
            "We're here to help you anytime, anywhere.",
          ),
        ],
      ),
    );
  }

  static Widget onboardingText(String title, String desc) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 50),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.secondaryTextColor,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            desc,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppTheme.primaryColor,
              fontSize: 16,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }
}
