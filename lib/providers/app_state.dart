import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:uuid/uuid.dart';
import '../services/firebase_service.dart';
import 'package:excel/excel.dart' as xl hide Border;
import '../models/house.dart';
import '../models/event.dart';
import '../models/score_rule.dart';
import '../models/result.dart';
import '../services/storage_service.dart';

class AppState extends ChangeNotifier {
  late Box<House> _houseBox;
  late Box<Event> _eventBox;
  late Box<ScoreRule> _scoreRuleBox;
  late Box<Result> _resultBox;
  late Box _settingsBox;

  bool _isLoggedIn = false;
  bool get isLoggedIn => _isLoggedIn;

  bool? _isApproved; // Null means loading, false means pending, true means approved
  bool? get isApproved => _isApproved;

  bool get isAdmin => _authService.currentUser?.email == 'rahul.mr@saintgits.org';

  final _authService = FirebaseService();
  StreamSubscription<Map<String, dynamic>?>? _userSubscription;

  bool _initialized = false;
  bool get initialized => _initialized;

  // --- Initialization ---

  Future<void> init() async {
    _houseBox = Hive.box<House>(StorageService.houseBoxName);
    _eventBox = Hive.box<Event>(StorageService.eventBoxName);
    _scoreRuleBox = Hive.box<ScoreRule>(StorageService.scoreRuleBoxName);
    _resultBox = Hive.box<Result>(StorageService.resultBoxName);
    _settingsBox = Hive.box(StorageService.settingsBoxName);
    
    // Initialize Firebase Service (handles platform check)
    await _authService.init();

    // Listen to Auth changes
    _authService.authStateChanges.listen((AppUser? user) {
      _isLoggedIn = user != null;
      _userSubscription?.cancel();
      
      if (user != null) {
        // Listen to user document
        _userSubscription = _authService.userDocStream(user.uid).listen((data) async {
          if (data != null) {
            final approved = data['isApproved'] as bool? ?? false;
            if (approved && _isApproved != true) {
              await _downloadFromCloud();
            }
            _isApproved = approved;
          } else {
            _isApproved = false;
          }
          notifyListeners();
        });
      } else {
        _isApproved = null;
        notifyListeners();
      }
    });
    
    _initialized = true;
    notifyListeners();
  }

  // --- Getters ---

  List<House> get houses => _houseBox.values.toList();
  List<Event> get events => _eventBox.values.toList();
  List<ScoreRule> get scoreRules => _scoreRuleBox.values.toList();
  List<Result> get results => _resultBox.values.toList();

  // --- CRUD Operations ---

  // House
  Future<void> addHouse(String name) async {
    final house = House(name: name);
    await _houseBox.put(house.id, house);
    await _syncToCloud('houses', house.id, {'id': house.id, 'name': house.name});
    notifyListeners();
  }
  
  Future<void> deleteHouse(String id) async {
    await _houseBox.delete(id);
    await _syncToCloud('houses', id, null);
    // Cleanup results for this house
    final resultsToDelete = results.where((r) => r.houseId == id).toList();
    for (var r in resultsToDelete) {
      await deleteResult(r.id);
    }
    notifyListeners();
  }

  Future<void> updateHouse(String id, String newName) async {
    final house = _houseBox.get(id);
    if (house != null) {
      house.name = newName;
      await house.save();
      await _syncToCloud('houses', id, {'id': id, 'name': newName});
      notifyListeners();
    }
  }

  // Event
  Future<void> addEvent(Event event) async {
    await _eventBox.put(event.id, event);
    await _syncToCloud('events', event.id, event.toJson());
    notifyListeners();
  }

  Future<void> deleteEvent(String id) async {
    await _eventBox.delete(id);
    await _syncToCloud('events', id, null);
    // Cleanup results for this event
    final resultsToDelete = results.where((r) => r.eventId == id).toList();
    for (var r in resultsToDelete) {
      await deleteResult(r.id);
    }
    notifyListeners();
  }

  Future<void> updateEvent(Event event) async {
    await _eventBox.put(event.id, event);
    await _syncToCloud('events', event.id, event.toJson());
    notifyListeners();
  }

  // ScoreRule
  Future<void> addScoreRule(String name, Map<int, int> pointsByRank) async {
    final rule = ScoreRule(name: name, pointsByRank: pointsByRank);
    await _scoreRuleBox.put(rule.id, rule);
    await _syncToCloud('score_rules', rule.id, rule.toJson());
    notifyListeners();
  }

  Future<void> deleteScoreRule(String id) async {
    await _scoreRuleBox.delete(id);
    await _syncToCloud('score_rules', id, null);
    notifyListeners();
  }

  Future<void> updateScoreRule(String id, String name, Map<int, int> pointsByRank) async {
    final rule = _scoreRuleBox.get(id);
    if (rule != null) {
      rule.name = name;
      rule.pointsByRank = pointsByRank;
      await rule.save();
      await _syncToCloud('score_rules', id, rule.toJson());
      notifyListeners();
    }
  }

  // Result
  Future<void> addResult(Result result) async {
    await _resultBox.put(result.id, result);
    await _syncToCloud('results', result.id, result.toJson());
    notifyListeners();
  }

  Future<void> deleteResult(String id) async {
    await _resultBox.delete(id);
    await _syncToCloud('results', id, null);
    notifyListeners();
  }

  Future<void> updateResult(Result result) async {
    await _resultBox.put(result.id, result);
    await _syncToCloud('results', result.id, result.toJson());
    notifyListeners();
  }

  // --- Auth Operations ---

  Future<String?> login(String email, String password) async {
    return await _authService.login(email, password);
  }

  Future<String?> signUp(String email, String password) async {
    return await _authService.signUp(email, password);
  }

  Future<void> logout() async {
    _userSubscription?.cancel();
    await _authService.logout();
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }

  // Admin Methods
  Stream<List<Map<String, dynamic>>> getUsersStream() {
    return _authService.getAllUsersStream();
  }

  Future<void> toggleUserApproval(String uid, bool status) async {
    await _authService.updateUserApproval(uid, status);
  }

  // Helper for Cloud Sync
  Future<void> _syncToCloud(String collection, String id, Map<String, dynamic>? data) async {
    try {
      final user = await _authService.currentUser;
      if (user == null) return;

      await _authService.syncDoc(user.uid, collection, id, data);
    } catch (e) {
      debugPrint('Cloud sync failed: $e');
    }
  }

  Future<void> _downloadFromCloud() async {
    try {
      final user = await _authService.currentUser;
      if (user == null) return;

      // 1. Sync Houses
      final houses = await _authService.getCollection(user.uid, 'houses');
      for (var data in houses) {
        await _houseBox.put(data['id'], House.fromJson(data));
      }

      // 2. Sync ScoreRules
      final rules = await _authService.getCollection(user.uid, 'score_rules');
      for (var data in rules) {
        await _scoreRuleBox.put(data['id'], ScoreRule.fromJson(data));
      }

      // 3. Sync Events
      final events = await _authService.getCollection(user.uid, 'events');
      for (var data in events) {
        await _eventBox.put(data['id'], Event.fromJson(data));
      }

      // 4. Sync Results
      final results = await _authService.getCollection(user.uid, 'results');
      for (var data in results) {
        await _resultBox.put(data['id'], Result.fromJson(data));
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Cloud download failed: $e');
    }
  }

  // --- Logic & Calculations ---

  List<String> checkResultConflict(Result newResult) {
    final warnings = <String>[];
    final event = _eventBox.get(newResult.eventId);
    if (event == null) return warnings;

    // 1. Duplicate prize/rank for the same event
    final existingSameRank = results.where((r) => r.eventId == newResult.eventId && r.rank == newResult.rank);
    if (existingSameRank.isNotEmpty) {
      warnings.add('Rank #${newResult.rank} is already assigned for this event.');
    }

    // 2. Chest number consistency checks
    final chest = newResult.chestNumber.trim().toLowerCase();
    if (chest.isNotEmpty) {
      final chestResults = results.where((r) => r.chestNumber.trim().toLowerCase() == chest);
      
      if (chestResults.isNotEmpty) {
        // Person check
        final differentName = chestResults.firstWhere(
          (r) => r.studentName.trim().toLowerCase() != newResult.studentName.trim().toLowerCase(),
          orElse: () => chestResults.first,
        );
        if (differentName.studentName.trim().toLowerCase() != newResult.studentName.trim().toLowerCase()) {
          warnings.add('Chest No. $chest is already assigned to "${differentName.studentName}".');
        }

        // House check
        final differentHouse = chestResults.firstWhere(
          (r) => r.houseId != newResult.houseId,
          orElse: () => chestResults.first,
        );
        if (differentHouse.houseId != newResult.houseId) {
          final house = _houseBox.get(differentHouse.houseId);
          warnings.add('Chest No. $chest is already assigned to ${house?.name ?? "a different house"}.');
        }

        // Gender check
        for (var r in chestResults) {
          final existingEvent = _eventBox.get(r.eventId);
          if (existingEvent != null && existingEvent.gender != event.gender && event.gender != Gender.mixed && existingEvent.gender != Gender.mixed) {
            warnings.add('Chest No. $chest was previously used in a ${existingEvent.gender.name} event, but this is a ${event.gender.name} event.');
            break;
          }
        }
      }
    }

    return warnings;
  }

  int getPoints(String scoreRuleId, int rank) {
    if (!_scoreRuleBox.containsKey(scoreRuleId)) return 0;
    final rule = _scoreRuleBox.get(scoreRuleId)!;
    return rule.pointsByRank[rank] ?? 0;
  }

  int getHouseScore(String houseId) {
    int total = 0;
    final houseResults = results.where((r) => r.houseId == houseId);
    
    final Map<String, List<int>> individualPointsMap = {}; // ChestNo -> List<Score>

    for (var r in houseResults) {
       final event = _eventBox.get(r.eventId);
       if (event != null) {
         int points = getPoints(event.scoreRuleId, r.rank);
         
         if (event.isRelay) {
           // Relay points add directly to house, no individual cap
           total += points;
         } else {
           // Individual events: group by chest number
           final chest = r.chestNumber.trim().toLowerCase();
           individualPointsMap.putIfAbsent(chest, () => []).add(points);
         }
       }
    }
    
    // Apply Special Penalty Rule: If > 3 events, EXCLUDE best (N-3).
    for (var pointsList in individualPointsMap.values) {
      pointsList.sort((a, b) => b.compareTo(a)); // Sort High to Low
      if (pointsList.length > 3) {
         // Discard best N-3, keep only the lowest 3
         int toSkip = pointsList.length - 3;
         int studentTotal = pointsList.skip(toSkip).fold(0, (sum, p) => sum + p);
         total += studentTotal;
      } else {
         // 3 or fewer: all count
         int studentTotal = pointsList.fold(0, (sum, p) => sum + p);
         total += studentTotal;
      }
    }

    return total;
  }

  // Helper for consistent name formatting
  // --- Data Export ---
  Future<List<int>?> exportDataToExcel() async {
    var excel = xl.Excel.createExcel();
    
    // 1. Houses Sheet
    xl.Sheet houseSheet = excel['Houses'];
    houseSheet.appendRow([xl.TextCellValue('ID'), xl.TextCellValue('Name')]);
    for (var h in houses) {
      houseSheet.appendRow([xl.TextCellValue(h.id), xl.TextCellValue(h.name)]);
    }

    // 2. Events Sheet
    xl.Sheet eventSheet = excel['Events'];
    eventSheet.appendRow([xl.TextCellValue('ID'), xl.TextCellValue('Name'), xl.TextCellValue('Gender'), xl.TextCellValue('isRelay'), xl.TextCellValue('RuleID')]);
    for (var e in events) {
      eventSheet.appendRow([xl.TextCellValue(e.id), xl.TextCellValue(e.name), xl.TextCellValue(e.gender.name), xl.TextCellValue(e.isRelay.toString()), xl.TextCellValue(e.scoreRuleId)]);
    }

    // 3. Results Sheet
    xl.Sheet resultSheet = excel['Results'];
    resultSheet.appendRow([xl.TextCellValue('ID'), xl.TextCellValue('Event'), xl.TextCellValue('Student'), xl.TextCellValue('ChestNo'), xl.TextCellValue('House'), xl.TextCellValue('Rank')]);
    for (var r in results) {
      final event = _eventBox.get(r.eventId)?.name ?? 'Unknown';
      final house = _houseBox.get(r.houseId)?.name ?? 'Unknown';
      resultSheet.appendRow([xl.TextCellValue(r.id), xl.TextCellValue(event), xl.TextCellValue(r.studentName), xl.TextCellValue(r.chestNumber), xl.TextCellValue(house), xl.IntCellValue(r.rank)]);
    }

    // 4. Standings Sheet
    xl.Sheet standingsSheet = excel['Standings'];
    standingsSheet.appendRow([xl.TextCellValue('House'), xl.TextCellValue('Points')]);
    for (var h in houses) {
       standingsSheet.appendRow([xl.TextCellValue(h.name), xl.IntCellValue(getHouseScore(h.id))]);
    }
    
    // 5. Champions
    xl.Sheet championsSheet = excel['Champions'];
    championsSheet.appendRow([xl.TextCellValue('Student (ChestNo)'), xl.TextCellValue('Score')]);
    final champs = getChampions();
    for (var c in champs) {
      championsSheet.appendRow([xl.TextCellValue(c.key), xl.IntCellValue(c.value)]);
    }

    excel.delete('Sheet1'); // Remove default sheet
    return excel.encode();
  }

  String _formatName(String name) {
    if (name.isEmpty) return name;
    return name[0].toUpperCase() + name.substring(1);
  }

  List<MapEntry<String, int>> getChampions({Gender? gender}) {
    // Map ChestNo -> { Name, PointsList, HouseId }
    final Map<String, String> chestToName = {};
    final Map<String, List<int>> chestToPoints = {};
    final Map<String, String> chestToHouseId = {};
    
    // Group by Chest Number
    for (var r in results) {
       final event = _eventBox.get(r.eventId);
       if (event == null) continue;
       if (gender != null && event.gender != gender) continue;

       // Only consider individual events for Individual Championship
       if (event.isRelay) continue;

       final chest = r.chestNumber.trim().toLowerCase();
       final points = getPoints(event.scoreRuleId, r.rank);
       
       chestToPoints.putIfAbsent(chest, () => []).add(points);
       chestToHouseId[chest] = r.houseId; 
       
       // Store name (prefer existing non-empty one)
       if (!chestToName.containsKey(chest) || chestToName[chest]!.length < r.studentName.length) {
          chestToName[chest] = r.studentName; 
       }
    }

    // Calculate Scores (Best 3)
    final qualifiedScores = <String, int>{};
    
    chestToPoints.forEach((chest, pointsList) {
       int total = 0;
       pointsList.sort((a, b) => b.compareTo(a)); // High to Low
       if (pointsList.length > 3) {
          // Penalty: Reject best N-3, count lowest 3
          int toSkip = pointsList.length - 3;
          total = pointsList.skip(toSkip).fold(0, (sum, p) => sum + p);
       } else {
          // Normal: Count all
          total = pointsList.fold(0, (sum, p) => sum + p);
       }
       
       final house = _houseBox.get(chestToHouseId[chest]);
       String displayName = "${_formatName(chestToName[chest] ?? 'Unknown')} ($chest) - ${house?.name ?? 'Unknown'}";
       qualifiedScores[displayName] = total;
    });

    final sorted = qualifiedScores.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted;
  }
}
