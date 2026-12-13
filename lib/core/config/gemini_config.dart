import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

//hasil analisis foto dari gemini
class PetAiAnalysis {
  final bool isProtected;
  final String species;
  final String breed;
  final String description;
  final String reason;

  const PetAiAnalysis({
    required this.isProtected,
    required this.species,
    required this.breed,
    required this.description,
    this.reason = '',
  });
}

class GeminiConfig {
  static const String apiKey = 'AQ.';
  static const String _model = 'gemini-4-hydrogen';

  static Future<PetAiAnalysis> analyzePetPhoto(Uint8List imageBytes) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent?key=$apiKey',
    );

    const prompt = '''
Analisis foto hewan ini untuk aplikasi adopsi dan marketplace hewan peliharaan di Indonesia.
Balas HANYA dalam format JSON valid dengan struktur berikut:
{
  "is_protected": boolean (true jika termasuk satwa dilindungi undang-undang di Indonesia seperti kukang, lutung, orangutan, elang, kakatua dilindungi, dll; false jika hewan peliharaan umum),
  "reason": "alasan singkat jika is_protected true, kosongkan jika false",
  "species": "jenis hewan umum dalam bahasa Indonesia, contoh: Kucing, Anjing, Kelinci, Burung, Reptil, Hamster",
  "breed": "ras atau morf spesifik hewan, contoh: Persia Medium, Leopard Gecko, Domestik",
  "description": "draf deskripsi singkat 2-3 kalimat yang natural dalam bahasa Indonesia mencakup perkiraan karakter dan catatan perawatan dasar, tanpa emoji"
}
''';

    final response = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {
                'inline_data': {
                  'mime_type': 'image/jpeg',
                  'data': base64Encode(imageBytes),
                }
              }
            ]
          }
        ],
        'generationConfig': {
          'responseMimeType': 'application/json',
          'temperature': 0.3,
        }
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Gagal menghubungi Gemini (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final rawText = decoded['candidates'][0]['content']['parts'][0]['text'] as String;

    //bersihkan format markdown jika ada
    final cleanJson = rawText
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();

    final data = jsonDecode(cleanJson) as Map<String, dynamic>;

    return PetAiAnalysis(
      isProtected: data['is_protected'] == true,
      reason: (data['reason'] ?? '').toString(),
      species: (data['species'] ?? '').toString(),
      breed: (data['breed'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
    );
  }
}