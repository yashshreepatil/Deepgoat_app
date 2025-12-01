import 'dart:typed_data';
import 'dart:io' show File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/tflite_service.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final TFLiteService tfService = TFLiteService();
  File? _imageFile;         // for mobile
  Uint8List? _webImage;     // for web
  bool _isLoading = false;
  Map<String, dynamic>? _prediction;
  final ImagePicker _picker = ImagePicker();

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
      await _predictImage(pickedFile.path);
    }
  }

  Future<void> _predictImage(String path) async {
    setState(() => _isLoading = true);
    final result = await tfService.predict(path);
    setState(() {
      if (result != null && result.isNotEmpty) {
        _prediction = {
          "label": result[0]["label"],
          "confidence": (result[0]["confidence"] * 100).toStringAsFixed(2),
        };
      }
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.deepPurple[50],
      appBar: AppBar(
        title: const Text('DeepGoat - Prediction'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            /// Image Display
            if (kIsWeb && _webImage != null)
              Image.memory(_webImage!, height: 220, fit: BoxFit.cover)
            else if (!kIsWeb && _imageFile != null)
              Image.file(_imageFile!, height: 220, fit: BoxFit.cover)
            else
              Container(
                height: 220,
                color: Colors.grey[300],
                child: const Center(child: Text("No image selected")),
              ),

            const SizedBox(height: 20),

            // Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo),
                  label: const Text("Gallery"),
                ),
                ElevatedButton.icon(
                  onPressed: () => _pickImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text("Camera"),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Loading
            if (_isLoading) const CircularProgressIndicator(),

            // Prediction
            if (_prediction != null && !_isLoading)
              Column(
                children: [
                  Text(
                    _prediction!["label"],
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    "Confidence: ${_prediction!["confidence"]}%",
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
