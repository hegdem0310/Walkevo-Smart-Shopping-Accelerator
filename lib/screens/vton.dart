import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_code_scanner_plus/qr_code_scanner_plus.dart';
import 'package:wapp2/screens/profile.dart';
import 'package:wapp2/screens/checklist.dart';
import 'package:wapp2/screens/home.dart';

class VtonpageWidget extends StatefulWidget {
  @override
  _VtonpageWidgetState createState() => _VtonpageWidgetState();
}

class _VtonpageWidgetState extends State<VtonpageWidget> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? _userImageUrl;
  String? _clothingImageUrl;
  File? _resultImageFile;
  bool _isLoading = false;
  final String _apiKey = '3d5112801dmsh5e8eed58f92f1e6p1e54cbjsnee75981c3d78';
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  late QRViewController _qrController;
  bool _isTorchOn = false;
  bool _isScanning = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final User? user = _auth.currentUser;
      if (user != null) {
        final userDoc = await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          setState(() {
            _userImageUrl = userDoc['imageUrl'];
          });
        }
      }
    } catch (e) {
      print("Error loading user data: $e");
    }
  }

  Future<void> _fetchClothingImage(String cqrId) async {
    try {
      setState(() {
        _isLoading = true;
      });

      final snapshot = await _firestore
          .collection('Clothes')
          .where('Cqrid', isEqualTo: cqrId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        setState(() {
          _clothingImageUrl = snapshot.docs.first.data()['Cimage'];
          _isScanning = false;
        });
        await _runVirtualTryOn();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Clothing not found for this QR code')),
        );
      }
    } catch (e) {
      print('Error fetching clothing: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _runVirtualTryOn() async {
    if (_userImageUrl == null || _clothingImageUrl == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse('https://try-on-diffusion.p.rapidapi.com/try-on-url'),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'x-rapidapi-host': 'try-on-diffusion.p.rapidapi.com',
          'x-rapidapi-key': _apiKey,
        },
        body: {
          'avatar_image_url': _userImageUrl!,
          'clothing_image_url': _clothingImageUrl!,
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/result_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(response.bodyBytes);

      setState(() {
        _resultImageFile = file;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onQRViewCreated(QRViewController controller) {
    _qrController = controller;
    _qrController.scannedDataStream.listen((scanData) async {
      final String code = scanData.code ?? '';
      if (code.isNotEmpty) {
        await _fetchClothingImage(code);
        _qrController.pauseCamera();
      }
    });
  }

  void _toggleTorch() {
    _qrController.toggleFlash();
    setState(() {
      _isTorchOn = !_isTorchOn;
    });
  }

  void _resetScan() {
    setState(() {
      _isScanning = true;
      _resultImageFile = null;
    });
    _qrController.resumeCamera();
  }

  @override
  void dispose() {
    _qrController.dispose();
    super.dispose();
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
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SizedBox(height: screenHeight * 0.05),

              // QR Scanner or Loading Indicator
              Container(
                width: screenWidth * 0.85,
                height: screenHeight * 0.4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                  border: Border.all(color: Colors.black, width: screenWidth * 0.005),
                ),
                child: _isLoading
                    ? Center(child: CircularProgressIndicator())
                    : _isScanning
                        ? Stack(
                            children: [
                              QRView(
                                key: qrKey,
                                onQRViewCreated: _onQRViewCreated,
                              ),
                              Positioned(
                                bottom: 10,
                                right: 10,
                                child: IconButton(
                                  icon: Icon(
                                    _isTorchOn ? Icons.flash_on : Icons.flash_off,
                                    size: 30,
                                  ),
                                  onPressed: _toggleTorch,
                                ),
                              ),
                            ],
                          )
                        : Center(
                            child: Text(
                              'QR Scanned Successfully',
                              style: TextStyle(fontSize: 18),
                            ),
                          ),
              ),

              SizedBox(height: screenHeight * 0.02),

              // Try-On Output Text
              Text(
                'Try on output',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: screenWidth * 0.045,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),

              SizedBox(height: screenHeight * 0.02),

              // Virtual Try-On Result
              Container(
                width: screenWidth * 0.85,
                height: screenHeight * 0.4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: Colors.white,
                  border: Border.all(color: Colors.black, width: screenWidth * 0.005),
                ),
                child: _resultImageFile != null
                    ? Image.file(_resultImageFile!, fit: BoxFit.cover)
                    : Center(
                        child: Text(
                          'Scan a clothing QR code to see results',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
              ),

              SizedBox(height: screenHeight * 0.02),

              // Rescan Button (when not scanning)
              if (!_isScanning)
                ElevatedButton(
                  onPressed: _resetScan,
                  child: Text('Scan Another QR Code'),
                ),

              SizedBox(height: screenHeight * 0.05),
            ],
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
)
          ],
        ),
      ),
    );
  }
}