import 'package:flutter/foundation.dart';

import 'package:godrej_one_sdk/service/gia_service.dart';

/// One line in the chat with Gia.
class GiaMessage {
  const GiaMessage.question(this.text) : fromUser = true, failed = false;

  GiaMessage.answer(GiaReply reply)
    : text = reply.text,
      fromUser = false,
      failed = !reply.ok;

  final String text;
  final bool fromUser;

  /// Gia couldn't be reached; the chat offers to ask again.
  final bool failed;
}

/// The conversation with Gia. It outlives the chat page, so closing the page
/// and opening it again carries on where it left off — including with an
/// answer that arrived in between.
class GiaChat extends ChangeNotifier {
  static final shared = GiaChat();

  List<GiaMessage> _messages = const [];
  bool _waiting = false;

  /// Bumped by [reset], so an answer to a forgotten question is dropped.
  int _session = 0;

  List<GiaMessage> get messages => _messages;

  /// A question is waiting for its answer.
  bool get waiting => _waiting;

  Future<void> ask(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _waiting) return;
    _messages = [..._messages, GiaMessage.question(text)];
    await _answer(text);
  }

  /// Asks the question before the failed answer at [index] again.
  Future<void> retry(int index) async {
    if (_waiting || index < 1) return;
    final question = _messages[index - 1].text;
    _messages = [..._messages]..removeAt(index);
    await _answer(question);
  }

  Future<void> _answer(String question) async {
    final session = _session;
    _waiting = true;
    notifyListeners();
    final reply = await GiaService.shared.ask(question);
    if (session != _session) return;
    _waiting = false;
    _messages = [..._messages, GiaMessage.answer(reply)];
    notifyListeners();
  }

  /// Forgets the conversation and starts a new one.
  void reset() {
    _session++;
    _messages = const [];
    _waiting = false;
    GiaService.shared.newSession();
    notifyListeners();
  }
}
