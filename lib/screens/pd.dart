import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:tflite_v2/tflite_v2.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wapp2/screens/profile.dart';
import 'package:wapp2/screens/checklist.dart';
import 'package:wapp2/screens/home.dart';

class PdpageWidget extends StatefulWidget {
  final List<CameraDescription> cameras;
  PdpageWidget(this.cameras);
  @override
  _PdpageWidgetState createState() => _PdpageWidgetState();
}

class _PdpageWidgetState extends State<PdpageWidget> {
  late CameraController cameraController;
  bool isDetecting = false;
  String predOne = 'No product detected';
  String? productDetails;
  bool firebaseInitialized = false;
  double currentWeight = 0.0;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  // New state variables for quantity management
  int currentQuantity = 1;
  String? currentProductName;
  bool showQuantityControls = false;
  Map<String, int> cartItems = {}; // To track quantities per product

  @override
  void initState() {
    super.initState();
    initializeFirebase();
    initializeCamera();
    loadTfliteModel();
    _loadUserWeight();
  }

  Future<void> _loadUserWeight() async {
    if (_auth.currentUser == null) return;
    
    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
          
      if (userDoc.exists) {
        setState(() {
          currentWeight = (userDoc['currentWeight'] ?? 0.0).toDouble();
        });
      }
    } catch (e) {
      print('Error loading user weight: $e');
    }
  }

  Future<void> _updateUserWeight() async {
    if (_auth.currentUser == null) return;
    
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .update({
            'currentWeight': currentWeight,
          });
    } catch (e) {
      print('Error updating user weight: $e');
    }
  }

  Future<void> initializeFirebase() async {
    await Firebase.initializeApp();
    setState(() {
      firebaseInitialized = true;
    });
  }

  initializeCamera() async {
    cameraController = CameraController(widget.cameras.first, ResolutionPreset.high);
    await cameraController.initialize();

    if (!mounted) return;
    setState(() {});

    cameraController.startImageStream((image) {
      if (!isDetecting) {
        isDetecting = true;
        Tflite.runModelOnFrame(
          bytesList: image.planes.map((plane) {
            return plane.bytes;
          }).toList(),
          imageHeight: image.height,
          imageWidth: image.width,
          numResults: 1,
        ).then((value) {
          if (value != null && value.isNotEmpty) {
            setRecognitions(value);
          }
          isDetecting = false;
        });
      }
    });
  }

  loadTfliteModel() async {
    String? res;
    res = await Tflite.loadModel(
      model: "assets/model_unquant.tflite",
      labels: "assets/labels.txt",
    );
    print(res);
  }

  Future<void> fetchProductDetails(String productName) async {
    if (!firebaseInitialized) return;

    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('ProductDetails')
          .where('Pname', isEqualTo: productName)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        var doc = querySnapshot.docs.first;
        setState(() {
          productDetails = '''         
          Name: ${doc['Pname']}
          Price: ${doc['Pcost']}
          Ingredients: ${doc['Pingredients']}
          cal: ${doc['Pcal']}
          Discount: ${doc['Pdiscount']}
          Weight: ${doc['Pw']}
          '''; 
          currentProductName = doc['Pname'];
        });
      } else {
        setState(() {
          productDetails = 'No additional details found for $productName';
          currentProductName = null;
        });
      }
    } catch (e) {
      setState(() {
        productDetails = 'Error fetching details: ${e.toString()}';
        currentProductName = null;
      });
    }
  }

  void showQuantityDialog() {
    setState(() {
      showQuantityControls = true;
      currentQuantity = 1; // Reset to 1 for new product
    });
  }

  void incrementQuantity() {
    setState(() {
      currentQuantity++;
    });
  }

  void decrementQuantity() {
    if (currentQuantity > 1) {
      setState(() {
        currentQuantity--;
      });
    }
  }

  Future<void> confirmAddToCart() async {
    if (currentProductName == null) return;

    try {
      QuerySnapshot querySnapshot = await FirebaseFirestore.instance
          .collection('ProductDetails')
          .where('Pname', isEqualTo: currentProductName)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        var doc = querySnapshot.docs.first;
        double productWeight = double.parse(doc['Pw'].toString());
        
        setState(() {
          // Update total weight (quantity * product weight)
          currentWeight += productWeight * currentQuantity;
          
          // Update cart items
          cartItems.update(
            currentProductName!, 
            (value) => value + currentQuantity,
            ifAbsent: () => currentQuantity
          );
          
          // Reset for next product
          showQuantityControls = false;
          currentQuantity = 1;
        });
        
        // Update weight in Firebase
        await _updateUserWeight();
        
        print('Added $currentQuantity x ${doc['Pname']} (${productWeight}g each)');
      }
    } catch (e) {
      print('Error adding to cart: $e');
    }
  }

  Widget buildWeightInfo() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black, width: 1),
      ),
      child: Center(
        child: Text(
          'Total Weight: ${currentWeight.toStringAsFixed(2)} g',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget buildQuantityControls() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      padding: EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            icon: Icon(Icons.remove),
            onPressed: decrementQuantity,
          ),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 5),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              currentQuantity.toString(),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add),
            onPressed: incrementQuantity,
          ),
          SizedBox(width: 10),
          ElevatedButton(
            onPressed: confirmAddToCart,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: Text('Confirm'),
          ),
        ],
      ),
    );
  }

  setRecognitions(outputs) {
    if (outputs.isNotEmpty) {
      double confidence = outputs[0]['confidence'] * 100;
      if (confidence >= 92.0) {
        String detectedProduct = outputs[0]['label'];
        setState(() {
          predOne = "$detectedProduct (${confidence.toStringAsFixed(2)}%)";
        });

        fetchProductDetails(detectedProduct);
      } else {
        setState(() {
          predOne = "No product detected";
          productDetails = null;
          currentProductName = null;
        });
      }
    } else {
      setState(() {
        predOne = "No product detected";
        productDetails = null;
        currentProductName = null;
      });
    }
  }

  @override
  void dispose() {
    cameraController.dispose();
    Tflite.close();
    super.dispose();
  }

  Widget buildIconContainer(String iconName) {
    return GestureDetector(
      onTap: () {
        // Add navigation logic here if needed
      },
      child: Container(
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.blueAccent,
            width: 5.0,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
                  child: Center(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: <Widget>[
                        SizedBox(height: screenHeight * 0.05),

                        // Camera Preview
                        Container(
                          width: screenWidth * 0.85,
                          height: screenHeight * 0.45,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            color: Colors.white,
                            border: Border.all(color: Colors.black, width: screenWidth * 0.005),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: cameraController.value.isInitialized
                                ? CameraPreview(cameraController)
                                : Center(child: CircularProgressIndicator()),
                          ),
                        ),

                        SizedBox(height: 20),

                        // Add to Cart Button or Quantity Controls
                        if (!showQuantityControls)
                          ElevatedButton(
                            onPressed: () {
                              if (currentProductName != null) {
                                showQuantityDialog();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('No product detected to add to cart')),
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color.fromRGBO(69, 214, 247, 1),
                              padding: EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Text(
                              'Add to Cart',
                              style: TextStyle(
                                color: Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          )
                        else
                          buildQuantityControls(),

                        SizedBox(height: 10),

                        // Weight Info Card
                        buildWeightInfo(),

                        SizedBox(height: 20),

                        // Product Description Box
                        Container(
                          width: screenWidth * 0.85,
                          height: screenHeight * 0.40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: Colors.black, width: screenWidth * 0.005),
                          ),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Text(
                                  predOne,
                                  style: TextStyle(
                                    fontSize: screenWidth * 0.05,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                                SizedBox(height: 20),
                                if (productDetails != null)
                                  Text(
                                    productDetails!,
                                    style: TextStyle(
                                      fontSize: screenWidth * 0.04,
                                      color: Colors.black87,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: screenHeight * 0.05),
                      ],
                    ),
                  ),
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
              offset: Offset(0, -4),)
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
}