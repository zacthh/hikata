import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_model_firebase.g.dart';

DateTime dateTimeFromJson(dynamic timestamp) =>
    (timestamp as Timestamp).toDate();
dynamic dateTimeToJson(DateTime date) => Timestamp.fromDate(date);

DateTime? dateTimeNullableFromJson(dynamic timestamp) => 
    timestamp == null ? null : (timestamp as Timestamp).toDate();
dynamic dateTimeNullableToJson(DateTime? date) => 
    date == null ? null : Timestamp.fromDate(date);

@JsonSerializable()
class UserModelFirebase {
  @JsonKey(defaultValue: '')
  final String uid;
  @JsonKey(defaultValue: '')
  final String name;
  @JsonKey(defaultValue: '')
  final String email;
  final String? photoUrl;
  @JsonKey(defaultValue: 0)
  final int totalScore;
  @JsonKey(defaultValue: 1)
  final int unlockedLevel;
  @JsonKey(fromJson: dateTimeFromJson, toJson: dateTimeToJson)
  final DateTime createdAt;
  @JsonKey(fromJson: dateTimeNullableFromJson, toJson: dateTimeNullableToJson)
  final DateTime? lastActive;

  UserModelFirebase({
    required this.uid,
    required this.name,
    required this.email,
    this.photoUrl,
    this.totalScore = 0,
    this.unlockedLevel = 1,
    required this.createdAt,
    this.lastActive,
  });

  factory UserModelFirebase.fromJson(Map<String, dynamic> json) =>
      _$UserModelFirebaseFromJson(json);

  factory UserModelFirebase.fromMap(Map<String, dynamic> map) =>
      UserModelFirebase.fromJson(map);

  Map<String, dynamic> toJson() => _$UserModelFirebaseToJson(this);

  Map<String, dynamic> toMap() => toJson();

  UserModelFirebase copyWith({
    String? uid,
    String? name,
    String? email,
    String? photoUrl,
    int? totalScore,
    int? unlockedLevel,
    DateTime? createdAt,
    DateTime? lastActive,
  }) {
    return UserModelFirebase(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      totalScore: totalScore ?? this.totalScore,
      unlockedLevel: unlockedLevel ?? this.unlockedLevel,
      createdAt: createdAt ?? this.createdAt,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}
