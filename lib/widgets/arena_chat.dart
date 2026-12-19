import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/chat_message.dart';
import 'profile_avatar.dart' show kFrames, ProfileFramedAvatar;
import '../theme/arcade.dart';
import '../theme/arcade_motion.dart';
import 'game_art.dart';
import 'chat_crew.dart';
import 'galaxy_crew.dart';

/// Shared by regular rooms, tournament lobbies and live matches.
class MessageBubble extends StatelessWidget {
  final ChatMessage msg;
  final bool isMe;
  final Color avatarColor;
  final String initials;
  final String avatarFrame;
  final VoidCallback? onAvatarTap;
  final bool isGrouped;
  final bool isLastInGroup;

  const MessageBubble({
    super.key,
    required this.msg,
    required this.isMe,
    required this.avatarColor,
    required this.initials,
    this.avatarFrame = 'none',
    this.onAvatarTap,
    this.isGrouped = false,
    this.isLastInGroup = true,
  });

  @override
  Widget build(BuildContext context) {
    if (msg.isBot) {
      return Center(
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 14),
          decoration: Arcade.stage(radius: 18, depth: 0),
          child: EmojiText(
            msg.text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Arcade.ice, fontSize: 13),
          ),
        ),
      );
    }
    final chat = ChatCrewScope.of(context)?.chat;
    Widget avatar([ChatCue? cue]) => ProfileFramedAvatar(
      key: ValueKey(msg.id),
      emoji: initials,
      color: avatarColor,
      frame: kFrames.firstWhere(
        (f) => f.id == avatarFrame,
        orElse: () => kFrames.first,
      ),
      size: 32,
      mood: cue?.messageId?.toString() == msg.id ? cue?.mood : null,
    );
    final at = msg.createdAt.toLocal();
    final time =
        '${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
    final accent = Color.lerp(avatarColor, Colors.white, .5)!;
    final radius = BorderRadius.circular(19).copyWith(
      bottomLeft: Radius.circular(isMe ? 19 : 5),
      bottomRight: Radius.circular(isMe ? 5 : 19),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: isLastInGroup ? 9 : 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            if (isLastInGroup)
              Semantics(
                container: true,
                button: onAvatarTap != null,
                label: 'Profil ${msg.sender}',
                child: GestureDetector(
                  onTap: onAvatarTap,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Arcade.deep,
                      border: Border.all(color: accent, width: 1.6),
                      boxShadow: [
                        BoxShadow(
                          color: avatarColor.withValues(alpha: .45),
                          blurRadius: 9,
                        ),
                      ],
                    ),
                    child: chat == null || Crew.find(initials) == null
                        ? avatar()
                        : ValueListenableBuilder(
                            valueListenable: chat.peer,
                            builder: (_, cue, _) => avatar(cue),
                          ),
                  ),
                ),
              )
            else
              const SizedBox(width: 41),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 470),
              decoration: Arcade.stage(
                top: isMe ? const Color(0xff804cea) : const Color(0xff363075),
                bottom: isMe
                    ? const Color(0xff5031c5)
                    : const Color(0xff221d55),
                rim: isMe ? const Color(0xffb499ff) : const Color(0xff645aa7),
                depth: 3,
              ).copyWith(borderRadius: radius),
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!isMe && !isGrouped)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(msg.sender, style: Arcade.title(14, accent)),
                    ),
                  Wrap(
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 12,
                    runSpacing: 3,
                    children: [
                      EmojiText(
                        msg.text,
                        style: const TextStyle(
                          fontFamily: 'Barlow',
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      Text(
                        time,
                        style: const TextStyle(
                          color: Arcade.ice,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChatInputBar extends StatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onQuizTap;
  final bool isBotProcessing, quizOpen, showQuizButton;
  final Color? accentColor;
  final double? maxContentWidth;
  const ChatInputBar({
    super.key,
    required this.controller,
    required this.onSend,
    this.onQuizTap,
    this.isBotProcessing = false,
    this.quizOpen = false,
    this.showQuizButton = true,
    this.accentColor,
    this.maxContentWidth,
  });
  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _focus = FocusNode();
  ChatCrew? _chat;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _chat?.stopTyping();
    });
    _lifecycle = AppLifecycleListener(onInactive: () => _chat?.stopTyping());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _chat = ChatCrewScope.of(context)?.chat;
  }

  @override
  void didUpdateWidget(ChatInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (disabled) _chat?.stopTyping();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _chat?.stopTyping();
    _focus.dispose();
    super.dispose();
  }

  bool get disabled => widget.isBotProcessing || widget.quizOpen;
  void send() {
    if (disabled || widget.controller.text.trim().isEmpty) return;
    HapticFeedback.selectionClick();
    widget.onSend();
  }

  @override
  Widget build(BuildContext context) {
    final short = MediaQuery.sizeOf(context).height < 500;
    final scope = ChatCrewScope.of(context);
    final crew = Crew.find(scope?.avatar ?? '');
    return ColoredBox(
      color: Arcade.deep,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: widget.maxContentWidth ?? double.infinity,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: short ? 5 : 11,
            ),
            child: Row(
              children: [
                if (widget.showQuizButton && widget.onQuizTap != null) ...[
                  ArcadePress(
                    enabled: !disabled,
                    child: Tooltip(
                      message: 'Buat kuis',
                      child: Material(
                        borderRadius: BorderRadius.circular(16),
                        color: Arcade.gold,
                        child: InkWell(
                          onTap: disabled ? null : widget.onQuizTap,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 6,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  color: Arcade.ink,
                                  size: 23,
                                ),
                                Text(
                                  'Kuis',
                                  style: Arcade.title(12, Arcade.ink),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                if (crew != null && scope != null)
                  _ChatPortrait(crew: crew, chat: scope.chat, short: short),
                Expanded(
                  child: TextField(
                    onChanged: _chat?.typing,
                    controller: widget.controller,
                    focusNode: _focus,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.send,
                    minLines: 1,
                    maxLines: short ? 2 : 4,
                    enabled: !disabled,
                    cursorColor: Arcade.mint,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: disabled
                          ? (widget.quizOpen
                                ? 'Kuis berlangsung…'
                                : 'Menunggu…')
                          : 'Tulis pesan…',
                      hintStyle: const TextStyle(
                        color: Arcade.lilac,
                        fontSize: 14,
                      ),
                      filled: true,
                      fillColor: Arcade.plum,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(color: Arcade.edge),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: const BorderSide(
                          color: Arcade.mint,
                          width: 2,
                        ),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => send(),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: widget.controller,
                  builder: (_, value, _) {
                    final ready = !disabled && value.text.trim().isNotEmpty;
                    return ArcadePress(
                      enabled: ready,
                      child: IconButton.filled(
                        tooltip: 'Kirim pesan',
                        onPressed: ready ? send : null,
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(48),
                          backgroundColor: Arcade.mint,
                          disabledBackgroundColor: const Color(0xff493893),
                          disabledForegroundColor: Arcade.lilac,
                          foregroundColor: Arcade.ink,
                        ),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatPortrait extends StatelessWidget {
  const _ChatPortrait({
    required this.crew,
    required this.chat,
    required this.short,
  });
  final Crew crew;
  final ChatCrew chat;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final size = short ? 40.0 : 48.0;
    final reduced = MediaQuery.disableAnimationsOf(context);
    return ValueListenableBuilder(
      valueListenable: chat.local,
      builder: (context, cue, _) {
        final mood = cue?.mood ?? CrewMood.idle;
        final tint = switch (mood) {
          CrewMood.loved => Arcade.coral,
          CrewMood.laugh => Arcade.gold,
          CrewMood.sent || CrewMood.typing => Arcade.mint,
          _ => Arcade.lilac,
        };
        final emoji = cue?.emoji;
        final badge = emoji != null
            ? ChatReactionIcon(emoji, size: 15)
            : switch (mood) {
                CrewMood.typing => const Icon(
                  Icons.more_horiz_rounded,
                  size: 17,
                  color: Arcade.ink,
                ),
                CrewMood.sent => const Icon(
                  Icons.done_all_rounded,
                  size: 15,
                  color: Arcade.ink,
                ),
                CrewMood.laugh => Text(
                  'Ha!',
                  style: Arcade.title(11, Arcade.ink),
                ),
                _ => null,
              };
        return SizedBox(
          width: size + 11,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: Duration(milliseconds: reduced ? 0 : 180),
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Color(crew.base).withValues(alpha: .8),
                      Arcade.plum,
                    ],
                  ),
                  border: Border.all(color: tint, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: tint.withValues(alpha: cue == null ? .12 : .38),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: PlayerPortrait(
                  crew.id,
                  key: ObjectKey(cue),
                  size: size,
                  mood: mood,
                ),
              ),
              if (badge != null)
                Positioned(
                  right: mood == CrewMood.sent ? null : 4,
                  left: mood == CrewMood.sent ? -3 : null,
                  top: -4,
                  child: TweenAnimationBuilder<double>(
                    key: ObjectKey(cue),
                    duration: Duration(milliseconds: reduced ? 0 : 320),
                    tween: Tween(begin: reduced ? 1 : .55, end: 1),
                    curve: Curves.easeOutBack,
                    builder: (_, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      height: 21,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: emoji == null ? tint : const Color(0xfffff2cf),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Arcade.deep, width: 1.5),
                      ),
                      child: badge,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
