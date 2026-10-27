import 'package:flutter/material.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/data/models/puzzle.dart';
import 'package:sarzmate/features/game/board_view.dart';

/// What the feedback card should say.
enum _Fb { ready, right, wrong, hint, solved }

class PuzzlePlayScreen extends StatefulWidget {
  const PuzzlePlayScreen({super.key});

  @override
  State<PuzzlePlayScreen> createState() => _PuzzlePlayScreenState();
}

class _PuzzlePlayScreenState extends State<PuzzlePlayScreen> {
  late final ChessGame game;
  int _index = 0; // which puzzle
  int _step = 0; // which move of the solution we expect next
  int _streak = 0;
  _Fb _fb = _Fb.ready;

  Puzzle get _puzzle => samplePuzzles[_index];
  String get _side => _puzzle.fen.split(' ')[1]; // who must move

  @override
  void initState() {
    super.initState();
    game = ChessGame(fen: samplePuzzles[0].fen);
    game.onHumanMove = _onMove; // we are told about every move you make
    _load(0);
  }

  @override
  void dispose() {
    game.dispose();
    super.dispose();
  }

  void _load(int i) {
    setState(() {
      _index = i;
      _step = 0;
      _fb = _Fb.ready;
      game.humanSide = _side; // you may only move the solver's pieces
      game.flipped = _side == 'b'; // show the board from your side
      game.reset(_puzzle.fen);
    });
  }

  /// You made a move. Is it the one the puzzle expects?
  void _onMove(String uci) {
    if (uci == _puzzle.solution[_step]) {
      _step++;
      if (_step >= _puzzle.solution.length) {
        // Solved. An empty humanSide matches no side, so the board locks.
        game.humanSide = '';
        setState(() {
          _fb = _Fb.solved;
          _streak++;
        });
        return;
      }
      // Right, but the puzzle continues: play the opponent's reply.
      final reply = _puzzle.solution[_step];
      _step++;
      setState(() => _fb = _Fb.right);
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) game.playUci(reply);
      });
    } else {
      game.undo(); // take the wrong move back
      setState(() {
        _fb = _Fb.wrong;
        _streak = 0;
      });
    }
  }

  void _hint() {
    if (_step >= _puzzle.solution.length) return;
    game.select(_puzzle.solution[_step].substring(0, 2)); // pick the right piece
    setState(() => _fb = _Fb.hint);
  }

  void _next() => _load((_index + 1) % samplePuzzles.length);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('Puzzle ${_index + 1} of ${samplePuzzles.length}')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PillChip('Rating ${_puzzle.rating}'),
                  const SizedBox(width: 8),
                  PillChip('Streak $_streak'),
                  const SizedBox(width: 8),
                  PillChip(_puzzle.theme),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Find the best move for ${_side == 'w' ? 'White' : 'Black'}',
                style: text.titleLarge,
              ),
              const SizedBox(height: 12),
              BoardView(game: game),
              const SizedBox(height: 14),
              _feedback(text),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _fb == _Fb.solved ? null : _hint,
                      icon: const Icon(Icons.lightbulb_outline),
                      label: const Text('Hint'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                        label: 'Next', icon: Icons.arrow_forward, onPressed: _next),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback(TextTheme text) {
    final (IconData icon, Color color, String message) = switch (_fb) {
      _Fb.ready => (Icons.touch_app_outlined, Colors.grey, 'Your move. Drag a piece, or tap it and then tap a square.'),
      _Fb.right => (Icons.check_circle_outline, AppColors.success, 'Correct! Keep going.'),
      _Fb.wrong => (Icons.close, AppColors.lossRed, 'Not quite. Try again.'),
      _Fb.hint => (Icons.lightbulb_outline, AppColors.amber, 'Hint: move the highlighted piece.'),
      _Fb.solved => (Icons.emoji_events_outlined, AppColors.success, 'Puzzle solved! Tap Next for another.'),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: text.bodyMedium)),
        ],
      ),
    );
  }
}