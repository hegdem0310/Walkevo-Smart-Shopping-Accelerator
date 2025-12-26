import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:firebase_core/firebase_core.dart'; // Add this import

class BarcodeGeneratorScreen extends StatefulWidget {
  @override
  _BarcodeGeneratorScreenState createState() => _BarcodeGeneratorScreenState();
}

class _BarcodeGeneratorScreenState extends State<BarcodeGeneratorScreen> {
  final TextEditingController _idController = TextEditingController();
  FirebaseFirestore? _firestore; // Make nullable
  String _generatedBarcode = '';
  bool _isSaving = false;
  bool _isFirebaseInitialized = false;

  @override
  void initState() {
    super.initState();
    _initializeFirebase();
  }

  Future<void> _initializeFirebase() async {
    try {
      await Firebase.initializeApp();
      setState(() {
        _firestore = FirebaseFirestore.instance;
        _isFirebaseInitialized = true;
      });
    } catch (e) {
      Fluttertoast.showToast(msg: 'Firebase init error: $e');
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    super.dispose();
  }

  Future<void> _generateAndSaveBarcode() async {
    if (!_isFirebaseInitialized || _firestore == null) {
      Fluttertoast.showToast(msg: 'Firebase not initialized');
      return;
    }

    if (_idController.text.isEmpty) {
      Fluttertoast.showToast(msg: 'Please enter a cloth ID');
      return;
    }

    setState(() {
      _generatedBarcode = _idController.text;
      _isSaving = true;
    });

    try {
      await _saveToFirebase(_generatedBarcode);
      Fluttertoast.showToast(msg: 'QR Code saved to Firebase!');
    } catch (e) {
      Fluttertoast.showToast(msg: 'Error: $e');
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _saveToFirebase(String barcodeData) async {
    final querySnapshot = await _firestore!.collection('Clothes').get();
    final nextDocId = 'C${querySnapshot.size + 1}';

    await _firestore!.collection('Clothes').doc(nextDocId).set({
      'Cqr': barcodeData,
      'Cqrid': _generatedBarcode,
      'timestamp': FieldValue.serverTimestamp(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('QR Code Generator')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_isFirebaseInitialized)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  'Initializing Firebase...',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            TextField(
              controller: _idController,
              decoration: InputDecoration(
                labelText: 'Cloth ID',
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSaving || !_isFirebaseInitialized 
                  ? null 
                  : _generateAndSaveBarcode,
              child: _isSaving
                  ? CircularProgressIndicator()
                  : Text('Generate QR Code'),
            ),
            SizedBox(height: 30),
            if (_generatedBarcode.isNotEmpty)
              Center(
                child: QrImageView(
                  data: _generatedBarcode,
                  version: QrVersions.auto,
                  size: 200.0,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
