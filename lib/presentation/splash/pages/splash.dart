import 'package:another_flutter_splash_screen/another_flutter_splash_screen.dart';
import 'package:flutter/material.dart';

class Splash extends StatelessWidget {
  final Widget nextScreen;
  const Splash({super.key, required this.nextScreen});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FlutterSplashScreen.scale(
        childWidget: Image.asset('assets/images/applogo.png'),
        duration: const Duration(seconds: 5),
        animationDuration: const Duration(seconds: 3),
        nextScreen: nextScreen,
      ),
    );
  }
}
