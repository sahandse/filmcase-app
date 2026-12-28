import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// وضعیت صفحه مرکز بروزرسانی.
class ContentUpdatesState extends Equatable {
  const ContentUpdatesState({
    this.rows = const [],
    this.loading = true,
    this.failed = false,
    this.type = '',
  });

  final List<MediaTitle> rows;
  final bool loading;
  final bool failed;
  final String type;

  ContentUpdatesState copyWith({
    List<MediaTitle>? rows,
    bool? loading,
    bool? failed,
    String? type,
  }) {
    return ContentUpdatesState(
      rows: rows ?? this.rows,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      type: type ?? this.type,
    );
  }

  @override
  List<Object?> get props => [rows, loading, failed, type];
}
