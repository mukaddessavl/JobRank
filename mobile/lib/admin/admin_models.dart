import '../api/models.dart';

class AdminProfession {
  const AdminProfession({
    required this.id,
    required this.name,
    required this.leaderTitle,
    required this.isActive,
    required this.userCount,
    required this.questionCount,
    required this.isPlayable,
  });

  factory AdminProfession.fromJson(Json json) => AdminProfession(
    id: json['id'] as int,
    name: json['name'] as String,
    leaderTitle: json['leaderTitle'] as String,
    isActive: json['isActive'] as bool,
    userCount: json['userCount'] as int,
    questionCount: json['questionCount'] as int,
    isPlayable: json['isPlayable'] as bool,
  );

  final int id;
  final String name;
  final String leaderTitle;
  final bool isActive;
  final int userCount;
  final int questionCount;
  final bool isPlayable;
}

/// [id] yeni soruda null olur.
class AdminQuestion {
  const AdminQuestion({
    this.id,
    required this.topic,
    required this.difficulty,
    required this.text,
    required this.options,
    required this.correctOption,
    required this.explanation,
    required this.isActive,
  });

  factory AdminQuestion.fromJson(Json json) => AdminQuestion(
    id: json['id'] as int,
    topic: json['topic'] as String,
    difficulty: json['difficulty'] as String,
    text: json['text'] as String,
    options: (json['options'] as List).cast<String>(),
    correctOption: json['correctOption'] as int,
    explanation: json['explanation'] as String,
    isActive: json['isActive'] as bool,
  );

  final int? id;
  final String topic;
  final String difficulty;
  final String text;
  final List<String> options;
  final int correctOption;
  final String explanation;
  final bool isActive;

  Json toJson() => {
    'topic': topic,
    'difficulty': difficulty,
    'text': text,
    'options': options,
    'correctOption': correctOption,
    'explanation': explanation,
    'isActive': isActive,
  };
}

typedef DifficultyStock = ({String difficulty, int active, int required});

class QuestionOverview {
  const QuestionOverview({required this.professionName, required this.stock, required this.topics});

  factory QuestionOverview.fromJson(Json json) => QuestionOverview(
    professionName: json['professionName'] as String,
    stock: [
      for (final row in (json['stock'] as List).cast<Json>())
        (
          difficulty: row['difficulty'] as String,
          active: row['activeCount'] as int,
          required: row['requiredCount'] as int,
        ),
    ],
    topics: (json['topics'] as List).cast<String>(),
  );

  final String professionName;
  final List<DifficultyStock> stock;
  final List<String> topics;

  bool get isPlayable => stock.every((s) => s.active >= s.required);
}

class AdminUser {
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    required this.profession,
  });

  factory AdminUser.fromJson(Json json) => AdminUser(
    id: json['id'] as String,
    displayName: json['displayName'] as String,
    email: json['email'] as String,
    role: UserRole.parse(json['role']),
    profession: Profession.parse(json['profession']),
  );

  final String id;
  final String displayName;
  final String email;
  final UserRole role;
  final Profession? profession;
}
