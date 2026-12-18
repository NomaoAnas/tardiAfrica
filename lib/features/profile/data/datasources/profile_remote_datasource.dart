// lib/features/profile/data/datasources/profile_remote_datasource.dart
import '../../../../core/network/api_client.dart';
import '../models/user_profile_model.dart';

abstract class ProfileRemoteDatasource {
  Future<UserProfileModel> getProfile(String userId);
  Future<UserProfileModel> getMyProfile();
  Future<UserProfileModel> getProfileByPublicId(String publicId);
  Future<UserProfileModel> updateProfile({
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  });
  Future<bool> isPublicIdAvailable(String publicId);
  Future<String> uploadAvatar({required String filePath});
}

class ProfileRemoteDatasourceImpl implements ProfileRemoteDatasource {
  final ApiClient _api;

  const ProfileRemoteDatasourceImpl(this._api);

  UserProfileModel _parse(Map<String, dynamic> json) =>
      UserProfileModel.fromJson(json['profile'] as Map<String, dynamic>);

  @override
  Future<UserProfileModel> getProfile(String userId) async {
    return _parse(await _api.get('/profiles/$userId'));
  }

  @override
  Future<UserProfileModel> getMyProfile() async {
    return _parse(await _api.get('/profiles/me'));
  }

  @override
  Future<UserProfileModel> getProfileByPublicId(String publicId) async {
    return _parse(await _api.get('/profiles/public-id/$publicId'));
  }

  @override
  Future<UserProfileModel> updateProfile({
    String? fullName,
    String? publicId,
    String? phone,
    String? country,
    String? city,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['fullName'] = fullName;
    if (publicId != null) body['publicId'] = publicId;
    if (phone != null) body['phone'] = phone;
    if (country != null) body['country'] = country;
    if (city != null) body['city'] = city;

    return _parse(await _api.patch('/profiles/me', body: body));
  }

  @override
  Future<bool> isPublicIdAvailable(String publicId) async {
    final json = await _api.get('/profiles/check-public-id', query: {'publicId': publicId});
    return json['available'] as bool? ?? false;
  }

  /// Le fichier part vers l'API Node, qui le repousse vers le bucket Appwrite
  /// avec sa clé serveur puis renvoie l'URL publique.
  @override
  Future<String> uploadAvatar({required String filePath}) async {
    final json = await _api.upload(
      '/profiles/me/avatar',
      field: 'file',
      filePaths: [filePath],
    );
    return json['avatarUrl'] as String;
  }
}
