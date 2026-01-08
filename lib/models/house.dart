import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'house.g.dart';

@HiveType(typeId: 0)
class House extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String name;

  House({
    String? id,
    required this.name,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
  };

  factory House.fromJson(Map<String, dynamic> json) => House(
    id: json['id'],
    name: json['name'],
  );
}
