import 'package:flutter/material.dart';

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

/// Paths are case-sensitive on Cloudflare Pages and Android.
abstract class GameAssets {
  static const logo = 'assets/icon/app_icon.png';
  static const foxes = {
    FoxPose.greeting: 'assets/char/fox-menyapa.png',
    FoxPose.thinking: 'assets/char/fox-berpikir.png',
    FoxPose.cheering: 'assets/char/fox-hore.png',
    FoxPose.panic: 'assets/char/fox-panik.png',
    FoxPose.happy: 'assets/char/fox-senang.png',
    FoxPose.focused: 'assets/char/fox-terbangjatuhfokus.png',
    FoxPose.flying: 'assets/char/fox-terbangjatuhsenang.png',
    FoxPose.pointing: 'assets/char/fox-tunjuk.png',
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
  static const darkWeave = 'assets/latar/anyaman-gelap.webp';
  static const wornWeave = 'assets/latar/anyaman-rusak.webp';
  static const dimWeave = 'assets/latar/anyaman-temaram.webp';
  static const paper = 'assets/latar/kertaslusuh.webp';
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
    asset,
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
                asset,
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
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFE1E9E9)),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Medali Main Terus',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF16343A),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$totalGames permainan tercatat. Buka medali dengan terus bermain.',
          style: const TextStyle(
            fontSize: 13,
            height: 1.5,
            color: Color(0xFF63777C),
          ),
        ),
        const GameArt(GameAssets.melody, width: 200, height: 28),
        const SizedBox(height: 18),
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
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF63777C),
                          ),
                        ),
                        if (!unlocked)
                          const Icon(
                            Icons.lock_outline,
                            size: 12,
                            color: Color(0xFF63777C),
                          ),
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
