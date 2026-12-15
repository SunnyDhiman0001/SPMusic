import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_decor.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/song_selection.dart';
import '../../../../core/widgets/local_artwork.dart';
import '../../../player/presentation/bloc/player_cubit.dart';
import '../../data/services/song_deletion_service.dart';
import '../../domain/entities/song_entity.dart';

/// Long-press menu for a song row.
Future<void> showSongActionsSheet(BuildContext context, SongEntity song) {
  final player = context.read<PlayerCubit>();
  final messenger = ScaffoldMessenger.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.obsidian,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      side: BorderSide(color: context.decor.glassBorder),
    ),
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: LocalArtwork(
                kind: ArtworkKind.song,
                id: song.artworkId,
                size: 48,
                borderRadius: AppRadius.smRadius,
              ),
              title: Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Divider(height: 1, color: sheetContext.decor.glassBorder),
            ListTile(
              leading: const Icon(LucideIcons.list_checks),
              title: const Text('Select multiple'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                SongSelection.instance.start(song.id);
              },
            ),
            ListTile(
              leading: Icon(
                LucideIcons.trash,
                color: sheetContext.decor.accent,
              ),
              title: Text(
                'Delete from device',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: sheetContext.decor.accent,
                ),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                confirmAndDeleteSongs(
                  context,
                  ids: {song.id},
                  singleTitle: song.title,
                  player: player,
                  messenger: messenger,
                );
              },
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      );
    },
  );
}

/// Confirms, then deletes [ids] from the device. [singleTitle] names the song
/// when only one is being deleted. [context] must sit under the navigator.
Future<void> confirmAndDeleteSongs(
  BuildContext context, {
  required Set<String> ids,
  required PlayerCubit player,
  required ScaffoldMessengerState messenger,
  String? singleTitle,
}) async {
  final many = ids.length > 1;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final accent = dialogContext.decor.accent;
      return AlertDialog(
        backgroundColor: AppColors.obsidian,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgRadius,
          side: BorderSide(color: dialogContext.decor.glassBorder),
        ),
        title: Text(many ? 'Delete ${ids.length} songs?' : 'Delete song?'),
        content: Text(
          many
              ? '${ids.length} songs will be permanently deleted from your phone.'
              : '"$singleTitle" will be permanently deleted from your phone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: accent),
            child: const Text('Delete'),
          ),
        ],
      );
    },
  );
  if (confirmed != true) return;

  try {
    final deleted = await sl<SongDeletionService>().deleteSongs(ids.toList());
    if (!deleted) return; // user declined the system dialog
    SongSelection.instance.clear();
    await player.onSongsDeleted(ids);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(many ? '${ids.length} songs deleted' : 'Song deleted'),
        ),
      );
  } on PlatformException catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text("Couldn't delete song: ${e.message ?? e.code}")),
      );
  }
}
