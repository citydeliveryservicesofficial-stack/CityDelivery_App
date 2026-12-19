import 'package:flutter/foundation.dart';
import '../data/services/api_exception.dart';
import '../data/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RiderSessionProvider extends ChangeNotifier {
  RiderSessionProvider(this.api);
  final ApiService api;
  bool loading = false;
  bool restoring = false;
  String? error;
  Map<String, dynamic>? rider;
  Map<String, dynamic>? dashboard;
  List<Map<String, dynamic>> deliveries = [];
  List<Map<String, dynamic>> history = [];
  List<Map<String, dynamic>> batches = [];

  Future<bool> restore() async {
    if (restoring) return rider != null;
    restoring = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('rider.auth.token');
    try {
      if (token == null || token.isEmpty) return false;
      api.setRiderToken(token);
      // Validate the persisted session with the smallest authenticated calls.
      // Full dashboard data can be refreshed after navigation; a temporary
      // failure in one secondary endpoint must not erase a valid login.
      rider = await api.riderProfile();
      dashboard = _map((await api.riderDashboard())['data']);
      return true;
    } on ApiException catch (_) {
      logout();
      return false;
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<bool> login(String identity, String password) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await api.riderLogin(identity, password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('rider.auth.token', api.riderToken ?? '');
      rider = _map(_map(res['data'])['rider']);
      await refresh();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    dashboard = _map((await api.riderDashboard())['data']);
    deliveries = await api.riderDeliveries(type: 'assignments');
    history = await api.riderDeliveries(type: 'history');
    batches = await api.riderBatches();
    rider ??= await api.riderProfile();
    notifyListeners();
  }

  Future<bool> accept(String id) async {
    try {
      await api.acceptRiderAssignment(id);
      await refresh();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      if (e.status == 409) {
        // The order may have changed after the list was loaded. Remove the
        // stale assignment from the dashboard after the conflict response.
        try {
          await refresh();
        } catch (_) {
          // Keep the original, useful conflict message if refreshing fails.
        }
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> reject(String id, String reason) async {
    try {
      await api.rejectRiderAssignment(id, reason);
      await refresh();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> update(String id, String status,
      {double? cash, String? reason, String? remarks}) async {
    try {
      await api.updateRiderDelivery(id, status,
          cashCollected: cash, reason: reason, remarks: remarks);
      await refresh();
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> changePassword(String current, String next) async {
    try {
      await api.changeRiderPassword(current, next);
      return true;
    } on ApiException catch (e) {
      error = e.message;
      notifyListeners();
      return false;
    }
  }

  void logout() {
    SharedPreferences.getInstance()
        .then((prefs) => prefs.remove('rider.auth.token'));
    api.clearRiderSession();
    rider = null;
    dashboard = null;
    deliveries = [];
    history = [];
    batches = [];
    notifyListeners();
  }

  static Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
}
