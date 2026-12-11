import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jobrank/api/api_client.dart';
import 'package:jobrank/api/models.dart';
import 'package:jobrank/main.dart';
import 'package:material_ui/material_ui.dart';

import 'api_client_test.dart' show MemoryStore, json, showcase;

const _software = {'id': 1, 'name': 'Yazılım'};

void main() {
  late List<http.Request> writes;

  Future<void> start(
    WidgetTester tester, {
    AuthSession? session,
    required Map<String, Object Function()> routes,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.4;
    addTearDown(tester.view.reset);
    writes = [];
    final api = ApiClient(
      baseUrl: 'http://x',
      store: MemoryStore(session),
      httpClient: MockClient((request) async {
        if (request.method != 'GET') writes.add(request);
        final route = routes['${request.method} ${request.url.path}'];
        if (route == null) throw StateError('${request.method} ${request.url}');
        final body = route();
        return body is http.Response ? body : json(body);
      }),
    );
    await api.restoreSession();
    await tester.pumpWidget(JobRankApp(api: api));
    await tester.pumpAndSettle();
  }

  AuthSession session(UserRole role, {Profession? profession}) => AuthSession(
    userId: 'u',
    displayName: 'Ada',
    accessToken: 'a',
    refreshToken: 'r',
    role: role,
    profession: profession,
  );

  Json me(UserRole role, Object? profession) => {
    'userId': 'u', 'displayName': 'Ada', 'role': role.apiName, 'profession': profession, //
  };

  testWidgets('kayıtta meslek zorunludur ve gönderilir', (tester) async {
    await start(
      tester,
      routes: {
        'GET /api/professions': () => [_software],
        'POST /api/auth/register': () => {
          ...me(UserRole.player, _software),
          'accessToken': 'a',
          'refreshToken': 'r',
        },
        'GET /api/me': () => me(UserRole.player, _software),
        'GET /api/home/showcase': () => showcase,
      },
    );
    await tester.tap(find.text('Hesabım yok, hesap oluştur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'ada@example.test');
    await tester.enterText(find.byType(TextFormField).at(1), 'Ada');
    await tester.enterText(find.byType(TextFormField).at(2), 'Parola123');
    await tester.ensureVisible(find.text('Hesap oluştur'));
    await tester.tap(find.text('Hesap oluştur'));
    await tester.pumpAndSettle();
    expect(find.text('Mesleğini seç.'), findsOneWidget);
    expect(writes, isEmpty);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yazılım').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hesap oluştur'));
    await tester.pumpAndSettle();
    expect((jsonDecode(writes.single.body) as Json)['professionId'], 1);
    expect(find.text('Maça başla'), findsOneWidget);
    expect(find.byTooltip('Yönetim'), findsNothing);
  });

  testWidgets('mesleği olmayan hesap seçim yapmadan devam edemez', (tester) async {
    Object? profession;
    await start(
      tester,
      session: session(UserRole.player),
      routes: {
        'GET /api/me': () => me(UserRole.player, profession),
        'GET /api/professions': () => [_software],
        'GET /api/home/showcase': () => showcase,
        'PUT /api/me/profession': () => me(UserRole.player, profession = _software),
      },
    );
    expect(find.text('Maça başla'), findsNothing);
    await tester.tap(find.text('Yazılım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seç'));
    await tester.pumpAndSettle();
    expect(find.text('Maça başla'), findsOneWidget);
  });

  testWidgets('admin soru ekler, eksik formu gönderemez', (tester) async {
    const profession = Profession(id: 1, name: 'Yazılım');
    await start(
      tester,
      session: session(UserRole.admin, profession: profession),
      routes: {
        'GET /api/me': () => me(UserRole.admin, _software),
        'GET /api/home/showcase': () => showcase,
        'GET /api/admin/questions/overview': () => {
          'professionName': 'Yazılım',
          'stock': [
            {'difficulty': 'Easy', 'activeCount': 4, 'requiredCount': 4},
            {'difficulty': 'Medium', 'activeCount': 1, 'requiredCount': 4},
            {'difficulty': 'Hard', 'activeCount': 2, 'requiredCount': 2},
          ],
          'topics': ['Git'],
        },
        'GET /api/admin/questions': () => {'items': <Object>[], 'totalCount': 0},
        'POST /api/admin/questions': () => http.Response('{}', 200),
      },
    );
    await tester.tap(find.byTooltip('Yönetim'));
    await tester.pumpAndSettle();
    expect(find.text('Maç başlaması için 3 orta aktif soru daha gerekiyor.'), findsOneWidget);

    await tester.tap(find.text('Soru ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Doğru şıkkın yanındaki daireyi işaretle.'), findsOneWidget);
    expect(writes, isEmpty);

    final fields = find.byType(TextFormField);
    for (final (i, text) in [
      'Git',
      'Hangi komut?',
      'add',
      'push',
      'pull',
      'log',
      'Çünkü',
    ].indexed) {
      await tester.ensureVisible(fields.at(i));
      await tester.enterText(fields.at(i), text);
    }
    await tester.ensureVisible(find.byType(Radio<int>).at(2));
    await tester.tap(find.byType(Radio<int>).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final body = jsonDecode(writes.single.body) as Json;
    expect(body['correctOption'], 2);
    expect(body['options'], ['add', 'push', 'pull', 'log']);
    expect(body['difficulty'], 'Easy');
    expect(find.text('Soru ekle'), findsOneWidget);
  });

  testWidgets('süper admin menüyü görür, mesleksizken sorulara giremez', (tester) async {
    await start(
      tester,
      session: session(UserRole.superAdmin),
      routes: {
        'GET /api/me': () => me(UserRole.superAdmin, null),
        'GET /api/professions': () => <Object>[],
        'GET /api/admin/professions': () => <Object>[],
        'POST /api/admin/professions': () =>
            json({'detail': 'Bu adda bir meslek zaten var.', 'code': 'x'}, 409),
      },
    );
    await tester.tap(find.byTooltip('Yönetim'));
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Sorular')).enabled, isFalse);

    await tester.tap(find.text('Meslekler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Meslek ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Yazılım');
    await tester.enterText(find.byType(TextFormField).at(1), 'Haftanın Yazılım Mühendisi');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    // Reddedilen form açık kalır, yazılanlar kaybolmaz.
    expect(find.text('Bu adda bir meslek zaten var.'), findsOneWidget);
    expect(find.text('Haftanın Yazılım Mühendisi'), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Kaydetmeden çıkılsın mı?'), findsOneWidget);
  });
}
