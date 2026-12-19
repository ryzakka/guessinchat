import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/chat_message.dart';
import '../screens/shared/game_feature_service.dart';
import '../theme/war_diary_theme.dart';
import 'game_art.dart';

class CommentatorLine extends StatelessWidget {
  const CommentatorLine(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: WD.paperLight,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: WD.edge),
    ),
    child: EmojiText(
      text,
      style: WD.typed(size: 13, color: WD.ink),
      textAlign: TextAlign.center,
    ),
  );
}

class MessageActions extends StatelessWidget {
  const MessageActions({
    super.key,
    required this.message,
    required this.playerName,
    required this.child,
    required this.isMe,
    this.dark = false,
  });
  final ChatMessage message;
  final String playerName;
  final Widget child;
  final bool isMe, dark;

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse(message.id);
    if (id == null || message.isBot) return child;
    void open() => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _Reactions(id, playerName, message.text),
    );
    final button = IconButton(
      tooltip: 'Lihat atau beri reaksi',
      style: IconButton.styleFrom(
        backgroundColor: dark ? Colors.white10 : const Color(0xffede9ff),
        minimumSize: const Size.square(34),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
      onPressed: open,
      icon: Icon(
        Icons.add_reaction_outlined,
        color: dark ? Colors.white : const Color(0xff543bb1),
        size: 19,
      ),
    );
    final age = DateTime.now().difference(message.createdAt);
    final enter =
        !MediaQuery.disableAnimationsOf(context) &&
        age.abs() < const Duration(seconds: 3);
    return TweenAnimationBuilder<double>(
      key: ValueKey(message.id),
      duration: Duration(milliseconds: enter ? 240 : 0),
      tween: Tween(begin: enter ? 0 : 1, end: 1),
      curve: Curves.easeOutCubic,
      builder: (_, v, bubble) => Transform.translate(
        offset: Offset((isMe ? 12 : -12) * (1 - v), 6 * (1 - v)),
        child: Opacity(opacity: .45 + .55 * v, child: bubble),
      ),
      child: GestureDetector(
        onLongPress: open,
        child: Row(
          mainAxisAlignment: isMe
              ? MainAxisAlignment.end
              : MainAxisAlignment.start,
          children: [
            if (isMe) button,
            Flexible(child: child),
            if (!isMe) button,
          ],
        ),
      ),
    );
  }
}

class _Reactions extends StatefulWidget {
  const _Reactions(this.id, this.playerName, this.message);
  final int id;
  final String playerName, message;
  @override
  State<_Reactions> createState() => _ReactionsState();
}

class _ReactionsState extends State<_Reactions> {
  final _db = Supabase.instance.client;
  bool _busy = false;
  String? _error;
  final _counts = <String, int>{};
  final _mine = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  // Reactions are not part of the Realtime publication.
  Future<void> _load([String? emoji]) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final uid = _db.auth.currentUser?.id ?? '';
    try {
      if (emoji != null) {
        final ok = await GameFeatureService.toggleMessageReaction(
          messageId: widget.id,
          userId: uid,
          playerName: widget.playerName,
          emoji: emoji,
        );
        if (!ok) {
          _error =
              'Reaksi belum terkonfirmasi. Periksa jumlahnya sebelum mencoba lagi.';
        }
      }
      final rows = await _db
          .from('message_reactions')
          .select('emoji,user_id')
          .eq('message_id', widget.id);
      if (!mounted) return;
      _counts.clear();
      _mine.clear();
      for (final row in rows) {
        final e = row['emoji'] as String;
        _counts[e] = (_counts[e] ?? 0) + 1;
        if (row['user_id'] == uid) _mine.add(e);
      }
    } catch (_) {
      _error = 'Reaksi gagal dimuat. Tekan tombol muat ulang.';
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Reaksi pesan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                tooltip: 'Muat ulang reaksi',
                onPressed: _busy ? null : () => _load(),
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          Text(widget.message, maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null) Text(_error!),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final emoji in {
                '👍',
                '🔥',
                '😂',
                '👏',
                '❤️',
                '👀',
                ..._counts.keys,
              })
                FilterChip(
                  selected: _mine.contains(emoji),
                  label: EmojiText('$emoji  ${_counts[emoji] ?? 0}'),
                  onSelected: _busy ? null : (_) => _load(emoji),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('Ketuk lagi untuk menghapus reaksimu.'),
        ],
      ),
    ),
  );
}
