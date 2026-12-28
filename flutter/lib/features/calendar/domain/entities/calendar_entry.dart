import 'package:equatable/equatable.dart';
import 'package:filmcase/core/models/filmcase_models.dart';

/// یک ردیف تقویم انتشار (فیلم یا قسمت سریال).
class CalendarEntry extends Equatable {
  const CalendarEntry({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.poster,
    required this.available,
    this.still,
    this.isEpisode = false,
  });

  final DateTime date;
  final MediaTitle title;
  final String subtitle;
  final String? poster;
  final String? still;
  final bool available;
  final bool isEpisode;

  @override
  List<Object?> get props => [
        date, title, subtitle, poster, still, available, isEpisode,
      ];
}
