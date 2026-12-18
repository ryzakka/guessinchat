import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../screens/practice.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import '../models/room.dart';
import '../models/user_profile.dart';
import 'game_art.dart';

/// Shared scroll bounds use the space available after navigation, not the window.
class LobbyScrollPage extends StatefulWidget {
  const LobbyScrollPage({super.key, required this.slivers});
  final List<Widget> slivers;
  @override
  State<LobbyScrollPage> createState() => _LobbyScrollPageState();
}

class _LobbyScrollPageState extends State<LobbyScrollPage> {
  final _scroll = ScrollController();
  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: CustomScrollView(
            controller: _scroll,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  box.maxWidth < 600 ? 16 : 32,
                  20,
                  box.maxWidth < 600 ? 16 : 32,
                  28,
                ),
                sliver: SliverMainAxisGroup(slivers: widget.slivers),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class LobbyPageHeader extends StatelessWidget {
  const LobbyPageHeader({
    super.key,
    required this.title,
    required this.onProfile,
    this.profile,
    this.eyebrow = 'GUESSINCHAT',
  });
  final String title, eyebrow;
  final UserProfile? profile;
  final VoidCallback onProfile;

  static String? _banner(String t) {
    final k = t.toLowerCase();
    if (k.startsWith('beranda')) return TextBanners.beranda;
    if (k.startsWith('jelajah')) return TextBanners.jelajah;
    if (k.contains('peringkat')) return TextBanners.peringkat;
    return null;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (eyebrow.toUpperCase() == 'GUESSINCHAT')
                const GameArt(
                  GameAssets.logo2,
                  width: 72,
                  height: 48,
                  label: 'GuessInChat',
                )
              else
                Text(
                  eyebrow,
                  style: WD.typed(size: 11, color: WD.paperDark),
                ),
              const SizedBox(height: 2),
              if (_banner(title) != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextBanner(_banner(title)!, width: 210, label: title),
                )
              else
                EmojiText(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: WD.heading(
                    size: 34,
                    color: WD.paperLight,
                    weight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Buka profil',
          child: Material(
            color: WD.paperLight,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(3),
              side: const BorderSide(color: WD.edge, width: 1.2),
            ),
            child: InkWell(
              key: const ValueKey('profile-action'),
              onTap: onProfile,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmojiText(
                        profile?.avatarEmoji ?? '🙂',
                        style: const TextStyle(fontSize: 22),
                      ),
                      const SizedBox(width: 8),
                      Text('Profil', style: WD.heading(size: 17)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class JoinByCodeCard extends StatelessWidget {
  const JoinByCodeCard({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onJoin,
    required this.onChanged,
    this.error = '',
    this.loading = false,
  });
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onJoin;
  final ValueChanged<String> onChanged;
  final String error;
  final bool loading;

  @override
  Widget build(BuildContext context) => PaperPanel(
    key: const ValueKey('join-code-card'),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const FoxArt(FoxPose.pointing, size: 36),
            const SizedBox(width: 9),
            Expanded(
              child: Text('Gabung dengan kode', style: WD.heading(size: 21)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Masuk langsung ke ruang temanmu.',
          style: WD.typed(size: 12, color: WD.textMuted),
        ),
        const SizedBox(height: 10),
        const DottedDivider(),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('room-code-input'),
                controller: controller,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.go,
                autocorrect: false,
                style: WD.typed(size: 15),
                onSubmitted: (_) {
                  if (!loading) onJoin();
                },
                onChanged: onChanged,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: WD.paperLight,
                  labelText: 'Kode ruang',
                  hintText: 'Contoh: RM-ABC123',
                  labelStyle: WD.typed(size: 13, color: WD.textMuted),
                  hintStyle: WD.typed(size: 13, color: WD.textMuted),
                  prefixIcon: const AppIcon(
                    Icons.tag_rounded,
                    size: 20,
                    color: WD.ink,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(3)),
                    borderSide: BorderSide(color: WD.edge, width: 1.2),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(3)),
                    borderSide: BorderSide(color: WD.ink, width: 2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller,
              builder: (context, value, _) => Tooltip(
                message: 'Gabung ruang',
                child: IconButton.filled(
                  key: const ValueKey('join-room-action'),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 52),
                    backgroundColor: WD.ink,
                    disabledBackgroundColor: WD.paperDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  onPressed: loading || value.text.trim().isEmpty
                      ? null
                      : onJoin,
                  icon: loading
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const AppIcon(Icons.arrow_forward_rounded, size: 20),
                ),
              ),
            ),
          ],
        ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: WD.typed(size: 12, color: WD.brickDark),
              ),
            ),
          ),
      ],
    ),
  );
}

class HomeLobbyHero extends StatelessWidget {
  const HomeLobbyHero({
    super.key,
    required this.joinCard,
    required this.onCreate,
    required this.onExplore,
    this.displayName,
  });
  final Widget joinCard;
  final VoidCallback onCreate, onExplore;
  final String? displayName;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 820;
      final greeting = displayName == null || displayName == 'Pemain Baru'
          ? 'Selamat datang, prajurit.'
          : 'Halo, $displayName.';
      final hero = PaperPanel(
        padding: EdgeInsets.all(wide ? 24 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'CATATAN HARIAN',
                  style: WD.typed(size: 11, color: WD.textMuted),
                ),
                const Spacer(),
                const GameArt(
                  GameAssets.logo1,
                  width: 84,
                  height: 56,
                  label: 'GuessInChat',
                ),
              ],
            ),
            const SizedBox(height: 6),
            const DottedDivider(),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: WD.hand(size: wide ? 24 : 20),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Kuis seru,\nbareng teman.',
                        style: WD.heading(
                          size: wide ? 48 : 34,
                          weight: FontWeight.w800,
                        ).copyWith(height: 1.05),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FoxArt(FoxPose.greeting, size: wide ? 108 : 68),
              ],
            ),
            if (wide) ...[
              const SizedBox(height: 12),
              Text(
                'Buat ruang, bagikan kode, dan adu pengetahuan bersama.',
                style: WD.typed(size: 13, color: WD.textMuted),
              ),
            ],
            SizedBox(height: wide ? 20 : 14),
            Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                BrushButton(
                  key: const ValueKey('create-room-action'),
                  label: 'Buat ruang',
                  icon: Icons.add_rounded,
                  onPressed: onCreate,
                ),
                TextButton.icon(
                  onPressed: () => openPractice(context),
                  icon: const Icon(Icons.bolt_rounded),
                  label: Text('Latihan solo', style: WD.heading(size: 18)),
                ),
                if (wide)
                  TextButton.icon(
                    onPressed: onExplore,
                    style: TextButton.styleFrom(
                      foregroundColor: WD.ink,
                      minimumSize: const Size(48, 48),
                    ),
                    label: Text('Jelajahi ruang', style: WD.heading(size: 18)),
                    icon: const AppIcon(Icons.explore_outlined, size: 19),
                  ),
              ],
            ),
          ],
        ),
      );
      if (wide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: hero),
            const SizedBox(width: 20),
            SizedBox(width: 340, child: joinCard),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [hero, const SizedBox(height: 16), joinCard],
      );
    },
  );
}

class LobbyStats extends StatelessWidget {
  const LobbyStats({super.key, required this.rooms, this.profile});
  final int rooms;
  final UserProfile? profile;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Container(
          decoration: BoxDecoration(
            color: WD.paper,
            border: Border.all(color: WD.edge, width: 1.5),
          ),
          child: Row(
            children: [
              _cell('Ruang saya', '$rooms', UiIcons.ruanganSaya),
              _cell(
                'Total poin',
                '${profile?.totalScore ?? 0}',
                UiIcons.totalPoin,
              ),
              _cell(
                'Akurasi',
                profile?.accuracy == null
                    ? '—'
                    : '${profile!.accuracy!.round()}%',
                UiIcons.akurasi,
                last: true,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _cell(String label, String value, String icon, {bool last = false}) =>
      Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              right: last ? BorderSide.none : const BorderSide(color: WD.edge),
            ),
          ),
          child: Row(
            children: [
              UiIcon(icon, size: 30),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EmojiText(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WD.heading(size: 14, color: WD.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WD.typed(size: 20),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class LobbySectionHeading extends StatelessWidget {
  const LobbySectionHeading({
    super.key,
    required this.title,
    required this.subtitle,
    this.count,
  });
  final String title, subtitle;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            EmojiText(
              title,
              style: WD.heading(
                size: 28,
                color: WD.paperLight,
                weight: FontWeight.w800,
              ),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: WD.sage,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text('$count', style: WD.heading(size: 15)),
              ),
          ],
        ),
        const SizedBox(height: 4),
        EmojiText(subtitle, style: WD.typed(size: 12, color: WD.paperDark)),
        const SizedBox(height: 10),
        const DottedDivider(color: WD.paperDark),
      ],
    ),
  );
}

class LobbyMessage extends StatelessWidget {
  const LobbyMessage({
    super.key,
    required this.title,
    required this.message,
    this.action,
    this.actionLabel,
    this.icon = Icons.meeting_room_outlined,
    this.isError = false,
  });
  final String title, message;
  final VoidCallback? action;
  final String? actionLabel;
  final IconData icon;
  final bool isError;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: PaperPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FoxArt(isError ? FoxPose.panic : FoxPose.thinking, size: 64),
              const SizedBox(width: 12),
              AppIcon(icon, size: 24, color: isError ? WD.brickDark : WD.ink),
            ],
          ),
          const SizedBox(height: 12),
          TextBanner(
            !isError
                ? TextBanners.kosong
                : message.toLowerCase().contains('koneksi')
                ? TextBanners.offline
                : TextBanners.peladenSibuk,
            width: 190,
          ),
          const SizedBox(height: 8),
          EmojiText(title, style: WD.heading(size: 24)),
          const SizedBox(height: 6),
          EmojiText(message, style: WD.typed(size: 13, color: WD.textMuted)),
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: BrushButton(
                label: actionLabel ?? 'Coba lagi',
                color: isError ? WD.brick : WD.sage,
                onPressed: action,
              ),
            ),
        ],
      ),
    ),
  );
}

/// Cap stempel miring, mis. TURNAMEN atau RUANG BIASA.
class _Stamp extends StatelessWidget {
  const _Stamp(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: -math.pi / 80,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.6),
        borderRadius: BorderRadius.circular(3),
      ),
      child: EmojiText(
        label,
        style: WD.heading(size: 13, color: color, weight: FontWeight.w800)
            .copyWith(letterSpacing: 1.2),
      ),
    ),
  );
}

class LobbyRoomTile extends StatelessWidget {
  const LobbyRoomTile({
    super.key,
    required this.room,
    required this.onOpen,
    this.owned = false,
    this.players,
  });
  final Room room;
  final VoidCallback onOpen;
  final bool owned;
  final int? players;

  @override
  Widget build(BuildContext context) => Material(
    color: owned ? const Color(0xFFE2E9CF) : WD.paperLight,
    elevation: 3,
    shadowColor: Colors.black,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
      side: BorderSide(
        color: owned ? WD.sageDark : WD.edge,
        width: owned ? 1.8 : 1.3,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: WD.edge),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: EmojiArt(room.roomIcon, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _Stamp(
                      room.isTournamentRoom ? 'TURNAMEN' : 'RUANG BIASA',
                      room.isTournamentRoom ? WD.brickDark : WD.ink,
                    ),
                  ),
                ),
                if (room.hasPassword)
                  const Tooltip(
                    message: 'Memerlukan sandi',
                    child: AppIcon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: WD.textMuted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              room.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WD.heading(size: 24, weight: FontWeight.w700)
                  .copyWith(height: 1.1),
            ),
            const SizedBox(height: 6),
            Text(
              room.description.isNotEmpty
                  ? room.description
                  : (room.preferredCategory?.isNotEmpty == true
                  ? room.preferredCategory!
                  : 'Semua kategori'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WD.typed(size: 11.5, color: WD.textMuted),
            ),
            const SizedBox(height: 12),
            const DottedDivider(),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    players == null
                        ? (room.hostName.isEmpty
                        ? room.code
                        : 'Host: ${room.hostName}')
                        : '$players pemain online',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WD.typed(size: 11.5, color: WD.textMuted),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onOpen,
                  style: TextButton.styleFrom(foregroundColor: WD.ink),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        owned ? 'Buka ruang' : 'Lihat ruang',
                        style: WD.heading(size: 16),
                      ),
                      const SizedBox(width: 5),
                      const AppIcon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
            if (room.tournamentMode)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Berlangsung · ronde ${room.tournamentCurrent}/${room.tournamentTotal}',
                  style: WD.hand(size: 17, color: WD.brickDark),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class SliverLobbyRooms extends StatelessWidget {
  const SliverLobbyRooms({
    super.key,
    required this.rooms,
    required this.tileBuilder,
  });
  final List<Room> rooms;
  final Widget Function(Room) tileBuilder;
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, box) {
      final cols = box.crossAxisExtent >= 1000
          ? 3
          : box.crossAxisExtent >= 620
          ? 2
          : 1;
      return SliverList(
        delegate: SliverChildBuilderDelegate(
              (context, row) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int col = 0; col < cols; col++) ...[
                  if (col > 0) const SizedBox(width: 14),
                  Expanded(
                    child: row * cols + col < rooms.length
                        ? tileBuilder(rooms[row * cols + col])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
          childCount: (rooms.length / cols).ceil(),
        ),
      );
    },
  );
}