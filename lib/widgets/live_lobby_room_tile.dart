import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/room.dart';
import 'lobby_design.dart';

class LiveLobbyRoomTile extends StatefulWidget {
  const LiveLobbyRoomTile({
    super.key,
    required this.room,
    required this.onOpen,
    this.owned = false,
    this.onCountChanged,
  });
  final Room room;
  final VoidCallback onOpen;
  final bool owned;
  final ValueChanged<int>? onCountChanged;
  @override
  State<LiveLobbyRoomTile> createState() => _LiveLobbyRoomTileState();
}

class _LiveLobbyRoomTileState extends State<LiveLobbyRoomTile> {
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  Timer? _timer;
  List<Map<String, dynamic>>? _rows;
  int? _count;
  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(covariant LiveLobbyRoomTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.room.code != widget.room.code) {
      _subscription?.cancel();
      _timer?.cancel();
      _rows = null;
      _count = null;
      _listen();
    }
  }

  void _listen() {
    _subscription = Supabase.instance.client
        .from('presence')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.room.code)
        .listen((rows) {
          _rows = rows;
          _recount();
        }, onError: (_) {});
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _recount());
  }

  void _recount() {
    if (!mounted || _rows == null) return;
    final cutoff = DateTime.now().toUtc().subtract(const Duration(seconds: 45));
    final count = _rows!.where((row) {
      final time = DateTime.tryParse('${row['last_seen']}')?.toUtc();
      return time != null && !time.isBefore(cutoff) && row['status'] != 'left';
    }).length;
    if (count == _count) return;
    setState(() => _count = count);
    widget.onCountChanged?.call(count);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LobbyRoomTile(
    room: widget.room,
    onOpen: widget.onOpen,
    owned: widget.owned,
    players: _count,
  );
}
