import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobrank/api/api_client.dart';
import 'package:jobrank/api/models.dart';
import 'package:jobrank/api/session_store.dart';
import 'package:jobrank/format.dart';

class MemoryStore implements SessionStore {
  MemoryStore([this.session]);
  AuthSession? session;
  @override
  Future<AuthSession?> read() async => session;
  @override
  Future<void> write(AuthSession value) async => session = value;
  @override
  Future<void> clear() async => session = null;
}

AuthSession tokens(int n) => AuthSession(
  userId: 'u',
  displayName: 'Ada',
  profession: const Profession(id: 1, name: 'Yazılım'),
  accessToken: 'access$n',
  refreshToken: 'refresh$n',
);

http.Response json(Object body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json', 'date': 'Fri, 11 Dec 2026 12:00:00 GMT'},
);

const showcase = {
  'weekStartDate': '2026-12-07',
  'leaderTitle': 'Haftanın Birincisi',
  'leader': null,
  'me': {'rank': null, 'weeklyScore': 0, 'matchesPlayed': 0},
};

void main() {
  Future<ApiClient> client(MemoryStore store, MockClientHandler handler) async {
    final api = ApiClient(baseUrl: 'http://x', store: store, httpClient: MockClient(handler));
    await api.restoreSession();
    return api;
  }

  test('eşzamanlı 401 yanıtları token\'ı yalnızca bir kez yeniler', () async {
    var refreshes = 0;
    final store = MemoryStore(tokens(1));
    final api = await client(store, (request) async {
      if (request.url.path == '/api/auth/refresh') {
        refreshes++;
        expect(jsonDecode(request.body), {'refreshToken': 'refresh1'});
        return json(tokens(2).toJson());
      }
      return request.headers['Authorization'] == 'Bearer access2'
          ? json(showcase)
          : http.Response('', 401);
    });

    await Future.wait([api.showcase(), api.showcase(), api.showcase()]);
    expect(refreshes, 1);
    expect(store.session!.refreshToken, 'refresh2');
  });

  test('yenileme reddedilirse oturum kapanır', () async {
    final store = MemoryStore(tokens(1));
    final api = await client(store, (_) async => http.Response('', 401));
    await expectLater(api.showcase(), throwsA(isA<ApiException>()));
    expect(api.session, isNull);
    expect(store.session, isNull);
  });

  test('yenileme sırasında bağlantı koparsa oturum korunur', () async {
    final store = MemoryStore(tokens(1));
    final api = await client(store, (request) async {
      if (request.url.path == '/api/auth/refresh') throw http.ClientException('koptu');
      return http.Response('', 401);
    });
    await expectLater(
      api.showcase(),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', isNull)),
    );
    expect(store.session, isNotNull);
  });

  test('API hata metni ve kodu aktarılır, gövdesiz hatalar anlaşılır olur', () async {
    final api = await client(
      MemoryStore(tokens(1)),
      (request) async => request.url.path.contains('start')
          ? json({'detail': 'Günlük 5 maç hakkını doldurdun.', 'code': 'daily_limit_reached'}, 409)
          : http.Response('', 429),
    );
    await expectLater(
      api.startMatch(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.code, 'code', 'daily_limit_reached')
            .having((e) => e.message, 'message', contains('Günlük')),
      ),
    );
    await expectLater(
      api.login('a@b', 'x'),
      throwsA(isA<ApiException>().having((e) => e.message, 'message', contains('Çok fazla'))),
    );
  });

  test('kalan maç süresi telefonun değil sunucunun saatiyle hesaplanır', () async {
    final api = await client(
      MemoryStore(tokens(1)),
      (_) async => json({
        'matchId': 'm',
        'startedAtUtc': '2026-12-11T11:59:59Z',
        'expiresAtUtc': '2026-12-11T12:04:19Z',
        'secondsPerQuestion': 20,
        'remainingMatchesToday': 4,
        'questions': <Object>[],
      }),
    );
    expect((await api.startMatch()).timeLeft, const Duration(seconds: 259));
  });

  test('haftanın bitişi İstanbul saatine göre hesaplanır', () {
    final monday = DateTime(2026, 12, 7);
    // Pazar 23:30 İstanbul.
    expect(formatWeekLeft(monday, DateTime.utc(2026, 12, 13, 20, 30)), '30 dakika');
    expect(formatWeekLeft(monday, DateTime.utc(2026, 12, 11, 17)), '2 gün 4 saat');
    expect(formatWeekLeft(monday, DateTime.utc(2026, 12, 14)), '0 dakika');
  });

  test('biçimlendirme', () {
    expect([formatScore(0), formatScore(1740), formatScore(1234567)], ['0', '1.740', '1.234.567']);
    expect(formatWeek(DateTime(2026, 12, 7)), '7–13 Aralık 2026');
    expect(formatWeek(DateTime(2026, 11, 30)), '30 Kasım – 6 Aralık 2026');
    expect(formatWeek(DateTime(2026, 12, 28)), '28 Aralık 2026 – 3 Ocak 2027');
  });
}
