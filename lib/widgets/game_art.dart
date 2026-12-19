import 'package:flutter/material.dart';
import '../theme/arcade.dart';
import 'package:flutter/services.dart';
import 'package:guessinchat/theme/war_diary_theme.dart';

enum FoxPose {
  greeting,
  thinking,
  cheering,
  panic,
  happy,
  focused,
  flying,
  pointing,
}

/// Memilih otomatis berkas aset yang tersedia: .webp atau .png (atau .jpg).
/// Tulis path dengan ekstensi apa pun; yang dipakai adalah yang benar-benar
/// ada di bundel. Panggil [init] sekali di main() sebelum runApp.
abstract class AssetResolver {
  static const _exts = ['webp', 'png', 'jpg', 'jpeg'];
  static Set<String>? _available;
  static final Map<String, String> _cache = {};

  static Future<void> init() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _available = manifest.listAssets().toSet();
      _cache.clear();
    } catch (_) {
      _available = null; // gagal baca manifest: pakai path apa adanya
    }
  }

  static String resolve(String path) {
    final have = _available;
    if (have == null || have.contains(path)) return path;
    return _cache.putIfAbsent(path, () {
      final dot = path.lastIndexOf('.');
      final base = dot < 0 ? path : path.substring(0, dot);
      for (final e in _exts) {
        final candidate = '$base.$e';
        if (have.contains(candidate)) return candidate;
      }
      return path;
    });
  }
}

/// Paths are case-sensitive on Cloudflare Pages and Android.
abstract class GameAssets {
  static const logo = 'assets/icon/iconapp.webp';
  static const foxes = {
    FoxPose.greeting: 'assets/char/fox-menyapa.webp',
    FoxPose.thinking: 'assets/char/fox-berpikir.webp',
    FoxPose.cheering: 'assets/char/fox-hore.webp',
    FoxPose.panic: 'assets/char/fox-panik.webp',
    FoxPose.happy: 'assets/char/fox-senang.webp',
    FoxPose.focused: 'assets/char/fox-terbangjatuhfokus.webp',
    FoxPose.flying: 'assets/char/fox-terbangjatuhsenang.webp',
    FoxPose.pointing: 'assets/char/fox-tunjuk.webp',
  };
  static const countdown = [
    'assets/indikator/melodi-angka1.webp',
    'assets/indikator/melodi-angka2.webp',
    'assets/indikator/melodi-angka3.webp',
  ];
  static const answerOrbs = [
    'assets/indikator/melodi-bolabiru.webp',
    'assets/indikator/melodi-bolahijau.webp',
    'assets/indikator/melodi-bolakuning.webp',
    'assets/indikator/melodi-bolamerah.webp',
  ];
  static const best = 'assets/indikator/melodi-best.webp';
  static const broken = 'assets/indikator/melodi-break.webp';
  static const combo = 'assets/indikator/melodi-combo.webp';
  static const melody = 'assets/indikator/melodi-garismelodi.webp';
  static const go = 'assets/indikator/melodi-go.webp';
  static const good = 'assets/indikator/melodi-good.webp';
  static const perfect = 'assets/indikator/melodi-perfect.webp';
  static const ready = 'assets/indikator/melodi-ready.webp';
  static const timeout = 'assets/indikator/melodi-timeout.webp';
  static const darkWeave = 'assets/latar/latarbg1.webp';
  static const wornWeave = 'assets/latar/latarcard-kremtua.webp';
  static const dimWeave = 'assets/latar/latarcard-kremmuda.webp';
  static const paper = 'assets/latar/latarcard-kremmuda.webp';
  static const medals = [
    'assets/medals/medals-mainterus-1.webp',
    'assets/medals/medals-mainterus-2.webp',
    'assets/medals/medals-mainterus-3.webp',
    'assets/medals/medals-mainterus-4.webp',
    'assets/medals/medals-mainterus-5.webp',
    'assets/medals/medals-mainterus-6.webp',
    'assets/medals/medals-mainterus-7.webp',
    'assets/medals/medals-mainterus-8.webp',
    'assets/medals/medals-mainterus-9.webp',
    'assets/medals/medals-mainterus-maks.webp',
  ];
  static const bg1 = 'assets/latar/latarbg1.webp';
  static const bg2 = 'assets/latar/latarbg2.webp';
  static const cardLight = 'assets/latar/latarcard-kremmuda.webp';
  static const cardDark = 'assets/latar/latarcard-kremtua.webp';
  static const iconApp = 'assets/icon/iconapp.webp';
  static const logoWide = 'assets/icon/app_icon.webp';
  static const logo1 = 'assets/icon/logoapp1.webp';
  static const logo2 = 'assets/icon/logoapp2.webp';
  static const logo3 = 'assets/icon/logoapp3.webp';
  static const medalTargets = [1, 5, 10, 25, 50, 75, 100, 150, 250, 500];

  static List<String> get all => [
    logo,
    ...foxes.values,
    ...countdown,
    ...answerOrbs,
    best,
    broken,
    combo,
    melody,
    go,
    good,
    perfect,
    ready,
    timeout,
    darkWeave,
    wornWeave,
    dimWeave,
    paper,
    ...medals,
  ];
}

/// Decode at display size rather than at the original artwork resolution.
class GameArt extends StatelessWidget {
  const GameArt(
      this.asset, {
        super.key,
        required this.width,
        required this.height,
        this.label,
      });
  final String asset;
  final double width, height;
  final String? label;

  @override
  Widget build(BuildContext context) => Image.asset(
    AssetResolver.resolve(asset),
    width: width,
    height: height,
    fit: BoxFit.contain,
    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: label == null,
    semanticLabel: label,
    errorBuilder: (context, error, stack) => SizedBox(
      width: width,
      height: height,
      child: label == null
          ? null
          : Tooltip(
        message: label!,
        child: const Icon(Icons.auto_awesome_outlined),
      ),
    ),
  );
}

class FoxArt extends StatelessWidget {
  const FoxArt(this.pose, {super.key, this.size = 80});
  final FoxPose pose;
  final double size;
  @override
  Widget build(BuildContext context) =>
      GameArt(GameAssets.foxes[pose]!, width: size, height: size);
}

/// Bola pilihan jawaban A/B/C/D memakai assets/indikator/melodi-bola*.webp
class AnswerOrb extends StatelessWidget {
  const AnswerOrb({
    super.key,
    required this.index,
    required this.letter,
    this.size = 34,
  });
  final int index;
  final String letter;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = GameAssets.answerOrbs[index % GameAssets.answerOrbs.length];
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          GameArt(asset, width: size, height: size),
          Text(
            letter,
            style: WD.heading(
              size: size * 0.48,
              color: Colors.white,
              weight: FontWeight.w800,
            ).copyWith(
              shadows: const [
                Shadow(color: Colors.black54, blurRadius: 3),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A subtle image layer keeps the original text and controls readable.
class ArtPanel extends StatelessWidget {
  const ArtPanel({
    super.key,
    required this.asset,
    required this.child,
    this.opacity = 0.14,
    this.radius = 20,
  });
  final String asset;
  final Widget child;
  final double opacity, radius;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: Opacity(
              opacity: opacity,
              child: Image.asset(
                AssetResolver.resolve(asset),
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}

/// Presentation uses existing totalGames; no additional database fields.
class PlayMedalCollection extends StatelessWidget {
  const PlayMedalCollection({super.key, required this.totalGames});
  final int totalGames;
  int? get nextTarget => GameAssets.medalTargets
      .where((target) => target > totalGames)
      .firstOrNull;

  @override
  Widget build(BuildContext context) => Container(
      decoration: Arcade.stage(),
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Koleksi medali', style: Arcade.title(21)),
        const SizedBox(height: 8),
        if (nextTarget case final target?) ...[
          Text('${target - totalGames} permainan lagi untuk medali berikutnya',
              style: WD.typed(size: 14, color: Arcade.gold)),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (totalGames / target).clamp(0.0, 1.0),
            minHeight: 9,
            color: Arcade.gold,
            backgroundColor: Arcade.deep,
            borderRadius: BorderRadius.circular(8),
            semanticsLabel: 'Target medali',
            semanticsValue: '$totalGames dari $target permainan',
          ),
          const SizedBox(height: 4),
          Text('$totalGames / $target permainan', style: WD.typed(color: Arcade.ice)),
        ] else
          Text('Semua medali terbuka! • $totalGames permainan',
              style: WD.heading(size: 18, color: Arcade.mint)),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 16,
          children: List.generate(GameAssets.medals.length, (index) {
            final target = GameAssets.medalTargets[index];
            final unlocked = totalGames >= target;
            final level = index == 9 ? 'Maksimal' : 'Tingkat ${index + 1}';
            return Semantics(
              label:
              '$level, $target permainan, ${unlocked ? 'terbuka' : 'terkunci'}',
              child: ExcludeSemantics(
                child: Tooltip(
                  message:
                  '$level · $target permainan${unlocked ? ' · Terbuka' : ''}',
                  child: SizedBox(
                    width: 76,
                    child: Column(
                      children: [
                        Opacity(
                          opacity: unlocked ? 1 : 0.32,
                          child: GameArt(
                            GameAssets.medals[index],
                            width: 64,
                            height: 72,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$target game',
                          textAlign: TextAlign.center,
                          style: WD.typed(size: 11, color: Arcade.ice),
                        ),
                        if (!unlocked)
                          const UiIcon(UiIcons.gembokKunci, size: 14),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    ),
  );
}

// ═══════════════════════════════════════════════════════════════
// IKON UI — aset origami menggantikan ikon Material
// ═══════════════════════════════════════════════════════════════

/// Nama berkas di assets/icon-ui/.
abstract class UiIcons {
  static const _d = 'assets/icon-ui/';
  static const akurasi = '${_d}akurasi.webp';
  static const benar = '${_d}benar.webp';
  static const bintang = '${_d}bintang.webp';
  static const bintangAi = '${_d}bintanggemercikatauAI.webp';
  static const buatRuangan = '${_d}buatruangan.webp';
  static const centang = '${_d}centang.webp';
  static const dadu = '${_d}dadu.webp';
  static const online = '${_d}dotgreenonline.webp';
  static const efisiensi = '${_d}efisiensi.webp';
  static const eksplor = '${_d}eksplorjelajahi.webp';
  static const gembokBuka = '${_d}gembokbuka.webp';
  static const gembokKunci = '${_d}gembokkunci.webp';
  static const global = '${_d}global.webp';
  static const home = '${_d}home.webp';
  static const poinPts = '${_d}iconpoinpts.webp';
  static const jam = '${_d}jam.webp';
  static const kategori = '${_d}kategori.webp';
  static const keluar = '${_d}keluar.webp';
  static const mudah = '${_d}kesulitan-mudah.webp';
  static const sedang = '${_d}kesulitan-sedang.webp';
  static const susah = '${_d}kesulitan-susah.webp';
  static const kirim = '${_d}kirim.webp';
  static const mahkota = '${_d}mahkota.webp';
  static const masuk = '${_d}masuk.webp';
  static const medali = '${_d}medali.webp';
  static const panahKanan = '${_d}panahkanan.webp';
  static const panahKiri = '${_d}panahkiri.webp';
  static const pemainAktif = '${_d}pemainaktif.webp';
  static const pengaturan = '${_d}pengaturan.webp';
  static const peringkat = '${_d}peringkat.webp';
  static const piala = '${_d}pialatrofi.webp';
  static const play = '${_d}play.webp';
  static const profil = '${_d}profilakun.webp';
  static const refresh = '${_d}refresh.webp';
  static const ruanganSaya = '${_d}ruangsaya.webp';
  static const salah = '${_d}salah.webp';
  static const silang = '${_d}silang.webp';
  static const soal = '${_d}soalataupertanyaan.webp';
  static const statistik = '${_d}statistik.webp';
  static const stik = '${_d}stikcontrollergim.webp';
  static const stik2 = '${_d}stikcontrollergim2.webp';
  static const tagar = '${_d}tagarhashtag.webp';
  static const tingkatKesulitan = '${_d}tingkatkesulitan.webp';
  static const totalPoin = '${_d}totalpoin.webp';
  static const tidur = '${_d}zzzsleep.webp';

  /// Ikon Material → aset. Ikon yang tidak ada di sini tetap memakai Material.
  static final Map<IconData, String> byMaterial = {
    Icons.close_rounded: silang,
    Icons.highlight_off_rounded: salah,
    Icons.check_rounded: centang,
    Icons.check_circle_outline_rounded: benar,
    Icons.check_circle_rounded: benar,
    Icons.task_alt_rounded: benar,
    Icons.send_rounded: kirim,
    Icons.send_outlined: kirim,
    Icons.lock_rounded: gembokKunci,
    Icons.lock_outline_rounded: gembokKunci,
    Icons.lock_outline: gembokKunci,
    Icons.lock_clock_rounded: gembokKunci,
    Icons.lock_open_rounded: gembokBuka,
    Icons.military_tech_rounded: medali,
    Icons.emoji_events_rounded: piala,
    Icons.emoji_events_outlined: piala,
    Icons.arrow_back_ios_new_rounded: panahKiri,
    Icons.arrow_back_rounded: panahKiri,
    Icons.arrow_forward_rounded: panahKanan,
    Icons.chevron_right_rounded: panahKanan,
    Icons.tag_rounded: tagar,
    Icons.leaderboard_rounded: peringkat,
    Icons.tune_rounded: tingkatKesulitan,
    Icons.play_arrow_rounded: play,
    Icons.login_rounded: masuk,
    Icons.groups_2_rounded: pemainAktif,
    Icons.groups_rounded: pemainAktif,
    Icons.group_add_rounded: pemainAktif,
    Icons.bolt_rounded: efisiensi,
    Icons.refresh_rounded: refresh,
    Icons.sync_rounded: refresh,
    Icons.quiz_rounded: soal,
    Icons.psychology_rounded: bintangAi,
    Icons.auto_awesome_outlined: bintangAi,
    Icons.person_outline_rounded: profil,
    Icons.emoji_emotions_rounded: profil,
    Icons.public_rounded: global,
    Icons.home_rounded: home,
    Icons.explore_rounded: eksplor,
    Icons.explore_outlined: eksplor,
    Icons.meeting_room_rounded: ruanganSaya,
    Icons.meeting_room_outlined: ruanganSaya,
    Icons.add_rounded: buatRuangan,
    Icons.category_rounded: kategori,
    Icons.access_time_rounded: jam,
    Icons.hourglass_bottom_rounded: jam,
    Icons.sports_esports_rounded: stik,
    Icons.fact_check_outlined: soal,
    Icons.logout_rounded: keluar,
    Icons.exit_to_app_rounded: keluar,
    Icons.settings_rounded: pengaturan,
  };

  /// Varian "outline"/nonaktif ditampilkan lebih pudar.
  static final Set<IconData> dim = {Icons.send_outlined};
}

/// Pengganti `Icon`: memakai aset origami bila tersedia, jika tidak jatuh
/// kembali ke ikon Material.
class AppIcon extends StatelessWidget {
  const AppIcon(
      this.icon, {
        super.key,
        this.size,
        this.color,
        this.semanticLabel,
        this.forceMaterial = false,
      });
  final IconData? icon;
  final double? size;
  final Color? color;
  final String? semanticLabel;
  final bool forceMaterial;

  @override
  Widget build(BuildContext context) {
    final data = icon;
    if (data == null) return SizedBox.square(dimension: size ?? 24);
    final asset = forceMaterial ? null : UiIcons.byMaterial[data];
    final s = size ?? IconTheme.of(context).size ?? 24;
    if (asset == null) {
      return Icon(data, size: size, color: color, semanticLabel: semanticLabel);
    }
    Widget img = GameArt(asset, width: s, height: s, label: semanticLabel);
    if (UiIcons.dim.contains(data)) img = Opacity(opacity: 0.55, child: img);
    return img;
  }
}

/// Menampilkan aset ikon langsung (tanpa lewat IconData).
class UiIcon extends StatelessWidget {
  const UiIcon(this.asset, {super.key, this.size = 24, this.label});
  final String asset;
  final double size;
  final String? label;
  @override
  Widget build(BuildContext context) =>
      GameArt(asset, width: size, height: size, label: label);
}

// ═══════════════════════════════════════════════════════════════
// PERINGKAT (12 tier) — assets/peringkat/
// ═══════════════════════════════════════════════════════════════

abstract class RankAssets {
  static const files = [
    'assets/peringkat/01_rookie.webp',
    'assets/peringkat/02_kadet.webp',
    'assets/peringkat/03_rising_star.webp',
    'assets/peringkat/04_skilled.webp',
    'assets/peringkat/05_expert.webp',
    'assets/peringkat/06_ace.webp',
    'assets/peringkat/07_pro_player.webp',
    'assets/peringkat/08_elite.webp',
    'assets/peringkat/09_quiz_master.webp',
    'assets/peringkat/10_grand_master.webp',
    'assets/peringkat/11_champion.webp',
    'assets/peringkat/12_legendary.webp',
  ];

  /// Cocokkan dari judul tier (mis. "Kadet Kuis", "Pro Player").
  static String forTitle(String title) {
    final t = title.toLowerCase();
    if (t.contains('legend')) return files[11];
    if (t.contains('champion')) return files[10];
    if (t.contains('grand')) return files[9];
    if (t.contains('quiz master') || t.contains('master')) return files[8];
    if (t.contains('elite')) return files[7];
    if (t.contains('pro')) return files[6];
    if (t.contains('ace')) return files[5];
    if (t.contains('expert')) return files[4];
    if (t.contains('skilled')) return files[3];
    if (t.contains('rising')) return files[2];
    if (t.contains('kadet') || t.contains('cadet')) return files[1];
    return files[0];
  }
}

class RankArt extends StatelessWidget {
  const RankArt(this.title, {super.key, this.size = 40});
  final String title;
  final double size;
  @override
  Widget build(BuildContext context) =>
      GameArt(RankAssets.forTitle(title), width: size, height: size, label: title);
}

// ═══════════════════════════════════════════════════════════════
// KESULITAN — mudah / sedang / sulit
// ═══════════════════════════════════════════════════════════════

class DifficultyArt extends StatelessWidget {
  const DifficultyArt(this.key_, {super.key, this.width = 60});
  final String key_;
  final double width;
  @override
  Widget build(BuildContext context) {
    final k = key_.toLowerCase();
    final asset = k.contains('mudah') || k.contains('easy')
        ? UiIcons.mudah
        : k.contains('sedang') || k.contains('medium')
        ? UiIcons.sedang
        : UiIcons.susah;
    final ratio = asset == UiIcons.susah ? 307 / 768 : 0.5;
    return GameArt(asset, width: width, height: width * ratio, label: key_);
  }
}

// ═══════════════════════════════════════════════════════════════
// SPANDUK TEKS — assets/indikator/teks-*.webp
// ═══════════════════════════════════════════════════════════════

abstract class TextBanners {
  static const _d = 'assets/indikator/';
  static const beranda = '${_d}teks-beranda.webp';
  static const jelajah = '${_d}teks-jelajahiruangan.webp';
  static const peringkat = '${_d}teks-papanperingkat.webp';
  static const kosong = '${_d}teks-belumadadatanih.webp';
  static const offline = '${_d}teks-ehtidakadakoneksiinternet.webp';
  static const error = '${_d}teks-yaherror.webp';
  static const cobaLagi = '${_d}teks-mencobakembali.webp';
  static const cobaLagiNanti = '${_d}teks-cobalaginanti.webp';
  static const aiBerpikir = '${_d}teks-aisedangberpikir.webp';
  static const peladenSibuk = '${_d}teks-sepertinyapeladensedangsibuk.webp';
  static const yukJawab = '${_d}teks-yukmulaijawabsoal.webp';
  static const mulai = '${_d}teks-mulai.webp';
  static const memuat = '${_d}teks-memuatguessinchat.webp';
  static const medaliKamu = '${_d}teks-medalikamu.webp';
}

/// Spanduk teks dengan lebar tetap; tinggi mengikuti rasio aslinya.
class TextBanner extends StatelessWidget {
  const TextBanner(this.asset, {super.key, this.width = 220, this.label});
  final String asset;
  final double width;
  final String? label;
  @override
  Widget build(BuildContext context) => Image.asset(
    AssetResolver.resolve(asset),
    width: width,
    fit: BoxFit.contain,
    cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: label == null,
    semanticLabel: label,
    errorBuilder: (_, _, _) =>
    label == null ? const SizedBox.shrink() : Text(label!),
  );
}

// ═══════════════════════════════════════════════════════════════
// EMOJI → ASET. Emoji yang punya padanan aset diganti gambar; sisanya Text.
// ═══════════════════════════════════════════════════════════════

class _AssetToken {
  const _AssetToken(this.path);
  final String path;
}

abstract class EmojiAssets {
  static const _base = {
    '🎲': UiIcons.dadu,
    '🎮': UiIcons.stik,
    '🕹': UiIcons.stik2,
    '🏆': UiIcons.piala,
    '👑': UiIcons.mahkota,
    '🎯': UiIcons.akurasi,
    '⚡': UiIcons.efisiensi,
    '🔒': UiIcons.gembokKunci,
    '🔓': UiIcons.gembokBuka,
    '🏅': UiIcons.medali,
    '🎖': UiIcons.medali,
    '⭐': UiIcons.bintang,
    '🌟': UiIcons.bintang,
    '★': UiIcons.bintang,
    '✨': UiIcons.bintangAi,
    '💫': UiIcons.bintangAi,
    '🧠': UiIcons.bintangAi,
    '🚪': UiIcons.keluar,
    '⚙': UiIcons.pengaturan,
    '📊': UiIcons.statistik,
    '📈': UiIcons.statistik,
    '📉': UiIcons.statistik,
    '🌍': UiIcons.global,
    '🌏': UiIcons.global,
    '🌐': UiIcons.global,
    '⏱': UiIcons.jam,
    '⏰': UiIcons.jam,
    '⏳': UiIcons.jam,
    '🗂': UiIcons.kategori,
    '📝': UiIcons.soal,
    '📋': UiIcons.soal,
    '❓': UiIcons.soal,
    '🏠': UiIcons.home,
    '🧭': UiIcons.eksplor,
    '✅': UiIcons.benar,
    '✓': UiIcons.centang,
    '❌': UiIcons.salah,
    '✗': UiIcons.silang,
    '✕': UiIcons.silang,
    '👥': UiIcons.pemainAktif,
    '🟢': UiIcons.online,
    '💤': UiIcons.tidur,
    '🔄': UiIcons.refresh,
    '🔁': UiIcons.refresh,
    '📨': UiIcons.kirim,
    '🧑‍💻': UiIcons.profil,
    '👤': UiIcons.profil,
    '🙂': UiIcons.profil,
    '🏁': UiIcons.peringkat,
  };

  /// Kunci dengan dan tanpa variation selector (U+FE0F), terpanjang dulu.
  static final Map<String, String> map = () {
    final m = <String, String>{};
    _base.forEach((k, v) {
      m[k] = v;
      m['$k\uFE0F'] = v;
    });
    return m;
  }();

  static final List<String> _keys = (map.keys.toList()
    ..sort((a, b) => b.length.compareTo(a.length)));

  static bool hasAny(String s) => _keys.any(s.contains);

  /// Pecah teks menjadi potongan: String biasa atau _AssetToken.
  static List<Object> split(String s) {
    final out = <Object>[];
    final buf = StringBuffer();
    var i = 0;
    while (i < s.length) {
      String? hit;
      for (final k in _keys) {
        if (s.startsWith(k, i)) {
          hit = k;
          break;
        }
      }
      if (hit == null) {
        buf.write(s[i]);
        i++;
      } else {
        if (buf.isNotEmpty) {
          out.add(buf.toString());
          buf.clear();
        }
        out.add(_AssetToken(map[hit]!));
        i += hit.length;
      }
    }
    if (buf.isNotEmpty) out.add(buf.toString());
    return out;
  }
}

class EmojiArt extends StatelessWidget {
  const EmojiArt(this.emoji, {super.key, this.size = 20, this.style});
  final String emoji;
  final double size;
  final TextStyle? style;
  @override
  Widget build(BuildContext context) {
    final asset = EmojiAssets.map[emoji.trim()];
    if (asset == null) {
      return Text(emoji, style: style ?? TextStyle(fontSize: size, height: 1));
    }
    return UiIcon(asset, size: size * 1.15);
  }
}

/// Seperti [Text], tetapi emoji yang punya aset diganti gambar secara inline.
class EmojiText extends StatelessWidget {
  const EmojiText(
      this.data, {
        super.key,
        this.style,
        this.maxLines,
        this.overflow,
        this.textAlign,
        this.softWrap,
      });
  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool? softWrap;

  @override
  Widget build(BuildContext context) {
    if (!EmojiAssets.hasAny(data)) {
      return Text(
        data,
        style: style,
        maxLines: maxLines,
        overflow: overflow,
        textAlign: textAlign,
        softWrap: softWrap,
      );
    }
    final base = DefaultTextStyle.of(context).style.merge(style);
    final size = (base.fontSize ?? 14) * 1.2;
    final parts = EmojiAssets.split(data);
    final spans = <InlineSpan>[
      for (final p in parts)
        if (p is _AssetToken)
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: UiIcon(p.path, size: size),
            ),
          )
        else
          TextSpan(text: p as String),
    ];
    return Text.rich(
      TextSpan(children: spans),
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      softWrap: softWrap,
      semanticsLabel: data,
    );
  }
}