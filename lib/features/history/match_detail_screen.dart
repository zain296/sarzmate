import 'package:chess/chess.dart' show Chess;
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/theme/app_colors.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/app/widgets/mini_board.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/history/match_row.dart';

class MatchDetailScreen extends StatefulWidget {
  const MatchDetailScreen({super.key, required this.match});
  final MatchRecord match;

  @override
  State<MatchDetailScreen> createState() => _MatchDetailScreenState();
}

class _MatchDetailScreenState extends State<MatchDetailScreen> {
  late int _ply;

  List<String> get _moves => widget.match.moves;

  @override
  void initState() {
    super.initState();
    _ply = _moves.length;
  }

  /// Play the first [n] moves on a fresh board and return the position.
  String _fenAfter(int n) {
    final game = Chess();
    for (var i = 0; i < n && i < _moves.length; i++) {
      game.move(_moves[i]);
    }
    return game.fen;
  }

  String _movesText() {
    if (_moves.isEmpty) return 'No moves recorded for this match.';
    final parts = <String>[];
    for (var i = 0; i < _ply; i++) {
      parts.add(i.isEven ? '${i ~/ 2 + 1}. ${_moves[i]}' : _moves[i]);
    }
    return parts.isEmpty ? 'Start position' : parts.join('  ');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final m = widget.match;
    final color = resultColor(context, m.result);

    return Scaffold(
      appBar: AppBar(title: const Text('Match details')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ContentWidth(
          maxWidth: 560,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Result card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.gamePanel,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      resultLabel(m.result).toUpperCase(),
                      style: text.labelSmall?.copyWith(color: Colors.white60),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'vs. ${m.opponent}',
                      style: text.headlineMedium?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      m.ratingChange == 0
                          ? 'Unrated match'
                          : '${deltaLabel(m.ratingChange)} rating',
                      style: text.titleLarge?.copyWith(
                        color: m.result == MatchResult.lost
                            ? const Color(0xFFE88A80)
                            : AppColors.darkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Info rows
              AppCard(
                child: Column(
                  children: [
                    _row('Opponent', m.opponent, text),
                    _row('Mode & time', '${m.mode} · ${m.timeLabel}', text),
                    _row('Played', m.date, text),
                    _row('Result', resultLabel(m.result), text,
                        valueColor: color),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Replay
              Text('Replay', style: text.titleLarge),
              const SizedBox(height: 10),
              MiniBoard(fen: _fenAfter(_ply)),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: _ply > 0 ? () => setState(() => _ply = 0) : null,
                    icon: const Icon(Icons.first_page),
                  ),
                  IconButton(
                    onPressed: _ply > 0 ? () => setState(() => _ply--) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    onPressed: _ply < _moves.length
                        ? () => setState(() => _ply++)
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                  IconButton(
                    onPressed: _ply < _moves.length
                        ? () => setState(() => _ply = _moves.length)
                        : null,
                    icon: const Icon(Icons.last_page),
                  ),
                ],
              ),
              AppCard(
                child: SizedBox(
                  width: double.infinity,
                  child: Text(_movesText(), style: text.bodyMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, TextTheme text, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: text.bodySmall),
          Text(value, style: text.titleMedium?.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
