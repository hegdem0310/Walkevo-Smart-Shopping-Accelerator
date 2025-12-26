import 'package:flutter/material.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:wapp2/screens/processing.dart';

class QRScannerScreen extends StatefulWidget {
  @override
  _QRScannerScreenState createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  late QRViewController _controller;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final Set<String> _scannedQRCodes = {};
  final List<Map<String, dynamic>> _scannedProducts = [];
  bool _isTorchOn = false;
  bool _isProcessingPayment = false;
  double? _userCurrentWeight;
  List<String> _missingProducts = [];

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
    _fetchUserData();
  }

  Future<void> _initializeFirebase() async {
    await Firebase.initializeApp();
  }

  Future<void> _fetchUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          _userCurrentWeight = doc.data()?['currentWeight']?.toDouble() ?? 0.0;
          _missingProducts = List<String>.from(doc.data()?['checklist'] ?? []);
        });
      }
    }
  }

  void _onQRViewCreated(QRViewController controller) {
    _controller = controller;
    _controller.scannedDataStream.listen((scanData) async {
      final String qrCode = scanData.code ?? '';
      if (!_scannedQRCodes.contains(qrCode)) {
        _scannedQRCodes.add(qrCode);
        await _fetchProductDetails(qrCode);
      }
    });
  }

  Future<void> _fetchProductDetails(String qrCode) async {
    try {
      final barcodeSnapshot = await _firestore
          .collection('BarcodeDetails')
          .where('Bc', isEqualTo: qrCode)
          .limit(1)
          .get();

      if (barcodeSnapshot.docs.isNotEmpty) {
        final bid = barcodeSnapshot.docs.first.data()['Bid'] ?? '';
        
        final productSnapshot = await _firestore
            .collection('ProductDetails')
            .where('Pid', isEqualTo: bid)
            .limit(1)
            .get();

        if (productSnapshot.docs.isNotEmpty) {
          final productData = productSnapshot.docs.first.data();
          final productName = productData['Pname'] ?? 'Unknown';
          
          setState(() {
            _scannedProducts.insert(0, {
              ...productData,
              'quantity': 1,
            });
            
            if (_missingProducts.contains(productName)) {
              _missingProducts.remove(productName);
            }
          });
        }
      }
    } catch (e) {
      print('Error: $e');
    }
  }

  void _updateQuantity(int index, int newQuantity) {
    setState(() {
      _scannedProducts[index]['quantity'] = newQuantity;
    });
  }

  double get _totalAmount {
    return _scannedProducts.fold(0, (sum, product) {
      final price = (product['Pcost'] ?? 0).toDouble();
      final discount = (product['Pdiscount'] ?? 0).toDouble();
      final quantity = (product['quantity'] ?? 1).toDouble();
      return sum + ((price - discount) * quantity);
    });
  }

  double get _totalWeight {
    return _scannedProducts.fold(0, (sum, product) {
      final weight = (product['Pw'] ?? 0).toDouble();
      final quantity = (product['quantity'] ?? 1).toDouble();
      return sum + (weight * quantity);
    });
  }

  Future<void> _saveCheckout() async {
    if (_scannedProducts.isEmpty || _isProcessingPayment) return;

    if (_userCurrentWeight != null) {
      final missingWeight = _userCurrentWeight! - _totalWeight;
      if (missingWeight > 0.1) {
        Fluttertoast.showToast(
          msg: "${missingWeight.toStringAsFixed(2)}g missing!! CALLING PERSONNEL",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.TOP,
          backgroundColor: Colors.red,
          textColor: Colors.white,
          fontSize: 16.0
        );
        return;
      }
    }

    setState(() => _isProcessingPayment = true);

    try {
      final user = _auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('User not authenticated')),
        );
        return;
      }

      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      final currentBalance = (userDoc.data()?['CurrentBalance'] ?? 0).toDouble();
      
      if (currentBalance < _totalAmount) {
        Fluttertoast.showToast(
          msg: "Insufficient wallet balance",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.TOP,
          backgroundColor: Colors.red,
          textColor: Colors.white
        );
        return;
      }

      final now = DateTime.now();
      final formattedDate = '${now.year}-${now.month}-${now.day} ${now.hour}:${now.minute}';

      final checkoutData = {
        formattedDate: _scannedProducts.map((product) => {
          'name': product['Pname'],
          'quantity': product['quantity'],
          'price': product['Pcost'],
        }).toList(),
        'totalAmount': _totalAmount,
        'timestamp': Timestamp.now(),
      };

      final batch = _firestore.batch();
      final userRef = _firestore.collection('users').doc(user.uid);
      
      batch.update(userRef, {
        'CHECKOUTS': FieldValue.arrayUnion([checkoutData]),
        'currentWeight': 0.0,
        'CurrentBalance': FieldValue.increment(-_totalAmount),
        'checklist': [],
      });

      await batch.commit();

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => ProcessingPageWidget()),
      );

    } catch (e) {
      Fluttertoast.showToast(
        msg: "Payment failed: ${e.toString()}",
        toastLength: Toast.LENGTH_SHORT,
        gravity: ToastGravity.BOTTOM,
        backgroundColor: Colors.red,
        textColor: Colors.white
      );
    } finally {
      setState(() => _isProcessingPayment = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Checkout Process'),
        actions: [
          IconButton(
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
            onPressed: () {
              _controller.toggleFlash();
              setState(() => _isTorchOn = !_isTorchOn);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              height: MediaQuery.of(context).size.height * 0.4,
              child: QRView(
                key: qrKey,
                onQRViewCreated: _onQRViewCreated,
                overlay: QrScannerOverlayShape(
                  borderColor: Colors.blueAccent,
                  borderRadius: 10,
                  borderLength: 20,
                  borderWidth: 10,
                  cutOutSize: MediaQuery.of(context).size.width * 0.7,
                ),
              ),
            ),
            
            Column(
              children: [
                _scannedProducts.isEmpty
                    ? Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: Text('Scan products to begin')),
                      )
                    : Column(
                        children: _scannedProducts.map((product) {
                          return ProductCard(
                            name: product['Pname'] ?? 'Unknown',
                            cost: product['Pcost']?.toDouble() ?? 0,
                            weight: product['Pw']?.toDouble() ?? 0,
                            discount: product['Pdiscount']?.toDouble() ?? 0,
                            quantity: product['quantity'] ?? 1,
                            onQuantityChanged: (newQuantity) {
                              _updateQuantity(_scannedProducts.indexOf(product), newQuantity);
                            },
                          );
                        }).toList(),
                      ),
                
                if (_missingProducts.isNotEmpty) ...[
                  Card(
                    margin: EdgeInsets.all(16),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Missing from your checklist:',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.red,
                            ),
                          ),
                          SizedBox(height: 8),
                          ..._missingProducts.map((product) => Padding(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            child: Text('• $product'),
                          )).toList(),
                        ],
                      ),
                    ),
                  ),
                ],
                
                if (_scannedProducts.isNotEmpty) ...[
                  Container(
                    padding: EdgeInsets.all(16),
                    color: Colors.grey[900],
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total Amount:', 
                                style: TextStyle(color: Colors.white)),
                            Text('₹${_totalAmount.toStringAsFixed(2)}',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                )),
                          ],
                        ),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total Weight:', 
                                style: TextStyle(color: Colors.white)),
                            Text('${_totalWeight.toStringAsFixed(2)}g',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                )),
                          ],
                        ),
                        if (_userCurrentWeight != null) ...[
                          SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Expected Weight:', 
                                  style: TextStyle(color: Colors.white)),
                              Text('${_userCurrentWeight!.toStringAsFixed(2)}g',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  )),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: _saveCheckout,
                      child: _isProcessingPayment
                          ? CircularProgressIndicator(color: Colors.white)
                          : Text('PAY WITH WALLET',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              )),
                    ),
                  ),
                  SizedBox(height: 8),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final String name;
  final double cost;
  final double weight;
  final double discount;
  final int quantity;
  final Function(int) onQuantityChanged;

  const ProductCard({
    required this.name,
    required this.cost,
    required this.weight,
    required this.discount,
    required this.quantity,
    required this.onQuantityChanged,
  });

  @override
  Widget build(BuildContext context) {
    final discountedPrice = cost - discount;
    
    return Card(
      margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.shopping_bag, color: Colors.blue),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, 
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      )),
                  SizedBox(height: 4),
                  Row(
                    children: [
                      Text('₹${discountedPrice.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.green,
                            decoration: discount > 0 
                                ? TextDecoration.underline
                                : null,
                          )),
                      if (discount > 0) ...[
                        SizedBox(width: 8),
                        Text('₹${cost.toStringAsFixed(2)}',
                            style: TextStyle(color: Colors.red)),
                      ],
                      SizedBox(width: 16),
                      Text('${weight}g', 
                          style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            QuantitySelector(
              quantity: quantity,
              onChanged: onQuantityChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class QuantitySelector extends StatelessWidget {
  final int quantity;
  final Function(int) onChanged;

  const QuantitySelector({
    required this.quantity,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: Icon(Icons.remove),
          onPressed: () {
            if (quantity > 1) onChanged(quantity - 1);
          },
        ),
        Text(quantity.toString(),
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        IconButton(
          icon: Icon(Icons.add),
          onPressed: () => onChanged(quantity + 1),
        ),
      ],
    );
  }
}