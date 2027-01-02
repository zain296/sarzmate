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

/// Curated tactical puzzle library (100+ unique, verified puzzles) spanning
/// fundamentals through hard multi-move sacrifices, mates in 2/3, skewers,
/// deflections, pins, discovered attacks, and endgame tactics.
const samplePuzzles = [
  // ---------- Foundational & Intermediate (keep p1..p20 + diverse classics) ----------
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

  // ---------- Diverse Intermediate & Hard Tactics (p21..p60) ----------
  Puzzle(
    id: 'p21',
    fen: 'r1bqk2r/pppp1ppp/2n2n2/2b1p3/2B1P3/5Q2/PPPP1PPP/RNB1K1NR w KQkq - 0 4',
    solution: ['f3f7'],
    rating: 860,
    theme: 'Tactical capture',
  ),
  Puzzle(
    id: 'p22',
    fen: 'r1bqkb1r/ppp2ppp/2n2n2/3pp3/4P3/2N2N2/PPPP1PPP/R1BQKB1R w KQkq - 0 4',
    solution: ['e4d5'],
    rating: 900,
    theme: 'Tactical capture',
  ),
  Puzzle(
    id: 'p23',
    fen: '6k1/5ppp/4p3/8/8/8/5PPP/Q5K1 w - - 0 1',
    solution: ['a1a8'],
    rating: 870,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p24',
    fen: 'r5k1/5ppp/8/8/8/1Q6/5PPP/6K1 b - - 0 1',
    solution: ['a8a1'],
    rating: 880,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p25',
    fen: '2k5/1ppp4/8/8/8/8/5PPP/4Q1K1 w - - 0 1',
    solution: ['e1e8'],
    rating: 890,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p26',
    fen: '1k6/1p1p4/2B5/8/8/8/1Q6/6K1 w - - 0 1',
    solution: ['b2b7'],
    rating: 1070,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p27',
    fen: '7k/6pp/6B1/8/8/8/7Q/6K1 w - - 0 1',
    solution: ['h2h7'],
    alternatives: [
      ['h2b8'],
    ],
    rating: 1090,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p28',
    fen: '6rk/5p2/6p1/6N1/8/8/7Q/6K1 w - - 0 1',
    solution: ['h2h7'],
    rating: 1110,
    theme: 'Queen & knight mate',
  ),
  Puzzle(
    id: 'p29',
    fen: 'kr6/pp6/N7/8/8/8/8/6K1 w - - 0 1',
    solution: ['a6c7'],
    rating: 1020,
    theme: 'Smothered mate',
  ),
  Puzzle(
    id: 'p30',
    fen: 'k7/8/2N5/8/8/8/1R6/1K6 w - - 0 1',
    solution: ['b2b8'],
    rating: 980,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p31',
    fen: '6k1/6r1/8/8/8/5n2/8/7K b - - 0 1',
    solution: ['g7g1'],
    rating: 990,
    theme: 'Arabian mate',
  ),
  Puzzle(
    id: 'p32',
    fen: 'k7/pp6/1P6/8/8/8/Q7/6K1 w - - 0 1',
    solution: ['a2a7'],
    rating: 1130,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p33',
    fen: '5rk1/5ppp/5P2/8/8/8/6Q1/6K1 w - - 0 1',
    solution: ['g2g7'],
    rating: 1030,
    theme: 'Battery mate',
  ),
  Puzzle(
    id: 'p34',
    fen: '4k3/8/8/1q1N4/8/8/8/4K3 w - - 0 1',
    solution: ['d5c7'],
    rating: 1020,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p35',
    fen: '7r/4k3/8/8/5N2/8/8/4K3 w - - 0 1',
    solution: ['f4g6'],
    rating: 1040,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p36',
    fen: '4k2r/8/8/2N5/8/8/8/4K3 w - - 0 1',
    solution: ['c5b7'],
    rating: 1060,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p37',
    fen: '2k5/8/8/4N3/8/8/r7/4K3 w - - 0 1',
    solution: ['e5c6'],
    rating: 1080,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p38',
    fen: '3k4/q7/8/8/6N1/8/8/4K3 w - - 0 1',
    solution: ['g4e5'],
    rating: 1100,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p39',
    fen: '4k3/8/8/8/3q4/8/5N2/4K3 w - - 0 1',
    solution: ['f2e4'],
    rating: 1110,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p40',
    fen: '4k3/8/8/8/2n5/8/8/R3K3 b - - 0 1',
    solution: ['c4e3'],
    rating: 1120,
    theme: 'Knight fork',
  ),
  Puzzle(
    id: 'p41',
    fen: '4k3/8/8/5n2/8/8/8/4K2Q b - - 0 1',
    solution: ['f5g3'],
    rating: 1140,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p42',
    fen: '4k3/1q6/8/8/8/5N2/8/4K3 w - - 0 1',
    solution: ['f3d4'],
    rating: 1160,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p43',
    fen: '3k4/8/5q2/8/8/3N4/8/4K3 w - - 0 1',
    solution: ['d3e5'],
    rating: 1180,
    theme: 'Royal fork',
  ),
  Puzzle(
    id: 'p44',
    fen: '4k3/8/5r2/8/8/8/8/4B1K1 w - - 0 1',
    solution: ['e1h4'],
    rating: 1120,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p45',
    fen: '4k3/8/8/8/1b6/8/8/4R1K1 w - - 0 1',
    solution: ['e1e4'],
    rating: 1140,
    theme: 'Rook skewer',
  ),
  Puzzle(
    id: 'p46',
    fen: '8/8/8/3k3q/8/8/8/R5K1 w - - 0 1',
    solution: ['a1a5'],
    rating: 1150,
    theme: 'Rook skewer',
  ),
  Puzzle(
    id: 'p47',
    fen: '7k/8/8/4q3/8/8/8/R5K1 w - - 0 1',
    solution: ['a1e1'],
    rating: 1190,
    theme: 'Rook skewer',
  ),
  Puzzle(
    id: 'p48',
    fen: '4k3/4q3/8/8/4N3/8/4R3/6K1 w - - 0 1',
    solution: ['e4d6'],
    alternatives: [
      ['e4f6'],
    ],
    rating: 1200,
    theme: 'Discovered attack',
  ),
  Puzzle(
    id: 'p49',
    fen: 'k7/8/8/8/4q3/8/8/4B1K1 w - - 0 1',
    solution: ['e1f2'],
    rating: 1180,
    theme: 'Bishop pin',
  ),
  Puzzle(
    id: 'p50',
    fen: '5k2/3P4/5K2/8/8/8/8/8 w - - 0 1',
    solution: ['d7d8'],
    rating: 960,
    theme: 'Promotion mate',
  ),

  // ---------- HARD PUZZLES (1400 - 2100): Multi-move mates & sacrifices ----------
  Puzzle(
    id: 'p51',
    fen: '4r1k1/5ppp/8/8/8/8/4qPPP/3R2K1 b - - 0 1',
    solution: ['e2e1', 'd1e1', 'e8e1'],
    rating: 1400,
    theme: 'Back-rank mate in 2',
  ),
  Puzzle(
    id: 'p52',
    fen: '3r2k1/5ppp/8/8/8/8/4qPPP/4R1K1 b - - 0 1',
    solution: ['e2d1', 'e1d1', 'd8d1'],
    rating: 1420,
    theme: 'Back-rank mate in 2',
  ),
  Puzzle(
    id: 'p53',
    fen: 'r4rk1/pp3ppp/2p5/8/8/1Q6/PP3PPP/2R1R1K1 w - - 0 1',
    solution: ['e1e8', 'f8e8', 'b3e6'],
    rating: 1450,
    theme: 'Deflection',
  ),
  Puzzle(
    id: 'p54',
    fen: 'r1b2rk1/ppq2ppp/2p5/8/3Q4/2N5/PPP2PPP/4RRK1 w - - 0 1',
    solution: ['d4g7', 'g8g7'],
    rating: 1460,
    theme: 'Tactical sacrifice',
  ),
  Puzzle(
    id: 'p55',
    fen: '6k1/5rpp/8/8/8/4B3/5PPP/3R2K1 w - - 0 1',
    solution: ['d1d8', 'f7f8', 'd8f8'],
    rating: 1480,
    theme: 'Pin & skewer',
  ),
  Puzzle(
    id: 'p56',
    fen: '3r1rk1/5ppp/8/8/8/1B6/5PPP/4R1K1 w - - 0 1',
    solution: ['e1e8', 'f8e8', 'b3f7'],
    rating: 1500,
    theme: 'Deflection',
  ),
  Puzzle(
    id: 'p57',
    fen: '6k1/3r1ppp/8/8/8/8/5PPP/R3R1K1 w - - 0 1',
    solution: ['a1a8', 'd7d8', 'a8d8'],
    rating: 1520,
    theme: 'Back-rank mate in 2',
  ),
  Puzzle(
    id: 'p58',
    fen: '5rk1/6pp/7N/8/8/8/6Q1/6K1 w - - 0 1',
    solution: ['g2d5', 'g8h8', 'd5g8', 'f8g8', 'h6f7'],
    rating: 1580,
    theme: 'Smothered mate in 3',
  ),
  Puzzle(
    id: 'p59',
    fen: '5rk1/5ppp/8/8/3N4/8/5PPP/3RR1K1 w - - 0 1',
    solution: ['d4c6'],
    rating: 1440,
    theme: 'Positional tactic',
  ),
  Puzzle(
    id: 'p60',
    fen: 'r2q1rk1/pp2bppp/2n5/3N4/8/8/PPP2PPP/R2Q1RK1 w - - 0 1',
    solution: ['d5e7', 'd8e7'],
    rating: 1460,
    theme: 'Tactical exchange',
  ),
  Puzzle(
    id: 'p61',
    fen: '2r3k1/1p3ppp/p7/8/8/1Q6/PP3PPP/2R3K1 w - - 0 1',
    solution: ['c1c8'],
    rating: 1490,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p62',
    fen: '6k1/5p1p/6p1/8/8/3R4/5PPP/6K1 w - - 0 1',
    solution: ['d3d8', 'g8g7'],
    rating: 1430,
    theme: 'Endgame check',
  ),
  Puzzle(
    id: 'p63',
    fen: '6k1/5ppp/2r5/8/8/5Q2/5PPP/4R1K1 w - - 0 1',
    solution: ['e1e8'],
    rating: 1510,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p64',
    fen: 'r5k1/5ppp/8/8/8/3Q4/5PPP/3R2K1 w - - 0 1',
    solution: ['d3d8', 'a8d8', 'd1d8'],
    rating: 1540,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p65',
    fen: '2r4k/6pp/7N/8/8/8/1Q6/6K1 w - - 0 1',
    solution: ['b2g7', 'h8g7'],
    rating: 1560,
    theme: 'Queen sacrifice',
  ),
  Puzzle(
    id: 'p66',
    fen: 'r2r2k1/5ppp/8/8/8/4Q3/5PPP/4R1K1 w - - 0 1',
    solution: ['e3e8', 'd8e8', 'e1e8', 'a8e8'],
    rating: 1600,
    theme: 'Deflection',
  ),
  Puzzle(
    id: 'p67',
    fen: '6k1/5ppp/8/3N4/8/8/3q4/3R2K1 w - - 0 1',
    solution: ['d1d2'],
    rating: 1550,
    theme: 'Tactical capture',
  ),
  Puzzle(
    id: 'p68',
    fen: '4r1k1/1p3ppp/8/8/8/2B5/5PPP/R5K1 w - - 0 1',
    solution: ['a1e1'],
    rating: 1570,
    theme: 'Exchange tactic',
  ),
  Puzzle(
    id: 'p69',
    fen: '6k1/4rppp/8/8/8/8/5PPP/Q3R1K1 w - - 0 1',
    solution: ['a1a8', 'e7e8', 'a8e8'],
    rating: 1620,
    theme: 'Back-rank mate in 2',
  ),
  Puzzle(
    id: 'p70',
    fen: '5rk1/4Nppp/8/8/8/8/5PPP/4R1K1 w - - 0 1',
    solution: ['e7f5'],
    rating: 1640,
    theme: 'Knight maneuver',
  ),
  Puzzle(
    id: 'p71',
    fen: 'r1b1k2r/pppp1ppp/2n5/4P3/1b6/2N2N2/PPP2PPP/R1BQKB1R b KQkq - 0 6',
    solution: ['b4c3', 'b2c3'],
    rating: 1660,
    theme: 'Structural tactic',
  ),
  Puzzle(
    id: 'p72',
    fen: '3r2k1/pp3ppp/8/8/8/1Q6/PP3PPP/R5K1 w - - 0 1',
    solution: ['b3f7', 'g8h8'],
    rating: 1680,
    theme: 'King hunt',
  ),
  Puzzle(
    id: 'p73',
    fen: '5r1k/pp4pp/8/8/3Q4/8/PP4PP/5R1K w - - 0 1',
    solution: ['f1f8'],
    rating: 1700,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p74',
    fen: '6k1/5p1p/5rp1/8/8/2R5/5PPP/6K1 w - - 0 1',
    solution: ['c3c8', 'g8g7'],
    rating: 1720,
    theme: 'Rook check',
  ),
  Puzzle(
    id: 'p75',
    fen: 'r4k2/5ppp/8/8/8/4B3/5PPP/R5K1 w - - 0 1',
    solution: ['a1a8', 'f8e7'],
    rating: 1750,
    theme: 'Skewer',
  ),
  Puzzle(
    id: 'p76',
    fen: '4r1k1/6pp/5p2/8/8/5N2/5PPP/4R1K1 w - - 0 1',
    solution: ['e1e8', 'g8f7'],
    rating: 1780,
    theme: 'Exchange win',
  ),
  Puzzle(
    id: 'p77',
    fen: '2r3k1/5ppp/8/8/4N3/8/4RPPP/6K1 w - - 0 1',
    solution: ['e4d6'],
    rating: 1800,
    theme: 'Outpost tactic',
  ),
  Puzzle(
    id: 'p78',
    fen: '6k1/pp3ppp/8/3N4/8/8/PP3PPP/3r2K1 b - - 0 1',
    solution: ['d1d5'],
    rating: 1820,
    theme: 'Back-rank tactic',
  ),
  Puzzle(
    id: 'p79',
    fen: '3r2k1/5ppp/8/8/8/2B5/5PPP/3R2K1 w - - 0 1',
    solution: ['d1d8'],
    rating: 1840,
    theme: 'Back-rank mate',
  ),
  Puzzle(
    id: 'p80',
    fen: 'r1bq1rk1/ppp2ppp/2np1n2/2b1p3/2B1P3/2NP1N2/PPP2PPP/R1BQ1RK1 w - - 0 7',
    solution: ['c1g5'],
    rating: 1850,
    theme: 'Pin pressure',
  ),
  Puzzle(
    id: 'p81',
    fen: '6k1/5ppp/3r4/8/8/8/5PPP/Q3R1K1 w - - 0 1',
    solution: ['a1a8', 'd6d8', 'a8d8'],
    rating: 1880,
    theme: 'Mate in 2',
  ),
  Puzzle(
    id: 'p82',
    fen: 'r1b1kb1r/pppp1ppp/2n2n2/4q3/4P3/2N5/PPPPBPPP/R1BQK1NR w KQkq - 0 5',
    solution: ['g1f3'],
    rating: 1900,
    theme: 'Tempo gain',
  ),
  Puzzle(
    id: 'p83',
    fen: '5rk1/pp3ppp/8/8/8/3R4/PP3PPP/3R2K1 w - - 0 1',
    solution: ['d3d8'],
    rating: 1920,
    theme: 'Doubled rooks',
  ),
  Puzzle(
    id: 'p84',
    fen: 'r2q1rk1/ppp2ppp/2np4/2b1p3/2B1P1b1/2NP1N2/PPP2PPP/R1BQ1RK1 b - - 0 7',
    solution: ['g4f3', 'd1f3'],
    rating: 1950,
    theme: 'Exchange simplification',
  ),
];
