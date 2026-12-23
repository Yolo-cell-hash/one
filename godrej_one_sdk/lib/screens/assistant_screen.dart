import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:godrej_one_sdk/providers/profile_store.dart';
import 'package:godrej_one_sdk/screens/account/info_pages.dart';
import 'package:godrej_one_sdk/service/gia_chat.dart';
import 'package:godrej_one_sdk/service/show_elegant_toast.dart';
import 'package:godrej_one_sdk/widgets/gia_orb.dart';
import 'package:godrej_one_sdk/widgets/greeting_header.dart';
import 'package:godrej_one_sdk/widgets/soft_tile.dart';

const _brand = Color(0xFF810055);
const _online = Color(0xFF8DFC63);
const _grey = Color(0xFF8A8A8A);

const _text = TextStyle(fontFamily: 'GEG', package: 'godrej_one_sdk');

/// The assistant's name: Gia — Godrej Intelligent Assistant — the voice of
/// Godrej ONE.
const assistantName = 'Gia';

/// Opens the chat with Gia over the whole app, bottom bar included, growing
/// out of the corner her button floats in.
void openAssistant(BuildContext context) {
  Navigator.of(context, rootNavigator: true).push(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => const AssistantScreen(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.9, end: 1.0).animate(curved),
            alignment: const Alignment(0.85, 0.75),
            child: child,
          ),
        );
      },
    ),
  );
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

/// The chat with Gia: questions to her and her answers, from the home's live
/// device status (see [GiaChat]). Opened with [openAssistant].
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _chat = GiaChat.shared;

  /// How much of the chat has been on screen, so only new lines slide in.
  late int _seen = _chat.messages.length;

  @override
  void initState() {
    super.initState();
    _chat.addListener(_onChat);
    // Reopened mid-chat: carry on from its latest line.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _chat.removeListener(_onChat);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChat() {
    setState(() {});
    if (_chat.messages.lastOrNull?.failed ?? false) {
      HapticFeedback.lightImpact();
    }
    _scrollToEnd();
  }

  void _ask(String text) {
    if (text.trim().isEmpty || _chat.waiting) return;
    _input.clear();
    _chat.ask(text);
  }

  void _newChat() {
    _chat.reset();
    _input.clear();
    _seen = 0;
    showElegantToast(context, 'Started a new chat');
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.selectionClick();
    showElegantToast(context, 'Copied');
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _message(int i) {
    final messages = _chat.messages;
    if (i == messages.length) {
      return const _GiaLine(thinking: true, child: _TypingDots());
    }
    final message = messages[i];
    final Widget line;
    if (message.fromUser) {
      line = _UserLine(
        text: message.text,
        onLongPress: () => _copy(message.text),
      );
    } else if (message.failed) {
      line = _GiaLine(
        child: _FailedAnswer(
          text: message.text,
          onRetry: _chat.waiting ? null : () => _chat.retry(i),
        ),
      );
    } else {
      line = _GiaLine(
        onCopy: () => _copy(message.text),
        child: Text(
          message.text,
          style: _text.copyWith(
            fontSize: 15,
            height: 1.45,
            color: const Color(0xFF3A3A3A),
          ),
        ),
      );
    }
    if (i < _seen) return line;
    return _SlideIn(
      key: ValueKey('message-$i'),
      onDone: () => _seen = i + 1 > _seen ? i + 1 : _seen,
      child: line,
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final messages = _chat.messages;
    final started = messages.isNotEmpty;
    final waiting = _chat.waiting;

    return Scaffold(
      backgroundColor: _brand,
      body: BrandSheetPage(
        header: _ChatHeader(onNewChat: started ? _newChat : null),
        child: Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: !started
                    ? _StartPage(key: const ValueKey('start'), onAsk: _ask)
                    : ListView.builder(
                        key: const ValueKey('chat'),
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                        itemCount: messages.length + (waiting ? 1 : 0),
                        itemBuilder: (_, i) => _message(i),
                      ),
              ),
            ),
            if (started) ...[
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _followUps.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => _SuggestionChip(
                    label: _followUps[i],
                    onTap: waiting ? null : () => _ask(_followUps[i]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Composer(controller: _input, busy: waiting, onSend: _ask),
            ),
            SizedBox(height: media.padding.bottom + 14),
          ],
        ),
      ),
    );
  }
}

/// A new line rising into the chat, once.
class _SlideIn extends StatelessWidget {
  const _SlideIn({super.key, required this.child, required this.onDone});

  final Widget child;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      onEnd: onDone,
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 14 * (1 - t)),
          child: child,
        ),
      ),
    );
  }
}

/// Back, Gia and her status, then "Contact support" and "New chat".
class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.onNewChat});

  /// `null` while there is no chat to leave behind.
  final VoidCallback? onNewChat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        8,
        MediaQuery.paddingOf(context).top + 18,
        18,
        20,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const GiaOrb(size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  assistantName,
                  style: _text.copyWith(fontSize: 19, color: Colors.white),
                ),
                const SizedBox(height: 2),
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
                    Flexible(
                      child: Text(
                        'Your Godrej ONE assistant',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _text.copyWith(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          HeaderButton(
            label: 'Contact support',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SupportScreen()),
            ),
            child: Image.asset(
              'images/support_icon.png',
              package: 'godrej_one_sdk',
              height: 19,
              filterQuality: FilterQuality.medium,
            ),
          ),
          const SizedBox(width: 10),
          HeaderButton(
            label: 'New chat',
            onTap: onNewChat,
            child: const Icon(
              Icons.add_comment_outlined,
              color: _brand,
              size: 19,
            ),
          ),
        ],
      ),
    );
  }
}

/// Before the first question: Gia says hello and offers a question about
/// each device she knows.
class _StartPage extends StatelessWidget {
  const _StartPage({super.key, required this.onAsk});

  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    final name = context.select<ProfileStore, String>((s) => s.user.name);
    return ListView(
      padding: const EdgeInsets.fromLTRB(17, 34, 17, 20),
      children: [
        const Center(child: GiaOrb(size: 104, animated: true)),
        const SizedBox(height: 26),
        Text(
          'Hi $name, how can I help?',
          textAlign: TextAlign.center,
          style: _text.copyWith(fontSize: 23, color: _brand),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            'Ask about your locks and cameras,\nin English or Hinglish.',
            textAlign: TextAlign.center,
            style: _text.copyWith(fontSize: 14, height: 1.4, color: _grey),
          ),
        ),
        const SizedBox(height: 30),
        for (var i = 0; i < _starters.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 13,
              children: [
                for (final starter in _starters.skip(i).take(2))
                  Expanded(
                    child: _StarterCard(
                      starter: starter,
                      onTap: () => onAsk(starter.question),
                    ),
                  ),
              ],
            ),
          ),
        ],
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
    return Semantics(
      container: true,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: SoftTile(
          height: null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 15, 13, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(starter.icon, color: _brand, size: 22),
                const SizedBox(height: 12),
                Text(
                  starter.question,
                  style: _text.copyWith(
                    fontSize: 14.5,
                    height: 1.3,
                    color: _brand,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  starter.topic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text.copyWith(fontSize: 11, color: _grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The resident's question, in a brand bubble at the right.
class _UserLine extends StatelessWidget {
  const _UserLine({required this.text, required this.onLongPress});

  final String text;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(22);
    return Padding(
      padding: const EdgeInsets.fromLTRB(56, 8, 0, 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 11),
            decoration: const BoxDecoration(
              color: _brand,
              borderRadius: BorderRadius.only(
                topLeft: r,
                topRight: r,
                bottomLeft: r,
                bottomRight: Radius.circular(7),
              ),
            ),
            child: Text(
              text,
              style: _text.copyWith(
                fontSize: 15,
                height: 1.35,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Gia's side of the chat: her orb, then a raised white card.
class _GiaLine extends StatelessWidget {
  const _GiaLine({required this.child, this.onCopy, this.thinking = false});

  final Widget child;

  /// Her orb comes alive while she works on an answer.
  final bool thinking;

  /// What long-pressing the card does.
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(22);
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 28, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GiaOrb(size: 30, animated: thinking),
          const SizedBox(width: 10),
          Flexible(
            child: GestureDetector(
              onLongPress: onCopy,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(7),
                    topRight: r,
                    bottomLeft: r,
                    bottomRight: r,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.07),
                      blurRadius: 16,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.only(left: 20, right: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFEDEDED)),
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
          // Solid once there is something to send.
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (_, value, _) {
              final ready = !busy && value.text.trim().isNotEmpty;
              return Semantics(
                container: true,
                button: true,
                label: 'Send',
                enabled: ready,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: ready ? () => onSend(controller.text) : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 42,
                    height: 42,
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      color: ready ? _brand : const Color(0xFFEBD9E4),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_upward_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
