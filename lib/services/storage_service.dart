import 'package:hive_flutter/hive_flutter.dart';
import '../models/house.dart';
import '../models/event.dart';
import '../models/score_rule.dart';
import '../models/result.dart';

class StorageService {
  static const String houseBoxName = 'houses';
  static const String eventBoxName = 'events';
  static const String scoreRuleBoxName = 'score_rules';
  static const String resultBoxName = 'results';
  static const String settingsBoxName = 'settings';

  Future<void> init() async {
    await Hive.initFlutter();

    Hive.registerAdapter(HouseAdapter());
    Hive.registerAdapter(EventAdapter()); // This also needs GenderAdapter if separate? No, generated in same file usually or separate adapter.
    Hive.registerAdapter(GenderAdapter());
    Hive.registerAdapter(ScoreRuleAdapter());
    Hive.registerAdapter(ResultAdapter());

    await Hive.openBox<House>(houseBoxName);
    await Hive.openBox<Event>(eventBoxName);
    await Hive.openBox<ScoreRule>(scoreRuleBoxName);
    await Hive.openBox<Result>(resultBoxName);
    await Hive.openBox(settingsBoxName);
  }
}
