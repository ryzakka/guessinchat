import '../theme/arcade_motion.dart';
import '../theme/arcade.dart';
import 'package:flutter/material.dart';
import '../screens/practice.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';
import '../models/room.dart';
import '../models/user_profile.dart';
import 'game_art.dart';
import 'profile_avatar.dart';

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

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (MediaQuery.sizeOf(context).width < 1000)
                Text(
                  eyebrow,
                  style: Arcade.title(
                    12,
                    Arcade.mint,
                  ).copyWith(letterSpacing: 2),
                ),
              Text(title, style: Arcade.title(32)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Buka profil',
          child: Material(
            color: Arcade.plum,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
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
                      ProfileFramedAvatar(
                        emoji: profile?.avatarEmoji ?? '🙂',
                        color: profileColor(profile?.avatarColor ?? ''),
                        frame: profileFrame(profile?.avatarFrame ?? 'none'),
                        size: 32,
                      ),
                      const SizedBox(width: 8),
                      Text('Profil', style: Arcade.title(15, Arcade.gold)),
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
  Widget build(BuildContext context) => Container(
    decoration: Arcade.stage(),
    key: const ValueKey('join-code-card'),
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Icon(Icons.vpn_key_rounded, size: 26, color: Arcade.gold),
            const SizedBox(width: 9),
            Expanded(
              child: Text('Gabung dengan kode', style: Arcade.title(19)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Masuk langsung ke ruang temanmu.',
          style: WD.typed(size: 13, color: Arcade.ice),
        ),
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
                  hintText: 'Kode teman',
                  labelStyle: WD.typed(size: 13, color: WD.textMuted),
                  hintStyle: WD.typed(size: 13, color: WD.textMuted),
                  prefixIcon: const AppIcon(
                    Icons.tag_rounded,
                    size: 20,
                    color: WD.ink,
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(13)),
                    borderSide: BorderSide(color: WD.edge, width: 1.2),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(13)),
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
                    backgroundColor: Arcade.mint,
                    foregroundColor: Arcade.ink,
                    disabledBackgroundColor: Arcade.edge,
                    disabledForegroundColor: Arcade.ice,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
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
                      : const Icon(Icons.arrow_forward_rounded, size: 24),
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
                style: WD.typed(size: 12, color: Arcade.coral),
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
    this.avatar,
  });
  final Widget joinCard;
  final VoidCallback onCreate, onExplore;
  final String? displayName, avatar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide =
          box.maxWidth >= 735 &&
          MediaQuery.textScalerOf(context).scale(16) < 21;
      final greeting = displayName == null || displayName == 'Pemain Baru'
          ? 'Selamat datang!'
          : 'Halo, $displayName!';
      final hero = Container(
        decoration: Arcade.panel(color: Arcade.plum).copyWith(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff5746bf), Color(0xff312578), Arcade.plum],
          ),
          border: Border.all(color: const Color(0xff8974ee), width: 1.5),
        ),
        padding: EdgeInsets.all(wide ? 22 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        greeting,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Arcade.title(17, Arcade.mint),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Mau main apa?',
                        style: Arcade.title(wide ? 34 : 27),
                      ),
                    ],
                  ),
                ),
                Hovering(
                  child: FoxHero(height: wide ? 120 : 78, pose: "menyapa"),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ArcadePress(
                  child: BrushButton(
                    key: const ValueKey('create-room-action'),
                    label: 'Buat ruang',
                    icon: Icons.add_rounded,
                    onPressed: onCreate,
                  ),
                ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Arcade.violet),
                  onPressed: () => openPractice(context, avatar: avatar),
                  icon: const Icon(Icons.bolt_rounded),
                  label: const Text('Latihan solo'),
                ),
                if (wide)
                  TextButton.icon(
                    onPressed: onExplore,
                    style: TextButton.styleFrom(foregroundColor: Colors.white),
                    label: const Text('Jelajahi ruang'),
                    icon: const Icon(Icons.explore_rounded),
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
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _cell('Ruang saya', '$rooms', Icons.meeting_room_rounded, Arcade.mint),
        const SizedBox(width: 8),
        _cell(
          'Total poin',
          '${profile?.totalScore ?? 0}',
          Icons.stars_rounded,
          Arcade.gold,
        ),
        const SizedBox(width: 8),
        _cell(
          'Akurasi',
          profile?.accuracy == null ? '—' : '${profile!.accuracy!.round()}%',
          Icons.track_changes_rounded,
          Arcade.ice,
        ),
      ],
    ),
  );
  Widget _cell(String label, String value, IconData icon, Color tint) =>
      Expanded(
        child: Container(
          decoration: Arcade.stage(
            top: Color.lerp(Arcade.plum, tint, .13)!,
            rim: Color.lerp(Arcade.edge, tint, .48)!,
            radius: 16,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          child: Column(
            children: [
              StarAura(
                tint: tint,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(icon, color: tint, size: 25),
                ),
              ),
              const SizedBox(height: 5),
              FittedBox(child: Text(value, style: Arcade.title(22, tint))),
              FittedBox(
                child: Text(
                  label,
                  style: WD.typed(size: 13, color: Arcade.ice),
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
                  borderRadius: BorderRadius.circular(13),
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

class _Stamp extends StatelessWidget {
  const _Stamp(this.label, this.color);
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(label, style: Arcade.title(12, color)),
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
    color: room.isTournamentRoom
        ? const Color(0xff45226e)
        : room.roomMode == 'duel'
        ? const Color(0xff143f67)
        : Arcade.plum,
    elevation: 3,
    shadowColor: Colors.black,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: room.isTournamentRoom
            ? Arcade.gold
            : owned
            ? Arcade.mint
            : Arcade.edge,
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
                    color: Arcade.deep,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: WD.edge),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: StarAura(child: EmojiArt(room.roomIcon, size: 30)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _Stamp(
                      room.isTournamentRoom
                          ? 'TURNAMEN'
                          : room.roomMode == 'duel'
                          ? 'DUEL 1V1'
                          : 'RUANG BIASA',
                      room.isTournamentRoom ? Arcade.gold : Arcade.mint,
                    ),
                  ),
                ),
                if (room.hasPassword)
                  const Tooltip(
                    message: 'Memerlukan sandi',
                    child: AppIcon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: Arcade.ice,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              room.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Arcade.title(23).copyWith(height: 1.1),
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
              style: WD.typed(size: 11.5, color: Arcade.ice),
            ),
            const SizedBox(height: 12),
            const Divider(color: Arcade.edge, height: 1),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    players == null
                        ? (room.hostName.isEmpty
                              ? room.code
                              : 'Host: ${room.hostName}')
                        : room.roomMode == 'duel' || room.maxPlayers > 0
                        ? '$players/${room.roomMode == 'duel' ? 2 : room.maxPlayers} pemain'
                        : '$players pemain online',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: WD.typed(size: 11.5, color: Arcade.ice),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onOpen,
                  style: TextButton.styleFrom(
                    foregroundColor: Arcade.gold,
                    backgroundColor: Arcade.deep,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        owned ? 'Buka ruang' : 'Lihat ruang',
                        style: Arcade.title(15, Arcade.gold),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 17,
                        color: Arcade.gold,
                      ),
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
                  style: WD.hand(size: 17, color: Arcade.gold),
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
      final fitWidth =
          box.crossAxisExtent /
          (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(1.0, 1.6);
      final cols = fitWidth >= 1000
          ? 3
          : fitWidth >= 620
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
