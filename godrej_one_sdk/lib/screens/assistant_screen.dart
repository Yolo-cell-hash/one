import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/service/gia_service.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/tab_navigator.dart';

const _brand = Color(0xFF810055);
const _online = Color(0xFF3FBF3F);
const _soft = Color(0xFFF4F1F3);
const _grey = Color(0xFF8A8A8A);

const _text = TextStyle(fontFamily: 'GEG', package: 'godrej_one_sdk');

/// The assistant's name: Gia — Godrej Intelligent Assistant — the voice of
/// Godrej ONE.
const assistantName = 'Gia';

/// The bar's chat tab: questions to Gia and her answers, from the home's
/// live device status (see [GiaService]).
class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const TabNavigator(tabId: 'assistant', root: _ChatPage());
  }
}

/// A question asked on the start page, with the device it is about.
class _StarterQuestion {
  const _StarterQuestion(this.icon, this.topic, this.question);

  final IconData icon;
  final String topic;
  final String question;
}

const _starters = [
  _StarterQuestion(
    Icons.lock_outline_rounded,
    'IoT 9 · Main door',
    'What is the battery of my main door lock?',
  ),
  _StarterQuestion(
    Icons.lock_outline_rounded,
    'GSL D1 · Back door',
    'Is the back door lock online?',
  ),
  _StarterQuestion(
    Icons.videocam_outlined,
    'Eve Pro 4G Bullet',
    'Is the main door camera working?',
  ),
  _StarterQuestion(
    Icons.videocam_outlined,
    'Eve Pro 4G Mini-PT',
    'Back door camera ka status kya hai?',
  ),
];

/// Quick follow-ups over the composer once the chat has begun.
const _followUps = [
  'Which devices need attention?',
  'Main door lock battery',
  'Back door lock status',
  'Main door camera',
  'Back door camera',
];

class _Message {
  const _Message.question(this.text) : fromUser = true, failed = false;

  _Message.answer(GiaReply reply)
    : text = reply.text,
      fromUser = false,
      failed = !reply.ok;

  final String text;
  final bool fromUser;

  /// Gia couldn't be reached; the bubble offers to ask again.
  final bool failed;
}

class _ChatPage extends StatefulWidget {
  const _ChatPage();

  @override
  State<_ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<_ChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages = <_Message>[];
  final _gia = GiaService.shared;
  bool _waiting = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _ask(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _waiting) return;
    _input.clear();
    setState(() {
      _messages.add(_Message.question(text));
      _waiting = true;
    });
    _scrollToEnd();
    await _answer(text);
  }

  Future<void> _answer(String question) async {
    final reply = await _gia.ask(question);
    if (!mounted) return;
    setState(() {
      _waiting = false;
      _messages.add(_Message.answer(reply));
    });
    if (!reply.ok) HapticFeedback.lightImpact();
    _scrollToEnd();
  }

  /// Asks the failed answer's question again, in its place.
  Future<void> _retry(int index) async {
    if (_waiting || index < 1) return;
    final question = _messages[index - 1].text;
    setState(() {
      _messages.removeAt(index);
      _waiting = true;
    });
    _scrollToEnd();
    await _answer(question);
  }

  void _clear() {
    if (_waiting) return;
    _gia.newSession();
    _input.clear();
    setState(_messages.clear);
    showElegantToast(context, 'Chat cleared');
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    showElegantToast(context, 'Copied');
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final w = media.size.width;
    // Same formulas HomeShell uses for its bar, so the input always sits
    // just above it.
    final barHeight = (w * 0.19).clamp(66.0, 84.0);
    final gap = (w * 0.035).clamp(12.0, 18.0);
    final name = context.select<ProfileStore, String>((s) => s.user.name);
    final started = _messages.isNotEmpty;

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          _ChatHeader(onClear: started && !_waiting ? _clear : null),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: !started
                  ? _StartPage(
                      key: const ValueKey('start'),
                      name: name,
                      onAsk: _ask,
                    )
                  : ListView.builder(
                      key: const ValueKey('chat'),
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      itemCount: _messages.length + 1,
                      itemBuilder: (context, i) {
                        if (i == _messages.length) {
                          return _waiting
                              ? const _Bubble(
                                  fromUser: false,
                                  child: _TypingDots(),
                                )
                              : const SizedBox.shrink();
                        }
                        final message = _messages[i];
                        return _Bubble(
                          fromUser: message.fromUser,
                          failed: message.failed,
                          onLongPress: message.failed
                              ? null
                              : () => _copy(message.text),
                          child: message.failed
                              ? _FailedAnswer(
                                  text: message.text,
                                  onRetry: _waiting ? null : () => _retry(i),
                                )
                              : Text(
                                  message.text,
                                  style: _text.copyWith(
                                    fontSize: 15,
                                    height: 1.35,
                                    color: message.fromUser
                                        ? Colors.white
                                        : _brand,
                                  ),
                                ),
                        );
                      },
                    ),
            ),
          ),
          if (started) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _followUps.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => _SuggestionChip(
                  label: _followUps[i],
                  onTap: _waiting ? null : () => _ask(_followUps[i]),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _Composer(controller: _input, busy: _waiting, onSend: _ask),
          ),
          SizedBox(height: barHeight + media.padding.bottom + gap * 1.3),
        ],
      ),
    );
  }
}

/// Before the first question: Gia says hello and offers a question about
/// each device she knows.
class _StartPage extends StatelessWidget {
  const _StartPage({super.key, required this.name, required this.onAsk});

  final String name;
  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      children: [
        const SizedBox(height: 8),
        const Center(child: _GiaAvatar(size: 64)),
        const SizedBox(height: 14),
        Text(
          'Hi $name, how can I help?',
          textAlign: TextAlign.center,
          style: _text.copyWith(fontSize: 22, color: _brand),
        ),
        const SizedBox(height: 6),
        Text(
          'Ask me about your locks and cameras: battery, connectivity, '
          'status. English or Hinglish, both work.',
          textAlign: TextAlign.center,
          style: _text.copyWith(fontSize: 14, height: 1.35, color: _grey),
        ),
        const SizedBox(height: 22),
        Text('Try asking', style: _text.copyWith(fontSize: 14, color: _grey)),
        const SizedBox(height: 10),
        for (var i = 0; i < _starters.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _StarterCard(
                    starter: _starters[i],
                    onTap: () => onAsk(_starters[i].question),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StarterCard(
                    starter: _starters[i + 1],
                    onTap: () => onAsk(_starters[i + 1].question),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text(
          '$assistantName reads your devices’ live status. Answers can be '
          'imperfect.',
          textAlign: TextAlign.center,
          style: _text.copyWith(fontSize: 12, color: const Color(0xFFA6A6A6)),
        ),
      ],
    );
  }
}

class _StarterCard extends StatelessWidget {
  const _StarterCard({required this.starter, required this.onTap});

  final _StarterQuestion starter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _soft,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(starter.icon, color: _brand, size: 17),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      starter.topic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text.copyWith(fontSize: 11.5, color: _grey),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                starter.question,
                style: _text.copyWith(fontSize: 15, height: 1.3, color: _brand),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// An answer that didn't arrive: why, and a way to ask again.
class _FailedAnswer extends StatelessWidget {
  const _FailedAnswer({required this.text, required this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.error_outline_rounded,
                size: 18,
                color: Color(0xFFD64545),
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                text,
                style: _text.copyWith(
                  fontSize: 14.5,
                  height: 1.35,
                  color: const Color(0xFF5A5A5A),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: onRetry,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: onRetry == null ? _brand.withValues(alpha: 0.4) : _brand,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 5),
                Text(
                  'Try again',
                  style: _text.copyWith(fontSize: 13.5, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.onClear});

  /// Clears the chat; `null` while there is nothing to clear.
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 70, 24, 12),
      child: Row(
        children: [
          const _GiaAvatar(size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assistantName,
                  style: _text.copyWith(fontSize: 24, color: _brand),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: _online,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Online · your Godrej ONE assistant',
                      style: _text.copyWith(
                        fontSize: 13,
                        color: const Color(0xFF8A8A8A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<void>(
            tooltip: 'Chat options',
            color: Colors.white,
            elevation: 6,
            offset: const Offset(0, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            itemBuilder: (_) => [
              PopupMenuItem<void>(
                enabled: onClear != null,
                onTap: onClear,
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_sweep_outlined,
                      size: 20,
                      color: onClear != null ? _brand : _grey,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Clear chat',
                      style: _text.copyWith(
                        fontSize: 15,
                        color: onClear != null ? _brand : _grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFE6E6E6),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.more_vert_rounded,
                size: 22,
                color: _brand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GiaAvatar extends StatelessWidget {
  const _GiaAvatar({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA0206F), _brand],
        ),
      ),
      child: Icon(
        Icons.smart_toy_rounded,
        color: Colors.white,
        size: size * 0.52,
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.fromUser,
    required this.child,
    this.failed = false,
    this.onLongPress,
  });

  final bool fromUser;
  final Widget child;

  /// An answer that didn't arrive: outlined rather than filled.
  final bool failed;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(20);
    final bubble = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * 0.68,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: fromUser
            ? _brand
            : failed
            ? Colors.white
            : _soft,
        border: failed ? Border.all(color: const Color(0xFFE8D5DF)) : null,
        borderRadius: BorderRadius.only(
          topLeft: r,
          topRight: r,
          bottomLeft: fromUser ? r : const Radius.circular(6),
          bottomRight: fromUser ? const Radius.circular(6) : r,
        ),
      ),
      child: child,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: fromUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!fromUser) ...[
            const _GiaAvatar(size: 28),
            const SizedBox(width: 8),
          ],
          GestureDetector(onLongPress: onLongPress, child: bubble),
        ],
      ),
    );
  }
}

/// Three dots pulsing in turn while Gia "types".
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$assistantName is typing',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.symmetric(
                  horizontal: 2.5,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _brand.withValues(
                    alpha:
                        0.3 +
                        0.7 *
                            (1 - ((_controller.value * 3 - i) % 3).clamp(0, 1)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionChip extends StatelessWidget {
  const _SuggestionChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const StadiumBorder(side: BorderSide(color: Color(0xFFD9D9D9))),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Center(
            child: Text(
              label,
              style: _text.copyWith(
                fontSize: 14,
                color: onTap == null ? _brand.withValues(alpha: 0.4) : _brand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.busy,
    required this.onSend,
  });

  final TextEditingController controller;

  /// Waiting for an answer: sending is paused.
  final bool busy;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 18, right: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F6),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              onSubmitted: onSend,
              textInputAction: TextInputAction.send,
              textCapitalization: TextCapitalization.sentences,
              cursorColor: _brand,
              style: _text.copyWith(fontSize: 15, color: Colors.black),
              decoration: InputDecoration(
                hintText: 'Ask $assistantName anything',
                hintStyle: _text.copyWith(
                  fontSize: 15,
                  color: const Color(0xFFA6A6A6),
                ),
                border: InputBorder.none,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Send',
            enabled: !busy,
            child: GestureDetector(
              onTap: busy ? null : () => onSend(controller.text),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 42,
                height: 42,
                margin: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: busy ? _brand.withValues(alpha: 0.35) : _brand,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.arrow_upward_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
