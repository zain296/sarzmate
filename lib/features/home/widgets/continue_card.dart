import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/mini_board.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/game/game_screen.dart';

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return ValueListenableBuilder<SavedGame?>(
      valueListenable: ActiveGameStore.current,
      builder: (context, saved, _) {
        if (saved == null) return const SizedBox.shrink();

        final opponent =
            saved.youSide == 'w' ? saved.blackName : saved.whiteName;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.gamePanel,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('CONTINUE PLAYING',
                            style:
                                text.labelSmall?.copyWith(color: Colors.white60)),
                        const SizedBox(height: 6),
                        Text('vs. $opponent',
                            style: text.titleLarge?.copyWith(color: Colors.white)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.gameCard,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      saved.minutes > 0 ? '${saved.minutes} min' : 'Untimed',
                      style: text.labelMedium?.copyWith(color: Colors.white70),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              MiniBoard(fen: saved.fen),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.clockWhiteSide,
                    foregroundColor: AppColors.lightText,
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => GameScreen(
                        config: GameConfig(
                          label: saved.label,
                          title: saved.title,
                          whiteName: saved.whiteName,
                          whiteSub: saved.whiteSub,
                          blackName: saved.blackName,
                          blackSub: saved.blackSub,
                          vsBot: saved.vsBot,
                          botLevel: saved.botLevel,
                          youSide: saved.youSide,
                          minutes: saved.minutes,
                          increment: saved.increment,
                          startFen: saved.startFen ?? saved.fen,
                          savedMoves: saved.moves,
                          savedWhiteMs: saved.whiteMs,
                          savedBlackMs: saved.blackMs,
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Resume game'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
