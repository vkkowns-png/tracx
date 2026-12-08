import 'dart:convert';
import 'package:http/http.dart' as http;
class AiClient {
  AiClient._(this.endpoint);
  final Uri? endpoint;
  factory AiClient.fromEnvironment() {
    const raw = String.fromEnvironment('SELENIUM_API_URL');
    return AiClient._(raw.isEmpty ? null : Uri.tryParse(raw));
  }
  Future<String> ask(String prompt) async {
    final uri = endpoint; if (uri == null) throw StateError('AI endpoint is not configured');
    final response = await http.post(uri, headers: {'content-type':'application/json'}, body: jsonEncode({'message':prompt})).timeout(const Duration(seconds:25));
    if (response.statusCode < 200 || response.statusCode >= 300) throw Exception('AI service returned ' + response.statusCode.toString());
    final body = jsonDecode(response.body) as Map<String,dynamic>;
    return (body['reply'] ?? 'No reply returned').toString();
  }
}
