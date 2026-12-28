import 'package:equatable/equatable.dart';

/// وضعیت صفحه ورود آسان.
class DeviceLinkState extends Equatable {
  const DeviceLinkState({
    this.busy = false,
    this.done = false,
    this.checking = true,
    this.loggedIn = false,
    this.message,
  });

  final bool busy;
  final bool done;
  final bool checking;
  final bool loggedIn;
  final String? message;

  DeviceLinkState copyWith({
    bool? busy,
    bool? done,
    bool? checking,
    bool? loggedIn,
    String? message,
    bool clearMessage = false,
  }) {
    return DeviceLinkState(
      busy: busy ?? this.busy,
      done: done ?? this.done,
      checking: checking ?? this.checking,
      loggedIn: loggedIn ?? this.loggedIn,
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [busy, done, checking, loggedIn, message];
}
