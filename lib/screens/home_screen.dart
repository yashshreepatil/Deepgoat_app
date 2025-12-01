import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/tflite_service.dart';

class HomeScreen extends StatefulWidget {
  final String userName;
  const HomeScreen({super.key, required this.userName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  File? _imageFile;          // Mobile
  Uint8List? _webImage;      // Web
  Map<String, dynamic>? _prediction;
  final TFLiteService tfService = TFLiteService();
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();
  static const Color primaryGreen = Color.fromARGB(255, 49, 133, 45);

  @override
  void initState() {
    super.initState();
    tfService.loadModel();
  }

  Future<void> _pickImage(ImageSource source) async {
    final pickedFile = await _picker.pickImage(source: source);
    if (pickedFile != null) {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _webImage = bytes;
          _prediction = null;
        });
      } else {
        setState(() {
          _imageFile = File(pickedFile.path);
          _prediction = null;
        });
      }
    }
  }

  Future<void> _predictImage() async {
    if ((kIsWeb && _webImage == null) || (!kIsWeb && _imageFile == null)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Please select an image first")));
      return;
    }

    setState(() => _isLoading = true);

    Map<String, dynamic>? result;

    if (kIsWeb) {
      // Web prediction returns Map<String,dynamic>?
      result = await tfService.predictWeb(_webImage!);
    } else {
      // Mobile predict returns List<Map<String,dynamic>>?
      final resultList = await tfService.predict(_imageFile!.path);
      if (resultList != null && resultList.isNotEmpty) {
        result = {
          "label": resultList[0]["label"],
          "confidence": (resultList[0]["confidence"] * 100).toStringAsFixed(2),
        };
      }
    }

    setState(() {
      _prediction = result;
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    tfService.disposeModel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Hello, ${widget.userName}", style: const TextStyle(color: Colors.white)),
        backgroundColor: primaryGreen,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Image Display
            if (kIsWeb && _webImage != null)
              ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.memory(_webImage!, height: 220, fit: BoxFit.cover))
            else if (!kIsWeb && _imageFile != null)
              ClipRRect(
                  borderRadius: BorderRadius.circular(15),
                  child: Image.file(_imageFile!, height: 220, fit: BoxFit.cover))
            else
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Center(
                    child: Text(
                  "No image selected",
                  style: TextStyle(fontSize: 16),
                )),
              ),

            const SizedBox(height: 20),

            // Buttons: Gallery & Camera
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo, color: Colors.white),
                  label: const Text("Gallery", style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  label: const Text("Camera", style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Predict Button
            ElevatedButton(
              onPressed: _predictImage,
              style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen, minimumSize: const Size(double.infinity, 50)),
              child: const Text("Predict", style: TextStyle(color: Colors.white, fontSize: 18)),
            ),

            const SizedBox(height: 20),

            // Loading Indicator
            if (_isLoading) const CircularProgressIndicator(color: primaryGreen),

            const SizedBox(height: 20),

            // Prediction Result
            if (_prediction != null && !_isLoading)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                        blurRadius: 10,
                        color: primaryGreen.withAlpha((0.15 * 255).toInt()),
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      "Prediction",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _prediction!["label"] ?? "Unknown",
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Confidence: ${_prediction!["confidence"] ?? '0'}%",
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
