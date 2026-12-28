import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// وضعیت صفحه لیست علاقه‌مندی.
class WatchlistState extends Equatable {
  const WatchlistState({
    this.keys = const [],
    this.titles = const {},
    this.failed = const {},
    this.loading = true,
    this.signedIn = false,
    this.tab = 0,
  });

  final List<String> keys;
  final Map<String, MediaTitle> titles;
  final Set<String> failed;
  final bool loading;
  final bool signedIn;
  final int tab;

  WatchlistState copyWith({
    List<String>? keys,
    Map<String, MediaTitle>? titles,
    Set<String>? failed,
    bool? loading,
    bool? signedIn,
    int? tab,
  }) {
    return WatchlistState(
      keys: keys ?? this.keys,
      titles: titles ?? this.titles,
      failed: failed ?? this.failed,
      loading: loading ?? this.loading,
      signedIn: signedIn ?? this.signedIn,
      tab: tab ?? this.tab,
    );
  }

  @override
  List<Object?> get props => [keys, titles, failed, loading, signedIn, tab];
}
