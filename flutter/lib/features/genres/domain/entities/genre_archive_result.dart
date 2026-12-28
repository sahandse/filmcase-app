import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// نتیجه یک صفحه از آرشیو ژانر.
class GenreArchiveResult extends Equatable {
  const GenreArchiveResult({required this.items, this.nextUrl, this.total});

  final List<MediaTitle> items;
  final String? nextUrl;
  final int? total;

  @override
  List<Object?> get props => [items, nextUrl, total];
}
