import '../models/api_models.dart';
import '../models/franchise_models.dart';
import '../models/upload_file.dart';
import 'api_client.dart';

Map<String, dynamic> _riderMap(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

/// All customer-facing endpoints used by the website (src/services/api.js).
///
/// Admin endpoints (`/admin/*`, x-api-key) are deliberately NOT part of the mobile app.
class ApiService {
  ApiService(this._client);

  final ApiClient _client;

  String? get riderToken => _client.authToken;
  void setRiderToken(String token) => _client.authToken = token;

  void clearRiderSession() => _client.authToken = null;
  Future<Map<String, dynamic>> riderLogin(
      String identity, String password) async {
    final res = await _client.postJson(
        '/rider/auth/login', {'mobile': identity, 'password': password});
    _client.authToken = '${_riderMap(res['data'])['token'] ?? ''}';
    return res;
  }

  Future<Map<String, dynamic>> riderDashboard() =>
      _client.getJson('/rider/dashboard');
  Future<Map<String, dynamic>> riderProfile() async =>
      _riderMap((await _client.getJson('/rider/profile'))['data']);
  Future<void> changeRiderPassword(String current, String next) async {
    await _client.patchJson('/rider/profile/password',
        {'currentPassword': current, 'newPassword': next});
  }

  Future<List<Map<String, dynamic>>> riderDeliveries({String? type}) async {
    final suffix = type == null ? '' : '?type=$type';
    final data = (await _client.getJson('/rider/deliveries$suffix'))['data'];
    return data is List
        ? data.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        : <Map<String, dynamic>>[];
  }

  Future<List<Map<String, dynamic>>> riderBatches() async {
    final data = (await _client.getJson('/rider/batches'))['data'];
    return data is List
        ? data.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        : <Map<String, dynamic>>[];
  }

  Future<Map<String, dynamic>> acceptRiderAssignment(String id) async =>
      _riderMap((await _client
          .postJson('/rider/assignments/$id/accept', {}))['data']);
  Future<Map<String, dynamic>> rejectRiderAssignment(
          String id, String reason) async =>
      _riderMap((await _client.postJson(
          '/rider/assignments/$id/reject', {'reason': reason}))['data']);
  Future<Map<String, dynamic>> updateRiderDelivery(String id, String status,
          {double? cashCollected, String? reason, String? remarks}) async =>
      _riderMap((await _client.patchJson('/rider/deliveries/$id/status', {
        'status': status,
        if (cashCollected != null) 'cashCollected': cashCollected,
        if (reason != null) 'reason': reason,
        if (remarks != null) 'remarks': remarks
      }))['data']);

  /// POST /requests (multipart). [fields] must already contain every field + submissionKey.
  Future<ProductRequestResult> submitProductRequest({
    required List<MapEntry<String, String>> fields,
    UploadFile? productImage,
  }) async {
    final res = await _client.postMultipart(
      '/requests',
      fields: fields,
      files: [if (productImage != null) MapEntry('productImage', productImage)],
    );
    return ProductRequestResult.fromResponse(res);
  }

  /// GET /requests/:requestId/status (public — status only)
  Future<RequestStatusResult> checkRequestStatus(String requestId) async {
    final res = await _client.getJson(
      '/requests/${Uri.encodeComponent(requestId)}/status',
    );
    return RequestStatusResult.fromResponse(res);
  }

  Future<Map<String, RequestStatusResult>> checkRequestStatuses(
      List<String> requestIds) async {
    final res = await _client.postJson('/requests/status/bulk', {
      'requestIds': requestIds,
    });
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    final items = data['items'] is List ? data['items'] as List : const [];
    return <String, RequestStatusResult>{
      for (final item in items)
        if (item is Map)
          RequestStatusResult.fromJson(Map<String, dynamic>.from(item))
                  .requestId:
              RequestStatusResult.fromJson(Map<String, dynamic>.from(item)),
    };
  }

  /// POST /contact (JSON). Returns the server's confirmation message.
  Future<String> submitContactMessage(Map<String, dynamic> payload) async {
    final res = await _client.postJson('/contact', payload);
    return '${res['message'] ?? ''}';
  }

  /// GET /riders/config
  Future<RiderConfig> getRiderConfig() async =>
      RiderConfig.fromResponse(await _client.getJson('/riders/config'));

  Future<SiteConfigResult> getSiteConfig() async =>
      SiteConfigResult.fromResponse(await _client.getJson('/site/config'));

  /// POST /riders/register (multipart)
  Future<RiderApplicationResult> submitRiderApplication({
    required List<MapEntry<String, String>> fields,
    required List<MapEntry<String, UploadFile>> files,
  }) async {
    final res = await _client.postMultipart(
      '/riders/register',
      fields: fields,
      files: files,
    );
    return RiderApplicationResult.fromResponse(res);
  }

  /// POST /riders/status (JSON)
  Future<RiderStatusResult> checkRiderStatus(String applicationId) async {
    final res = await _client.postJson('/riders/status', {
      'applicationId': applicationId,
    });
    return RiderStatusResult.fromResponse(res);
  }

  Future<FranchiseConfig> getFranchiseConfig() async =>
      FranchiseConfig.fromResponse(await _client.getJson('/franchises/config'));

  Future<FranchiseApplicationResult> submitFranchiseApplication({
    required List<MapEntry<String, String>> fields,
    required List<MapEntry<String, UploadFile>> files,
  }) async {
    final res = await _client.postMultipart(
      '/franchises/register',
      fields: fields,
      files: files,
    );
    return FranchiseApplicationResult.fromResponse(res);
  }

  Future<FranchiseStatusResult> checkFranchiseStatus(
      String applicationId) async {
    final res = await _client.postJson('/franchises/status', {
      'applicationId': applicationId,
    });
    return FranchiseStatusResult.fromResponse(res);
  }
}
