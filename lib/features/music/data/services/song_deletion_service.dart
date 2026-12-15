import 'package:flutter/services.dart';

import '../../../../core/utils/library_change_notifier.dart';
import '../../domain/repositories/music_repository.dart';

/// Deletes audio files from the device through the platform's own consent
/// flow (system dialog), then refreshes the library everywhere.
class SongDeletionService {
  SongDeletionService(this._repository, this._changes, {MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('dev.sunny.spmusic/media_delete');

  final MusicRepository _repository;
  final LibraryChangeNotifier _changes;
  final MethodChannel _channel;

  /// Returns true when the files were deleted, false when the user declined
  /// the system dialog. Throws [PlatformException] on a real failure.
  Future<bool> deleteSongs(List<String> songIds) async {
    if (songIds.isEmpty) return false;
    final deleted = await _channel.invokeMethod<bool>('deleteAudio', {'ids': songIds}) ?? false;
    if (deleted) {
      await _repository.refresh();
      _changes.notifyChanged();
    }
    return deleted;
  }
}
