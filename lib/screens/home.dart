import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:wapp2/screens/pd.dart';
import 'package:wapp2/screens/profile.dart';
import 'package:wapp2/screens/checklist.dart';
import 'package:wapp2/screens/vton.dart';
import 'package:wapp2/screens/checkout.dart';


class HomePageWidget extends StatefulWidget {
  @override
  _HomePageWidgetState createState() => _HomePageWidgetState();
}

class _HomePageWidgetState extends State<HomePageWidget> {
  List<CameraDescription>? cameras;
  bool _isLoadingCameras = false;

  @override
  void initState() {
    super.initState();
    _initializeCameras();
  }

  Future<void> _initializeCameras() async {
    setState(() {
      _isLoadingCameras = true;
    });
    try {
      cameras = await availableCameras();
    } catch (e) {
      print('Error initializing cameras: $e');
    } finally {
      setState(() {
        _isLoadingCameras = false;
      });
    }
  }

  void _navigateToProductDescription() {
    if (cameras == null || cameras!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera not available')),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PdpageWidget(cameras!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(  // <-- Added this wrapper
        child: Center(
          child: Container(
            width: screenWidth * 0.95,
            constraints: BoxConstraints(  // <-- Added constraints for proper sizing
              minHeight: screenHeight,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              color: Colors.white,
              border: Border.all(
                color: Color.fromRGBO(69, 214, 247, 1),
                width: 8,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Welcome Message
                Container(
                  width: screenWidth * 0.9,
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: Color.fromRGBO(219, 223, 217, 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        spreadRadius: 2,
                        blurRadius: 10,
                        offset: Offset(4, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    'Welcome To Your Shopping Experience Accelerator!!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.black,
                      fontFamily: 'Inter',
                      fontSize: screenWidth * 0.07,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                SizedBox(height: screenHeight * 0.05),

                // Product Description Box
                GestureDetector(
                  onTap: _navigateToProductDescription,
                  child: buildBox("Product Description", screenWidth),
                ),

                SizedBox(height: screenHeight * 0.05),

                GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => VtonpageWidget()),
    );
  },
  child: buildBox("Virtual Try On!!", screenWidth),
),

                SizedBox(height: screenHeight * 0.05),

GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => QRScannerScreen()),
    );
  },
  child: buildBox("Checkout", screenWidth),
),

                SizedBox(height: screenHeight * 0.05),  // <-- Added extra space at bottom
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        width: double.infinity,
        height: 70,
        padding: EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          color: Colors.white,
          border: Border(
            top: BorderSide(width: 5, color: Colors.black.withOpacity(0.3)),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              spreadRadius: 2,
              blurRadius: 10,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
// Home Icon
GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => HomePageWidget()),
    );
  },
  child: buildIconContainer("Home.png"),
),

// Checklist Icon
GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChecklistpageWidget()),
    );
  },
  child: buildIconContainer("Checklist.png"),
),

// User Profile Icon
GestureDetector(
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ProfilePageWidget()),
    );
  },
  child: buildIconContainer("User.png"),
),
          ],
        ),
      ),
    );
  }

  Widget buildBox(String text, double screenWidth) {
    return Container(
      width: screenWidth * 0.7,
      padding: EdgeInsets.symmetric(vertical: 25),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Color.fromRGBO(69, 214, 247, 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            spreadRadius: 2,
            blurRadius: 10,
            offset: Offset(4, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.black,
            fontFamily: 'Inter',
            fontSize: screenWidth * 0.06,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget buildIconContainer(String iconName) {
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.transparent,
      ),
      child: Image.asset(
        'assets/icons/$iconName',
        fit: BoxFit.contain,
      ),
    );
  }
}