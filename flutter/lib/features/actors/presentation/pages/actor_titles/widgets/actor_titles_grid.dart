import 'package:cached_network_image/cached_network_image.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:filmcase/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// شبکه پوستر عنوان‌های یک بازیگر.
class ActorTitlesGrid extends StatelessWidget {
  const ActorTitlesGrid({super.key, required this.titles});

  final List<MediaTitle> titles;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.54,
        crossAxisSpacing: 12,
        mainAxisSpacing: 18,
      ),
      itemCount: titles.length,
      itemBuilder: (context, i) {
        final title = titles[i];
        final key = title.slug ?? title.id?.toString() ?? '';
        return InkWell(
          onTap: key.isEmpty
              ? null
              : () => context.push('/detail/${Uri.encodeComponent(key)}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: CachedNetworkImage(
                  imageUrl: title.posterUrl ?? '',
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const ColoredBox(
                    color: AppColors.surface,
                    child: Icon(Icons.movie_outlined),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title.displayTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ]),
        );
      },
    );
  }
}
