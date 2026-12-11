import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import 'api_client.dart';
import 'parsing.dart';

class Session extends ChangeNotifier {
  Session({ApiClient? api, SharedPreferences? preferences})
      : api = api ?? ApiClient(),
        _prefs = preferences;

  final ApiClient api;
  SharedPreferences? _prefs;

  bool ready = false;
  String? token;
  int? userId;
  String? email;
  WorkerProfile? profile;

  bool get isSignedIn => token != null && profile != null;

  Future<void> boot() async {
    _prefs ??= await SharedPreferences.getInstance();
    token = _prefs!.getString('sitecrewToken');
    api.token = token;
    if (token != null) {
      try {
        await _loadMe();
      } catch (_) {
        await _clear();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final data = await api.post('/api/auth/login', body: {
      'email': email.trim(),
      'password': password,
    });
    await _acceptAuth(data);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required String trade,
    String? city,
  }) async {
    final data = await api.post('/api/auth/register-worker', body: {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'password': password,
      'trade': trade,
      if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
    });
    await _acceptAuth(data);
  }

  Future<void> _acceptAuth(Map<String, dynamic> data) async {
    final user = asMap(data['user']);
    if (user['role'] != 'worker') {
      throw ApiException('SiteCrew Trader is for workers. Company accounts stay on the website.');
    }
    token = data['token']?.toString();
    if (token == null || token!.isEmpty) {
      throw ApiException('Sign-in did not return a session.');
    }
    api.token = token;
    await _prefs?.setString('sitecrewToken', token!);
    try {
      await _loadMe();
    } catch (error) {
      await _clear();
      rethrow;
    }
    notifyListeners();
  }

  Future<void> _loadMe() async {
    final data = await api.get('/api/auth/me');
    final user = asMap(data['user']);
    if (user['role'] != 'worker') {
      throw ApiException('This account is not a worker.');
    }
    userId = asInt(user['id']);
    email = user['email']?.toString();
    final rawProfile = data['profile'];
    if (rawProfile is! Map) {
      throw ApiException('Worker profile is missing.');
    }
    profile = WorkerProfile.fromJson(asMap(rawProfile));
  }

  Future<void> refreshProfile() async {
    await _loadMe();
    notifyListeners();
  }

  Future<void> updateProfile(Map<String, dynamic> body) async {
    final data = await api.patch('/api/workers/me', body: body);
    profile = WorkerProfile.fromJson(asMap(data['profile']));
    notifyListeners();
  }

  Future<void> setAvailability(String status) async {
    final data = await api.patch('/api/workers/me/availability', body: {
      'availabilityStatus': status,
    });
    profile = WorkerProfile.fromJson(asMap(data['profile']));
    notifyListeners();
  }

  Future<void> uploadPhoto(String path) async {
    final data = await api.upload('/api/workers/me/photo', field: 'photo', filePaths: [path]);
    profile = WorkerProfile.fromJson(asMap(data['profile']));
    notifyListeners();
  }

  Future<String> requestVerification() async {
    final data = await api.post('/api/workers/me/verification-request');
    await refreshProfile();
    if (data['alreadyRequested'] == true) {
      return 'Verification was already requested.';
    }
    return 'Verification requested. We will review your profile.';
  }

  Future<void> logout() async {
    try {
      if (token != null) await api.post('/api/auth/logout');
    } catch (_) {}
    await _clear();
    notifyListeners();
  }

  Future<void> _clear() async {
    token = null;
    userId = null;
    email = null;
    profile = null;
    api.token = null;
    await _prefs?.remove('sitecrewToken');
  }
}

class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({required Session session, required super.child, super.key})
      : super(notifier: session);

  static Session of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope is missing');
    return scope!.notifier!;
  }
}
