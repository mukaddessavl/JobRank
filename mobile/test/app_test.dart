import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/testing.dart';
import 'package:jobrank/api/api_client.dart';
import 'package:jobrank/main.dart';

import 'api_client_test.dart' show MemoryStore, json, tokens;

const profession = {'id': 1, 'name': 'Yazılım'};

void main() {
  testWidgets('giriş, maç ve sonuç akışı', (tester) async {
    tester.view.physicalSize = const Size(1080, 2200);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final submitted = <String>[];
    final api = ApiClient(
      baseUrl: 'http://x',
      store: MemoryStore(),
      httpClient: MockClient((request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return json(tokens(1).toJson());
          case '/api/me':
            return json({
              'userId': 'u',
              'displayName': 'Ada',
              'role': 'Player',
              'profession': profession,
            });
          case '/api/home/showcase':
            return json({
              'weekStartDate': '2026-12-07',
              'leaderTitle': 'Haftanın Yazılım Mühendisi',
              'leader': {
                'rank': 1, 'userId': 'x', 'displayName': 'Grace', //
                'weeklyScore': 5200, 'matchesPlayed': 4,
              },
              'me': {'rank': 3, 'weeklyScore': 1740, 'matchesPlayed': 1},
            });
          case '/api/matches/start':
            return json({
              'matchId': 'm',
              'startedAtUtc': '2026-12-11T12:00:00Z',
              'expiresAtUtc': '2026-12-11T12:04:20Z',
              'secondsPerQuestion': 20,
              'remainingMatchesToday': 4,
              'questions': [
                {
                  'questionId': 7, 'order': 1, 'topic': 'Git', 'difficulty': 'Easy', //
                  'text': 'Hazırlık alanına alan komut?',
                  'options': ['git add', 'git push', 'git fetch', 'git clone'],
                },
              ],
            });
          case '/api/matches/m/submit':
            submitted.add(request.body);
            return json({
              'matchId': 'm', 'matchScore': 130, 'correctCount': 1, //
              'weekStartDate': '2026-12-07', 'weeklyScore': 1870, 'weeklyRank': 2,
              'answers': [
                {
                  'questionId': 7, 'order': 1, 'selectedOption': 0, 'correctOption': 0, //
                  'isCorrect': true, 'basePoints': 100, 'speedBonus': 30, 'streakBonus': 0,
                  'totalPoints': 130, 'explanation': 'Staging area.',
                },
              ],
            });
        }
        throw StateError(request.url.path);
      }),
    );

    await tester.pumpWidget(JobRankApp(api: api));
    await tester.tap(find.text('Giriş yap'));
    await tester.pump();
    expect(find.text('Parolanı yaz.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'ada@example.test');
    await tester.enterText(find.byType(TextFormField).last, 'Parola123');
    await tester.tap(find.text('Giriş yap'));
    await tester.pumpAndSettle();
    expect(find.text('Grace'), findsOneWidget);
    expect(find.text('1.740'), findsOneWidget);

    await tester.tap(find.text('Maça başla'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Soru 1 / 1'), findsOneWidget);

    // Kazara çift dokunuşu önleyen süre gerçek saatle ölçülür.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    await tester.tap(find.text('git add'));
    await tester.pumpAndSettle();
    expect(find.text('130 puan'), findsOneWidget);
    expect(submitted.single, contains('"selectedOption":0'));

    await tester.tap(find.text('Ana sayfaya dön'));
    await tester.pumpAndSettle();
    expect(find.text('Maça başla'), findsOneWidget);
  });
}
