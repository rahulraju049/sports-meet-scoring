import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'score_rule.g.dart';

@HiveType(typeId: 1)
class ScoreRule extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  Map<int, int> pointsByRank; // Rank (1-based) -> Points

  ScoreRule({
    String? id,
    required this.name,
    required this.pointsByRank,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pointsByRank': pointsByRank.map((key, value) => MapEntry(key.toString(), value)),
  };

  factory ScoreRule.fromJson(Map<String, dynamic> json) => ScoreRule(
    id: json['id'],
    name: json['name'],
    pointsByRank: (json['pointsByRank'] as Map).map((key, value) => MapEntry(int.parse(key.toString()), value as int)),
  );
}
