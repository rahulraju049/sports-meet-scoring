// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'score_rule.dart';

// **************************************************************************
// TypeAdapterGenerator
// **************************************************************************

class ScoreRuleAdapter extends TypeAdapter<ScoreRule> {
  @override
  final int typeId = 1;

  @override
  ScoreRule read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return ScoreRule(
      id: fields[0] as String?,
      name: fields[1] as String,
      pointsByRank: (fields[2] as Map).cast<int, int>(),
    );
  }

  @override
  void write(BinaryWriter writer, ScoreRule obj) {
    writer
      ..writeByte(3)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.name)
      ..writeByte(2)
      ..write(obj.pointsByRank);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScoreRuleAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
