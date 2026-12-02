import 'package:flutter/material.dart';
class CatalogSkeleton extends StatefulWidget {
  const CatalogSkeleton({super.key});
  @override
  State<CatalogSkeleton> createState() => _CatalogSkeletonState();
}
class _CatalogSkeletonState extends State<CatalogSkeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) { _animation.stop(); }
    else { _animation.repeat(reverse: true); }
  }
  @override
  void dispose() { _animation.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Semantics(label: 'در حال دریافت اطلاعات', liveRegion: true,
    child: ExcludeSemantics(child: AnimatedBuilder(animation: _animation, builder: (context, _) =>
      Opacity(opacity: 0.45 + _animation.value * 0.25,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const SizedBox(height: 56),
          _block(260), const SizedBox(height: 24),
          _block(20), const SizedBox(height: 16),
          Row(children: List.generate(3, (i) => Expanded(child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 8), child: _block(170))))),
        ])))));
  Widget _block(double height) => Container(height: height, decoration: BoxDecoration(
    color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(14)));
}
