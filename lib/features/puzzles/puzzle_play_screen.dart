import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/board_size.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/app_sound.dart';
import 'package:sarzmate/core/chess_game.dart';
import 'package:sarzmate/core/notifications_store.dart';
import 'package:sarzmate/data/models/puzzle.dart';
import 'package:sarzmate/data/models/puzzle_history.dart';
import 'package:sarzmate/features/game/board_view.dart';

enum _Fb { ready, right, wrong, hint, solved }

class PuzzlePlayScreen extends StatefulWidget {
  const PuzzlePlayScreen({super.key, this.puzzles = samplePuzzles});
  final List<Puzzle> puzzles;

  @override
  State<PuzzlePlayScreen> createState() => _PuzzlePlayScreenState();
}

class _PuzzlePlayScreenState extends State<PuzzlePlayScreen> {
  late final ChessGame game;
  int _index = 0; // which puzzle
  int _step = 0; // which move of the solution we expect next
  int _streak = 0;
  bool _recorded = false; // has this puzzle been written to the history?
  final List<String> _playedLine = [];
  _Fb _fb = _Fb.ready;

  List<Puzzle> get _pool =>
      widget.puzzles.isEmpty ? samplePuzzles : widget.puzzles;
  Puzzle get _puzzle => _pool[_index];
  String get _side => _puzzle.fen.split(' ')[1]; // who must move

  @override
  void initState() {
    super.initState();
    game = ChessGame(fen: _pool[0].fen);
    game.onHumanMove = _onMove;
    _load(0);
  }

  @override
  void dispose() {
    game.dispose();
    super.dispose();
  }

  void _record(PuzzleOutcome outcome) {
    if (_recorded) return;
    _recorded = true;
    PuzzleHistory.add(
      PuzzleAttempt(
        theme: _puzzle.theme,
        rating: _puzzle.rating,
        outcome: outcome,
        when: DateTime.now(),
      ),
      currentStreak: _streak,
    );
  }

  void _load(int i) {
    setState(() {
      _index = i;
      _step = 0;
      _recorded = false;
      _playedLine.clear();
      _fb = _Fb.ready;
      game.humanSide = _side; // you may only move the solver's pieces
      game.flipped = _side == 'b';
      game.reset(_puzzle.fen);
    });
  }

  void _onMove(String uci) {
    if (_puzzle.isMoveAccepted(_step, uci, prefix: _playedLine)) {
      _playedLine.add(uci);
      final activeLine = _puzzle.lineFor(_playedLine);
      _step++;
      if (_step >= activeLine.length) {
        game.humanSide = ''; // matches no side, so the board locks
        _streak++;
        _record(PuzzleOutcome.solved);
        AppSound.end();
        if (_streak == 3 || _streak == 5 || _streak == 10) {
          NotificationsStore.push(
            title: '$_streak puzzle streak!',
            body: 'You solved $_streak tactical puzzles in a row.',
            kind: NotificationKind.puzzle,
          );
        }
        setState(() => _fb = _Fb.solved);
        return;
      }
      final reply = activeLine[_step];
      _playedLine.add(reply);
      _step++;
      AppSound.move();
      setState(() => _fb = _Fb.right);
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          game.playUci(reply);
          AppSound.move();
        }
      });
    } else {
      game.undo(); // take the wrong move back
      _streak = 0;
      _record(PuzzleOutcome.failed);
      setState(() => _fb = _Fb.wrong);
    }
  }

  void _hint() {
    final activeLine = _puzzle.lineFor(_playedLine);
    if (_step >= activeLine.length) return;
    game.select(activeLine[_step].substring(0, 2));
    setState(() => _fb = _Fb.hint);
  }

  void _next() {
    _record(PuzzleOutcome.skipped); // ignored if already recorded
    _load((_index + 1) % _pool.length);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: Text('Puzzle ${_index + 1} of ${_pool.length}')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            ContentWidth(
              maxWidth: 560,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        PillChip('Rating ${_puzzle.rating}'),
                        PillChip('Streak $_streak'),
                        PillChip(_puzzle.theme),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: _side == 'w'
                                ? Colors.white
                                : const Color(0xFF1F2723),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? Colors.white54
                                  : const Color(0xFF43524A),
                              width: 1.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Find the best move for ${_side == 'w' ? 'White' : 'Black'}',
                            style: text.titleLarge,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: BoardArea(child: BoardView(game: game, radius: 0)),
            ),
            const SizedBox(height: 10),
            ContentWidth(
              maxWidth: 560,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _feedback(context, text),
                    const SizedBox(height: 10),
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
                            label: 'Next',
                            icon: Icons.arrow_forward,
                            onPressed: _next,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedback(BuildContext context, TextTheme text) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    final (IconData icon, Color accent, Color bg, Color fg, String message) =
        switch (_fb) {
      _Fb.ready => (
          Icons.touch_app_outlined,
          isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          isDark ? const Color(0xFF1A2C24) : const Color(0xFFE7F0EB),
          scheme.onSurface,
          'Your move. Drag a piece, or tap it and then a square.',
        ),
      _Fb.right => (
          Icons.check_circle_outline,
          isDark ? AppColors.darkSuccessText : AppColors.lightSuccessText,
          isDark ? AppColors.darkSuccessBg : AppColors.lightSuccessBg,
          isDark ? AppColors.darkSuccessText : AppColors.lightSuccessText,
          'Correct! Keep going.',
        ),
      _Fb.wrong => (
          Icons.close,
          isDark ? AppColors.darkErrorText : AppColors.lightErrorText,
          isDark ? AppColors.darkErrorBg : AppColors.lightErrorBg,
          isDark ? AppColors.darkErrorText : AppColors.lightErrorText,
          'Not quite. Try again.',
        ),
      _Fb.hint => (
          Icons.lightbulb_outline,
          isDark ? AppColors.darkWarningText : AppColors.lightWarningText,
          isDark ? AppColors.darkWarningBg : AppColors.lightWarningBg,
          isDark ? AppColors.darkWarningText : AppColors.lightWarningText,
          'Hint: move the highlighted piece.',
        ),
      _Fb.solved => (
          Icons.emoji_events_outlined,
          isDark ? AppColors.darkSuccessText : AppColors.lightSuccessText,
          isDark ? AppColors.darkSuccessBg : AppColors.lightSuccessBg,
          isDark ? AppColors.darkSuccessText : AppColors.lightSuccessText,
          'Puzzle solved! Tap Next for another.',
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: text.bodyMedium?.copyWith(
                color: fg,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
