import 'dart:async';
import 'dart:convert';
import 'dart:io';

class RagAnswer {
  const RagAnswer({required this.answer, required this.details, required this.sources, required this.confidenceNote});
  final String answer;
  final List<Map<String, dynamic>> details;
  final List<String> sources;
  final String confidenceNote;
}

class RagService {
  const RagService();
  static const _baseUrl = 'http://127.0.0.1:8001';

  Future<RagAnswer> ask(String question) async {
    final normalizedQuestion = question.trim();
    if (normalizedQuestion.length < 2) {
      throw const RagException('Enter a question before asking the RAG agent.');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.postUrl(Uri.parse('$_baseUrl/ask'));
      request.headers.contentType = ContentType.json;
      request.headers.set(HttpHeaders.acceptHeader, ContentType.json.mimeType);
      request.add(utf8.encode(jsonEncode({'question': normalizedQuestion})));
      final response = await request.close().timeout(const Duration(seconds: 60));
      final body = await utf8.decoder.bind(response).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String? detail;
        try {
          final error = jsonDecode(body);
          if (error is Map) detail = error['detail']?.toString();
        } catch (_) {
          detail = body.trim().isEmpty ? null : body.trim();
        }
        if (response.statusCode == 404) {
          throw const RagException('The RAG server is outdated or /ask is missing. Restart rag_service.py on port 8001.');
        }
        throw RagException(detail ?? 'RAG request failed (HTTP ${response.statusCode}).');
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map) throw const RagException('RAG returned invalid JSON.');
      return RagAnswer(
        answer: decoded['answer']?.toString() ?? 'Information non trouvée dans le document.',
        details: (decoded['details'] as List? ?? const []).whereType<Map>().map(Map<String, dynamic>.from).toList(),
        sources: (decoded['sources'] as List? ?? const []).map((item) => item.toString()).toList(),
        confidenceNote: decoded['confidence_note']?.toString() ?? '',
      );
    } on SocketException {
      throw const RagException('The Gemini RAG service is not running. Start rag_service.py on 127.0.0.1:8001.');
    } on TimeoutException {
      throw const RagException('The Gemini RAG request timed out.');
    } on FormatException {
      throw const RagException('The Gemini RAG service returned invalid JSON.');
    } finally {
      client.close(force: true);
    }
  }
}

class RagException implements Exception {
  const RagException(this.message);
  final String message;
  @override
  String toString() => message;
}
