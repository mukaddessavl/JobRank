import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../admin/admin_models.dart';
import 'models.dart';
import 'session_store.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.code, this.status});

  /// Kullanıcıya gösterilebilir metin.
  final String message;

  /// API'nin sabit hata kodu, örneğin `daily_limit_reached`.
  final String? code;

  /// Sunucuya ulaşılamadıysa null.
  final int? status;

  @override
  String toString() => message;
}

/// API çağrıları ve oturum. Oturum açılıp kapandığında dinleyicileri uyarır.
class ApiClient extends ChangeNotifier {
  ApiClient({required this.baseUrl, required this._store, http.Client? httpClient})
    : _http = httpClient ?? http.Client();

  static const _timeout = Duration(seconds: 30);

  final String baseUrl;
  final SessionStore _store;
  final http.Client _http;

  AuthSession? _session;
  Future<void>? _refreshing;

  AuthSession? get session => _session;

  Future<void> restoreSession() async {
    try {
      _session = await _store.read();
    } catch (_) {
      // Okunamayan kayıt (ör. cihaz yedeğinden dönen) oturumsuz başlamak demektir.
      await _store.clear();
    }
    notifyListeners();
  }

  Future<void> login(String email, String password) =>
      _authenticate('/api/auth/login', {'email': email, 'password': password});

  /// Hiç meslek tanımlı değilse [professionId] null gönderilir, seçim sonra yapılır.
  Future<void> register(String email, String displayName, String password, int? professionId) =>
      _authenticate('/api/auth/register', {
        'email': email,
        'displayName': displayName,
        'password': password,
        'professionId': professionId,
      });

  Future<List<Profession>> professions() async => [
    for (final item in _list(await _request('GET', '/api/professions'))) Profession.fromJson(item),
  ];

  Future<void> chooseProfession(int professionId) async => _applyAccount(
    _json(await _authorized('PUT', '/api/me/profession', body: {'professionId': professionId})),
  );

  /// Rol ve meslek sunucuda değişmiş olabilir; oturumdaki kopyayı tazeler.
  Future<void> refreshAccount() async => _applyAccount(_json(await _authorized('GET', '/api/me')));

  Future<void> _applyAccount(Json me) async {
    final current = _session;
    // İstek sürerken çıkış yapılmış veya başka hesaba geçilmiş olabilir.
    if (current != null && current.userId == me['userId']) {
      await _setSession(current.withAccount(me));
    }
  }

  Future<void> logout() async {
    final token = _session?.refreshToken;
    await _setSession(null);
    if (token != null) {
      // Sunucuya ulaşılamasa da cihazdaki oturum kapanmıştır.
      try {
        await _request('POST', '/api/auth/logout', body: {'refreshToken': token});
      } on ApiException {
        return;
      }
    }
  }

  Future<Showcase> showcase() async =>
      Showcase.fromJson(_json(await _authorized('GET', '/api/home/showcase')));

  Future<WeeklyLeaderboard> weeklyLeaderboard(int page) async => WeeklyLeaderboard.fromJson(
    _json(await _authorized('GET', '/api/leaderboard/weekly?page=$page&pageSize=20')),
  );

  Future<Paged<Champion>> champions(int page) async => Paged.fromJson(
    _json(await _authorized('GET', '/api/leaderboard/champions?page=$page&pageSize=20')),
    Champion.fromJson,
  );

  Future<StartedMatch> startMatch() async {
    final response = await _authorized('POST', '/api/matches/start');
    final date = response.headers['date'];
    return StartedMatch.fromJson(
      _json(response),
      serverNow: date == null ? DateTime.now() : HttpDate.parse(date),
    );
  }

  Future<MatchResult> submitMatch(String matchId, List<MatchAnswer> answers) async =>
      MatchResult.fromJson(
        _json(
          await _authorized(
            'POST',
            '/api/matches/$matchId/submit',
            body: {
              'answers': [for (final answer in answers) answer.toJson()],
            },
          ),
        ),
      );

  Future<List<AdminProfession>> adminProfessions() async => [
    for (final item in _list(await _authorized('GET', '/api/admin/professions')))
      AdminProfession.fromJson(item),
  ];

  Future<void> saveProfession({
    int? id,
    required String name,
    required String leaderTitle,
    required bool isActive,
  }) => _authorized(
    id == null ? 'POST' : 'PUT',
    id == null ? '/api/admin/professions' : '/api/admin/professions/$id',
    body: {'name': name, 'leaderTitle': leaderTitle, 'isActive': isActive},
  );

  Future<void> deleteProfession(int id) => _authorized('DELETE', '/api/admin/professions/$id');

  Future<QuestionOverview> questionOverview() async =>
      QuestionOverview.fromJson(_json(await _authorized('GET', '/api/admin/questions/overview')));

  Future<Paged<AdminQuestion>> adminQuestions(
    int page, {
    String? difficulty,
    String search = '',
  }) async {
    final query = Uri(
      queryParameters: {
        'page': '$page',
        'pageSize': '20',
        'difficulty': ?difficulty,
        if (search.isNotEmpty) 'search': search,
      },
    ).query;
    return Paged.fromJson(
      _json(await _authorized('GET', '/api/admin/questions?$query')),
      AdminQuestion.fromJson,
    );
  }

  Future<void> saveQuestion(AdminQuestion question) => _authorized(
    question.id == null ? 'POST' : 'PUT',
    question.id == null ? '/api/admin/questions' : '/api/admin/questions/${question.id}',
    body: question.toJson(),
  );

  Future<void> deleteQuestion(int id) => _authorized('DELETE', '/api/admin/questions/$id');

  Future<Paged<AdminUser>> adminUsers(int page, {String search = ''}) async {
    final query = Uri(
      queryParameters: {'page': '$page', 'pageSize': '20', if (search.isNotEmpty) 'search': search},
    ).query;
    return Paged.fromJson(
      _json(await _authorized('GET', '/api/admin/users?$query')),
      AdminUser.fromJson,
    );
  }

  Future<void> setAdmin(String userId, {required bool isAdmin}) =>
      _authorized('PUT', '/api/admin/users/$userId/admin', body: {'isAdmin': isAdmin});

  Future<void> _authenticate(String path, Json body) async =>
      _setSession(AuthSession.fromJson(_json(await _request('POST', path, body: body))));

  Future<http.Response> _authorized(String method, String path, {Json? body}) async {
    final token = _session?.accessToken;
    try {
      return await _request(method, path, body: body, token: token);
    } on ApiException catch (e) {
      if (e.status != 401 || token == null) rethrow;
    }

    // Başka bir istek bu arada yenilediyse tekrar yenileme: kullanılmış bir refresh token'ı
    // ikinci kez göndermek, sunucunun tüm oturumu iptal etmesine yol açar.
    if (_session?.accessToken == token) {
      await (_refreshing ??= _refresh().whenComplete(() => _refreshing = null));
    }
    return _request(method, path, body: body, token: _session?.accessToken);
  }

  Future<void> _refresh() async {
    try {
      await _authenticate('/api/auth/refresh', {'refreshToken': _session!.refreshToken});
    } on ApiException catch (e) {
      // Yalnızca sunucu reddederse oturum kapanır; bağlantı kopması kullanıcıyı dışarı atmaz.
      if (e.status == 401) await _setSession(null);
      rethrow;
    }
  }

  Future<void> _setSession(AuthSession? session) async {
    _session = session;
    await (session == null ? _store.clear() : _store.write(session));
    notifyListeners();
  }

  Future<http.Response> _request(String method, String path, {Json? body, String? token}) async {
    final request = http.Request(method, Uri.parse('$baseUrl$path'));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request).timeout(_timeout))
          .timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Sunucu yanıt vermedi. Tekrar dene.');
    } on Exception {
      throw const ApiException('Sunucuya ulaşılamıyor. Bağlantını kontrol edip tekrar dene.');
    }

    if (response.statusCode >= 400) throw _error(response);
    return response;
  }

  static Json _json(http.Response response) => jsonDecode(utf8.decode(response.bodyBytes)) as Json;

  static List<Json> _list(http.Response response) =>
      (jsonDecode(utf8.decode(response.bodyBytes)) as List).cast<Json>();

  static ApiException _error(http.Response response) {
    final status = response.statusCode;
    Json? problem;
    try {
      problem = _json(response);
    } catch (_) {
      problem = null; // Gövdesiz veya JSON olmayan hata yanıtı.
    }

    final message = switch (status) {
      _ when problem?['detail'] is String => problem!['detail'] as String,
      400 => 'Girdiğin bilgiler geçersiz. Kontrol edip tekrar dene.',
      401 => 'Oturumun süresi dolmuş. Yeniden giriş yap.',
      429 => 'Çok fazla deneme yaptın. Bir dakika sonra tekrar dene.',
      _ => 'Beklenmeyen bir sorun oluştu. Birazdan tekrar dene.',
    };
    return ApiException(message, code: problem?['code'] as String?, status: status);
  }
}
