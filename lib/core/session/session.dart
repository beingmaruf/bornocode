import 'package:bornocode_task/features/auth/domain/app_user.dart';

class Session {
  const Session({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory Session.fromJson(Map<String, dynamic> json) => Session(
    user: AppUser.fromJson(json['user'] as Map<String, dynamic>),
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
  );

  final AppUser user;
  final String accessToken;
  final String refreshToken;

  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}
