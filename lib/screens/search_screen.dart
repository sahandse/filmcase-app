import 'dart:async';
import 'package:flutter/material.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/movie_card.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final Map<String, String> initialFilters;
  final String initialKind, initialLanguage, initialGenre, initialCountry;
  const SearchScreen({super.key, this.initialFilters = const {}, this.initialKind = '', this.initialLanguage = '', this.initialGenre = '', this.initialCountry = ''});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();

  List<TitleItem> _results = [];
  bool _isLoading = false;
  String _selectedKind = '';
  int _request = 0;
  Timer? _debounce;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _selectedKind = widget.initialFilters['kind'] ?? widget.initialKind;
    _performSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _apiService.close();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    final request = ++_request;
    List<TitleItem> items;
    try { items = await _apiService.searchCatalog(
      query: query, filters: {...widget.initialFilters, 'kind': _selectedKind},
      kind: _selectedKind, language: widget.initialLanguage, genre: widget.initialGenre, country: widget.initialCountry,
    ); } catch (_) {
      if (mounted && request == _request) setState(() { _failed = true; _isLoading = false; });
      return;
    }
    if (mounted && request == _request) {
      setState(() {
        _results = items;
        _failed = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('جستجو و کاوش'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: _performSearch,
                onChanged: (val) {
                  _debounce?.cancel();
                  _request++;
                  _debounce = Timer(const Duration(milliseconds: 350), () => _performSearch(val));
                },
                decoration: InputDecoration(
                  hintText: 'نام فیلم، سریال، بازیگر یا ژانر...',
                  hintStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontFamily: AppTheme.fontFamily,
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.close_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _performSearch('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            height: 38,
            margin: const EdgeInsets.symmetric(vertical: 8),
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterChip('همه', ''),
                _buildFilterChip('فیلم‌ها', 'movie'),
                _buildFilterChip('سریال‌ها', 'series'),
              ],
            ),
          ),

          // Results Grid
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
                : _failed ? Center(child: TextButton(onPressed: () => _performSearch(_searchController.text), child: const Text('خطا در اتصال؛ تلاش دوباره'))) : _results.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off_rounded, size: 54, color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                            const SizedBox(height: 12),
                            Text(
                              'نتیجه‌ای یافت نشد.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 14,
                                fontFamily: AppTheme.fontFamily,
                              ),
                            ),
                          ],
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          childAspectRatio: 0.52,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                        ),
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final item = _results[index];
                          return MovieCard(
                            item: item,
                            width: double.infinity,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => DetailScreen(titleId: item.id, initialTitle: item),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String kindValue) {
    final isSelected = _selectedKind == kindValue;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedKind = kindValue);
        _performSearch(_searchController.text);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Theme.of(context).colorScheme.onSurface,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            fontSize: 12,
            fontFamily: AppTheme.fontFamily,
          ),
        ),
      ),
    );
  }
}
