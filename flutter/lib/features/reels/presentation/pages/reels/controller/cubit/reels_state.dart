import 'package:equatable/equatable.dart';

import 'package:filmcase/core/models/filmcase_models.dart';

class ReelsState extends Equatable {
  const ReelsState({
    this.reels = const <MediaTitle>[],
    this.loading = true,
    this.failed = false,
    this.index = 0,
    this.liked = const <String>{},
  });

  final List<MediaTitle> reels;
  final bool loading;
  final bool failed;
  final int index;
  final Set<String> liked;

  ReelsState copyWith({
    List<MediaTitle>? reels,
    bool? loading,
    bool? failed,
    int? index,
    Set<String>? liked,
  }) {
    return ReelsState(
      reels: reels ?? this.reels,
      loading: loading ?? this.loading,
      failed: failed ?? this.failed,
      index: index ?? this.index,
      liked: liked ?? this.liked,
    );
  }

  @override
  List<Object?> get props => [reels, loading, failed, index, liked];
}
