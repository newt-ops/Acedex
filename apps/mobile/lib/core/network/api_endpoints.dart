class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://acedex-api.onrender.com';

  static const String loginPhone = '/api/v1/auth/login-phone';
  static const String registerPhone = '/api/v1/auth/register-phone';
  static const String checkPhone = '/api/v1/auth/check-phone';
  static const String me = '/api/v1/auth/me';
  static const String bootstrap = '/api/v1/bootstrap';
  static const String refresh = '/api/v1/auth/refresh';
  static const String mediaUpload = '/api/v1/media/upload';

  // Curriculum & Live Metrics
  static const String curriculumOfflineBundle =
      '/api/v1/curriculum/offline-bundle';
  static const String examCountdown = '/api/v1/curriculum/exam-countdown';
  static const String curriculumPulse = '/api/v1/curriculum/pulse';
  static String curriculumSubjects({int? grade, String? stream}) {
    final query = <String>[];
    if (grade != null) query.add('grade=$grade');
    if (stream != null && stream.isNotEmpty) query.add('stream=$stream');
    final q = query.isNotEmpty ? '?${query.join('&')}' : '';
    return '/api/v1/curriculum/subjects$q';
  }
  static String curriculumUnits({int grade = 12, required String subject}) =>
      '/api/v1/curriculum/units?grade=$grade&subject=$subject';
  static String unitNotes(String unitId) => '/api/v1/curriculum/units/$unitId/notes';
  static String unitAssessment(String unitId) => '/api/v1/curriculum/units/$unitId/assessment';
  static String unitQuestions(String unitId) => '/api/v1/curriculum/units/$unitId/questions';
  static const String assessmentsSubmit = '/api/v1/assessments/submit';
  static const String assessmentsHint = '/api/v1/assessments/hint';
  static String assessmentRecoveryBridge(String unitId) =>
      '/api/v1/assessments/unit/${Uri.encodeComponent(unitId)}/recovery-bridge';
  static String completeUnit(String unitId) => '/api/v1/study/units/$unitId/complete';
  static String updateUnitStatus(String unitId) => '/api/v1/study/units/$unitId/status';

  // AcedexCore Learning Algorithm
  static const String learningNextActions = '/api/v1/learning/next-actions';
  static const String learningReviews = '/api/v1/learning/reviews';
  static const String learningAdaptiveDrill = '/api/v1/learning/adaptive-drill';

  // Rewarded Ads & Monetization
  static const String adsConfig = '/api/v1/ads/config';
  static const String adsStatus = '/api/v1/ads/status';
  static const String adsSessionStart = '/api/v1/ads/session/start';
  static const String adsRewardClaim = '/api/v1/ads/reward/claim';

  // Ace Coins Economy & Rewards Store
  static const String economyWallet = '/api/v1/economy/wallet';
  static const String economySpend = '/api/v1/economy/spend';
  static const String economyAchievements = '/api/v1/economy/achievements';
  static const String economyClaimAchievement =
      '/api/v1/economy/achievements/claim';

  // Live Progress & Performance Analytics
  static const String progressAnalytics = '/api/v1/progress/analytics';
  static const String progressTasks = '/api/v1/progress/tasks';
  static const String progressStreakCheckIn = '/api/v1/progress/streak/check-in';

  // Study Challenge Calendar (30/60/90/Custom Days)
  static const String challenges = '/api/v1/challenges';
  static String challengeById(String id) => '/api/v1/challenges/$id';
  static String challengeDay(String id, int dayNumber) =>
      '/api/v1/challenges/$id/days/$dayNumber';

  // Mock Exams & Print-Ready EUEE Booklets
  static String mockExams({String? stream}) {
    if (stream != null && stream.isNotEmpty) {
      return '/api/v1/mock-exams?stream=${Uri.encodeQueryComponent(stream)}';
    }
    return '/api/v1/mock-exams';
  }
  static String mockExamUnlock(String examCode) =>
      '/api/v1/mock-exams/${Uri.encodeComponent(examCode.toUpperCase())}/unlock';
  static String mockExamPaper(String examCode) =>
      '/api/v1/mock-exams/${Uri.encodeComponent(examCode.toUpperCase())}/paper';
  static String mockExamSubmit(String examCode) =>
      '/api/v1/mock-exams/${Uri.encodeComponent(examCode.toUpperCase())}/submit';
  static String mockExamAttempts(String examCode) =>
      '/api/v1/mock-exams/${Uri.encodeComponent(examCode.toUpperCase())}/attempts';

  // AI Cross-Grade Topic Study & Gemini Planner
  static const String topicProgram = '/api/v1/topics/program';
  static const String topicsOfflineBundle = '/api/v1/topics/offline-bundle';
  static String subjectTopicModules(String subjectCode) =>
      '/api/v1/topics/subjects/${subjectCode.toUpperCase()}/modules';
  static String topicModuleProgress(String moduleId) =>
      '/api/v1/topics/modules/$moduleId/progress';
  static String topicUnitMastery(String unitCode) =>
      '/api/v1/topics/units/${unitCode.toUpperCase()}/mastery';

  // Public Team & Beta Tester Credits
  static const String credits = '/api/v1/credits';

  // Public Gender-Scoped Profile Avatar Presets (Apple Memojis)
  static String avatarPresets({String? gender}) {
    if (gender != null && gender.trim().isNotEmpty) {
      final clean = gender.trim().toLowerCase() == 'female' ? 'female' : 'male';
      return '/api/v1/avatar-presets?gender=$clean';
    }
    return '/api/v1/avatar-presets';
  }

  // Acedex Store & Update Check
  static String storeAppLatest({
    String slug = 'acedex',
    required int versionCode,
    String? abi,
  }) {
    final params = <String>['versionCode=$versionCode'];
    if (abi != null && abi.isNotEmpty) {
      params.add('abi=${Uri.encodeQueryComponent(abi)}');
    }
    return '/api/v1/store/apps/$slug/latest?${params.join('&')}';
  }
}
