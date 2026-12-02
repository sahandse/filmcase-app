import 'title_item.dart';
class HomeSection {
  final String id, title;
  final Map<String, String> filters;
  final bool curated;
  final List<TitleItem> items;
  HomeSection(this.id, this.title, this.filters, this.curated, this.items);
}
class HomeSlide {
  final TitleItem item;
  final String? mobile, web, tv;
  HomeSlide(this.item, this.mobile, this.web, this.tv);
}
class HomeFeed {
  final List<HomeSection> sections;
  final List<HomeSlide> slides;
  HomeFeed(this.sections, this.slides);
  factory HomeFeed.fromJson(Map<String, dynamic> data) {
    TitleItem title(dynamic raw) {
      if (raw is! Map<String, dynamic>) throw const FormatException('Invalid home title');
      final item = TitleItem.fromJson(raw);
      if (item.id <= 0) throw const FormatException('Invalid home title ID');
      return item;
    }
    final sections = <HomeSection>[];
    if (data['sections'] is List) {
      for (final section in data['sections']) {
        final items = (section['items'] as List).map(title).toList();
        if (items.isEmpty) continue;
        final filters = <String, String>{};
        if (section['filters'] is Map) {
          for (final key in ['kind', 'genre', 'country', 'year', 'language', 'access', 'sort']) {
            if (section['filters'][key] != null) filters[key] = '${section['filters'][key]}';
          }
        }
        sections.add(HomeSection('${section['id']}', '${section['title']}', filters, section['curated'] == true, items));
      }
    } else {
      // Compatible with the previous central API; never a static catalog fallback.
      for (final entry in {'movies':'تازه‌ترین فیلم‌ها','series':'تازه‌ترین سریال‌ها',
        'episodes':'قسمت‌های جدید','dubbed':'دوبله فارسی'}.entries) {
        final items = (data[entry.key] as List? ?? []).map(title).toList();
        if (items.isNotEmpty) sections.add(HomeSection(entry.key, entry.value, {}, true, items));
      }
    }
    final slides = data['slides'] is List
      ? (data['slides'] as List).map((s) => HomeSlide(title(s['item']), s['image_mobile'], s['image_web'], s['image_tv'])).toList()
      : (data['latest'] as List? ?? []).take(5).map((t) => HomeSlide(title(t), null, null, null)).toList();
    return HomeFeed(sections, slides);
  }
}
