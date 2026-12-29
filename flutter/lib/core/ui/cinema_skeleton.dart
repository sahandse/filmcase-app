import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'filmcase_ui.dart';

/// جای‌نگهدارنده کارت‌ها هنگام دریافت اطلاعات، هم‌شکل ردیف‌های صفحه اصلی.
class CinemaSkeleton extends StatelessWidget {
  const CinemaSkeleton({super.key, this.hero = true, this.rows = 2});

  final bool hero;
  final int rows;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'در حال دریافت اطلاعات',
      child: ExcludeSemantics(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  const CinemaShimmerBox(width: 32, height: 32, radius: 8),
                  const SizedBox(width: 10),
                  const CinemaShimmerBox(width: 96, height: 18, radius: 6),
                  const Spacer(),
                  const CinemaShimmerBox(width: 28, height: 28, radius: 8),
                  const SizedBox(width: 10),
                  const CinemaShimmerBox(width: 28, height: 28, radius: 8),
                ],
              ),
              if (hero) ...[
                const SizedBox(height: 16),
                const AspectRatio(
                  aspectRatio: 16 / 10,
                  child: CinemaShimmerBox(radius: 18),
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  for (int i = 0; i < 3; i++)
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 8),
                      child: CinemaShimmerBox(width: 78, height: 32, radius: 18),
                    ),
                ],
              ),
              for (int row = 0; row < rows; row++) ...[
                const SizedBox(height: 24),
                const Row(
                  children: [
                    CinemaShimmerBox(width: 4, height: 18, radius: 2),
                    SizedBox(width: 8),
                    CinemaShimmerBox(width: 120, height: 16, radius: 6),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 210,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      for (int i = 0; i < 3; i++)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 12),
                          child: CinemaShimmerBox(width: 138, height: 208, radius: 14),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// مستطیل تیره با درخشش ملایم که هنگام بارگذاری حرکت می‌کند.
class CinemaShimmerBox extends StatefulWidget {
  const CinemaShimmerBox({super.key, this.width, this.height, this.radius = 12});

  final double? width;
  final double? height;
  final double radius;

  @override
  State<CinemaShimmerBox> createState() => _CinemaShimmerBoxState();
}

class _CinemaShimmerBoxState extends State<CinemaShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final static = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = _controller.value;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                gradient: static
                    ? null
                    : LinearGradient(
                        begin: Alignment(-1.6 + 3.2 * t, -1),
                        end: Alignment(-0.6 + 3.2 * t, 1),
                        colors: const [Color(0x00FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }
}
