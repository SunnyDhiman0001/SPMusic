import 'package:flutter/foundation.dart';

/// App-wide multi-select state for song rows. One shared instance because a
/// selection can span any screen that lists songs, and the action bar lives
/// above the navigator.
class SongSelection extends ChangeNotifier {
  SongSelection._();

  static final SongSelection instance = SongSelection._();

  final Set<String> _ids = <String>{};
  bool _active = false;

  /// True from the moment selection starts until it is cleared.
  bool get active => _active;
  Set<String> get ids => Set.unmodifiable(_ids);
  int get count => _ids.length;
  bool isSelected(String id) => _ids.contains(id);

  void start(String id) {
    _active = true;
    _ids.add(id);
    notifyListeners();
  }

  void toggle(String id) {
    if (!_ids.remove(id)) _ids.add(id);
    // Deselecting the last song leaves selection mode.
    if (_ids.isEmpty) _active = false;
    notifyListeners();
  }

  void clear() {
    if (!_active && _ids.isEmpty) return;
    _active = false;
    _ids.clear();
    notifyListeners();
  }
}
