import 'package:flutter/material.dart';
import 'package:wapp2/screens/paid.dart'; // Import the paid page
import 'package:wapp2/screens/profile.dart';
import 'package:wapp2/screens/checklist.dart';
import 'package:wapp2/screens/home.dart';

class ProcessingPageWidget extends StatefulWidget {
  @override
  _ProcessingPageWidgetState createState() => _ProcessingPageWidgetState();
}

class _ProcessingPageWidgetState extends State<ProcessingPageWidget> {
  @override
  void initState() {
    super.initState();
    // Navigate to paid page after 4 seconds
    Future.delayed(Duration(seconds: 4), () {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => PaidPageWidget()),
      );
    });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color.fromRGBO(250, 250, 250, 1),
      body: Center(
        child: Container(
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: Color.fromRGBO(248, 247, 247, 0.247),
                offset: Offset(0, 4),
                blurRadius: 4,
              ),
            ],
            border: Border.all(color: Color.fromRGBO(69, 214, 247, 1), width: 5),
          ),
          child: Center(
            child: Container(
              width: 232,
              height: 232,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/processing.png'),
                  fit: BoxFit.contain,
                ),
              ),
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
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => HomePageWidget()),
                );
              },
              child: buildIconContainer("Home.png"),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ChecklistpageWidget()),
                );
              },
              child: buildIconContainer("Checklist.png"),
            ),
            GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ProfilePageWidget()),
                );
              },
              child: buildIconContainer("User.png"),
            )
          ],
        ),
      ),
    );
  }
}