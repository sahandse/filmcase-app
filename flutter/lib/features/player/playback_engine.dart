import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' as mv;

/// Keep provider details (including signed URLs) out of user-visible errors.
class FilmcasePlaybackRefused implements Exception {
 const FilmcasePlaybackRefused();
}

bool isPlaybackAccessDenied(Object? error) {
 if (error is FilmcasePlaybackRefused) return true;
 if (error == null) return false;
 // Media3 returns "Response code: 403"; libavformat reports "HTTP error 403".
 return RegExp(r'\b(?:response (?:code|status)|status(?: code)?|http(?: error|/[0-9.]+)?)[: =]+(?:401|403)\b',
     caseSensitive: false).hasMatch(error.toString());
}

class PlayerTrackChoice {
 const PlayerTrackChoice(this.id, this.label, {this.selected = false});
 final String id;
 final String label;
 final bool selected;
}

String _trackLabel(String? name, String? language, String fallback) {
 if (name?.trim().isNotEmpty == true) return name!.trim();
 if (language?.trim().isNotEmpty == true && language != 'und') return language!.trim();
 return fallback;
}

class FilmcasePlaybackEngine extends ValueNotifier<VideoPlayerValue>{
 FilmcasePlaybackEngine(this.uri,{this.hls=false}):super(const VideoPlayerValue(duration:Duration.zero));
 final Uri uri;
 final bool hls;
 mk.Player? _player;
 mv.VideoController? _video;
 VideoPlayerController? _native;
 final List<StreamSubscription<dynamic>> _subscriptions=[];
 bool _closed=false,_ready=false;
 Completer<void>? _opened;
 Future<void> initialize()async{
  if(hls){
   try{await _initializeNative();return;}catch(error){
    await _releaseNative();
    if(_closed)rethrow;
    if(isPlaybackAccessDenied(error))throw const FilmcasePlaybackRefused();
   }
  }
  try{
   mk.MediaKit.ensureInitialized();
   final player=mk.Player();
   _player=player;
   _video=mv.VideoController(player);
   final opened=Completer<void>();
   _opened=opened;
   void update(dynamic _){
    if(_closed||_player!=player)return;
    final s=player.state;
    final width=s.width??0,height=s.height??0;
    if(!opened.isCompleted&&(width>0&&height>0||s.duration>Duration.zero))opened.complete();
    if(!_ready)return;
    value=VideoPlayerValue(duration:s.duration,position:s.position,size:Size(width>0?width.toDouble():1280,height>0?height.toDouble():720),isInitialized:true,isPlaying:s.playing,isBuffering:s.buffering,isCompleted:s.completed);
   }
   for(final stream in <Stream<dynamic>>[player.stream.position,player.stream.duration,player.stream.playing,player.stream.buffering,player.stream.completed,player.stream.width,player.stream.height]){
    _subscriptions.add(stream.listen(update));
   }
   _subscriptions.add(player.stream.error.listen((error) {
    if(_closed||_player!=player)return;
    final denied=isPlaybackAccessDenied(error);
    if(!opened.isCompleted){
     opened.completeError(denied?const FilmcasePlaybackRefused():StateError('media open failed'));
    }else if(_ready){
     value=value.copyWith(errorDescription:denied?'HTTP error 403':'media playback failed');
    }
   }));
   // Opening while playing allows streams which do not publish duration until decoding.
   await Future.wait<void>([player.open(mk.Media(uri.toString()),play:true),opened.future]).timeout(const Duration(seconds:22));
   if(_closed)throw StateError('closed');
   await player.pause();
   if(_closed)throw StateError('closed');
   _ready=true;update(null);
   return;
  }catch(error){
   await _releaseMediaKit();
   if(_closed)rethrow;
   if(isPlaybackAccessDenied(error))throw const FilmcasePlaybackRefused();
  }
  if(hls)throw StateError('HLS initialization failed on both engines');
  await _initializeNative();
 }
 Future<void> _initializeNative()async{
  if(_closed)throw StateError('closed');
  final native=uri.scheme=='file'?VideoPlayerController.file(File.fromUri(uri)):VideoPlayerController.networkUrl(uri,formatHint:hls?VideoFormat.hls:null);
  _native=native;
  await native.initialize().timeout(const Duration(seconds:25));
  if(_closed)throw StateError('closed');
  native.addListener(_nativeChanged);
  _nativeChanged();
 }
 Future<void> _releaseNative()async{
  final native=_native;_native=null;
  native?.removeListener(_nativeChanged);
  await native?.dispose();
 }
 void _nativeChanged(){if(!_closed&&_native!=null)value=_native!.value;}
 Future<void> _releaseMediaKit()async{
  _ready=false;
  final player=_player;
  _player=null;_video=null;
  for(final sub in _subscriptions){await sub.cancel();}
  _subscriptions.clear();
  final opened=_opened;
  _opened=null;
  if(opened!=null&&!opened.isCompleted)opened.complete();
  await player?.dispose();
 }
 String? _fixedQualityId;
 Future<List<PlayerTrackChoice>> audioTracks() async {
  final native = _native;
  if (native != null && native.isAudioTrackSupportAvailable()) {
   final tracks = await native.getAudioTracks();
   return [
    for (final (i, track) in tracks.indexed)
     PlayerTrackChoice(track.id, _trackLabel(track.label, track.language, 'صدای ${i+1}'),
       selected: track.isSelected),
   ];
  }
  final player = _player;
  if (player == null) return const [];
  final tracks = player.state.tracks.audio.where((t) => t.id != 'auto' && t.id != 'no');
  return [
   for (final (i, track) in tracks.indexed)
    PlayerTrackChoice(track.id, _trackLabel(track.title, track.language, 'صدای ${i+1}'),
      selected: player.state.track.audio.id == track.id),
  ];
 }

 Future<void> selectAudio(String id) async {
  final native = _native;
  if (native != null && native.isAudioTrackSupportAvailable()) {
   await native.selectAudioTrack(id);
   return;
  }
  final player = _player;
  if (player == null) return;
  for (final track in player.state.tracks.audio) {
   if (track.id == id) { await player.setAudioTrack(track); return; }
  }
 }

 List<PlayerTrackChoice> subtitleTracks() {
  final player = _player;
  if (player == null) return const [];
  return [
   for (final (i, track) in player.state.tracks.subtitle
       .where((t) => t.id != 'auto' && t.id != 'no').indexed)
    PlayerTrackChoice(track.id, _trackLabel(track.title, track.language, 'زیرنویس ${i+1}'),
      selected: player.state.track.subtitle.id == track.id),
  ];
 }

 Future<void> selectSubtitle(String? id) async {
  final player = _player;
  if (player == null) return;
  if (id == null) { await player.setSubtitleTrack(mk.SubtitleTrack.no()); return; }
  for (final track in player.state.tracks.subtitle) {
   if (track.id == id) { await player.setSubtitleTrack(track); return; }
  }
 }

 Future<List<PlayerTrackChoice>> videoTracks() async {
  final native = _native;
  if (!hls || native == null || !native.isVideoTrackSupportAvailable()) return const [];
  final tracks = await native.getVideoTracks();
  if (tracks.length < 2) return const [];
  return [
   const PlayerTrackChoice('', 'خودکار (تطبیقی)'),
   for (final (i, track) in tracks.indexed)
    PlayerTrackChoice(track.id, track.height == null
      ? _trackLabel(track.label, null, 'کیفیت ${i+1}') : '${track.height}p',
      selected: _fixedQualityId == track.id),
  ];
 }

 String get selectedVideoTrack => _fixedQualityId ?? '';
 Future<void> selectVideoQuality(String id) async {
  final native = _native;
  if (native == null || !native.isVideoTrackSupportAvailable()) return;
  if (id.isEmpty) {
   await native.selectVideoTrack(null);
   _fixedQualityId = null;
   return;
  }
  for (final track in await native.getVideoTracks()) {
   if (track.id == id) {
    await native.selectVideoTrack(track);
    _fixedQualityId = id;
    return;
   }
  }
 }

 Widget video(){
  final native=_native;
  if(native!=null)return VideoPlayer(native);
  final video=_video;
  return video==null?const SizedBox.shrink():mv.Video(controller:video,controls:mv.NoVideoControls);
 }
 Future<void> play()async{if(_closed)return; if(_native!=null){await _native!.play();}else{await _player?.play();}}
 Future<void> pause()async{if(_closed)return; if(_native!=null){await _native!.pause();}else{await _player?.pause();}}
 Future<void> seekTo(Duration position)async{if(_closed)return;if(_native!=null){await _native!.seekTo(position);}else{await _player?.seek(position);}}
 Future<void> setPlaybackSpeed(double speed)async{if(_closed)return;if(_native!=null){await _native!.setPlaybackSpeed(speed);}else{await _player?.setRate(speed);}}
 @override
 Future<void> dispose()async{
  if(_closed)return;
  _closed=true;
  final native=_native;
  _native=null;
  native?.removeListener(_nativeChanged);
  super.dispose();
  await _releaseMediaKit();
  await native?.dispose();
 }
}
