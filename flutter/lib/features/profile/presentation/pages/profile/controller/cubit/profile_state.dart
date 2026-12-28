import 'package:equatable/equatable.dart';

class ProfileState extends Equatable {
  const ProfileState({
    this.loading = true,
    this.loggedIn = false,
    this.name,
    this.email,
    this.birthdate,
    this.savedCount = 0,
    this.downloadCount = 0,
  });

  final bool loading;
  final bool loggedIn;
  final String? name;
  final String? email;
  final String? birthdate;
  final int savedCount;
  final int downloadCount;

  ProfileState copyWith({
    bool? loading,
    bool? loggedIn,
    String? name,
    bool clearName = false,
    String? email,
    bool clearEmail = false,
    String? birthdate,
    bool clearBirthdate = false,
    int? savedCount,
    int? downloadCount,
  }) {
    return ProfileState(
      loading: loading ?? this.loading,
      loggedIn: loggedIn ?? this.loggedIn,
      name: clearName ? null : (name ?? this.name),
      email: clearEmail ? null : (email ?? this.email),
      birthdate: clearBirthdate ? null : (birthdate ?? this.birthdate),
      savedCount: savedCount ?? this.savedCount,
      downloadCount: downloadCount ?? this.downloadCount,
    );
  }

  @override
  List<Object?> get props => [loading, loggedIn, name, email, birthdate, savedCount, downloadCount];
}
