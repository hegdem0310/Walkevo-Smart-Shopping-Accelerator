import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class VirtualTryOnPage extends StatefulWidget {
  @override
  _VirtualTryOnPageState createState() => _VirtualTryOnPageState();
}

class _VirtualTryOnPageState extends State<VirtualTryOnPage> {
  File? avatarImage;
  File? clothingImage;
  File? resultImageFile;
  bool isLoading = false;
  final String _apiKey = '3d5112801dmsh5e8eed58f92f1e6p1e54cbjsnee75981c3d78';

  Future<void> uploadImages() async {
    if (avatarImage == null || clothingImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please select both images first')),
      );
      return;
    }

    setState(() {
      isLoading = true;
      resultImageFile = null;
    });

    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://try-on-diffusion.p.rapidapi.com/try-on-file'),
      );

      request.headers.addAll({
        'x-rapidapi-host': 'try-on-diffusion.p.rapidapi.com',
        'x-rapidapi-key': _apiKey,
      });

      // Add images with proper content type
      final avatarExt = path.extension(avatarImage!.path).toLowerCase();
      final clothingExt = path.extension(clothingImage!.path).toLowerCase();

      request.files.add(await http.MultipartFile.fromPath(
        'avatar_image',
        avatarImage!.path,
        contentType: MediaType('image', avatarExt == '.png' ? 'png' : 'jpeg'),
      ));

      request.files.add(await http.MultipartFile.fromPath(
        'clothing_image',
        clothingImage!.path,
        contentType: MediaType('image', clothingExt == '.png' ? 'png' : 'jpeg'),
      ));

      var response = await request.send();

      if (response.statusCode != 200) {
        throw Exception('Server error: ${response.statusCode}');
      }

      // Get the image bytes directly
      final bytes = await response.stream.toBytes();
      
      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/result_${DateTime.now().millisecondsSinceEpoch}.jpg');
      await file.writeAsBytes(bytes);

      setState(() {
        resultImageFile = file;
      });

    } on SocketException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Network error: Please check your internet connection')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}')),
      );
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> pickImage(bool isAvatar) async {
    try {
      final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (pickedFile != null) {
        setState(() {
          if (isAvatar) {
            avatarImage = File(pickedFile.path);
          } else {
            clothingImage = File(pickedFile.path);
          }
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick image: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Virtual Try-On')),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            // Avatar image selection
            Text('Step 1. Upload avatar image', style: TextStyle(fontSize: 18)),
            SizedBox(height: 10),
            avatarImage != null
                ? Image.file(avatarImage!, height: 200)
                : Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: Center(child: Text('No avatar image selected')),
                  ),
            ElevatedButton(
              onPressed: () => pickImage(true),
              child: Text('Select Avatar Image'),
            ),
            
            SizedBox(height: 20),
            
            // Clothing image selection
            Text('Step 2. Upload clothing image', style: TextStyle(fontSize: 18)),
            SizedBox(height: 10),
            clothingImage != null
                ? Image.file(clothingImage!, height: 200)
                : Container(
                    height: 200,
                    color: Colors.grey[200],
                    child: Center(child: Text('No clothing image selected')),
                  ),
            ElevatedButton(
              onPressed: () => pickImage(false),
              child: Text('Select Clothing Image'),
            ),
            
            SizedBox(height: 30),
            
            // Run button
            ElevatedButton(
              onPressed: uploadImages,
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(horizontal: 30, vertical: 15),
              ),
              child: isLoading 
                  ? CircularProgressIndicator(color: Colors.white)
                  : Text('Run Virtual Try-On', style: TextStyle(fontSize: 18)),
            ),
            
            SizedBox(height: 30),
            
            // Results
            if (isLoading)
              CircularProgressIndicator()
            else if (resultImageFile != null)
              Column(
                children: [
                  Text('Try-On Result:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Image.file(resultImageFile!),
                ],
              ),
          ],
        ),
      ),
    );
  }
}