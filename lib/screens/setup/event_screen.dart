import 'package:animate_do/animate_do.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../models/event.dart';
import '../../models/score_rule.dart';
import '../../theme/app_theme.dart';
import '../../widgets/delete_confirm_dialog.dart';

class EventScreen extends StatefulWidget {
  const EventScreen({super.key});

  @override
  State<EventScreen> createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();

    final filteredEvents = appState.events.where((e) {
      if (_searchQuery.isEmpty) return true;
      return e.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FadeInUp(
        child: FloatingActionButton.extended(
          onPressed: () => _showAddEventDialog(context),
          label: const Text('Add Event'),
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
                  Text('Manage Events', style: AppTheme.titleLarge),
                  Row(
                    children: [
                      SizedBox(
                        width: 200,
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search events...',
                            prefixIcon: const Icon(Icons.search, size: 20),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            suffixIcon: _searchQuery.isNotEmpty 
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          ),
                          onChanged: (val) => setState(() => _searchQuery = val.trim()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.rule),
                        label: const Text('Rules'),
                        onPressed: () => _showRulesDialog(context),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Import'),
                        onPressed: () => _importEvents(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: filteredEvents.isEmpty 
              ? Center(child: Text(_searchQuery.isEmpty ? "No events yet." : "No matching events found.", style: AppTheme.bodyLarge))
              : ListView.builder(
                  itemCount: filteredEvents.length,
                  itemBuilder: (context, index) {
                    final event = filteredEvents[index];
                    final rule = appState.scoreRules.firstWhere(
                      (r) => r.id == event.scoreRuleId,
                      orElse: () => ScoreRule(name: 'Unknown', pointsByRank: {}),
                    );

                    return FadeInLeft(
                      delay: Duration(milliseconds: 50 * index), // Faster staggered
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: AppTheme.glassDecoration(context),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          leading: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getGenderIcon(event.gender), 
                              color: Theme.of(context).colorScheme.onPrimaryContainer
                            ),
                          ),
                          title: Text(event.name, style: AppTheme.titleMedium.copyWith(fontSize: 18)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  _Badge(label: event.gender.name.toUpperCase(), color: Colors.blueGrey),
                                  const SizedBox(width: 8),
                                  _Badge(label: rule.name, color: Colors.teal),
                                  if (event.isRelay) ...[
                                    const SizedBox(width: 8),
                                    const _Badge(label: 'RELAY', color: Colors.orange),
                                  ]
                                ],
                              )
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                            onPressed: () {
                              DeleteConfirmDialog.show(
                                context,
                                title: 'Delete Event',
                                content: 'Are you sure you want to delete the event "${event.name}"? All associated results will be lost.',
                                onConfirm: () => appState.deleteEvent(event.id),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getGenderIcon(Gender gender) {
    switch (gender) {
      case Gender.male: return Icons.male;
      case Gender.female: return Icons.female;
      case Gender.mixed: return Icons.people;
    }
  }

  void _showAddEventDialog(BuildContext context) {
    // Re-implement dialog with better styling if needed, keeping logic same
    // For brevity, using standard dialog but wrapped in robust logic
    final nameController = TextEditingController();
    Gender selectedGender = Gender.male;
    String? selectedRuleId;
    bool isRelay = false;
    final appState = context.read<AppState>();
    
    if (appState.scoreRules.isNotEmpty) {
      selectedRuleId = appState.scoreRules.first.id;
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setState) {
          return AlertDialog(
            title: const Text('Add Event'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Event Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Gender>(
                  value: selectedGender,
                  decoration: const InputDecoration(labelText: 'Gender', border: OutlineInputBorder()),
                  items: Gender.values.map((g) {
                    return DropdownMenuItem(value: g, child: Text(g.name));
                  }).toList(),
                  onChanged: (val) => setState(() => selectedGender = val!),
                ),
                const SizedBox(height: 16),
                if (appState.scoreRules.isEmpty)
                   const Text('Please create a Score Rule first!', style: TextStyle(color: Colors.red))
                else
                  DropdownButtonFormField<String>(
                    value: selectedRuleId,
                     decoration: const InputDecoration(labelText: 'Score Rule', border: OutlineInputBorder()),
                    items: appState.scoreRules.map((r) {
                      return DropdownMenuItem(value: r.id, child: Text(r.name));
                    }).toList(),
                    onChanged: (val) => setState(() => selectedRuleId = val),
                  ),
                SwitchListTile(
                  title: const Text('Is Relay Event?'),
                  value: isRelay,
                  onChanged: (val) => setState(() => isRelay = val),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
              FilledButton(
                onPressed: appState.scoreRules.isEmpty
                    ? null
                    : () {
                        if (nameController.text.isNotEmpty && selectedRuleId != null) {
                          appState.addEvent(Event(
                            name: nameController.text,
                            gender: selectedGender,
                            scoreRuleId: selectedRuleId!,
                            isRelay: isRelay,
                          ));
                          Navigator.pop(context);
                        }
                      },
                child: const Text('Add'),
              ),
            ],
          );
        });
      },
    );
  }

  Future<void> _importEvents(BuildContext context) async {
      // Keep existing logic
      final appState = context.read<AppState>();
      if (appState.scoreRules.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Create a Score Rule first!')));
        return;
      }
      final defaultRuleId = appState.scoreRules.first.id;

      try {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['xlsx'],
        );

        if (result != null) {
          var excel;
          if (result.files.single.bytes != null) {
            excel = Excel.decodeBytes(result.files.single.bytes!);
          } else {
             File file = File(result.files.single.path!);
             var bytes = file.readAsBytesSync();
             excel = Excel.decodeBytes(bytes);
          }
           int count = 0;
           for (var table in excel.tables.keys) {
             for (var row in excel.tables[table]!.rows) {
               if (row.isEmpty) continue;
               final nameVal = row[0]?.value;
               if (nameVal == null) continue;
               String name = nameVal.toString();
               if (name.toLowerCase() == 'event name' || name.toLowerCase() == 'name') continue;
               String genderStr = row.length > 1 ? row[1]?.value?.toString().toLowerCase() ?? 'male' : 'male';
               String relayStr = row.length > 2 ? row[2]?.value?.toString().toLowerCase() ?? 'no' : 'no';
               Gender gender = Gender.male;
               if (genderStr.contains('female') || genderStr.contains('women')) gender = Gender.female;
               else if (genderStr.contains('mix')) gender = Gender.mixed;
               bool isRelay = relayStr.contains('yes') || relayStr.contains('true');
               await appState.addEvent(Event(
                 name: name,
                 gender: gender,
                 scoreRuleId: defaultRuleId,
                 isRelay: isRelay,
               ));
               count++;
             }
           }
           if (context.mounted) {
             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Imported $count events.')));
           }
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
  }

  void _showRulesDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const RulesManagementDialog(),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}

// Keeping RulesManagementDialog as is but updating imports if needed (it's inside same file so mostly fine, maybe style tweaks)
class RulesManagementDialog extends StatelessWidget {
  const RulesManagementDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    return AlertDialog(
      title: const Text('Score Rules'),
      content: SizedBox(
        width: 400,
        height: 400,
        child: Column(
          children: [
            Expanded(
               child: appState.scoreRules.isEmpty 
               ? const Center(child: Text("No rules defined."))
               : ListView.builder(
                  itemCount: appState.scoreRules.length,
                  itemBuilder: (context, index) {
                    final rule = appState.scoreRules[index];
                    final pointsStr = rule.pointsByRank.entries.map((e) => '#${e.key}:${e.value}').join(', ');
                    return ListTile(
                      title: Text(rule.name),
                      subtitle: Text(pointsStr),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          DeleteConfirmDialog.show(
                            context,
                            title: 'Delete Score Rule',
                            content: 'Are you sure you want to delete the rule "${rule.name}"? This will affect all events using it.',
                            onConfirm: () => appState.deleteScoreRule(rule.id),
                          );
                        },
                      ),
                    );
                  },
                ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.add),
              onPressed: () => _showAddRuleDialog(context),
              label: const Text('Add New Rule'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
      ],
    );
  }

  void _showAddRuleDialog(BuildContext context) {
    final nameController = TextEditingController();
    final pointsController = TextEditingController(); 

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Score Rule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Rule Name', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            TextField(
              controller: pointsController, 
              decoration: const InputDecoration(
                labelText: 'Points (Rank:Points)', 
                hintText: '1:10, 2:7, 3:5',
                border: OutlineInputBorder()
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (nameController.text.isNotEmpty && pointsController.text.isNotEmpty) {
                try {
                  final pointsMap = <int, int>{};
                  final pairs = pointsController.text.split(',');
                  for (var pair in pairs) {
                    final parts = pair.trim().split(':');
                    if (parts.length == 2) {
                      pointsMap[int.parse(parts[0])] = int.parse(parts[1]);
                    }
                  }
                  context.read<AppState>().addScoreRule(
                    nameController.text,
                    pointsMap,
                  );
                  Navigator.pop(context);
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid Format')));
                }
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}
