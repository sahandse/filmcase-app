import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// وضعیت صفحه عنوان‌های یک بازیگر.
class ActorTitlesState extends Equatable {
  const ActorTitlesState({
    this.titles = const [],
    this.loading = true,
    this.failed = false,
  });

  final List<MediaTitle> titles;
  final bool loading;
  final bool failed;

  ActorTitlesState copyWith({
    List<MediaTitle>? titles,
    bool? loading,
    bool? failed,
  }) {
    return ActorTitlesState(
      titles: titles ?? this.titles,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
    );
  }

  @override
  List<Object?> get props => [titles, loading, failed];
}
