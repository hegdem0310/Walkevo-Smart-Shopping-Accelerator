import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';

import 'signin.dart';

class EntryPageWidget extends StatefulWidget {
  @override
  _EntryPageWidgetState createState() => _EntryPageWidgetState();
}

class _EntryPageWidgetState extends State<EntryPageWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();


    _controller = AnimationController(
      vsync: this,
      duration: Duration(seconds: 5),
    )..repeat(reverse: false);

    // Navigate to Home Page after animation completes
    Timer(Duration(seconds: 5), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => SigninWidget()),
      );
    });
  }
 
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get screen size dynamically for responsiveness
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Color.fromRGBO(69, 214, 247, 1), // Background color
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.rotate(
              angle: _controller.value * 3 * 2 * pi, // 3 full rotations
              child: Container(
                width: screenWidth * 0.5, // 50% of screen width
                height: screenWidth * 0.5, // Keep it square
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/Walkevo-logo.png'),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
