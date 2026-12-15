import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

/// What Gia said back, and whether it is a real answer or a problem
/// reaching her (which the chat offers to retry).
class GiaReply {
  const GiaReply(this.text, {this.ok = true});

  const GiaReply.failed(this.text) : ok = false;

  final String text;
  final bool ok;
}

/// Gia's backend: a POC chatbot (AWS Lambda + Amazon Bedrock) that reads the
/// home's live device status. It knows the IoT 9 (main door lock), GSL D1
/// (back door lock), Eve Pro 4G Bullet (main door camera) and Eve Pro 4G
/// Mini-PT (back door camera), and understands English, Hinglish and typos.
///
/// Each chat has a session id, so follow-ups ("and the back door?") are
/// answered in context; [newSession] starts afresh.
class GiaService {
  GiaService({http.Client? client}) : _client = client ?? http.Client();

  /// The one the app uses; tests swap in their own.
  static GiaService shared = GiaService();

  static final _endpoint = Uri.parse(
    'https://tb6ibusfiguyenykspxcnm2lca0cqznk.lambda-url.ap-south-1.on.aws/',
  );

  /// Replies usually take 1–3 s; the first after a while can take ~4 s.
  static const _timeout = Duration(seconds: 15);

  final http.Client _client;
  String _session = _newSessionId();

  static String _newSessionId() {
    final random = Random.secure();
    final hex = List.generate(
      12,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return 'g1_$hex';
  }

  /// Forgets the conversation so far, for a cleared chat.
  void newSession() => _session = _newSessionId();

  Future<GiaReply> ask(String message) async {
    final text = message.trim();
    if (text.isEmpty) return const GiaReply.failed('Please type a question.');
    try {
      final response = await _client
          .post(
            _endpoint,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'message': text, 'session_id': _session}),
          )
          .timeout(_timeout);
      String? reply;
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is Map) reply = data['reply']?.toString().trim();
      } on FormatException {
        reply = null;
      }
      if (response.statusCode == 200 && reply != null && reply.isNotEmpty) {
        return GiaReply(reply);
      }
      if (response.statusCode >= 500) {
        return const GiaReply.failed(
          "Something went wrong on my side. Please try again in a moment.",
        );
      }
      return GiaReply.failed(
        reply?.isNotEmpty == true
            ? reply!
            : "I couldn't answer that (error ${response.statusCode}).",
      );
    } on TimeoutException {
      return const GiaReply.failed(
        'I took too long to answer. Please try again.',
      );
    } catch (_) {
      return const GiaReply.failed(
        "I can't reach the internet right now. Check your connection and "
        'try again.',
      );
    }
  }
}
