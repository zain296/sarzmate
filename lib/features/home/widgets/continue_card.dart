import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/features/game/game_screen.dart';
import 'package:sarzmate/app/widgets/mini_board.dart';

// A fake "game in progress" (an Italian Game opening).
const _fen = 'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4';

class ContinueCard extends StatelessWidget {
  const ContinueCard({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final moveNumber = _fen.split(' ').last; // last part of a FEN = move number

    return Container(
      width: double.infinity,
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
              const InitialsBadge('sara_knight',
                  size: 36,
                  round: true,
                  background: AppColors.gameCard,
                  foreground: Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Continue vs. sara_knight',
                        style: text.titleMedium?.copyWith(color: Colors.white)),
                    Text('● Your move · 12:38 left',
                        style:
                        text.bodySmall?.copyWith(color: Colors.white60)),
                  ],
                ),
              ),
              Text('Move $moveNumber',
                  style: text.bodySmall?.copyWith(color: Colors.white60)),
            ],
          ),
          const SizedBox(height: 14),
          const MiniBoard(fen: _fen),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.clockWhiteSide,
                  foregroundColor: AppColors.lightText),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const GameScreen(
                    config: GameConfig(
                      label: 'ONLINE GAME',
                      title: 'vs. sara_knight',
                      whiteName: 'Diya',
                      whiteSub: '1,248',
                      blackName: 'sara_knight',
                      blackSub: '1,265',
                      vsBot: true,
                      minutes: 10,
                      startFen: _fen,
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
  }
}
