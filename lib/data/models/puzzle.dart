/// One puzzle. Moves are written "from + to", e.g. "a1a8" (rook a1 to a8).
class Puzzle {
  const Puzzle({
    required this.id,
    required this.fen,
    required this.solution,
    required this.rating,
    required this.theme,
  });

  final String id;
  final String fen; // the position, side to move is the solver
  final List<String> solution; // your move, then (optionally) reply, your move...
  final int rating;
  final String theme;
}

/// Three starter puzzles (all mate in one). Part 2A loads thousands from JSON.
const samplePuzzles = [
  Puzzle(
    id: 'p1',
    fen: '6k1/5ppp/8/8/8/8/5PPP/R5K1 w - - 0 1',
    solution: ['a1a8'],
    rating: 800,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p2',
    fen: 'r1bqkb1r/pppp1ppp/2n2n2/4p2Q/2B1P3/8/PPPP1PPP/RNB1K1NR w KQkq - 4 4',
    solution: ['h5f7'],
    rating: 900,
    theme: 'Scholar\'s mate',
  ),
  Puzzle(
    id: 'p3',
    fen: 'rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2',
    solution: ['d8h4'],
    rating: 700,
    theme: 'Fool\'s mate',
  ),
];