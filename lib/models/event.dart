import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'event.g.dart';

@HiveType(typeId: 4)
enum Gender {
  @HiveField(0)
  male,
  @HiveField(1)
  female,
  @HiveField(2)
  mixed,
}

@HiveType(typeId: 2)
class Event extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  Gender gender;

  @HiveField(3)
  String scoreRuleId;

  @HiveField(4)
  bool isRelay;

  Event({
    String? id,
    required this.name,
    required this.gender,
    required this.scoreRuleId,
    this.isRelay = false,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'gender': gender.name,
    'scoreRuleId': scoreRuleId,
    'isRelay': isRelay,
  };

  factory Event.fromJson(Map<String, dynamic> json) => Event(
    id: json['id'],
    name: json['name'],
    gender: Gender.values.byName(json['gender']),
    scoreRuleId: json['scoreRuleId'],
    isRelay: json['isRelay'] ?? false,
  );
}
