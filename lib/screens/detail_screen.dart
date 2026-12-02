import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/title_item.dart';
import '../models/media_source.dart';
import '../services/api_service.dart';
import '../services/favorites_service.dart';
import '../theme/app_theme.dart';
import '../utils/persian_utils.dart';
import '../widgets/badge_pill.dart';
import '../widgets/season_selector.dart';
import 'player_screen.dart';

class DetailScreen extends StatefulWidget {
  final int titleId;
  final TitleItem? initialTitle;

  const DetailScreen({
    super.key,
    required this.titleId,
    this.initialTitle,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final ApiService _apiService = ApiService();
  late TitleItem _title;
  bool _isLoading = true;
  bool _failed = false;
  bool _isBookmarked = false;
  int _userRating = 0;

  @override
  void initState() {
    super.initState();
    if (widget.initialTitle != null) {
      _title = widget.initialTitle!;
      _isLoading = true;
    }
    _fetchDetail();
    _checkBookmark();
    _loadUserRating();
  }

  @override
  void dispose() {
    _apiService.close();
    super.dispose();
  }

  Future<void> _loadUserRating() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _userRating = prefs.getInt('rating_${widget.titleId}') ?? 0);
    }
  }

  Future<void> _setUserRating(int stars) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('rating_${widget.titleId}', stars);
    if (mounted) {
      setState(() => _userRating = stars);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'امتیاز ${PersianUtils.toPersianDigits(stars.toString())} از ۱۰ ثبت شد.',
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _fetchDetail() async {
    if (mounted) setState(() { _isLoading = true; _failed = false; });
    TitleItem? detail;
    try { detail = await _apiService.getTitleDetail(widget.titleId); } catch (_) {}
    if (detail == null && mounted) { setState(() { _failed = true; _isLoading = false; }); return; }
    if (detail != null && mounted) {
      setState(() {
        _title = detail!;
        _isLoading = false;
      });
    }
  }

  Future<void> _checkBookmark() async {
    final status = await FavoritesService.isBookmarked(widget.titleId);
    if (mounted) {
      setState(() => _isBookmarked = status);
    }
  }

  Future<void> _toggleBookmark() async {
    final newStatus = await FavoritesService.toggleBookmark(widget.titleId);
    if (mounted) {
      setState(() => _isBookmarked = newStatus);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus ? 'به لیست من اضافه شد.' : 'از لیست من حذف شد.',
            style: const TextStyle(fontFamily: AppTheme.fontFamily),
          ),
          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _openEpisode(int id) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetailScreen(titleId: id)));
  }

  Future<void> _openLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('امکان باز کردن لینک وجود ندارد.')));
    }
  }

  void _playVideo({String? url, String? title}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PlayerScreen(
          item: _title,
          customUrl: url,
          customTitle: title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary),
        ),
      );
    }

    if (_failed) return Scaffold(appBar: AppBar(), body: Center(child: TextButton(onPressed: _fetchDetail, child: const Text('اثر در دسترس نیست؛ تلاش دوباره'))));
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Collapsible Backdrop App Bar
          SliverAppBar(
            expandedHeight: 280.0,
            pinned: true,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            actions: [
              IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: _isBookmarked ? Theme.of(context).colorScheme.primary : Colors.white,
                    size: 20,
                  ),
                ),
                onPressed: _toggleBookmark,
              ),
              const SizedBox(width: 8),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  if (_title.backdrop != null || _title.poster != null)
                    Image.network(
                      _title.backdrop ?? _title.poster!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(color: Theme.of(context).colorScheme.surfaceContainerHighest),
                    ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.3),
                          Colors.transparent,
                          Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0.8),
                          Theme.of(context).scaffoldBackgroundColor,
                        ],
                        stops: const [0.0, 0.3, 0.75, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Details Body
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Title & Meta Badges
                  Row(
                    children: [
                      if (_title.rating > 0) BadgePill.rating(_title.rating),
                      const SizedBox(width: 8),
                      if (_title.isSeries)
                        BadgePill.series()
                      else if (_title.hasDubbed)
                        BadgePill.dubbed()
                      else if (_title.hasSubtitled)
                        BadgePill.subtitled(),
                      if (_title.year.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        BadgePill(text: PersianUtils.toPersianDigits(_title.year)),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Persian Title
                  Text(
                    _title.displayName,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      fontFamily: AppTheme.fontFamily,
                    ),
                  ),

                  // Original English Title
                  if (_title.title.isNotEmpty && _title.title != _title.displayName) ...[
                    const SizedBox(height: 4),
                    Text(
                      _title.title,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),

                  // Genres
                  if (_title.genre != null && _title.genre!.isNotEmpty) ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _title.genre!.split(',').map((g) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            g.trim(),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 11,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Action Buttons (Play & Bookmark)
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _title.isSeries ? (_title.episodes.isEmpty ? null : () => _openEpisode(_title.episodes.first.id)) : () => _playVideo(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow_rounded, size: 24),
                          label: Text(
                            _title.isSeries ? 'پخش قسمت ۱' : 'تماشای آنلاین',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFamily: AppTheme.fontFamily,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _toggleBookmark,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.onSurface,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                          color: _isBookmarked ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurface,
                        ),
                        label: const Text(
                          'لیست من',
                          style: TextStyle(fontFamily: AppTheme.fontFamily),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // User 10-Star Rating
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'امتیاز شما به این اثر',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurface,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                fontFamily: AppTheme.fontFamily,
                              ),
                            ),
                            if (_userRating > 0)
                              Text(
                                '${PersianUtils.toPersianDigits(_userRating.toString())} / ۱۰',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: AppTheme.fontFamily,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(10, (index) {
                            final star = index + 1;
                            final active = star <= _userRating;
                            return GestureDetector(
                              onTap: () => _setUserRating(star),
                              child: Icon(
                                active ? Icons.star_rounded : Icons.star_border_rounded,
                                color: active ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                                size: 24,
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Synopsis (خلاصه داستان)
                  if ((_title.plotFa ?? _title.plot ?? '').isNotEmpty) ...[
                    Text(
                      'خلاصه داستان',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (_title.plotFa?.isNotEmpty == true ? _title.plotFa : _title.plot) ?? '',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 13,
                        height: 1.6,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],

                  if (_title.omdb.isNotEmpty) ...[
                    Text('اطلاعات اثر', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 8),
                    for (final entry in {'Director':'کارگردان','Actors':'بازیگران','Writer':'نویسنده','Country':'کشور','Language':'زبان','Awards':'جوایز','Runtime':'مدت زمان','Rated':'رده‌بندی سنی'}.entries)
                      if (_title.omdb[entry.key] != null && _title.omdb[entry.key] != 'N/A' && _title.omdb[entry.key].toString().isNotEmpty)
                        Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text('${entry.value}: ${_title.omdb[entry.key]}', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
                    const SizedBox(height: 16),
                  ],
                  // If SERIES: Show Filimo Season Selector & Episodes
                  if (_title.isSeries) ...[
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 12),
                    Text(
                      'فصل‌ها و قسمت‌ها',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SeasonSelectorWidget(
                      episodes: _title.episodes,
                      onEpisodePlay: (ep) => _openEpisode(ep.id),
                      onEpisodeDownload: (ep) => _openEpisode(ep.id),
                    ),
                  ] else ...[
                    // If MOVIE: Show Download and Play Qualities Sheet
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 12),
                    Text(
                      'انتخاب کیفیت پخش و دانلود',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFamily: AppTheme.fontFamily,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMovieVersionsList(),
                  ],

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMovieVersionsList() {
    final dubbed = _title.groups['dubbed'] ?? [];
    final subtitled = _title.groups['subtitled'] ?? [];
    final allVersions = <Map<String, dynamic>>[
      ...dubbed.map((v) => {'version': v, 'label': 'دوبله فارسی'}),
      ...subtitled.map((v) => {'version': v, 'label': 'زیرنویس چسبیده'}),
    ];

    if (allVersions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'لینک پخش یا دانلود برای این اثر ثبت نشده است.',
          style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontFamily: AppTheme.fontFamily, fontSize: 13),
        ),
      );
    }

    return Column(
      children: allVersions.map((entry) {
        final v = entry['version'] as MediaVersion;
        final langLabel = entry['label'] as String;
        final playUrl = v.accessMode == 'paid' ? null : (v.streamUrl ?? v.downloadUrl);
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: Row(
                children: [
                  Icon(Icons.hd_outlined, color: Theme.of(context).colorScheme.primary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${v.qualityDisplay} · $langLabel',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          fontFamily: AppTheme.fontFamily,
                        ),
                      ),
                      if (v.sizeLabel.isNotEmpty)
                        Text(
                          'حجم: ${v.sizeLabel}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 11,
                            fontFamily: AppTheme.fontFamily,
                          ),
                        ),
                    ],
                  )),
                ],
              )),
              Row(
                children: [
                  if (v.accessMode == 'paid' && v.purchaseUrl != null) IconButton(onPressed: () => _openLink(v.purchaseUrl!), icon: const Icon(Icons.shopping_bag_outlined), tooltip: 'خرید نسخه'),
                  if (v.accessMode != 'paid' && v.downloadUrl != null) IconButton(onPressed: () => _openLink(v.downloadUrl!), icon: const Icon(Icons.download_outlined), tooltip: 'دانلود'),
                  IconButton(
                    onPressed: playUrl != null && playUrl.isNotEmpty
                        ? () => _playVideo(url: playUrl, title: '${_title.displayName} (${v.qualityDisplay})')
                        : null,
                    icon: Icon(
                      Icons.play_circle_filled_rounded,
                      color: playUrl != null && playUrl.isNotEmpty ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                      size: 28,
                    ),
                    tooltip: 'پخش',
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
