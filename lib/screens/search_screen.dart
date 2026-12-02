import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../models/title_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/movie_card.dart';
import 'detail_screen.dart';
import 'missing_title_request_screen.dart';

class SearchScreen extends StatefulWidget {
  final Map<String, String> initialFilters;
  final String initialKind, initialLanguage, initialGenre, initialCountry;
  const SearchScreen({super.key, this.initialFilters = const {}, this.initialKind = '', this.initialLanguage = '', this.initialGenre = '', this.initialCountry = ''});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _historyKey = 'filmcase_search_history';

  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final SpeechToText _speech = SpeechToText();

  List<TitleItem> _results = [];
  bool _isLoading = false;
  String _selectedKind = '';
  int _request = 0;
  Timer? _debounce;
  bool _failed = false;
  List<String> _history = [];
  bool _speechAvailable = false;
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _selectedKind = widget.initialFilters['kind'] ?? widget.initialKind;
    _loadHistory();
    _initSpeech();
    _performSearch('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _apiService.close();
    _speech.stop();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _history = prefs.getStringList(_historyKey) ?? <String>[]);
  }

  Future<void> _saveHistory(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final updated = <String>[q, ..._history.where((e) => e != q)].take(10).toList();
    await prefs.setStringList(_historyKey, updated);
    if (mounted) setState(() => _history = updated);
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
    if (mounted) setState(() => _history = <String>[]);
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize();
    } catch (_) {
      _speechAvailable = false;
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleListening() async {
    if (!_speechAvailable) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('جستجوی صوتی در این دستگاه در دسترس نیست.')),
        );
      }
      return;
    }
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    if (mounted) setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        if (result.recognizedWords.isNotEmpty) {
          _searchController.value = TextEditingValue(
            text: result.recognizedWords,
            selection: TextSelection.collapsed(offset: result.recognizedWords.length),
          );
        }
        if (result.finalResult) {
          setState(() => _listening = false);
          _performSearch(result.recognizedWords);
        }
      },
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _performSearch(String query) async {
    setState(() => _isLoading = true);
    final request = ++_request;
    List<TitleItem> items;
    try {
      items = await _apiService.searchCatalog(
        query: query,
        filters: {...widget.initialFilters, 'kind': _selectedKind},
        kind: _selectedKind,
        language: widget.initialLanguage,
        genre: widget.initialGenre,
        country: widget.initialCountry,
      );
    } catch (_) {
      if (mounted && request == _request) {
        setState(() {
          _failed = true;
          _isLoading = false;
        });
      }
      return;
    }
    if (mounted && request == _request) {
      if (query.trim().isNotEmpty) {
        _saveHistory(query.trim());
      }
      setState(() {
        _results = items;
        _failed = false;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final showHistory = _searchController.text.trim().isEmpty && _history.isNotEmpty && !_isLoading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('جستجو و کاوش'),
        actions: [
          IconButton(
            tooltip: 'درخواست عنوان گم‌شده',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MissingTitleRequestScreen()),
            ),
          ),
        ],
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
                  setState(() {});
                },
                decoration: InputDecoration(
                  hintText: 'نام فیلم، سریال، بازیگر یا ژانر...',
                  hintStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 13,
                    fontFamily: AppTheme.fontFamily,
                  ),
                  prefixIcon: Icon(Icons.search_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: Icon(Icons.close_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            _performSearch('');
                            setState(() {});
                          },
                        ),
                      IconButton(
                        icon: Icon(
                          _listening ? Icons.mic_rounded : Icons.mic_none_rounded,
                          color: _listening ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        tooltip: 'جستجوی صوتی',
                        onPressed: _toggleListening,
                      ),
                    ],
                  ),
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

          if (showHistory)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('جستجوهای اخیر', style: TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 13, fontWeight: FontWeight.w700)),
                      const Spacer(),
                      TextButton(onPressed: _clearHistory, child: const Text('پاک کردن')),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _history.map((q) => ActionChip(
                      label: Text(q, style: const TextStyle(fontFamily: AppTheme.fontFamily, fontSize: 12)),
                      onPressed: () {
                        _searchController.text = q;
                        _performSearch(q);
                      },
                    )).toList(),
                  ),
                ],
              ),
            ),

          // Results Grid
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
                : _failed
                    ? Center(child: TextButton(onPressed: () => _performSearch(_searchController.text), child: const Text('خطا در اتصال؛ تلاش دوباره')))
                    : _results.isEmpty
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
