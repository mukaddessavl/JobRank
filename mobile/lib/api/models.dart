typedef Json = Map<String, dynamic>;

class AuthSession {
  const AuthSession({
    required this.userId,
    required this.displayName,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthSession.fromJson(Json json) => AuthSession(
    userId: json['userId'] as String,
    displayName: json['displayName'] as String,
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
  );

  final String userId;
  final String displayName;
  final String accessToken;
  final String refreshToken;

  Json toJson() => {
    'userId': userId,
    'displayName': displayName,
    'accessToken': accessToken,
    'refreshToken': refreshToken,
  };
}

class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.displayName,
    required this.weeklyScore,
    required this.matchesPlayed,
  });

  factory LeaderboardEntry.fromJson(Json json) => LeaderboardEntry(
    rank: json['rank'] as int,
    userId: json['userId'] as String,
    displayName: json['displayName'] as String,
    weeklyScore: json['weeklyScore'] as int,
    matchesPlayed: json['matchesPlayed'] as int,
  );

  final int rank;
  final String userId;
  final String displayName;
  final int weeklyScore;
  final int matchesPlayed;
}

/// Kullanıcı bu hafta hiç maç tamamlamadıysa [rank] null olur.
class Standing {
  const Standing({required this.rank, required this.weeklyScore, required this.matchesPlayed});

  factory Standing.fromJson(Json json) => Standing(
    rank: json['rank'] as int?,
    weeklyScore: json['weeklyScore'] as int,
    matchesPlayed: json['matchesPlayed'] as int,
  );

  final int? rank;
  final int weeklyScore;
  final int matchesPlayed;
}

class Showcase {
  const Showcase({required this.weekStart, required this.leader, required this.me});

  factory Showcase.fromJson(Json json) => Showcase(
    weekStart: DateTime.parse(json['weekStartDate'] as String),
    leader: switch (json['engineerOfTheWeek']) {
      final Json leader => LeaderboardEntry.fromJson(leader),
      _ => null,
    },
    me: Standing.fromJson(json['me'] as Json),
  );

  final DateTime weekStart;
  final LeaderboardEntry? leader;
  final Standing me;
}

class Champion {
  const Champion({
    required this.weekStart,
    required this.displayName,
    required this.weeklyScore,
    required this.matchesPlayed,
  });

  factory Champion.fromJson(Json json) => Champion(
    weekStart: DateTime.parse(json['weekStartDate'] as String),
    displayName: json['displayName'] as String,
    weeklyScore: json['weeklyScore'] as int,
    matchesPlayed: json['matchesPlayed'] as int,
  );

  final DateTime weekStart;
  final String displayName;
  final int weeklyScore;
  final int matchesPlayed;
}

class Paged<T> {
  const Paged({required this.items, required this.totalCount});

  factory Paged.fromJson(Json json, T Function(Json) item) => Paged(
    items: [for (final entry in json['items'] as List) item(entry as Json)],
    totalCount: json['totalCount'] as int,
  );

  final List<T> items;
  final int totalCount;
}

class WeeklyLeaderboard {
  const WeeklyLeaderboard({required this.page, required this.me});

  factory WeeklyLeaderboard.fromJson(Json json) => WeeklyLeaderboard(
    page: Paged.fromJson(json['leaderboard'] as Json, LeaderboardEntry.fromJson),
    me: Standing.fromJson(json['me'] as Json),
  );

  final Paged<LeaderboardEntry> page;
  final Standing me;
}

class MatchQuestion {
  const MatchQuestion({
    required this.id,
    required this.category,
    required this.difficulty,
    required this.text,
    required this.options,
  });

  factory MatchQuestion.fromJson(Json json) => MatchQuestion(
    id: json['questionId'] as int,
    category: json['category'] as String,
    difficulty: json['difficulty'] as String,
    text: json['text'] as String,
    options: (json['options'] as List).cast<String>(),
  );

  final int id;
  final String category;
  final String difficulty;
  final String text;
  final List<String> options;

  String get categoryLabel => switch (category) {
    'AlgorithmsAndDataStructures' => 'Algoritma ve Veri Yapıları',
    'DatabasesAndSql' => 'Veritabanı ve SQL',
    'WebAndApiArchitecture' => 'Web ve API Mimarisi',
    'GitAndDevOps' => 'Git ve DevOps',
    'CleanCodeAndDebugging' => 'Clean Code ve Hata Ayıklama',
    _ => category,
  };

  String get difficultyLabel => switch (difficulty) {
    'Easy' => 'Kolay',
    'Medium' => 'Orta',
    'Hard' => 'Zor',
    _ => difficulty,
  };
}

class StartedMatch {
  const StartedMatch({
    required this.id,
    required this.timeLeft,
    required this.secondsPerQuestion,
    required this.remainingMatchesToday,
    required this.questions,
  });

  /// [serverNow] yanıtın Date başlığından gelir; telefonun saati yanlış olsa da kalan süre doğru çıkar.
  factory StartedMatch.fromJson(Json json, {required DateTime serverNow}) => StartedMatch(
    id: json['matchId'] as String,
    timeLeft: DateTime.parse(json['expiresAtUtc'] as String).difference(serverNow),
    secondsPerQuestion: json['secondsPerQuestion'] as int,
    remainingMatchesToday: json['remainingMatchesToday'] as int,
    questions: [for (final q in json['questions'] as List) MatchQuestion.fromJson(q as Json)],
  );

  final String id;
  final Duration timeLeft;
  final int secondsPerQuestion;
  final int remainingMatchesToday;
  final List<MatchQuestion> questions;
}

class MatchAnswer {
  const MatchAnswer({
    required this.questionId,
    required this.selectedOption,
    required this.seconds,
  });

  final int questionId;

  /// Süre dolduysa null.
  final int? selectedOption;

  /// Aşağı yuvarlanmış tam saniye.
  final int seconds;

  Json toJson() => {
    'questionId': questionId,
    'selectedOption': selectedOption,
    'responseTimeSeconds': seconds,
  };
}

class AnswerResult {
  const AnswerResult({
    required this.questionId,
    required this.selectedOption,
    required this.correctOption,
    required this.isCorrect,
    required this.basePoints,
    required this.speedBonus,
    required this.streakBonus,
    required this.totalPoints,
    required this.explanation,
  });

  factory AnswerResult.fromJson(Json json) => AnswerResult(
    questionId: json['questionId'] as int,
    selectedOption: json['selectedOption'] as int?,
    correctOption: json['correctOption'] as int,
    isCorrect: json['isCorrect'] as bool,
    basePoints: json['basePoints'] as int,
    speedBonus: json['speedBonus'] as int,
    streakBonus: json['streakBonus'] as int,
    totalPoints: json['totalPoints'] as int,
    explanation: json['explanation'] as String,
  );

  final int questionId;
  final int? selectedOption;
  final int correctOption;
  final bool isCorrect;
  final int basePoints;
  final int speedBonus;
  final int streakBonus;
  final int totalPoints;
  final String explanation;
}

class MatchResult {
  const MatchResult({
    required this.score,
    required this.correctCount,
    required this.weeklyScore,
    required this.weeklyRank,
    required this.answers,
  });

  factory MatchResult.fromJson(Json json) => MatchResult(
    score: json['matchScore'] as int,
    correctCount: json['correctCount'] as int,
    weeklyScore: json['weeklyScore'] as int,
    weeklyRank: json['weeklyRank'] as int?,
    answers: [for (final a in json['answers'] as List) AnswerResult.fromJson(a as Json)],
  );

  final int score;
  final int correctCount;
  final int weeklyScore;
  final int? weeklyRank;
  final List<AnswerResult> answers;
}
