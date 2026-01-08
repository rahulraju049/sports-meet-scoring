import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/event.dart';
import '../../theme/app_theme.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Custom styled TabBar
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
           backgroundColor: Colors.transparent,
           elevation: 0,
           title: Text('Leaderboard', style: AppTheme.titleLarge),
           bottom: PreferredSize(
             preferredSize: const Size.fromHeight(60),
             child: Container(
               margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
               padding: const EdgeInsets.all(4),
               decoration: BoxDecoration(
                 color: Theme.of(context).colorScheme.surface.withOpacity(0.5),
                 borderRadius: BorderRadius.circular(16),
               ),
               child: TabBar(
                 indicator: BoxDecoration(
                   color: Theme.of(context).colorScheme.primary,
                   borderRadius: BorderRadius.circular(12),
                 ),
                 labelColor: Theme.of(context).colorScheme.onPrimary,
                 unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
                 tabs: const [
                   Tab(text: 'House Points'),
                   Tab(text: 'Champions'),
                 ],
               ),
             ),
           ),
        ),
        body: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0, vertical: 16),
          child: TabBarView(
            children: [
              HousePointsView(),
              ChampionsView(),
            ],
          ),
        ),
      ),
    );
  }
}

class HousePointsView extends StatelessWidget {
  const HousePointsView({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    
    // Calculate scores
    final houseScores = <Map<String, dynamic>>[];
    for (var house in appState.houses) {
      houseScores.add({
        'name': house.name,
        'score': appState.getHouseScore(house.id),
      });
    }

    // Sort
    houseScores.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    if (houseScores.isEmpty) return const Center(child: Text("No houses data."));

    return ListView.builder(
      itemCount: houseScores.length,
      itemBuilder: (context, index) {
        final item = houseScores[index];
        return FadeInUp(
          delay: Duration(milliseconds: 100 * index),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: AppTheme.glassDecoration(context),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              leading: Container(
                width: 40, 
                height: 40,
                alignment: Alignment.center,
                 decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == 0 ? Colors.amber : (index == 1 ? Colors.grey : (index == 2 ? Colors.brown : Colors.blueGrey.withOpacity(0.5))),
                ),
                child: Text('#${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
              title: Text(item['name'], style: AppTheme.titleMedium),
              trailing: Text(
                '${item['score']} pts',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
              ),
            ),
          ),
        );
      },
    );
  }
}

class ChampionsView extends StatefulWidget {
  const ChampionsView({super.key});

  @override
  State<ChampionsView> createState() => _ChampionsViewState();
}

class _ChampionsViewState extends State<ChampionsView> {
  Gender? _selectedGender;
  String _searchQuery = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    var champions = appState.getChampions(gender: _selectedGender);

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      champions = champions.where((c) => c.key.toLowerCase().contains(query)).toList();
    }

    return Column(
      children: [
        FadeInDown(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search Name, Chest#, or House',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty 
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Theme.of(context).colorScheme.surface.withOpacity(0.5),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  ),
                ),
                const SizedBox(width: 12),
                SegmentedButton<Gender?>(
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStateProperty.all(const EdgeInsets.symmetric(horizontal: 12)),
                  ),
                  segments: const [
                    ButtonSegment(value: null, label: Text('All')),
                    ButtonSegment(value: Gender.male, label: Text('Men')),
                    ButtonSegment(value: Gender.female, label: Text('Women')),
                  ],
                  selected: {_selectedGender},
                  onSelectionChanged: (Set<Gender?> newSelection) {
                    setState(() {
                      _selectedGender = newSelection.first;
                    });
                  },
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: champions.isEmpty 
          ? const Center(child: Text("No data usually means no results entered."))
          : ListView.builder(
            itemCount: champions.length,
            itemBuilder: (context, index) {
              final item = champions[index];
              return FadeInLeft(
                delay: Duration(milliseconds: 50 * index),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: AppTheme.glassDecoration(context),
                  child: ListTile(
                     contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                     leading: CircleAvatar(
                        backgroundColor: index < 3 ? Colors.amber.withOpacity(0.8 - (index * 0.2)) : Colors.grey.withOpacity(0.5),
                        child: Text('${index + 1}'),
                     ),
                     title: Text(item.key, style: const TextStyle(fontWeight: FontWeight.w600)), // Name (Chest)
                     trailing: Text('${item.value} pts', style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary)),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
