class Prediction {
final String disease;
final double confidence;
final List<String> medicines;


Prediction({required this.disease, required this.confidence, required this.medicines});


factory Prediction.fromJson(Map<String, dynamic> j) {
return Prediction(
disease: j['disease'] ?? 'Unknown',
confidence: (j['confidence'] is num) ? (j['confidence'] as num).toDouble() : double.tryParse(j['confidence'].toString()) ?? 0.0,
medicines: j['medicines'] is List ? List<String>.from(j['medicines']) : <String>[],
);
}
}