import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:wapp2/screens/checklist.dart';
import 'package:wapp2/screens/home.dart';
import 'package:wapp2/screens/profile.dart';

class MyCheckoutsPage extends StatefulWidget {
  @override
  _MyCheckoutsPageState createState() => _MyCheckoutsPageState();
}

class _MyCheckoutsPageState extends State<MyCheckoutsPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<dynamic> _checkouts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCheckouts();
  }

  Future<void> _loadCheckouts() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data()?.containsKey('CHECKOUTS') == true) {
        setState(() {
          _checkouts = doc.data()!['CHECKOUTS'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
      backgroundColor: Colors.white,
      body: Container(
        margin: EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Color.fromRGBO(69, 214, 247, 1), width: 5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            SizedBox(height: 42),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Align(
                alignment: Alignment.center,
                child: Text(
                  "My Checkouts",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            SizedBox(height: 20),
            
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator())
                  : _checkouts.isEmpty
                      ? Center(child: Text("No checkouts found"))
                      : Container(
                          padding: EdgeInsets.symmetric(horizontal: 16),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: _checkouts.map((checkout) {
                              // Extract the date key (format: "2025-4-18 21:31")
                              final dateKey = checkout.keys.firstWhere(
                                (key) => key != 'totalAmount' && key != 'timestamp',
                                orElse: () => '');
                              
                              // Get the items list
                              final items = dateKey.isNotEmpty 
                                  ? (checkout[dateKey] as List?) ?? []
                                  : [];
                              
                              final total = checkout['totalAmount'] ?? 0;
                              final timestamp = checkout['timestamp'];
                              
                              // Format the date for display
                              String formattedDate = dateKey;
                              if (timestamp is Timestamp) {
                                formattedDate = _formatTimestamp(timestamp);
                              } else if (dateKey.isNotEmpty) {
                                formattedDate = _formatDateString(dateKey);
                              }

                              return Container(
                                width: MediaQuery.of(context).size.width * 0.85,
                                margin: EdgeInsets.only(right: 16),
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    side: BorderSide(color: Colors.black, width: 1),
                                  ),
                                  elevation: 3,
                                  child: Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          formattedDate,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.blue[800],
                                          ),
                                        ),
                                        SizedBox(height: 12),
                                        
                                        // Product details section
                                        Expanded(
                                          child: ListView(
                                            children: items.map<Widget>((item) {
                                              final name = item['name'] ?? 'Unknown';
                                              final quantity = item['quantity'] ?? 1;
                                              final price = (item['price'] ?? 0).toDouble();
                                              final totalPrice = price * quantity;
                                              
                                              return Padding(
                                                padding: EdgeInsets.only(bottom: 8),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text(
                                                          name,
                                                          style: TextStyle(
                                                            fontSize: 16,
                                                            fontWeight: FontWeight.w600,
                                                          ),
                                                        ),
                                                        Text(
                                                          "$quantity × ₹${price.toStringAsFixed(2)}",
                                                          style: TextStyle(fontSize: 14),
                                                        ),
                                                      ],
                                                    ),
                                                    SizedBox(height: 4),
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text(
                                                          "Item Total:",
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            color: Colors.grey[600],
                                                          ),
                                                        ),
                                                        Text(
                                                          "₹${totalPrice.toStringAsFixed(2)}",
                                                          style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight: FontWeight.bold,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    Divider(),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                        
                                        // Total section
                                        Padding(
                                          padding: EdgeInsets.only(top: 8),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Order Total:",
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                "₹${total.toStringAsFixed(2)}",
                                                style: TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.green[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
            ),
          ],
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
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(Timestamp timestamp) {
    final date = timestamp.toDate();
    return "${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
  }

  String _formatDateString(String dateString) {
    try {
      final parts = dateString.split(' ');
      if (parts.length >= 1) {
        final dateParts = parts[0].split('-');
        if (dateParts.length == 3) {
          return "${dateParts[2]}/${dateParts[1]}/${dateParts[0]} ${parts.length > 1 ? parts[1] : ''}";
        }
      }
      return dateString;
    } catch (e) {
      return dateString;
    }
  }
}