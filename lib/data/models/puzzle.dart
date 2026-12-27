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

/// Curated tactical puzzle library across mate-in-1, mate-in-2, forks, pins,
/// skewers, discovered attacks, and promotions.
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
    rating: 850,
    theme: 'Scholar\'s mate',
  ),
  Puzzle(
    id: 'p3',
    fen: 'rnbqkbnr/pppp1ppp/8/4p3/6P1/5P2/PPPPP2P/RNBQKBNR b KQkq g3 0 2',
    solution: ['d8h4'],
    rating: 750,
    theme: 'Fool\'s mate',
  ),
  Puzzle(
    id: 'p4',
    fen: '4r1k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['e8e1'],
    rating: 850,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p5',
    fen: '6k1/8/6K1/8/8/8/8/R7 w - - 0 1',
    solution: ['a1a8'],
    rating: 880,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p6',
    fen: '6k1/4P3/6K1/8/8/8/8/8 w - - 0 1',
    solution: ['e7e8'],
    rating: 920,
    theme: 'Promotion mate',
  ),
  Puzzle(
    id: 'p7',
    fen: '6k1/5ppp/8/8/8/2B5/6Q1/6K1 w - - 0 1',
    solution: ['g2g7'],
    rating: 950,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p8',
    fen: '7k/8/5N2/8/8/8/6R1/6K1 w - - 0 1',
    solution: ['g2g8'],
    rating: 1000,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p9',
    fen: 'r3k3/8/8/3N4/8/8/8/4K3 w - - 0 1',
    solution: ['d5c7'],
    rating: 1020,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p10',
    fen: '4k3/8/8/8/3n4/8/8/4K1Q1 b - - 0 1',
    solution: ['d4f3'],
    rating: 1050,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p11',
    fen: '4k3/8/8/8/8/8/4q3/R6K w - - 0 1',
    solution: ['a1e1'],
    rating: 1080,
    theme: 'Absolute pin',
  ),
  Puzzle(
    id: 'p12',
    fen: '4k3/8/2r5/8/8/8/8/3B2K1 w - - 0 1',
    solution: ['d1a4'],
    rating: 1100,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p13',
    fen: '6rk/6pp/7N/8/8/8/8/6K1 w - - 0 1',
    solution: ['h6f7'],
    rating: 1120,
    theme: 'Smothered mate',
  ),
  Puzzle(
    id: 'p14',
    fen: '4k3/3q4/8/8/6N1/8/8/4K3 w - - 0 1',
    solution: ['g4f6'],
    rating: 1150,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p15',
    fen: '8/4N1pk/8/3R4/8/8/8/6K1 w - - 0 1',
    solution: ['d5h5'],
    rating: 1180,
    theme: 'Anastasia\'s mate',
  ),
  Puzzle(
    id: 'p16',
    fen: '3rkr2/3p1p2/4N3/8/8/8/4R3/6K1 w - - 0 1',
    solution: ['e6g7'],
    rating: 1220,
    theme: 'Double check mate',
  ),
  Puzzle(
    id: 'p17',
    fen: '4k3/4q3/8/8/4B3/8/4R3/6K1 w - - 0 1',
    solution: ['e4c6'],
    rating: 1240,
    theme: 'Discovered attack',
  ),
  Puzzle(
    id: 'p18',
    fen: '2kr4/p2p1ppp/1pp5/8/5B2/3B4/8/6K1 w - - 0 1',
    solution: ['d3a6'],
    rating: 1280,
    theme: 'Boden\'s mate',
  ),
  Puzzle(
    id: 'p19',
    fen: '5r1k/6pp/7N/8/8/1Q6/8/6K1 w - - 0 1',
    solution: ['b3g8', 'f8g8', 'h6f7'],
    rating: 1320,
    theme: 'Smothered mate in 2',
  ),
  Puzzle(
    id: 'p20',
    fen: '3r2k1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1',
    solution: ['e2e8', 'd8e8', 'e1e8'],
    rating: 1350,
    theme: 'Mate in 2',
  ),
];
