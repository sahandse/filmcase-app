import 'package:equatable/equatable.dart';

/// اطلاعات خلاصه یک بازیگر.
class Actor extends Equatable {
  const Actor({
    required this.name,
    required this.photoUrl,
    required this.bio,
    required this.titleCount,
  });

  final String name;
  final String photoUrl;
  final String bio;
  final int titleCount;

  @override
  List<Object?> get props => [name, photoUrl, bio, titleCount];
}
