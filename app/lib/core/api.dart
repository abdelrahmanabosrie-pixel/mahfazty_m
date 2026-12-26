import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const base = String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8000');
final nav = GlobalKey<NavigatorState>();

class ApiError implements Exception {
  final String code;
  ApiError(this.code);
  @override
  String toString() => const {
        'NETWORK': 'تعذر الاتصال. راجع سجل العمليات قبل إعادة التحويل من جديد',
        'BAD_CREDENTIALS': 'رقم الموبايل أو كلمة المرور غير صحيحة',
        'PHONE_TAKEN': 'الرقم مسجل بالفعل',
        'INSUFFICIENT_FUNDS': 'الرصيد غير كافٍ',
        'DAILY_LIMIT': 'تجاوزت حد التحويل اليومي',
        'WALLET_FROZEN': 'الحساب مجمد',
        'NOT_FOUND': 'المستخدم غير موجود',
        'SELF_TRANSFER': 'لا يمكنك التحويل لنفسك',
        'UNAUTHORIZED': 'انتهت الجلسة، سجل الدخول مرة أخرى',
        'RATE_LIMITED': 'محاولات كثيرة، انتظر قليلاً',
        'VALIDATION': 'البيانات المدخلة غير صحيحة',
      }[code] ?? 'حدث خطأ، حاول مرة أخرى';
}

class Api {
  static String? access, refresh;
  static Future<void>? _refreshing;

  static Future<dynamic> call(String method, String path, {Map? body, String? key, bool retry = true}) async {
    try {
      final req = http.Request(method, Uri.parse('$base$path'))
        ..headers.addAll({
          'Content-Type': 'application/json',
          if (access != null) 'Authorization': 'Bearer $access',
          if (key != null) 'Idempotency-Key': key,
        });
      if (body != null) req.body = jsonEncode(body);
      final res = await http.Response.fromStream(await req.send().timeout(const Duration(seconds: 10)));
      if (res.statusCode == 401 && retry && refresh != null && !path.startsWith('/auth/')) {
        await (_refreshing ??= _renew().whenComplete(() => _refreshing = null));
        return call(method, path, body: body, key: key, retry: false);
      }
      final data = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
      if (res.statusCode >= 400) throw ApiError(data?['error']?['code'] ?? 'UNKNOWN');
      return data;
    } on ApiError {
      rethrow;
    } catch (_) {
      throw ApiError('NETWORK');
    }
  }

  static Future<void> _renew() async {
    try {
      save(await call('POST', '/auth/refresh', body: {'refresh_token': refresh}));
    } on ApiError catch (e) {
      if (e.code == 'UNAUTHORIZED') signOut();
      rethrow;
    }
  }

  static void save(dynamic t) {
    access = t['access_token'];
    refresh = t['refresh_token'];
  }

  static void signOut() {
    access = refresh = null;
    nav.currentState?.pushNamedAndRemoveUntil('/', (_) => false);
  }
}
