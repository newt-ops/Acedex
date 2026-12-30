/// Dart models for Acedex Mock Exams & Print-Ready EUEE Booklets.
class MockExamDifficultyProfile {
  final int easy;
  final int medium;
  final int challenging;

  const MockExamDifficultyProfile({
    this.easy = 0,
    this.medium = 0,
    this.challenging = 0,
  });

  factory MockExamDifficultyProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const MockExamDifficultyProfile();
    return MockExamDifficultyProfile(
      easy: (json['easy'] as num?)?.toInt() ?? 0,
      medium: (json['medium'] as num?)?.toInt() ?? 0,
      challenging: (json['challenging'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'easy': easy,
        'medium': medium,
        'challenging': challenging,
      };
}

class MockExamOption {
  final String id; // 'A' | 'B' | 'C' | 'D'
  final String text;

  const MockExamOption({required this.id, required this.text});

  factory MockExamOption.fromJson(Map<String, dynamic> json) {
    return MockExamOption(
      id: (json['id'] as String?) ?? 'A',
      text: (json['text'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'text': text};
}

class MockExamSection {
  final String id;
  final String title;
  final String directions;
  final String? passage;

  const MockExamSection({
    required this.id,
    required this.title,
    this.directions = '',
    this.passage,
  });

  factory MockExamSection.fromJson(Map<String, dynamic> json) {
    return MockExamSection(
      id: (json['id'] as String?) ?? 'sec-1',
      title: (json['title'] as String?) ?? '',
      directions: (json['directions'] as String?) ?? '',
      passage: json['passage'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'directions': directions,
        if (passage != null) 'passage': passage,
      };
}

class MockExamQuestion {
  final int number;
  final String externalId;
  final String? sectionId;
  final String unitTopic;
  final String difficulty;
  final String question;
  final List<MockExamOption> options;
  final String sourceReference;
  final String correctOptionId;
  final String explanation;

  const MockExamQuestion({
    required this.number,
    required this.externalId,
    this.sectionId,
    this.unitTopic = '',
    this.difficulty = 'medium',
    required this.question,
    required this.options,
    this.sourceReference = '',
    this.correctOptionId = 'A',
    this.explanation = '',
  });

  factory MockExamQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'] as List<dynamic>? ?? [];
    return MockExamQuestion(
      number: (json['number'] as num?)?.toInt() ?? 1,
      externalId: (json['externalId'] as String?) ?? '',
      sectionId: json['sectionId'] as String?,
      unitTopic: (json['unitTopic'] as String?) ?? '',
      difficulty: (json['difficulty'] as String?) ?? 'medium',
      question: (json['question'] as String?) ?? '',
      options: rawOptions
          .whereType<Map<String, dynamic>>()
          .map(MockExamOption.fromJson)
          .toList(),
      sourceReference: (json['sourceReference'] as String?) ?? '',
      correctOptionId: (json['correctOptionId'] as String?) ?? 'A',
      explanation: (json['explanation'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'externalId': externalId,
        if (sectionId != null) 'sectionId': sectionId,
        'unitTopic': unitTopic,
        'difficulty': difficulty,
        'question': question,
        'options': options.map((o) => o.toJson()).toList(),
        'sourceReference': sourceReference,
        'correctOptionId': correctOptionId,
        'explanation': explanation,
      };
}

class MockExamSummary {
  final String id;
  final String examCode;
  final String subjectCode;
  final String subjectName;
  final String streamCategory;
  final String title;
  final int versionNumber;
  final int durationMinutes;
  final int totalQuestions;
  final MockExamDifficultyProfile difficultyProfile;
  final int unlockCostCoins;
  final int passRewardCoins;
  final bool isUnlocked;
  final int bestScore;
  final double bestPercentage;
  final int attemptsCount;
  final bool passed;
  final String? lastAttemptAt;

  const MockExamSummary({
    required this.id,
    required this.examCode,
    required this.subjectCode,
    required this.subjectName,
    required this.streamCategory,
    required this.title,
    required this.versionNumber,
    required this.durationMinutes,
    required this.totalQuestions,
    this.difficultyProfile = const MockExamDifficultyProfile(),
    this.unlockCostCoins = 50,
    this.passRewardCoins = 15,
    this.isUnlocked = false,
    this.bestScore = 0,
    this.bestPercentage = 0,
    this.attemptsCount = 0,
    this.passed = false,
    this.lastAttemptAt,
  });

  String get formattedDuration {
    final h = durationMinutes ~/ 60;
    final m = durationMinutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  MockExamSummary copyWith({
    bool? isUnlocked,
    int? bestScore,
    double? bestPercentage,
    int? attemptsCount,
    bool? passed,
    String? lastAttemptAt,
  }) {
    return MockExamSummary(
      id: id,
      examCode: examCode,
      subjectCode: subjectCode,
      subjectName: subjectName,
      streamCategory: streamCategory,
      title: title,
      versionNumber: versionNumber,
      durationMinutes: durationMinutes,
      totalQuestions: totalQuestions,
      difficultyProfile: difficultyProfile,
      unlockCostCoins: unlockCostCoins,
      passRewardCoins: passRewardCoins,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      bestScore: bestScore ?? this.bestScore,
      bestPercentage: bestPercentage ?? this.bestPercentage,
      attemptsCount: attemptsCount ?? this.attemptsCount,
      passed: passed ?? this.passed,
      lastAttemptAt: lastAttemptAt ?? this.lastAttemptAt,
    );
  }

  factory MockExamSummary.fromJson(Map<String, dynamic> json) {
    return MockExamSummary(
      id: (json['id'] as String?) ?? '',
      examCode: (json['examCode'] as String?) ?? '',
      subjectCode: (json['subjectCode'] as String?) ?? '',
      subjectName: (json['subjectName'] as String?) ?? '',
      streamCategory: (json['streamCategory'] as String?) ?? 'common',
      title: (json['title'] as String?) ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 150,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      difficultyProfile: MockExamDifficultyProfile.fromJson(
        json['difficultyProfile'] as Map<String, dynamic>?,
      ),
      unlockCostCoins: (json['unlockCostCoins'] as num?)?.toInt() ?? 50,
      passRewardCoins: (json['passRewardCoins'] as num?)?.toInt() ?? 15,
      isUnlocked: json['isUnlocked'] == true,
      bestScore: (json['bestScore'] as num?)?.toInt() ?? 0,
      bestPercentage: (json['bestPercentage'] as num?)?.toDouble() ?? 0.0,
      attemptsCount: (json['attemptsCount'] as num?)?.toInt() ?? 0,
      passed: json['passed'] == true,
      lastAttemptAt: json['lastAttemptAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'examCode': examCode,
        'subjectCode': subjectCode,
        'subjectName': subjectName,
        'streamCategory': streamCategory,
        'title': title,
        'versionNumber': versionNumber,
        'durationMinutes': durationMinutes,
        'totalQuestions': totalQuestions,
        'difficultyProfile': difficultyProfile.toJson(),
        'unlockCostCoins': unlockCostCoins,
        'passRewardCoins': passRewardCoins,
        'isUnlocked': isUnlocked,
        'bestScore': bestScore,
        'bestPercentage': bestPercentage,
        'attemptsCount': attemptsCount,
        'passed': passed,
        if (lastAttemptAt != null) 'lastAttemptAt': lastAttemptAt,
      };
}

class MockExamSubjectGroup {
  final String subjectCode;
  final String subjectName;
  final String streamCategory;
  final int versionsCount;
  final int unlockedCount;
  final List<MockExamSummary> exams;

  const MockExamSubjectGroup({
    required this.subjectCode,
    required this.subjectName,
    required this.streamCategory,
    required this.versionsCount,
    required this.unlockedCount,
    required this.exams,
  });

  factory MockExamSubjectGroup.fromJson(Map<String, dynamic> json) {
    final rawExams = json['exams'] as List<dynamic>? ?? [];
    final exams = rawExams
        .whereType<Map<String, dynamic>>()
        .map(MockExamSummary.fromJson)
        .toList();
    return MockExamSubjectGroup(
      subjectCode: (json['subjectCode'] as String?) ?? '',
      subjectName: (json['subjectName'] as String?) ?? '',
      streamCategory: (json['streamCategory'] as String?) ?? 'common',
      versionsCount: (json['versionsCount'] as num?)?.toInt() ?? exams.length,
      unlockedCount: (json['unlockedCount'] as num?)?.toInt() ??
          exams.where((e) => e.isUnlocked).length,
      exams: exams,
    );
  }

  Map<String, dynamic> toJson() => {
        'subjectCode': subjectCode,
        'subjectName': subjectName,
        'streamCategory': streamCategory,
        'versionsCount': versionsCount,
        'unlockedCount': unlockedCount,
        'exams': exams.map((e) => e.toJson()).toList(),
      };
}

class MockExamPaper {
  final String id;
  final String examCode;
  final String subjectCode;
  final String subjectName;
  final String streamCategory;
  final String title;
  final int versionNumber;
  final int durationMinutes;
  final int totalQuestions;
  final MockExamDifficultyProfile difficultyProfile;
  final List<String> instructions;
  final List<MockExamSection> sections;
  final List<MockExamQuestion> questions;
  final bool isUnlocked;
  final int passRewardCoins;

  const MockExamPaper({
    required this.id,
    required this.examCode,
    required this.subjectCode,
    required this.subjectName,
    required this.streamCategory,
    required this.title,
    required this.versionNumber,
    required this.durationMinutes,
    required this.totalQuestions,
    this.difficultyProfile = const MockExamDifficultyProfile(),
    this.instructions = const [],
    this.sections = const [],
    required this.questions,
    this.isUnlocked = true,
    this.passRewardCoins = 15,
  });

  MockExamSection? sectionById(String? sectionId) {
    if (sectionId == null || sectionId.isEmpty) return null;
    for (final s in sections) {
      if (s.id == sectionId) return s;
    }
    return null;
  }

  factory MockExamPaper.fromJson(Map<String, dynamic> json) {
    return MockExamPaper(
      id: (json['id'] as String?) ?? '',
      examCode: (json['examCode'] as String?) ?? '',
      subjectCode: (json['subjectCode'] as String?) ?? '',
      subjectName: (json['subjectName'] as String?) ?? '',
      streamCategory: (json['streamCategory'] as String?) ?? 'common',
      title: (json['title'] as String?) ?? '',
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 1,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 150,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      difficultyProfile: MockExamDifficultyProfile.fromJson(
        json['difficultyProfile'] as Map<String, dynamic>?,
      ),
      instructions: (json['instructions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      sections: (json['sections'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MockExamSection.fromJson)
          .toList(),
      questions: (json['questions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MockExamQuestion.fromJson)
          .toList(),
      isUnlocked: json['isUnlocked'] != false,
      passRewardCoins: (json['passRewardCoins'] as num?)?.toInt() ?? 15,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'examCode': examCode,
        'subjectCode': subjectCode,
        'subjectName': subjectName,
        'streamCategory': streamCategory,
        'title': title,
        'versionNumber': versionNumber,
        'durationMinutes': durationMinutes,
        'totalQuestions': totalQuestions,
        'difficultyProfile': difficultyProfile.toJson(),
        'instructions': instructions,
        'sections': sections.map((s) => s.toJson()).toList(),
        'questions': questions.map((q) => q.toJson()).toList(),
        'isUnlocked': isUnlocked,
        'passRewardCoins': passRewardCoins,
      };
}

class MockExamGradedAnswer {
  final String externalId;
  final String? selectedOptionId;
  final String correctOptionId;
  final bool isCorrect;
  final String explanation;

  const MockExamGradedAnswer({
    required this.externalId,
    required this.selectedOptionId,
    required this.correctOptionId,
    required this.isCorrect,
    required this.explanation,
  });

  factory MockExamGradedAnswer.fromJson(Map<String, dynamic> json) {
    return MockExamGradedAnswer(
      externalId: (json['externalId'] as String?) ?? '',
      selectedOptionId: json['selectedOptionId'] as String?,
      correctOptionId: (json['correctOptionId'] as String?) ?? 'A',
      isCorrect: json['isCorrect'] == true,
      explanation: (json['explanation'] as String?) ?? '',
    );
  }
}

class MockExamResult {
  final String attemptId;
  final String examCode;
  final int score;
  final int totalQuestions;
  final double percentage;
  final bool passed;
  final int durationSeconds;
  final int coinsAwarded;
  final int? newCoinBalance;
  final List<MockExamGradedAnswer> answers;
  final String completedAt;
  final bool offlineGraded;

  const MockExamResult({
    required this.attemptId,
    required this.examCode,
    required this.score,
    required this.totalQuestions,
    required this.percentage,
    required this.passed,
    required this.durationSeconds,
    this.coinsAwarded = 0,
    this.newCoinBalance,
    required this.answers,
    required this.completedAt,
    this.offlineGraded = false,
  });

  factory MockExamResult.fromJson(Map<String, dynamic> json) {
    return MockExamResult(
      attemptId: (json['attemptId'] as String?) ?? '',
      examCode: (json['examCode'] as String?) ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0,
      passed: json['passed'] == true,
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      coinsAwarded: (json['coinsAwarded'] as num?)?.toInt() ?? 0,
      newCoinBalance: (json['newCoinBalance'] as num?)?.toInt(),
      answers: (json['answers'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(MockExamGradedAnswer.fromJson)
          .toList(),
      completedAt: (json['completedAt'] as String?) ?? '',
    );
  }
}

class MockExamDraft {
  final String examCode;
  final Map<String, String> answers;
  final Set<int> flaggedNumbers;
  final int remainingSeconds;
  final int currentIndex;

  const MockExamDraft({
    required this.examCode,
    required this.answers,
    required this.flaggedNumbers,
    required this.remainingSeconds,
    required this.currentIndex,
  });

  factory MockExamDraft.fromJson(Map<String, dynamic> json) {
    final rawAns = json['answers'] as Map<String, dynamic>? ?? {};
    final rawFlags = json['flaggedNumbers'] as List<dynamic>? ?? [];
    return MockExamDraft(
      examCode: (json['examCode'] as String?) ?? '',
      answers: rawAns.map((k, v) => MapEntry(k, v.toString())),
      flaggedNumbers: rawFlags
          .whereType<num>()
          .map((e) => e.toInt())
          .toSet(),
      remainingSeconds: (json['remainingSeconds'] as num?)?.toInt() ?? 0,
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'examCode': examCode,
        'answers': answers,
        'flaggedNumbers': flaggedNumbers.toList(),
        'remainingSeconds': remainingSeconds,
        'currentIndex': currentIndex,
      };
}

enum MockExamPdfMode {
  paperOnly,
  paperWithKey,
  answerKeyOnly,
}
