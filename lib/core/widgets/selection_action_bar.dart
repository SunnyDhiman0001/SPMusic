import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../di/injector.dart';
import '../router/app_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_decor.dart';
import '../utils/song_selection.dart';
import '../../features/music/presentation/widgets/song_actions_sheet.dart';
import '../../features/player/presentation/bloc/player_cubit.dart';

/// Wraps the app and shows a top bar (count, cancel, delete) while songs are
/// being multi-selected. Sits above the navigator so it works on every screen.
class SelectionActionBarHost extends StatelessWidget {
  const SelectionActionBarHost({required this.child, super.key});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ?child,
        ListenableBuilder(
          listenable: SongSelection.instance,
          builder: (context, _) {
            final selection = SongSelection.instance;
            if (!selection.active) return const SizedBox.shrink();
            return Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _SelectionBar(count: selection.count),
            );
          },
        ),
      ],
    );
  }
}

class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.count});

  final int count;

  void _delete(BuildContext context) {
    final navContext =
        AppRouter.router.routerDelegate.navigatorKey.currentContext;
    if (navContext == null) return;
    confirmAndDeleteSongs(
      navContext,
      ids: SongSelection.instance.ids,
      singleTitle: null,
      player: sl<PlayerCubit>(),
      messenger: ScaffoldMessenger.of(context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final decor = context.decor;
    return Material(
      color: AppColors.obsidian,
      shape: Border(bottom: BorderSide(color: decor.glassBorder)),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(LucideIcons.x),
                onPressed: SongSelection.instance.clear,
              ),
              Expanded(
                child: Text(
                  '$count selected',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                icon: Icon(LucideIcons.trash, color: decor.accent),
                onPressed: () => _delete(context),
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}
