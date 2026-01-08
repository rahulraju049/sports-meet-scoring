import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

part 'result.g.dart';

@HiveType(typeId: 3)
class Result extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  String eventId;

  @HiveField(2)
  int rank; // 1, 2, 3...

  @HiveField(3)
  String studentName;

  @HiveField(4)
  String chestNumber;

  @HiveField(5)
  String houseId;

  Result({
    String? id,
    required this.eventId,
    required this.rank,
    required this.studentName,
    required this.chestNumber,
    required this.houseId,
  }) : id = id ?? const Uuid().v4();

  Map<String, dynamic> toJson() => {
    'id': id,
    'eventId': eventId,
    'rank': rank,
    'studentName': studentName,
    'chestNumber': chestNumber,
    'houseId': houseId,
  };

  factory Result.fromJson(Map<String, dynamic> json) => Result(
    id: json['id'],
    eventId: json['eventId'],
    rank: json['rank'],
    studentName: json['studentName'],
    chestNumber: json['chestNumber'],
    houseId: json['houseId'],
  );
}
