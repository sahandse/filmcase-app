import 'package:equatable/equatable.dart';

import '../../../../core/models/filmcase_models.dart';

/// وضعیت کامل لیست علاقه‌مندی پس از بارگذاری.
class WatchlistSnapshot extends Equatable {
  const WatchlistSnapshot({
    this.signedIn = false,
    this.keys = const [],
    this.titles = const {},
    this.failed = const {},
  });

  final bool signedIn;
  final List<String> keys;
  final Map<String, MediaTitle> titles;
  final Set<String> failed;

  @override
  List<Object?> get props => [signedIn, keys, titles, failed];
}
