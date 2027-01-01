// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_model_firebase.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserModelFirebase _$UserModelFirebaseFromJson(Map<String, dynamic> json) =>
    UserModelFirebase(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      photoUrl: json['photoUrl'] as String?,
      totalScore: (json['totalScore'] as num?)?.toInt() ?? 0,
      unlockedLevel: (json['unlockedLevel'] as num?)?.toInt() ?? 1,
      createdAt: dateTimeFromJson(json['createdAt']),
      lastActive: dateTimeNullableFromJson(json['lastActive']),
    );

Map<String, dynamic> _$UserModelFirebaseToJson(UserModelFirebase instance) =>
    <String, dynamic>{
      'uid': instance.uid,
      'name': instance.name,
      'email': instance.email,
      'photoUrl': instance.photoUrl,
      'totalScore': instance.totalScore,
      'unlockedLevel': instance.unlockedLevel,
      'createdAt': dateTimeToJson(instance.createdAt),
      'lastActive': dateTimeNullableToJson(instance.lastActive),
    };
