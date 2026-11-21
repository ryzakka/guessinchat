import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/room.dart';
import '../models/user_profile.dart';
import 'game_art.dart';

const _ink = Color(0xFF16343A);
const _muted = Color(0xFF63777C);
const _line = Color(0xFFE1E9E9);
const _teal = Color(0xFF147D78);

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
                  box.maxWidth < 600 ? 18 : 32,
                  24,
                  box.maxWidth < 600 ? 18 : 32,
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
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: _teal,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Buka profil',
          child: OutlinedButton(
            key: const ValueKey('profile-action'),
            onPressed: onProfile,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.all(8),
              minimumSize: const Size(48, 48),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFFE9F4F1),
                  child: Text(
                    profile?.avatarEmoji ?? '🙂',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Profil',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ],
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
    key: const ValueKey('join-code-card'),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          children: [
            FoxArt(FoxPose.pointing, size: 36),
            SizedBox(width: 9),
            Expanded(
              child: Text(
                'Gabung dengan kode',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Masuk langsung ke ruang temanmu.',
          style: TextStyle(fontSize: 13, color: _muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('room-code-input'),
                  controller: controller,
                  focusNode: focusNode,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.go,
                  autocorrect: false,
                  onSubmitted: (_) {
                    if (!loading) onJoin();
                  },
                  onChanged: onChanged,
                  decoration: const InputDecoration(
                    labelText: 'Kode ruang',
                    hintText: 'Contoh: RM-ABC123',
                    prefixIcon: Icon(Icons.tag_rounded, size: 20),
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
                        : const Icon(Icons.arrow_forward_rounded, size: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: const TextStyle(color: AppTheme.error, fontSize: 12),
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
      final hero = Container(
        padding: EdgeInsets.all(wide ? 28 : 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEAF5F1),
          borderRadius: BorderRadius.circular(24),
          image: const DecorationImage(
            image: AssetImage(GameAssets.paper),
            fit: BoxFit.cover,
            opacity: 0.16,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (wide) ...[
              Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: _teal,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayName == null || displayName == 'Pemain Baru'
                          ? 'Senang kamu di sini'
                          : 'Halo, $displayName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: _teal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Kuis seru,\nbareng teman.',
                    style: TextStyle(
                      fontSize: wide ? 40 : 28,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                      color: _ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FoxArt(FoxPose.greeting, size: wide ? 108 : 64),
              ],
            ),
            if (wide) ...[
              const SizedBox(height: 14),
              const Text(
                'Buat ruang, bagikan kode, dan adu pengetahuan bersama.',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: Color(0xFF4B6868),
                ),
              ),
            ],
            SizedBox(height: wide ? 22 : 14),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('create-room-action'),
                  onPressed: onCreate,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Buat ruang'),
                ),
                if (wide)
                  TextButton.icon(
                    onPressed: onExplore,
                    label: const Text('Jelajahi ruang'),
                    icon: const Icon(Icons.explore_outlined, size: 19),
                  ),
              ],
            ),
          ],
        ),
      );
      if (wide)
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: hero),
            const SizedBox(width: 20),
            SizedBox(width: 340, child: joinCard),
          ],
        );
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
    padding: const EdgeInsets.symmetric(vertical: 22),
    child: Wrap(
      spacing: 20,
      runSpacing: 12,
      children: [
        _stat(Icons.meeting_room_outlined, '$rooms', 'ruang saya'),
        _stat(
          Icons.star_outline_rounded,
          '${profile?.totalScore ?? 0}',
          'total poin',
        ),
        _stat(
          Icons.check_circle_outline_rounded,
          profile?.accuracy == null ? '—' : '${profile!.accuracy!.round()}%',
          'akurasi',
        ),
      ],
    ),
  );
  Widget _stat(IconData icon, String value, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 18, color: _muted),
      const SizedBox(width: 7),
      Text(
        value,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w800,
          color: _ink,
        ),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 12, color: _muted)),
    ],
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
            Text(
              title,
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
            if (count != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2F0),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _teal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 13, height: 1.5, color: _muted),
        ),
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
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _line),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            FoxArt(isError ? FoxPose.panic : FoxPose.thinking, size: 64),
            const SizedBox(width: 12),
            Icon(icon, size: 24, color: _teal),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: _ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          message,
          style: const TextStyle(fontSize: 14, height: 1.5, color: _muted),
        ),
        if (action != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: OutlinedButton(
              onPressed: action,
              child: Text(actionLabel ?? 'Coba lagi'),
            ),
          ),
      ],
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
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: const BorderSide(color: _line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F6F3),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Text(
                    room.roomIcon,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    room.isTournamentRoom ? 'TURNAMEN' : 'RUANG BIASA',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 0.8,
                      fontWeight: FontWeight.w800,
                      color: room.isTournamentRoom
                          ? const Color(0xFFA16C15)
                          : _teal,
                    ),
                  ),
                ),
                if (room.hasPassword)
                  const Tooltip(
                    message: 'Memerlukan sandi',
                    child: Icon(
                      Icons.lock_outline_rounded,
                      size: 17,
                      color: _muted,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              room.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 18,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              room.description.isNotEmpty
                  ? room.description
                  : (room.preferredCategory?.isNotEmpty == true
                        ? room.preferredCategory!
                        : 'Semua kategori'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, height: 1.5, color: _muted),
            ),
            const SizedBox(height: 15),
            const Divider(height: 1, color: _line),
            const SizedBox(height: 8),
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
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onOpen,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        owned ? 'Buka ruang' : 'Lihat ruang',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 5),
                      const Icon(Icons.arrow_forward_rounded, size: 16),
                    ],
                  ),
                ),
              ],
            ),
            if (room.tournamentMode)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Berlangsung · ronde ${room.tournamentCurrent}/${room.tournamentTotal}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: _teal,
                    fontWeight: FontWeight.w600,
                  ),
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
