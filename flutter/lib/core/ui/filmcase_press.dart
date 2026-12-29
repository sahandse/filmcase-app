import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'filmcase_ui.dart';

/// مقیاس ملایم هنگام فشردن برای بازخورد لمسی.
class FilmcasePress extends StatefulWidget {
  const FilmcasePress({super.key, required this.child, this.enabled = true, this.scale = .97});

  final Widget child;
  final bool enabled;
  final double scale;

  @override
  State<FilmcasePress> createState() => _FilmcasePressState();
}

class _FilmcasePressState extends State<FilmcasePress> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: widget.enabled ? (_) => _set(true) : null,
      onPointerUp: widget.enabled ? (_) => _set(false) : null,
      onPointerCancel: widget.enabled ? (_) => _set(false) : null,
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? widget.scale : 1,
        duration: FilmcaseLayout.motion(context, milliseconds: 140),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// سایه نرم زیر پوسترها برای جدایی از پس‌زمینه تیره.
const List<BoxShadow> filmcaseArtworkShadow = [
  BoxShadow(color: Color(0x80000000), blurRadius: 14, offset: Offset(0, 6)),
];

/// قاب جایگزین یکسان برای پوسترهای ناموجود.
class FilmcasePosterFallback extends StatelessWidget {
  const FilmcasePosterFallback({super.key, this.iconSize = 34});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF202020), AppColors.surface],
        ),
        borderRadius: BorderRadius.circular(FilmcaseDesign.artworkRadius),
        border: Border.all(color: AppColors.border, width: .8),
      ),
      child: Center(child: Icon(Icons.movie_outlined, color: AppColors.muted.withValues(alpha: .75), size: iconSize)),
    );
  }
}
