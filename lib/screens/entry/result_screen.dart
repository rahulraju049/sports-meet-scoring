import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/result.dart';
import '../../models/event.dart';
import '../../models/house.dart';
import '../../models/score_rule.dart';
import '../../theme/app_theme.dart';
import '../../widgets/delete_confirm_dialog.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FadeInUp(
        child: FloatingActionButton.extended(
          onPressed: () => _showAddResultDialog(context),
          label: const Text('Add Result'),
          icon: const Icon(Icons.add),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeInDown(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Match Results', style: AppTheme.titleLarge),
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search event, name, or chest #',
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
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      ),
                      onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: appState.results.isEmpty 
              ? Center(child: Text("No results entered yet.", style: AppTheme.bodyLarge))
              : _buildSearchResults(context, appState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context, AppState appState) {
    if (_searchQuery.isEmpty) {
      return _buildGroupedResults(context, appState, appState.results);
    }

    // Filter results
    final filteredResults = appState.results.where((r) {
      final event = appState.events.firstWhere((e) => e.id == r.eventId, orElse: () => Event(name: '', gender: Gender.mixed, scoreRuleId: ''));
      final house = appState.houses.firstWhere((h) => h.id == r.houseId, orElse: () => House(name: ''));
      
      return event.name.toLowerCase().contains(_searchQuery) ||
             r.studentName.toLowerCase().contains(_searchQuery) ||
             r.chestNumber.toLowerCase().contains(_searchQuery) ||
             house.name.toLowerCase().contains(_searchQuery);
    }).toList();

    if (filteredResults.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Theme.of(context).hintColor),
            const SizedBox(height: 16),
            Text('No match found for "$_searchQuery"', style: AppTheme.bodyLarge),
          ],
        ),
      );
    }

    // If searching specifically for a chest number that exists, we might want to show it differently
    // but building grouped results usually works well.
    return _buildGroupedResults(context, appState, filteredResults);
  }

  Widget _buildGroupedResults(BuildContext context, AppState appState, List<Result> resultsToDisplay) {
    final grouped = <String, List<Result>>{};
    for (var r in resultsToDisplay) {
      grouped.putIfAbsent(r.eventId, () => []).add(r);
    }

    final sortedEventIds = grouped.keys.toList();
    
    return ListView.builder(
      itemCount: sortedEventIds.length,
      itemBuilder: (context, index) {
        final eventId = sortedEventIds[index];
        final eventResults = grouped[eventId]!..sort((a,b) => a.rank.compareTo(b.rank));
        final event = appState.events.firstWhere((e) => e.id == eventId, orElse: () => Event(name: 'Unknown', gender: Gender.mixed, scoreRuleId: ''));
        
        return FadeInUp(
          delay: Duration(milliseconds: 50 * index),
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: AppTheme.glassDecoration(context),
            clipBehavior: Clip.antiAlias,
            child: ExpansionTile(
              initiallyExpanded: _searchQuery.isNotEmpty,
              key: Key('${eventId}_${_searchQuery.isNotEmpty}'), // Force rebuild/expansion state change
              backgroundColor: Colors.transparent,
              collapsedBackgroundColor: Colors.transparent,
              leading: Icon(_getGenderIcon(event.gender), color: Theme.of(context).primaryColor),
              title: Text(
                '${event.name} (${event.gender.name.toUpperCase()})',
                style: AppTheme.titleMedium.copyWith(
                  color: Theme.of(context).primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${eventResults.length}',
                      style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Icon(Icons.expand_more),
                ],
              ),
              children: eventResults.map((result) {
                final house = appState.houses.firstWhere((h) => h.id == result.houseId, orElse: () => House(name: 'Unknown House'));
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: _getRankColor(result.rank),
                    foregroundColor: Colors.white,
                    child: Text('${result.rank}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                  title: Text(result.studentName, style: const TextStyle(fontWeight: FontWeight.w500)),
                  subtitle: Text('#${result.chestNumber} — ${house.name}'),
                  onTap: () => _showResultDetail(context, appState, result),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20, color: Colors.redAccent),
                    onPressed: () {
                      DeleteConfirmDialog.show(
                        context,
                        title: 'Delete Result',
                        content: 'Are you sure you want to delete this result for ${result.studentName}?',
                        onConfirm: () => appState.deleteResult(result.id),
                      );
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  IconData _getGenderIcon(Gender gender) {
    switch (gender) {
      case Gender.male: return Icons.male;
      case Gender.female: return Icons.female;
      case Gender.mixed: return Icons.people;
    }
  }

  Color _getRankColor(int rank) {
    switch (rank) {
      case 1: return Colors.amber;
      case 2: return Colors.grey;
      case 3: return Colors.brown;
      default: return Colors.blueGrey;
    }
  }

  void _showResultDetail(BuildContext context, AppState appState, Result result) {
    // Show all results for this chest number
    final studentResults = appState.results.where(
      (r) => r.chestNumber.trim().toLowerCase() == result.chestNumber.trim().toLowerCase()
    ).toList()..sort((a,b) {
      final eventA = appState.events.firstWhere((e) => e.id == a.eventId, orElse: () => Event(name: 'Unknown', gender: Gender.mixed, scoreRuleId: ''));
      final eventB = appState.events.firstWhere((e) => e.id == b.eventId, orElse: () => Event(name: 'Unknown', gender: Gender.mixed, scoreRuleId: ''));
      return eventA.name.compareTo(eventB.name);
    });

    final house = appState.houses.firstWhere((h) => h.id == result.houseId, orElse: () => House(name: 'Unknown'));

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Column(
          children: [
            const Icon(Icons.person, size: 48, color: Colors.blueAccent),
            const SizedBox(height: 8),
            Text(result.studentName, style: AppTheme.titleLarge),
            Text('Chest #${result.chestNumber} — ${house.name}', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Performance History', style: AppTheme.titleMedium),
              const Divider(),
              const SizedBox(height: 8),
              if (studentResults.isEmpty)
                const Center(child: Text('No performance data found'))
              else
                ...studentResults.map((r) {
                  final event = appState.events.firstWhere((e) => e.id == r.eventId, orElse: () => Event(name: 'Unknown', gender: Gender.mixed, scoreRuleId: ''));
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 12,
                      backgroundColor: _getRankColor(r.rank),
                      foregroundColor: Colors.white,
                      child: Text('${r.rank}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                    title: Text(event.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                    subtitle: Text('${event.gender.name.toUpperCase()} — ${house.name}', style: TextStyle(fontSize: 11, color: Theme.of(context).hintColor)),
                    trailing: Text('Rank #${r.rank}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                  );
                }),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddResultDialog(BuildContext context) {
    final appState = context.read<AppState>();
    
    if (appState.events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No events found!')));
      return;
    }
    if (appState.houses.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No houses found!')));
      return;
    }

    String? selectedEventId = appState.events.first.id;
    String? selectedHouseId = appState.houses.first.id;
    int selectedRank = 1;

    final nameController = TextEditingController();
    final chestController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        Gender? filterGender; // null means all
        return StatefulBuilder(builder: (context, setState) {
          // Filter events based on selection
          final filteredEvents = appState.events.where((e) {
            if (filterGender == null) return true;
            return e.gender == filterGender;
          }).toList();

          // Reset selected event if it's not in the filtered list
          if (selectedEventId != null && !filteredEvents.any((e) => e.id == selectedEventId)) {
             if (filteredEvents.isNotEmpty) {
               selectedEventId = filteredEvents.first.id;
             } else {
               selectedEventId = null;
             }
          } else if (selectedEventId == null && filteredEvents.isNotEmpty) {
            selectedEventId = filteredEvents.first.id;
          }

          // Get ranks dynamically based on selected event
          List<int> ranks = [];
          if (selectedEventId != null) {
             final event = appState.events.firstWhere((e) => e.id == selectedEventId, orElse: () => Event(name: 'Unknown', gender: Gender.mixed, scoreRuleId: ''));
             final rule = appState.scoreRules.firstWhere((r) => r.id == event.scoreRuleId, orElse: () => ScoreRule(name: 'Default', pointsByRank: {1: 10, 2: 7, 3: 5}));
             ranks = rule.pointsByRank.keys.toList()..sort();
          }
          if (!ranks.contains(selectedRank) && ranks.isNotEmpty) {
            selectedRank = ranks.first;
          }

          return AlertDialog(
            backgroundColor: Theme.of(context).colorScheme.surface.withOpacity(0.95),
            title: const Text('Add Result'),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Gender Filter
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: FilterChip(
                              label: const Text('All'),
                              selected: filterGender == null,
                              onSelected: (val) => setState(() => filterGender = null),
                            ),
                          ),
                          ...Gender.values.map((g) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: FilterChip(
                                label: Text(g.name.toUpperCase()),
                                selected: filterGender == g,
                                onSelected: (val) => setState(() => filterGender = val ? g : null),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedEventId,
                      decoration: const InputDecoration(labelText: 'Event', border: OutlineInputBorder()),
                      items: filteredEvents.map((e) {
                         return DropdownMenuItem(value: e.id, child: Text('${e.name} (${e.gender.name})', overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: (val) {
                        setState(() {
                           selectedEventId = val;
                        });
                      },
                      isExpanded: true,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            value: selectedRank,
                            decoration: const InputDecoration(labelText: 'Rank', border: OutlineInputBorder()),
                            items: ranks.map((r) {
                              return DropdownMenuItem(value: r, child: Text('#$r'));
                            }).toList(),
                            onChanged: (val) => setState(() => selectedRank = val!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: selectedHouseId,
                            decoration: const InputDecoration(labelText: 'House', border: OutlineInputBorder()),
                            items: appState.houses.map((h) {
                              return DropdownMenuItem(value: h.id, child: Text(h.name, overflow: TextOverflow.ellipsis));
                            }).toList(),
                            onChanged: (val) => setState(() => selectedHouseId = val),
                            isExpanded: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Student Name', border: OutlineInputBorder())),
                    const SizedBox(height: 16),
                    TextField(controller: chestController, decoration: const InputDecoration(labelText: 'Chest No.', border: OutlineInputBorder())),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (selectedEventId != null && selectedHouseId != null && nameController.text.isNotEmpty) {
                    final newResult = Result(
                      eventId: selectedEventId!,
                      rank: selectedRank,
                      houseId: selectedHouseId!,
                      studentName: nameController.text,
                      chestNumber: chestController.text,
                    );

                    final warnings = appState.checkResultConflict(newResult);

                    if (warnings.isNotEmpty) {
                      final proceed = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Row(
                            children: const [
                              Icon(Icons.warning_amber_rounded, color: Colors.orange),
                              SizedBox(width: 8),
                              Text('Validation Warning'),
                            ],
                          ),
                          content: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('The following issues were found:'),
                              const SizedBox(height: 12),
                              ...warnings.map((w) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $w', style: const TextStyle(fontWeight: FontWeight.w500)),
                              )),
                              const SizedBox(height: 12),
                              const Text('Do you still want to save this result?'),
                            ],
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: FilledButton.styleFrom(backgroundColor: Colors.orange),
                              child: const Text('Save Anyway'),
                            ),
                          ],
                        ),
                      );

                      if (proceed != true) return;
                    }

                    appState.addResult(newResult);
                    Navigator.pop(context);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );
  }
}
