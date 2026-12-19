import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/chat_message.dart';
import '../screens/profile/edit_profile_screen.dart'
    show kFrames, ProfileFramedAvatar;
import '../theme/arcade.dart';
import '../theme/arcade_motion.dart';
import 'game_art.dart';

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
                    child: ProfileFramedAvatar(
                      emoji: initials,
                      color: avatarColor,
                      frame: kFrames.firstWhere(
                        (f) => f.id == avatarFrame,
                        orElse: () => kFrames.first,
                      ),
                      size: 32,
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
  @override
  void dispose() {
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
                Expanded(
                  child: TextField(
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
