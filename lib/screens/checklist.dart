import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:wapp2/screens/profile.dart';
import 'package:wapp2/screens/home.dart';

class ChecklistpageWidget extends StatefulWidget {
  @override
  _ChecklistpageWidgetState createState() => _ChecklistpageWidgetState();
}

class _ChecklistpageWidgetState extends State<ChecklistpageWidget> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> checklistItems = [];
  bool isLoading = true;
  bool _firebaseInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
  }

  Future<void> _initializeFirebase() async {
    await Firebase.initializeApp();
    setState(() => _firebaseInitialized = true);
    await _fetchProductsFromFirestore();
    await _loadUserChecklist();
  }

  Future<void> _fetchProductsFromFirestore() async {
    if (!_firebaseInitialized) return;

    try {
      QuerySnapshot querySnapshot = await _firestore
          .collection('ProductDetails')
          .get();

      setState(() {
        checklistItems = querySnapshot.docs.map((doc) {
          return {
            "title": doc['Pname'] ?? 'No Name',
            "price": doc['Pcost'] ?? 0,
            "discount": doc['Pdiscount'] ?? 0,
            "imageUrl": doc['Pimage'] ?? '',
            "isChecked": false,
            "documentId": doc.id,
          };
        }).toList();
      });
    } catch (e) {
      print("Error fetching products: $e");
    }
  }

  Future<void> _loadUserChecklist() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get();

      if (userDoc.exists && (userDoc.data() as Map<String, dynamic>).containsKey('checklist')) {
        List<String> userChecklist = List<String>.from(userDoc['checklist'] ?? []);

        setState(() {
          for (var item in checklistItems) {
            if (userChecklist.contains(item['title'])) {
              item['isChecked'] = true;
            }
          }
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error loading user checklist: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> _updateUserChecklist() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      List<String> checkedItems = checklistItems
          .where((item) => item['isChecked'])
          .map((item) => item['title'] as String)
          .toList();

      await _firestore
          .collection('users')
          .doc(user.uid)
          .update({'checklist': checkedItems});
    } catch (e) {
      print("Error updating checklist: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save checklist')),
      );
    }
  }

  double getTotalCost() {
    return checklistItems.fold(0, (sum, item) {
      return item["isChecked"] ? sum + (item["price"] as num) : sum;
    });
  }

  double getDiscountedTotal() {
    return checklistItems.fold(0, (sum, item) {
      if (item["isChecked"]) {
        double discount = (item["discount"] as num).toDouble();
        double price = (item["price"] as num).toDouble();
        return sum + (price - (price * discount / 100));
      }
      return sum;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        margin: EdgeInsets.all(16),
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Color.fromRGBO(69, 214, 247, 1),
            width: 4,
          ),
        ),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      child: Column(
                        children: checklistItems
                            .map((item) => _buildChecklistItem(item))
                            .toList(),
                      ),
                    ),
            ),
            _buildBudgetCard(),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNavBar(),
    );
  }

  Widget _buildChecklistItem(Map<String, dynamic> item) {
    return Card(
      margin: EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(5),
          ),
          child: item['imageUrl'] != null && item['imageUrl'].isNotEmpty
              ? Image.network(item['imageUrl'], fit: BoxFit.cover)
              : Icon(Icons.image, size: 30),
        ),
        title: Text(item["title"], style: TextStyle(fontSize: 16)),
        subtitle: Text(
          "${item["price"]} Rs (${item["discount"]}% off)",
          style: TextStyle(fontSize: 14),
        ),
        trailing: Checkbox(
          value: item["isChecked"],
          onChanged: (value) {
            setState(() {
              item["isChecked"] = value!;
            });
            _updateUserChecklist();
          },
        ),
      ),
    );
  }

  Widget _buildBudgetCard() {
    return Card(
      margin: EdgeInsets.only(bottom: 16),
      color: Colors.grey[100],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              'Estimated Budget',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue[800],
              ),
            ),
            SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Column(
                  children: [
                    Text('Total', style: TextStyle(fontSize: 14)),
                    Text(
                      '${getTotalCost().toStringAsFixed(2)} Rs',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Column(
                  children: [
                    Text('After Discount', style: TextStyle(fontSize: 14)),
                    Text(
                      '${getDiscountedTotal().toStringAsFixed(2)} Rs',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.fromRGBO(187, 188, 186, 1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          'Add Your Needs',
          style: TextStyle(
            fontSize: 24,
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

  Widget _buildBottomNavBar() {
    return Container(
      width: double.infinity,
      height: 70,
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        color: Colors.white,
        border: Border(
          top: BorderSide(
            width: 5,
            color: Colors.black.withOpacity(0.3),
          ),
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
    );
  }
}