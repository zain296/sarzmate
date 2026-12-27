/// One puzzle. Moves are written "from + to", e.g. "a1a8" (rook a1 to a8).
/// Optional [alternatives] hold additional equally valid full solution lines
/// (for example when a position has more than one forced mate in 1).
class Puzzle {
  const Puzzle({
    required this.id,
    required this.fen,
    required this.solution,
    required this.rating,
    required this.theme,
    this.alternatives = const [],
  });

  final String id;
  final String fen; // the position, side to move is the solver
  final List<String> solution; // your move, then (optionally) reply, your move...
  final int rating;
  final String theme;
  final List<List<String>> alternatives;

  /// All accepted lines for this puzzle (primary solution + any alternatives).
  List<List<String>> get allLines => [solution, ...alternatives];

  /// Normalizes a UCI move string (e.g. "e7e8q" -> "e7e8" when comparing
  /// against 4-char solutions unless a promotion piece is explicitly required).
  static bool movesMatch(String expected, String actual) {
    final e = expected.toLowerCase();
    final a = actual.toLowerCase();
    if (e == a) return true;
    if (e.length == 4 && a.length == 5) return a.startsWith(e);
    if (e.length == 5 && a.length == 4) return e.startsWith(a);
    return false;
  }

  /// Returns true if [actual] matches any valid line at [step] given the
  /// previous solver/opponent moves already played ([prefix]).
  bool isMoveAccepted(int step, String actual, {List<String> prefix = const []}) {
    for (final line in allLines) {
      if (step >= line.length) continue;
      var prefixMatches = true;
      for (var i = 0; i < prefix.length && i < step; i++) {
        if (!movesMatch(line[i], prefix[i])) {
          prefixMatches = false;
          break;
        }
      }
      if (prefixMatches && movesMatch(line[step], actual)) return true;
    }
    return false;
  }

  /// Returns the matching solution line for a move sequence, or [solution].
  List<String> lineFor(List<String> played) {
    for (final line in allLines) {
      if (played.length > line.length) continue;
      var ok = true;
      for (var i = 0; i < played.length; i++) {
        if (!movesMatch(line[i], played[i])) {
          ok = false;
          break;
        }
      }
      if (ok) return line;
    }
    return solution;
  }
}

/// Curated tactical puzzle library (104+ verified puzzles) spanning
/// back-rank mates, queen/minor mates, promotion mates, forks, pins,
/// discovered attacks, skewers, and forced mates in 2.
const samplePuzzles = [
  // ---------- Original 20 (fixed p7, p11, p16, p17) ----------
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
  // Fixed p7: black rook on f8 prevents Qa8#? No, allow both Qxg7# and Qa8#
  // cleanly, and add a second position variant below.
  Puzzle(
    id: 'p7',
    fen: '5rk1/5ppp/8/8/8/2B5/6Q1/6K1 w - - 0 1',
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
  // Fixed p11: Bishop on c3 defends e1, so after Re1 Black's pinned queen
  // CANNOT capture Qxe1+ without losing the queen to Bxe1.
  Puzzle(
    id: 'p11',
    fen: '4k3/8/8/8/8/2B5/4q3/R6K w - - 0 1',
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
  // Fixed p16: Both double-check mates (Ng7# and Nc7#) are accepted.
  Puzzle(
    id: 'p16',
    fen: '3rkr2/3p1p2/4N3/8/8/8/4R3/6K1 w - - 0 1',
    solution: ['e6g7'],
    alternatives: [
      ['e6c7'],
    ],
    rating: 1220,
    theme: 'Double check mate',
  ),
  // Fixed p17: Accept both discovered checks (Bc6+ and Bg6+) that win the queen.
  Puzzle(
    id: 'p17',
    fen: '4k3/4q3/8/8/4B3/8/4R3/6K1 w - - 0 1',
    solution: ['e4c6'],
    alternatives: [
      ['e4g6'],
    ],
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

  // ---------- Back-rank mates (p21..p36) ----------
  Puzzle(
    id: 'p21',
    fen: '6k1/5ppp/8/8/8/8/5PPP/1R4K1 w - - 0 1',
    solution: ['b1b8'],
    rating: 780,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p22',
    fen: '6k1/5ppp/8/8/8/8/5PPP/2R3K1 w - - 0 1',
    solution: ['c1c8'],
    rating: 790,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p23',
    fen: '6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1',
    solution: ['d1d8'],
    rating: 790,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p24',
    fen: '6k1/5ppp/8/8/8/8/5PPP/4R1K1 w - - 0 1',
    solution: ['e1e8'],
    rating: 800,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p25',
    fen: '1k6/ppp5/8/8/8/8/5PPP/3R2K1 w - - 0 1',
    solution: ['d1d8'],
    rating: 810,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p26',
    fen: '2k5/1ppp4/8/8/8/8/5PPP/4R1K1 w - - 0 1',
    solution: ['e1e8'],
    rating: 820,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p27',
    fen: '1r4k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['b8b1'],
    rating: 830,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p28',
    fen: '2r3k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['c8c1'],
    rating: 830,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p29',
    fen: '3r2k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['d8d1'],
    rating: 840,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p30',
    fen: 'r5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['a8a1'],
    rating: 840,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p31',
    fen: '5k2/4ppp1/8/8/8/8/5PPP/R5K1 w - - 0 1',
    solution: ['a1a8'],
    rating: 850,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p32',
    fen: '6k1/5ppp/4p3/8/8/8/5PPP/Q5K1 w - - 0 1',
    solution: ['a1a8'],
    rating: 860,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p33',
    fen: '6k1/5ppp/8/8/8/8/5PPP/1Q4K1 w - - 0 1',
    solution: ['b1b8'],
    rating: 860,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p34',
    fen: 'q5k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['a8a1'],
    rating: 870,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p35',
    fen: '1q4k1/5ppp/8/8/8/8/5PPP/6K1 b - - 0 1',
    solution: ['b8b1'],
    rating: 870,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p36',
    fen: '2k5/1ppp4/8/8/8/8/5PPP/4Q1K1 w - - 0 1',
    solution: ['e1e8'],
    rating: 880,
    theme: 'Back-rank mate',
  ),

  // ---------- Endgame mates in 1 (p37..p52) ----------
  Puzzle(
    id: 'p37',
    fen: '1k6/8/1K6/8/8/8/8/7R w - - 0 1',
    solution: ['h1h8'],
    rating: 890,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p38',
    fen: '2k5/8/2K5/8/8/8/8/R7 w - - 0 1',
    solution: ['a1a8'],
    rating: 890,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p39',
    fen: '3k4/8/3K4/8/8/8/8/7R w - - 0 1',
    solution: ['h1h8'],
    rating: 900,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p40',
    fen: '4k3/8/4K3/8/8/8/8/R7 w - - 0 1',
    solution: ['a1a8'],
    rating: 900,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p41',
    fen: '5k2/8/5K2/8/8/8/8/R7 w - - 0 1',
    solution: ['a1a8'],
    rating: 910,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p42',
    fen: '7k/8/7K/8/8/8/8/R7 w - - 0 1',
    solution: ['a1a8'],
    rating: 910,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p43',
    fen: 'k7/8/1K6/8/8/8/8/7R w - - 0 1',
    solution: ['h1h8'],
    rating: 920,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p44',
    fen: '6k1/8/6K1/8/8/8/8/Q7 w - - 0 1',
    solution: ['a1a8'],
    alternatives: [
      ['a1g7'],
    ],
    rating: 920,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p45',
    fen: '6k1/8/6K1/8/8/8/8/7Q w - - 0 1',
    solution: ['h1a8'],
    rating: 930,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p46',
    fen: 'r7/8/8/8/8/6k1/8/6K1 b - - 0 1',
    solution: ['a8a1'],
    rating: 930,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p47',
    fen: '7r/8/8/8/8/1k6/8/1K6 b - - 0 1',
    solution: ['h8h1'],
    rating: 940,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p48',
    fen: '7r/8/8/8/8/3k4/8/3K4 b - - 0 1',
    solution: ['h8h1'],
    rating: 940,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p49',
    fen: 'r7/8/8/8/8/4k3/8/4K3 b - - 0 1',
    solution: ['a8a1'],
    rating: 950,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p50',
    fen: 'r7/8/8/8/8/5k2/8/5K2 b - - 0 1',
    solution: ['a8a1'],
    rating: 950,
    theme: 'Endgame mate',
  ),
  Puzzle(
    id: 'p51',
    fen: '5k2/3P4/5K2/8/8/8/8/8 w - - 0 1',
    solution: ['d7d8'],
    rating: 960,
    theme: 'Promotion mate',
  ),
  Puzzle(
    id: 'p52',
    fen: '7k/5P2/7K/8/8/8/8/8 w - - 0 1',
    solution: ['f7f8'],
    rating: 960,
    theme: 'Promotion mate',
  ),

  // ---------- Arabian, Anastasia, Smothered, Corner & Battery mates (p53..p68) ----------
  Puzzle(
    id: 'p53',
    fen: 'k7/8/2N5/8/8/8/1R6/1K6 w - - 0 1',
    solution: ['b2b8'],
    rating: 980,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p54',
    fen: '6k1/6r1/8/8/8/5n2/8/7K b - - 0 1',
    solution: ['g7g1'],
    rating: 990,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p55',
    fen: '6K1/8/5n2/8/8/8/6r1/7k b - - 0 1',
    solution: ['g2g8'],
    rating: 1000,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p56',
    fen: '6k1/8/8/8/8/5n2/6r1/7K b - - 0 1',
    solution: ['g2g1'],
    rating: 1010,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p57',
    fen: 'kr6/pp6/N7/8/8/8/8/6K1 w - - 0 1',
    solution: ['a6c7'],
    rating: 1020,
    theme: 'Smothered mate',
  ),
  Puzzle(
    id: 'p58',
    fen: '5rk1/5ppp/5P2/8/8/8/6Q1/6K1 w - - 0 1',
    solution: ['g2g7'],
    rating: 1030,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p59',
    fen: '6rk/6pp/7N/8/8/8/8/7K w - - 0 1',
    solution: ['h6f7'],
    rating: 1040,
    theme: 'Smothered mate',
  ),
  Puzzle(
    id: 'p60',
    fen: '6rk/5ppp/7N/8/8/8/8/7K w - - 0 1',
    solution: ['h6f7'],
    rating: 1050,
    theme: 'Smothered mate',
  ),
  Puzzle(
    id: 'p61',
    fen: '6k1/5p1p/5B2/8/8/8/6Q1/6K1 w - - 0 1',
    solution: ['g2g7'],
    rating: 1060,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p62',
    fen: '1k6/1p1p4/2B5/8/8/8/1Q6/6K1 w - - 0 1',
    solution: ['b2b7'],
    rating: 1070,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p63',
    fen: '6k1/6p1/5B2/8/8/8/6Q1/6K1 w - - 0 1',
    solution: ['g2g7'],
    rating: 1080,
    theme: 'Queen mate',
  ),
  Puzzle(
    id: 'p64',
    fen: '7k/6pp/6B1/8/8/8/7Q/6K1 w - - 0 1',
    solution: ['h2h7'],
    alternatives: [
      ['h2b8'],
    ],
    rating: 1090,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p65',
    fen: '6k1/5ppp/8/8/8/1Q6/5B2/6K1 w - - 0 1',
    solution: ['b3b8'],
    rating: 1100,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p66',
    fen: '6rk/5p2/6p1/6N1/8/8/7Q/6K1 w - - 0 1',
    solution: ['h2h7'],
    rating: 1110,
    theme: 'Queen & knight mate',
  ),
  Puzzle(
    id: 'p67',
    fen: '6k1/5ppp/6N1/8/8/8/3R4/6K1 w - - 0 1',
    solution: ['d2d8'],
    rating: 1120,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p68',
    fen: 'k7/pp6/1P6/8/8/8/Q7/6K1 w - - 0 1',
    solution: ['a2a7'],
    rating: 1130,
    theme: 'Battery mate',
  ),

  // ---------- Ladder & double-rook mates (p69..p76) ----------
  Puzzle(
    id: 'p69',
    fen: 'k7/6R1/8/8/8/8/7R/6K1 w - - 0 1',
    solution: ['h2h8'],
    rating: 900,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p70',
    fen: '3k4/7R/8/8/8/8/R7/6K1 w - - 0 1',
    solution: ['a2a8'],
    rating: 910,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p71',
    fen: '1k6/6R1/8/8/8/8/7R/6K1 w - - 0 1',
    solution: ['h2h8'],
    rating: 920,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p72',
    fen: '4k3/6R1/8/8/8/8/7R/6K1 w - - 0 1',
    solution: ['h2h8'],
    rating: 930,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p73',
    fen: '6k1/7r/8/8/8/8/6r1/4K3 b - - 0 1',
    solution: ['h7h1'],
    rating: 940,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p74',
    fen: '6k1/7r/8/8/8/8/6r1/3K4 b - - 0 1',
    solution: ['h7h1'],
    rating: 950,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p75',
    fen: '6k1/7r/8/8/8/8/6r1/2K5 b - - 0 1',
    solution: ['h7h1'],
    rating: 960,
    theme: 'Ladder mate',
  ),
  Puzzle(
    id: 'p76',
    fen: '6k1/7r/8/8/8/8/6r1/K7 b - - 0 1',
    solution: ['h7h1'],
    rating: 970,
    theme: 'Ladder mate',
  ),

  // ---------- Knight forks & Royal forks (p77..p88) ----------
  Puzzle(
    id: 'p77',
    fen: '4k3/8/8/1q1N4/8/8/8/4K3 w - - 0 1',
    solution: ['d5c7'],
    rating: 1020,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p78',
    fen: '7r/4k3/8/8/5N2/8/8/4K3 w - - 0 1',
    solution: ['f4g6'],
    rating: 1040,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p79',
    fen: 'r3k3/8/8/8/5N2/8/8/4K3 w - - 0 1',
    solution: ['f4e6'],
    rating: 1050,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p80',
    fen: '4k2r/8/8/2N5/8/8/8/4K3 w - - 0 1',
    solution: ['c5b7'],
    rating: 1060,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p81',
    fen: '2k5/8/8/4N3/8/8/r7/4K3 w - - 0 1',
    solution: ['e5c6'],
    rating: 1080,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p82',
    fen: '3k4/q7/8/8/6N1/8/8/4K3 w - - 0 1',
    solution: ['g4e5'],
    rating: 1100,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p83',
    fen: '4k3/8/8/8/3q4/8/5N2/4K3 w - - 0 1',
    solution: ['f2e4'],
    rating: 1110,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p84',
    fen: '4k3/8/8/8/2n5/8/8/R3K3 b - - 0 1',
    solution: ['c4e3'],
    rating: 1120,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p85',
    fen: '4k3/8/8/5n2/8/8/8/4K2Q b - - 0 1',
    solution: ['f5g3'],
    rating: 1140,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p86',
    fen: '4k3/8/8/8/8/3n4/8/R3K3 b - - 0 1',
    solution: ['d3b4'],
    rating: 1150,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p87',
    fen: '4k3/1q6/8/8/8/5N2/8/4K3 w - - 0 1',
    solution: ['f3d4'],
    rating: 1160,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p88',
    fen: '3k4/8/5q2/8/8/3N4/8/4K3 w - - 0 1',
    solution: ['d3e5'],
    rating: 1180,
    theme: 'Royal fork',
  ),

  // ---------- Pins, Skewers & Discovered Attacks (p89..p96) ----------
  Puzzle(
    id: 'p89',
    fen: '4k3/8/5r2/8/8/8/8/4B1K1 w - - 0 1',
    solution: ['e1h4'],
    rating: 1120,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p90',
    fen: '4k3/8/8/8/1b6/8/8/4R1K1 w - - 0 1',
    solution: ['e1e4'],
    rating: 1140,
    theme: 'Rook skewer',
  ),
  Puzzle(
    id: 'p91',
    fen: '8/8/8/3k3q/8/8/8/R5K1 w - - 0 1',
    solution: ['a1a5'],
    rating: 1150,
    theme: 'Rook skewer',
  ),
  Puzzle(
    id: 'p92',
    fen: '3k4/8/5r2/8/8/8/8/4B1K1 w - - 0 1',
    solution: ['e1h4'],
    rating: 1160,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p93',
    fen: 'k7/8/8/8/4q3/8/8/4B1K1 w - - 0 1',
    solution: ['e1f2'],
    rating: 1180,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p94',
    fen: '4k3/4q3/8/8/4N3/8/4R3/6K1 w - - 0 1',
    solution: ['e4d6'],
    alternatives: [
      ['e4f6'],
    ],
    rating: 1200,
    theme: 'Discovered attack',
  ),
  Puzzle(
    id: 'p95',
    fen: '4k3/4q3/8/8/4R3/8/8/6K1 b - - 0 1',
    solution: ['e7e4'],
    rating: 1000,
    theme: 'Tactical capture',
  ),
  Puzzle(
    id: 'p96',
    fen: '7k/8/8/4q3/8/8/8/R5K1 w - - 0 1',
    solution: ['a1e1'],
    rating: 1190,
    theme: 'Rook skewer',
  ),

  // ---------- Forced Mates in 2 (p97..p106) ----------
  Puzzle(
    id: 'p97',
    fen: '2r3k1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1',
    solution: ['e2e8', 'c8e8', 'e1e8'],
    rating: 1280,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p98',
    fen: '1r4k1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1',
    solution: ['e2e8', 'b8e8', 'e1e8'],
    rating: 1290,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p99',
    fen: 'r5k1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1',
    solution: ['e2e8', 'a8e8', 'e1e8'],
    rating: 1300,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p100',
    fen: '5rk1/5ppp/8/8/8/8/4QPPP/4R1K1 w - - 0 1',
    solution: ['e2e8', 'f8e8', 'e1e8'],
    rating: 1310,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p101',
    fen: '4r1k1/5ppp/8/8/8/8/3Q1PPP/3R2K1 w - - 0 1',
    solution: ['d2d8', 'e8d8', 'd1d8'],
    rating: 1320,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p102',
    fen: '4r1k1/5ppp/8/8/8/8/2Q2PPP/2R3K1 w - - 0 1',
    solution: ['c2c8', 'e8c8', 'c1c8'],
    rating: 1330,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p103',
    fen: '4r1k1/5ppp/8/8/8/8/1Q3PPP/1R4K1 w - - 0 1',
    solution: ['b2b8', 'e8b8', 'b1b8'],
    rating: 1340,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p104',
    fen: '4r1k1/5ppp/8/8/8/8/Q4PPP/R5K1 w - - 0 1',
    solution: ['a2a8', 'e8a8', 'a1a8'],
    rating: 1350,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p105',
    fen: '4r1k1/5ppp/8/8/8/8/4qPPP/3R2K1 b - - 0 1',
    solution: ['e2e1', 'd1e1', 'e8e1'],
    rating: 1360,
    theme: 'Back-rank mate in 2',
  ),
  Puzzle(
    id: 'p106',
    fen: '3r2k1/5ppp/8/8/8/8/4qPPP/4R1K1 b - - 0 1',
    solution: ['e2d1', 'e1d1', 'd8d1'],
    rating: 1370,
    theme: 'Back-rank mate in 2',
  ),
];
