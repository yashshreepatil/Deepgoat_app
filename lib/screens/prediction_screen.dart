import 'dart:io'; 
import 'package:flutter/material.dart';
import '../services/tflite_service.dart';

class PredictionScreen extends StatefulWidget {
  final File imageFile;

  const PredictionScreen({super.key, required this.imageFile});

  @override
  State<PredictionScreen> createState() => _PredictionScreenState();
}

class _PredictionScreenState extends State<PredictionScreen> {
  final TFLiteService tfService = TFLiteService();

  bool _isLoading = false;
  String? _disease;
  double? _confidence;
  List<String>? _medicines;

  @override
  void initState() {
    super.initState();
    _loadAndPredict();
  }

  Future<void> _loadAndPredict() async {
    await tfService.loadModel();
    await _predictDisease();
  }

  Future<void> _predictDisease() async {
    setState(() => _isLoading = true);

    try {
      final resultList = await tfService.predict(widget.imageFile.path);

      if (!mounted) return;

      if (resultList != null && resultList.isNotEmpty) {
        final first = resultList[0];
        setState(() {
          _disease = first["label"]?.toString() ?? "Unknown";
          _confidence = (first["confidence"] is num
                  ? (first["confidence"] as num) * 100
                  : 0.0)
              .toDouble();
          _medicines = (first["medicines"] != null
              ? List<String>.from(first["medicines"])
              : []);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Prediction failed: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Prediction Result"),
        backgroundColor: Colors.purple.shade700,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Image.file(widget.imageFile, height: 250),
            const SizedBox(height: 20),

            if (_isLoading)
              const CircularProgressIndicator()
            else if (_disease == null)
              const Text("No prediction yet.",
                  style: TextStyle(fontSize: 16, color: Colors.grey))
            else
              _buildResultCard()
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.purple.shade50,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha((0.3 * 255).toInt()),
            blurRadius: 6,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("🩺 Disease: $_disease",
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text("📊 Confidence: ${_confidence?.toStringAsFixed(2)}%",
              style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 10),
          const Text("💊 Recommended Medicines:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          ...?_medicines?.map((m) => Text("• $m")),
        ],
      ),
    );
  }
}
