import 'package:filmcase/core/models/filmcase_models.dart';

class DetailState {
  const DetailState({
    this.slug,
    this.title,
    this.metadata = const <String, dynamic>{},
    this.loading = true,
    this.error,
    this.saved = false,
    this.expandedOverview = false,
    this.seasonIndex = 0,
    this.section = 0,
    this.episodeVariant = '',
    this.commentName = '',
    this.commentBody = '',
    this.commentRating,
    this.commentBusy = false,
    this.resumeHandled = false,
  });

  final String? slug;
  final MediaTitle? title;
  final Map<String, dynamic> metadata;
  final bool loading;
  final String? error;
  final bool saved;
  final bool expandedOverview;
  final int seasonIndex;
  final int section;
  final String episodeVariant;
  final String commentName;
  final String commentBody;
  final int? commentRating;
  final bool commentBusy;
  final bool resumeHandled;

  DetailState copyWith({
    String? slug,
    MediaTitle? title,
    Map<String, dynamic>? metadata,
    bool? loading,
    String? error,
    bool clearError = false,
    bool? saved,
    bool? expandedOverview,
    int? seasonIndex,
    int? section,
    String? episodeVariant,
    String? commentName,
    String? commentBody,
    int? commentRating,
    bool clearCommentRating = false,
    bool? commentBusy,
    bool? resumeHandled,
  }) {
    return DetailState(
      slug: slug ?? this.slug,
      title: title ?? this.title,
      metadata: metadata ?? this.metadata,
      loading: loading ?? this.loading,
      error: clearError ? null : (error ?? this.error),
      saved: saved ?? this.saved,
      expandedOverview: expandedOverview ?? this.expandedOverview,
      seasonIndex: seasonIndex ?? this.seasonIndex,
      section: section ?? this.section,
      episodeVariant: episodeVariant ?? this.episodeVariant,
      commentName: commentName ?? this.commentName,
      commentBody: commentBody ?? this.commentBody,
      commentRating: clearCommentRating ? null : (commentRating ?? this.commentRating),
      commentBusy: commentBusy ?? this.commentBusy,
      resumeHandled: resumeHandled ?? this.resumeHandled,
    );
  }
}
