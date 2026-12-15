import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../music/domain/repositories/music_repository.dart';
import 'playlist_state.dart';

class PlaylistCubit extends Cubit<PlaylistState> {
  PlaylistCubit(this._repository, {Stream<void>? libraryChanges}) : super(const PlaylistLoading()) {
    // A song was deleted elsewhere: reload the open playlist without a loading flash.
    _changesSubscription = libraryChanges?.listen((_) {
      final id = _playlistId;
      if (id != null) unawaited(_load(id));
    });
  }

  final MusicRepository _repository;
  StreamSubscription<void>? _changesSubscription;
  String? _playlistId;

  @override
  Future<void> close() async {
    await _changesSubscription?.cancel();
    return super.close();
  }

  Future<void> loadPlaylist(String id) async {
    emit(const PlaylistLoading());
    await _load(id);
  }

  Future<void> _load(String id) async {
    _playlistId = id;
    try {
      final playlist = await _repository.getPlaylistById(id);
      final songs = await _repository.getSongsByIds(playlist.songIds);
      emit(PlaylistLoaded(playlist: playlist, songs: songs));
    } catch (e) {
      emit(PlaylistError(e.toString()));
    }
  }
}
