import 'package:flutter/material.dart';
import 'package:guessinchat/widgets/game_art.dart';

bool _keyboardVisible(BuildContext context) =>
    MediaQuery.viewInsetsOf(context).bottom > 0 ||
    View.of(context).viewInsets.bottom > 0;

/// Keeps both panes readable without placing one over the other.
/// Narrow windows use tabs; wider windows display both panes side by side.
class ResponsivePaneView extends StatefulWidget {
  const ResponsivePaneView({
    super.key,
    required this.primary,
    required this.secondary,
    required this.primaryLabel,
    required this.primaryId,
    this.secondaryLabel = 'Chat',
    this.primaryIcon = Icons.quiz_rounded,
    this.accent = const Color(0xFF5034C5),
    this.dark = false,
    this.primaryOnRight = true,
    this.initialPrimary = true,
    this.breakpoint = 760,
  });

  final Widget primary;
  final Widget secondary;
  final String primaryLabel;
  final String secondaryLabel;
  final Object primaryId;
  final IconData primaryIcon;
  final Color accent;
  final bool dark;
  final bool primaryOnRight;
  final bool initialPrimary;
  final double breakpoint;

  @override
  State<ResponsivePaneView> createState() => _ResponsivePaneViewState();
}

class _ResponsivePaneViewState extends State<ResponsivePaneView> {
  late bool _showPrimary = widget.initialPrimary;
  bool _keyboardWasOpen = false;

  @override
  void didUpdateWidget(covariant ResponsivePaneView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.primaryId != widget.primaryId) {
      _showPrimary = widget.initialPrimary;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final keyboardOpen = _keyboardVisible(context);
    if (keyboardOpen && !_keyboardWasOpen) _showPrimary = false;
    _keyboardWasOpen = keyboardOpen;
  }

  Widget _tab(String label, IconData icon, bool primary, bool selected) {
    final foreground = selected
        ? (widget.dark ? const Color(0xff201d49) : Colors.white)
        : (widget.dark ? Colors.white70 : const Color(0xFF64748B));
    return Expanded(
      child: Semantics(
        selected: selected,
        child: TextButton.icon(
          key: ValueKey(primary ? 'primary-pane-tab' : 'secondary-pane-tab'),
          onPressed: () {
            if (primary) FocusScope.of(context).unfocus();
            setState(() => _showPrimary = primary);
          },
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            foregroundColor: foreground,
            backgroundColor: selected
                ? (widget.dark
                      ? const Color(0xffffd452)
                      : const Color(0xff5034c5))
                : widget.dark
                ? const Color(0xff332969)
                : Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(icon, size: 19, color: foreground),
          label: EmojiText(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Scaffold removes consumed viewInsets from its body. Read the view
        // as well, including when only the layout constraints changed.
        final keyboardOpen = _keyboardVisible(context);
        final showPrimary = _showPrimary && !keyboardOpen;
        final wide =
            constraints.maxWidth >= widget.breakpoint &&
            constraints.maxHeight >= 300 &&
            !keyboardOpen;
        if (wide) {
          final primaryWidth = widget.primaryOnRight
              ? (constraints.maxWidth * .56).clamp(350.0, 640.0)
              : (constraints.maxWidth * .42).clamp(300.0, 460.0);
          final primary = SizedBox(width: primaryWidth, child: widget.primary);
          final secondary = Expanded(child: widget.secondary);
          return Row(
            key: const ValueKey('wide-pane-layout'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.primaryOnRight
                ? [secondary, const SizedBox(width: 12), primary]
                : [primary, const SizedBox(width: 12), secondary],
          );
        }
        if (constraints.maxHeight < 80) {
          return SingleChildScrollView(
            child: SizedBox(
              width: constraints.maxWidth,
              height: 220,
              child: showPrimary ? widget.primary : widget.secondary,
            ),
          );
        }
        return Column(
          key: const ValueKey('compact-pane-layout'),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 8,
                vertical: constraints.maxHeight < 300 ? 0 : 4,
              ),
              child: Row(
                children: [
                  _tab(
                    widget.primaryLabel,
                    widget.primaryIcon,
                    true,
                    showPrimary,
                  ),
                  const SizedBox(width: 8),
                  _tab(
                    widget.secondaryLabel,
                    Icons.chat_bubble_outline_rounded,
                    false,
                    !showPrimary,
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, available) {
                  final child = showPrimary ? widget.primary : widget.secondary;
                  // Short landscape windows can scroll the whole pane as well as
                  // its inner content, instead of overflowing fixed header rows.
                  if (available.maxHeight < 220) {
                    return SingleChildScrollView(
                      child: SizedBox(
                        width: available.maxWidth,
                        height: 220,
                        child: child,
                      ),
                    );
                  }
                  return child;
                },
              ),
            ),
          ],
        );
      },
    );
  }
}
