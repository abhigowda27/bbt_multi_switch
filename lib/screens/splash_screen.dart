import 'dart:async';

import 'package:bbtml_new/controllers/shared_preference.dart';
import 'package:bbtml_new/screens/account_register.dart';
import 'package:bbtml_new/screens/tabs_page.dart';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen> {
  bool? isLoggedIn;

  @override
  void initState() {
    super.initState();
    getLoginDetails();
  }

  Future<void> getLoginDetails() async {
    isLoggedIn = SharedPreferenceServices().getLoggedInStatus();
    if (isLoggedIn != null) {
      if (isLoggedIn == false) {
        Timer(
            const Duration(seconds: 2),
            () => Navigator.pushReplacement(
                  context,
                  PageRouteBuilder(
                    transitionDuration: const Duration(milliseconds: 1800),
                    reverseTransitionDuration:
                        const Duration(milliseconds: 1000),
                    pageBuilder: (context, animation, secondaryAnimation) =>
                        const RegisterPage(),
                    transitionsBuilder:
                        (context, animation, secondaryAnimation, child) {
                      return FadeTransition(
                        opacity: animation,
                        child: child,
                      );
                    },
                  ),
                ));
      } else {
        Timer(
          const Duration(seconds: 2),
          () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const TabsPage()),
          ),
        );
      }
    } else {
      Timer(
          const Duration(seconds: 2),
          () => Navigator.pushReplacement(
                context,
                PageRouteBuilder(
                  transitionDuration: const Duration(milliseconds: 1000),
                  reverseTransitionDuration: const Duration(milliseconds: 1800),
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const RegisterPage(),
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) {
                    return FadeTransition(
                      opacity: animation,
                      child: child,
                    );
                  },
                ),
              ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final height = screenSize.height;
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        mainAxisSize: MainAxisSize.max,
        children: [
          Column(
            children: [
              Hero(
                tag: 'logo',
                child: Image.asset(
                  isDarkTheme
                      ? "assets/images/belbird_logo_dark.png"
                      : "assets/images/belbird_logo.png",
                  height: height * .1,
                  fit: BoxFit.contain,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  'BelBird Technologies',
                  style: TextStyle(
                    fontSize: height * .03,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(
                  children: [
                    Text(
                      'Transforming Technologies for tomorrow',
                      style: TextStyle(
                        color: Colors.deepOrange,
                        fontSize: height * .02,
                        fontWeight: FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
