import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/responsive/content_width.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/data/models/match_record.dart';
import 'package:sarzmate/features/history/match_detail_screen.dart';
import 'package:sarzmate/features/history/match_row.dart';

class AllMatchesScreen extends StatefulWidget {
  const AllMatchesScreen({super.key});

  @override
  State<AllMatchesScreen> createState() => _AllMatchesScreenState();
}

class _AllMatchesScreenState extends State<AllMatchesScreen> {
  int _filter = 0; // 0 All, 1 Won, 2 Lost, 3 Draw

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('All matches')),
      body: ContentWidth(
        maxWidth: 560,
        child: ValueListenableBuilder<List<MatchRecord>>(
          valueListenable: MatchHistoryStore.matches,
          builder: (context, all, _) {
            final shown = all.where((m) {
              switch (_filter) {
                case 1:
                  return m.result == MatchResult.won;
                case 2:
                  return m.result == MatchResult.lost;
                case 3:
                  return m.result == MatchResult.draw;
                default:
                  return true;
              }
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: SegmentedChoice(
                    options: const ['All', 'Won', 'Lost', 'Draw'],
                    selected: _filter,
                    onChanged: (i) => setState(() => _filter = i),
                  ),
                ),
                Expanded(
                  child: shown.isEmpty
                      ? Center(
                          child: Text('No games here yet', style: text.bodyMedium),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: shown.length,
                          itemBuilder: (context, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AppCard(
                              padding: EdgeInsets.zero,
                              child: MatchRow(
                                match: shown[i],
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        MatchDetailScreen(match: shown[i]),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
