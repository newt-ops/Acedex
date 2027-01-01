import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/ads/ads.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/economy/economy.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/offline/offline_vault_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../../mock_exams/screens/mock_exams_hub_screen.dart';
import '../models/study_models.dart';
import '../services/study_curriculum_helper.dart';
import '../widgets/curriculum_hero_card.dart';
import '../widgets/grade_track_sheet.dart';
import '../widgets/smart_notes_reader_sheet.dart';
import '../widgets/subject_pill_rail_and_search.dart';
import '../widgets/syllabus_unit_accordion.dart';
import '../widgets/topic_drill_engine_sheet.dart';
import '../widgets/unit_quick_notes_sheet.dart';

/// Clean Apple-Style Study & Curriculum Inside Screen (Tab 1: Study)
///
/// Supports EUEE Multi-Grade Access (Grades 9 to 12) with Stream Filtering:
/// - Real-time Subject & Unit loading across Grades 9, 10, 11, and 12
/// - Natural Science students access Natural + Common subjects across all grades
/// - Social Science students access Social + Common subjects across all grades
/// - 15-Question Unit Assessment Engine with authentic database questions
/// - Bottom padding set to 130px to scroll clear of concave floating navigation bar.
class StudyScreen extends StatefulWidget {
  final UserProfile? user;
  final int reloadToken;
  final Map<String, SubjectCurriculum>? initialCurriculum;

  const StudyScreen({
    super.key,
    this.user,
    this.reloadToken = 0,
    this.initialCurriculum,
  });

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  // In-memory mutable curriculum store populated dynamically via API
  Map<String, SubjectCurriculum> _curriculumMap = {};
  String _activeSubjectId = 'physics';
  int _selectedGrade = 12;
  late String _studentStream;
  String _selectedFilter = 'all'; // 'all', 'progress', 'bookmarked'
  bool _isGridView = true;
  bool _isLoading = false;
  String? _loadingUnitsSubjectId;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedGrade = widget.user?.grade ?? 12;
    _studentStream = widget.user?.stream ?? 'natural';
    unawaited(_loadViewModePreference());
    AuthStorage.instance.completedUnitsNotifier.addListener(
      _onExternalUnitCompletionsChanged,
    );
    unawaited(AuthStorage.instance.getCompletedUnits());
    unawaited(EconomyService.instance.loadCachedUnlockedAssessments());
    if (EconomyService.instance.walletNotifier.value == null) {
      unawaited(EconomyService.instance.syncWalletSilent());
    }
    if (widget.initialCurriculum != null && widget.initialCurriculum!.isNotEmpty) {
      _curriculumMap = Map.from(widget.initialCurriculum!);
      _activeSubjectId = _curriculumMap.keys.first;
      _isLoading = false;
    } else {
      _isLoading = true;
      unawaited(_fetchLiveCurriculum());
    }
  }

  @override
  void dispose() {
    AuthStorage.instance.completedUnitsNotifier.removeListener(
      _onExternalUnitCompletionsChanged,
    );
    super.dispose();
  }

  Future<void> _loadViewModePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool('acedex_study_grid_view');
      if (saved != null && mounted && saved != _isGridView) {
        setState(() => _isGridView = saved);
      }
    } catch (_) {}
  }

  void _onToggleViewMode(bool isGrid) {
    if (_isGridView == isGrid) return;
    setState(() => _isGridView = isGrid);
    unawaited(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('acedex_study_grid_view', isGrid);
      } catch (_) {}
    }());
  }

  /// Keeps Tab 1 (StudyScreen) units synchronized in real time when units are
  /// mastered or unmarked inside Tab 2 (AI Topic Modules).
  void _onExternalUnitCompletionsChanged() {
    if (!mounted || _curriculumMap.isEmpty) return;
    final completedSet = AuthStorage.instance.completedUnitsNotifier.value;
    var anyChanged = false;

    final updatedMap = <String, SubjectCurriculum>{};
    for (final entry in _curriculumMap.entries) {
      final subj = entry.value;
      var subjChanged = false;
      final updatedUnits = subj.units.map((u) {
        final unitCode = u.resolvedUnitCode(subj.subjectCode);
        final shouldComplete =
            completedSet.contains(u.id) || completedSet.contains(unitCode);
        if (u.isCompleted != shouldComplete) {
          subjChanged = true;
          anyChanged = true;
          return u.copyWith(isCompleted: shouldComplete);
        }
        return u;
      }).toList();

      if (subjChanged) {
        final total = updatedUnits.length;
        final done = updatedUnits.where((u) => u.isCompleted).length;
        final newMastery =
            total > 0 ? ((done / total) * 100).round().clamp(0, 100) : 0;
        updatedMap[entry.key] = subj.copyWith(
          units: updatedUnits,
          mastery: newMastery,
        );
      } else {
        updatedMap[entry.key] = subj;
      }
    }

    if (anyChanged) {
      setState(() {
        _curriculumMap = updatedMap;
      });
    }
  }

  SubjectCurriculum get _activeSubject =>
      _curriculumMap[_activeSubjectId] ??
      (_curriculumMap.isNotEmpty
          ? _curriculumMap.values.first
          : const SubjectCurriculum(
              id: 'physics',
              name: 'Physics',
              mastery: 0,
              lastTopicId: 'phy-u1',
              iconData: HugeIcons.strokeRoundedAtom01,
              color: AppColors.emerald,
              units: [],
            ));

  int _getBookmarkedCount(SubjectCurriculum subj) {
    int count = 0;
    for (final unit in subj.units) {
      count += unit.topics.where((t) => t.bookmarked).length;
    }
    return count;
  }

  String _getLastTopicLabel(SubjectCurriculum subj) {
    for (final unit in subj.units) {
      if (unit.id == subj.lastTopicId || unit.code == subj.lastTopicId) {
        return '${unit.code} • ${unit.title}';
      }
      for (final topic in unit.topics) {
        if (topic.id == subj.lastTopicId) {
          return '${unit.code} • ${topic.title}';
        }
      }
    }
    if (subj.units.isNotEmpty) {
      final firstUnit = subj.units.first;
      return '${firstUnit.code} • ${firstUnit.title}';
    }
    return 'Unit 1 • Introduction';
  }

  void _recalculateSubjectMastery(SubjectCurriculum subj) {
    final total = subj.units.length;
    final done = subj.units.where((u) => u.isCompleted).length;
    final newMastery =
        total > 0 ? ((done / total) * 100).round().clamp(0, 100) : 0;
    _curriculumMap[subj.id] = subj.copyWith(mastery: newMastery);
  }

  void _onSelectGrade(int grade) {
    if (_selectedGrade == grade) return;
    setState(() {
      _selectedGrade = grade;
      _curriculumMap.clear();
      _isLoading = true;
      _errorMessage = null;
    });
    _fetchLiveCurriculum();
  }

  @override
  void didUpdateWidget(StudyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.user?.stream != oldWidget.user?.stream) {
      _studentStream = widget.user?.stream ?? 'natural';
      _curriculumMap.clear();
      _isLoading = true;
      _errorMessage = null;
      _fetchLiveCurriculum();
    } else if (widget.reloadToken != oldWidget.reloadToken) {
      _isLoading = true;
      _errorMessage = null;
      unawaited(_fetchLiveCurriculum(forceSkeleton: true));
    }
  }

  void _handleOpenUnitQuickNotes(StudyUnit unit) {
    UnitQuickNotesSheet.show(
      context,
      unit: unit,
      subject: _activeSubject,
      onCompleteAndUnlockAssessment: () {
        if (!unit.isCompleted) {
          _toggleUnitCompletion(unit.id);
        }
        _handleTakeUnitAssessment(unit);
      },
    );
  }

  /// Synchronize curriculum subjects and active subject's units before
  /// dismissing the skeleton (prevents two-stage spinner flicker).
  Future<void> _fetchLiveCurriculum({bool forceSkeleton = false}) async {
    final grade = _selectedGrade;
    final stream = _studentStream;

    if (forceSkeleton || _curriculumMap.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = true;
          _errorMessage = null;
        });
      }
    }

    try {
      final subjRes = await ApiClient.instance
          .get(
            ApiEndpoints.curriculumSubjects(grade: grade, stream: stream),
            requiresAuth: false,
          )
          .timeout(const Duration(seconds: 7));
      final subjData = subjRes['data'] ?? subjRes;
      if (subjData is List && subjData.isNotEmpty) {
        await _applySubjectsList(subjData);
      }
    } catch (e) {
      debugPrint('[StudyScreen] Network fetch error: $e');
      final offlineSubjects = await OfflineVaultService.instance.getSubjects(
        grade: grade,
        stream: stream,
      );
      if (offlineSubjects != null && offlineSubjects.isNotEmpty) {
        await _applySubjectsList(offlineSubjects);
      } else if (mounted && _curriculumMap.isEmpty) {
        setState(() {
          _errorMessage =
              'Unable to connect to database. Please check your internet connection.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _applySubjectsList(List<dynamic> subjData) async {
    final newMap = StudyCurriculumHelper.buildSubjectsMap(
      subjData,
      studentStream: _studentStream,
      existingMap: _curriculumMap,
    );

    if (newMap.isNotEmpty && mounted) {
      setState(() {
        _curriculumMap = newMap;
        if (!_curriculumMap.containsKey(_activeSubjectId)) {
          _activeSubjectId = _curriculumMap.keys.first;
        }
        _loadingUnitsSubjectId = _activeSubjectId;
      });

      await _fetchUnitsForSubject(_activeSubject);
      if (mounted) {
        setState(() => _loadingUnitsSubjectId = null);
      }
    }
  }

  Future<void> _fetchUnitsForSubject(SubjectCurriculum subj) async {
    final grade = _selectedGrade;
    try {
      final res = await ApiClient.instance.get(
        ApiEndpoints.curriculumUnits(grade: grade, subject: subj.subjectCode),
        requiresAuth: true,
      );
      final unitsData = res['data'] ?? res;
      if (unitsData is List && unitsData.isNotEmpty) {
        await _applyUnitsList(unitsData, subj);
      } else {
        await _loadOfflineOrFallbackUnits(subj, grade);
      }
    } catch (e) {
      debugPrint('[StudyScreen] Error fetching units for ${subj.name}: $e');
      await _loadOfflineOrFallbackUnits(subj, grade);
    }
  }

  Future<void> _applyUnitsList(
    List<dynamic> unitsData,
    SubjectCurriculum subj,
  ) async {
    final parsed = StudyCurriculumHelper.buildUnitsList(
      unitsData,
      subject: subj,
      grade: _selectedGrade,
      locallyCompleted: AuthStorage.instance.completedUnitsNotifier.value,
    );

    if (parsed.completedIds.isNotEmpty) {
      unawaited(
        AuthStorage.instance.setUnitCompletions(parsed.completedIds, true),
      );
    }
    if (parsed.uncompletedIds.isNotEmpty) {
      unawaited(
        AuthStorage.instance.setUnitCompletions(parsed.uncompletedIds, false),
      );
    }

    if (mounted) {
      setState(() {
        _curriculumMap[subj.id] = subj.copyWith(
          units: parsed.units,
          mastery: parsed.masteryPct,
        );
      });
    }
  }

  Future<void> _loadOfflineOrFallbackUnits(
    SubjectCurriculum subj,
    int grade,
  ) async {
    final offlineUnits = await OfflineVaultService.instance.getUnits(
      grade: grade,
      subjectCode: subj.subjectCode,
      stream: _studentStream,
    );
    if (offlineUnits != null && offlineUnits.isNotEmpty) {
      await _applyUnitsList(offlineUnits, subj);
      return;
    }

    if (subj.units.isEmpty && mounted) {
      final fallbackUnits = _resolveFallbackUnits(subj.subjectCode, grade);
      final doneCount = fallbackUnits.where((u) => u.isCompleted).length;
      final masteryPct = fallbackUnits.isNotEmpty
          ? ((doneCount / fallbackUnits.length) * 100).round().clamp(0, 100)
          : 0;
      setState(() {
        _curriculumMap[subj.id] = subj.copyWith(
          units: fallbackUnits,
          mastery: masteryPct,
        );
      });
    }
  }

  void _toggleTopicCompletion(String topicId) {
    final subj = _activeSubject;
    final updatedUnits = subj.units.map((u) {
      final updatedTopics = u.topics.map((t) {
        if (t.id == topicId) {
          return t.copyWith(completed: !t.completed);
        }
        return t;
      }).toList();
      return u.copyWith(topics: updatedTopics);
    }).toList();

    final updatedSubj = subj.copyWith(units: updatedUnits);
    setState(() {
      _curriculumMap[subj.id] = updatedSubj;
      _recalculateSubjectMastery(_curriculumMap[subj.id]!);
    });
  }

  void _toggleUnitCompletion(String unitId) {
    final subj = _activeSubject;
    final unit = subj.units.firstWhere(
      (u) => u.id == unitId,
      orElse: () => subj.units.first,
    );
    final targetState = !unit.isCompleted;

    final updatedUnits = subj.units.map((u) {
      if (u.id == unitId) {
        final updatedTopics = u.topics
            .map((t) => t.copyWith(completed: targetState))
            .toList();
        return u.copyWith(isCompleted: targetState, topics: updatedTopics);
      }
      return u;
    }).toList();

    final updatedSubj = subj.copyWith(units: updatedUnits);
    setState(() {
      _curriculumMap[subj.id] = updatedSubj;
      _recalculateSubjectMastery(_curriculumMap[subj.id]!);
    });

    final unitCode = unit.resolvedUnitCode(subj.subjectCode);
    unawaited(AuthStorage.instance.setUnitCompletion(unitId, targetState));
    unawaited(AuthStorage.instance.setUnitCompletion(unitCode, targetState));
    unawaited(AuthStorage.instance.addDailyFocusMinutes(targetState ? 15 : -15));
    unawaited(
      OfflineVaultService.instance.updateUnitStudyLocal(
        unitIdOrCode: unitCode,
        studyStatus: targetState ? 'completed' : 'not_started',
        completed: targetState,
        stream: _studentStream,
      ),
    );

    // Persist real user status directly in database or enqueue to offline outbox
    final statusPayload = {'status': targetState ? 'completed' : 'not_started'};
    unawaited(
      ApiClient.instance
          .post(
            ApiEndpoints.updateUnitStatus(unitCode),
            body: statusPayload,
            requiresAuth: true,
          )
          .then((res) {
            final data = (res['data'] as Map<String, dynamic>?) ?? res;
            final coinsAwarded = (data['coinsAwarded'] as num?)?.toInt();
            final newBalance = (data['newCoinBalance'] as num?)?.toInt();
            if (coinsAwarded != null || newBalance != null) {
              EconomyService.instance.applyServerBalanceUpdate(
                coinsAwarded: coinsAwarded,
                newCoinBalance: newBalance,
              );
              if (mounted && coinsAwarded != null && coinsAwarded > 0) {
                AcedexToast.show(
                  context,
                  message: '+$coinsAwarded Ace Coins earned!',
                  type: AcedexToastType.success,
                );
              }
            }
          })
          .catchError((_) async {
            await OfflineOutboxService.instance.enqueue(
              type: 'unit_status',
              method: 'POST',
              endpoint: ApiEndpoints.updateUnitStatus(unitCode),
              body: statusPayload,
            );
          }),
    );
  }

  Future<void> _handleUnlockUnitAssessment(StudyUnit unit) async {
    final subj = _activeSubject;
    final unitCode = unit.resolvedUnitCode(subj.subjectCode);

    await EconomyService.instance.loadCachedUnlockedAssessments();
    if (!EconomyService.instance.isAssessmentUnlocked(unitCode) &&
        EconomyService.instance.walletNotifier.value == null) {
      await EconomyService.instance.syncWalletSilent();
    }
    if (!mounted) return;

    if (EconomyService.instance.isAssessmentUnlocked(unitCode)) {
      AcedexToast.show(
        context,
        message: '${unit.code} Assessment is unlocked! Tap Take Assessment to begin.',
        type: AcedexToastType.success,
      );
      return;
    }

    unawaited(
      AcedexUnlockChoiceSheet.show(
        context,
        title: 'Unlock ${unit.code} Assessment',
        subtitle:
            'Pay 15 Ace Coins (AC) once to permanently unlock ${unit.code} Assessment (or watch 1 rewarded ad). Earn +5 AC when you pass (≥70%)!',
        itemKey: 'unit_assessment',
        coinCost: 15,
        targetUnitId: unitCode,
        adRewardType: AcedexRewardType.bonusCoins,
      ).then((unlocked) {
        if (!mounted || !unlocked) return;
        EconomyService.instance.markAssessmentUnlocked(unitCode);
        AcedexToast.show(
          context,
          message: '${unit.code} Assessment unlocked! Tap Take Assessment to begin.',
          type: AcedexToastType.success,
        );
      }),
    );
  }

  Future<void> _handleTakeUnitAssessment(StudyUnit unit) async {
    final subj = _activeSubject;
    final unitCode = unit.resolvedUnitCode(subj.subjectCode);
    final unitId = unit.id;

    List<DrillQuestionItem> assessmentQuestions = [];

    final candidateEndpoints = <String>[
      ApiEndpoints.unitAssessment(unitId),
      if (unitId != unitCode) ApiEndpoints.unitAssessment(unitCode),
      ApiEndpoints.unitQuestions(unitId),
      if (unitId != unitCode) ApiEndpoints.unitQuestions(unitCode),
    ];

    for (final endpoint in candidateEndpoints) {
      try {
        final res = await ApiClient.instance.get(endpoint, requiresAuth: false);
        final data = res['data'] ?? res;
        if (data is List && data.isNotEmpty) {
          assessmentQuestions = StudyCurriculumHelper.parseQuestions(
            data,
            unit,
            unitCode,
          );
          break;
        }
      } catch (_) {}
    }

    if (assessmentQuestions.isEmpty) {
      final offlineQs =
          await OfflineVaultService.instance.getUnitAssessmentQuestions(
        unitCode,
        stream: _studentStream,
      );
      if (offlineQs != null && offlineQs.isNotEmpty) {
        assessmentQuestions = StudyCurriculumHelper.parseQuestions(
          offlineQs,
          unit,
          unitCode,
        );
      }
    }

    if (!mounted) return;

    if (assessmentQuestions.isEmpty) {
      AcedexToast.show(
        context,
        message: 'Sync offline pack first to practice offline.',
        type: AcedexToastType.warning,
      );
      return;
    }

    // Check if this specific unit's assessment is already permanently unlocked (pay 10 AC once per unit)
    await EconomyService.instance.loadCachedUnlockedAssessments();
    if (!EconomyService.instance.isAssessmentUnlocked(unitCode) &&
        EconomyService.instance.walletNotifier.value == null) {
      await EconomyService.instance.syncWalletSilent();
    }
    if (!mounted) return;

    if (!EconomyService.instance.isAssessmentUnlocked(unitCode)) {
      // Enforce one-time 15 AC unlock fee for this unit (or Watch 1 Rewarded Ad for +10 AC)
      final unlocked = await AcedexUnlockChoiceSheet.show(
        context,
        title: 'Unlock ${unit.code} Assessment',
        subtitle:
            'Pay 15 Ace Coins (AC) once to permanently unlock ${unit.code} Assessment (or watch 1 rewarded ad). Earn +5 AC when you pass (≥70%)!',
        itemKey: 'unit_assessment',
        coinCost: 15,
        targetUnitId: unitCode,
        adRewardType: AcedexRewardType.bonusCoins,
      );
      if (!mounted || !unlocked) return;
      EconomyService.instance.markAssessmentUnlocked(unitCode);
    }

    TopicDrillEngineSheet.show(
      context,
      questions: assessmentQuestions,
      headerBadge: '${subj.name} • 15-Q Assessment',
      headerTitle: '${unit.code}: ${unit.title}',
      subject: subj,
      unitCode: unitCode,
      onDrillCompleted: (score, total, boost) {
        final updatedUnits = subj.units.map((u) {
          if (u.id == unit.id) {
            return u.copyWith(
              isCompleted: true,
              assessmentScore: score,
            );
          }
          return u;
        }).toList();

        final updatedSubj = subj.copyWith(
          units: updatedUnits,
        );

        setState(() {
          _curriculumMap[subj.id] = updatedSubj;
          _recalculateSubjectMastery(_curriculumMap[subj.id]!);
        });
        unawaited(AuthStorage.instance.setUnitCompletion(unit.id, true));
        unawaited(AuthStorage.instance.setUnitCompletion(unitCode, true));
      },
      onAssessmentCompletedWithAnswers: (answers, durationSeconds) {
        final focusMins = math.max(1, (durationSeconds / 60).round());
        unawaited(AuthStorage.instance.addDailyFocusMinutes(focusMins));
        final attemptId =
            'ATT-$unitCode-${DateTime.now().microsecondsSinceEpoch}';
        final submitBody = <String, dynamic>{
          'unitId': unitCode,
          'attemptId': attemptId,
          'answers': answers,
          'durationSeconds': durationSeconds,
        };

        unawaited(
          ApiClient.instance
              .post(
                ApiEndpoints.assessmentsSubmit,
                body: submitBody,
                requiresAuth: true,
              )
              .then((res) {
                EconomyService.instance.markAssessmentUnlocked(unitCode);
                final data = (res['data'] as Map<String, dynamic>?) ?? res;
                final coinsAwarded = (data['coinsAwarded'] as num?)?.toInt();
                final recoveryCoins = (data['recoveryCoinsAwarded'] as num?)?.toInt() ?? 0;
                final xpAwarded = (data['xpAwarded'] as num?)?.toInt() ?? 0;
                final coinsSpent = (data['coinsSpent'] as num?)?.toInt();
                final newBalance = (data['newCoinBalance'] as num?)?.toInt();
                if (coinsAwarded != null || newBalance != null) {
                  EconomyService.instance.applyServerBalanceUpdate(
                    coinsAwarded: coinsAwarded,
                    newCoinBalance: newBalance,
                  );
                }
                if (!mounted) return;
                if (coinsAwarded != null && coinsAwarded > 0) {
                  final parts = <String>['+$coinsAwarded AC'];
                  if (recoveryCoins > 0) parts.add('+$recoveryCoins recovery');
                  if (xpAwarded > 0) parts.add('+$xpAwarded XP');
                  AcedexToast.show(
                    context,
                    message: parts.join(' • '),
                    type: AcedexToastType.success,
                  );
                } else if (xpAwarded > 0) {
                  AcedexToast.show(
                    context,
                    message: '+$xpAwarded XP',
                    type: AcedexToastType.info,
                  );
                } else if (coinsSpent != null && coinsSpent > 0) {
                  AcedexToast.show(
                    context,
                    message: '-$coinsSpent AC • Unit assessment entry',
                    type: AcedexToastType.info,
                  );
                }
              })
              .catchError((err) async {
                final isNetErr = err is ApiException ? err.isNetworkError : true;
                if (isNetErr) {
                  await OfflineVaultService.instance.gradeAssessmentOffline(
                    unitIdOrCode: unitCode,
                    attemptId: attemptId,
                    durationSeconds: durationSeconds,
                    answers: answers,
                    stream: _studentStream,
                  );
                  await OfflineOutboxService.instance.enqueue(
                    id: attemptId,
                    type: 'assessment_submit',
                    method: 'POST',
                    endpoint: ApiEndpoints.assessmentsSubmit,
                    body: submitBody,
                  );
                }
              }),
        );
      },
    );
  }

  void _toggleTopicBookmark(String topicId) {
    final subj = _activeSubject;
    final updatedUnits = subj.units.map((u) {
      final updatedTopics = u.topics.map((t) {
        if (t.id == topicId) {
          return t.copyWith(bookmarked: !t.bookmarked);
        }
        return t;
      }).toList();
      return u.copyWith(topics: updatedTopics);
    }).toList();

    setState(() {
      _curriculumMap[subj.id] = subj.copyWith(units: updatedUnits);
    });
  }

  void _toggleUnitExpand(String unitId) {
    final subj = _activeSubject;
    final updatedUnits = subj.units.map((u) {
      if (u.id == unitId) {
        return u.copyWith(expanded: !u.expanded);
      }
      return u;
    }).toList();

    setState(() {
      _curriculumMap[subj.id] = updatedUnits.isNotEmpty
          ? subj.copyWith(units: updatedUnits)
          : subj;
    });
  }

  StudyTopic? _findTopicById(String topicId) {
    for (final subj in _curriculumMap.values) {
      for (final unit in subj.units) {
        for (final topic in unit.topics) {
          if (topic.id == topicId) return topic;
        }
      }
    }
    return null;
  }

  void _launchNotesSheet(StudyTopic topic) {
    final subj = _activeSubject;
    setState(() {
      _curriculumMap[subj.id] = subj.copyWith(lastTopicId: topic.id);
    });

    SmartNotesReaderSheet.show(
      context,
      topic: topic,
      subject: _activeSubject,
      onToggleBookmark: () => _toggleTopicBookmark(topic.id),
      onToggleComplete: () => _toggleTopicCompletion(topic.id),
      onDrillTopic: () {
        final unit = subj.units.firstWhere(
          (u) => u.topics.any((t) => t.id == topic.id),
          orElse: () => subj.units.first,
        );
        _handleTakeUnitAssessment(unit);
      },
    );
  }

  Widget _buildEditorialHeader(ThemeData theme, bool isDark, Color primaryColor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Left: Clean Screen Title
        Expanded(
          child: Text(
            'Study',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
              height: 1.1,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),

        // Right: Grade Pull-Down Pill
        AcedexBounceable(
          onTap: () {
            GradeTrackSheet.show(
              context,
              selectedGrade: _selectedGrade,
              stream: _studentStream,
              registeredGrade: widget.user?.grade,
              onSelectGrade: _onSelectGrade,
            );
          },
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: isDark ? 0.20 : 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: primaryColor.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedGraduationCap,
                  color: primaryColor,
                  size: 15,
                ),
                const SizedBox(width: 6),
                Text(
                  'Grade $_selectedGrade',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 17,
                  color: primaryColor,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  List<StudyUnit> _resolveFallbackUnits(String subjectCode, int grade) {
    final Map<String, List<Map<String, String>>> defaults = {
      'PHY': [
        {'code': 'U1', 'title': 'Application of Physics in Other Fields', 'weight': '14% EUEE'},
        {'code': 'U2', 'title': 'Two-dimensional Motion', 'weight': '22% EUEE'},
        {'code': 'U3', 'title': 'Fluid Mechanics', 'weight': '18% EUEE'},
        {'code': 'U4', 'title': 'Electromagnetism', 'weight': '28% EUEE'},
        {'code': 'U5', 'title': 'Basics of Electronics', 'weight': '18% EUEE'},
      ],
      'MAT': [
        {'code': 'U1', 'title': 'Sequences and Series', 'weight': '20% EUEE'},
        {'code': 'U2', 'title': 'Introductions to Calculus', 'weight': '32% EUEE'},
        {'code': 'U3', 'title': 'Statistics', 'weight': '22% EUEE'},
        {'code': 'U4', 'title': 'Introduction to Linear Programming', 'weight': '12% EUEE'},
        {'code': 'U5', 'title': 'Mathematical Applications in Business', 'weight': '14% EUEE'},
      ],
      'CHE': [
        {'code': 'U1', 'title': 'Acid-Base Equilibria', 'weight': '26% EUEE'},
        {'code': 'U2', 'title': 'Electrochemistry', 'weight': '28% EUEE'},
        {'code': 'U3', 'title': 'Industrial Chemistry', 'weight': '18% EUEE'},
        {'code': 'U4', 'title': 'Polymers & Macromolecules', 'weight': '16% EUEE'},
        {'code': 'U5', 'title': 'Environmental Chemistry', 'weight': '12% EUEE'},
      ],
      'BIO': [
        {'code': 'U1', 'title': 'Application of Biology', 'weight': '18% EUEE'},
        {'code': 'U2', 'title': 'Microorganisms & Disease', 'weight': '22% EUEE'},
        {'code': 'U3', 'title': 'Energy Transformation', 'weight': '28% EUEE'},
        {'code': 'U4', 'title': 'Evolution & Genetics', 'weight': '20% EUEE'},
        {'code': 'U5', 'title': 'Human Nervous & Endocrine Systems', 'weight': '12% EUEE'},
      ],
      'ECO': [
        {'code': 'U1', 'title': 'Macroeconomic Indicators & GDP', 'weight': '25% EUEE'},
        {'code': 'U2', 'title': 'Aggregate Demand & Supply', 'weight': '22% EUEE'},
        {'code': 'U3', 'title': 'Fiscal & Monetary Policy', 'weight': '20% EUEE'},
        {'code': 'U4', 'title': 'International Trade & Payments', 'weight': '18% EUEE'},
        {'code': 'U5', 'title': 'Ethiopian Economic Reforms', 'weight': '15% EUEE'},
      ],
      'GEO': [
        {'code': 'U1', 'title': 'Major Geological Processes', 'weight': '24% EUEE'},
        {'code': 'U2', 'title': 'Climate Change & Agro-Ecological Zones', 'weight': '26% EUEE'},
        {'code': 'U3', 'title': 'Sustainable Resource Management', 'weight': '18% EUEE'},
        {'code': 'U4', 'title': 'Population Policies & Urbanization', 'weight': '18% EUEE'},
        {'code': 'U5', 'title': 'GIS & Remote Sensing Applications', 'weight': '14% EUEE'},
      ],
      'HIS': [
        {'code': 'U1', 'title': 'Development of Capitalism & Nationalism', 'weight': '20% EUEE'},
        {'code': 'U2', 'title': 'Africa & the Colonial Experience', 'weight': '24% EUEE'},
        {'code': 'U3', 'title': 'Social & Political Developments in Ethiopia', 'weight': '26% EUEE'},
        {'code': 'U4', 'title': 'World Wars & Cold War Era', 'weight': '16% EUEE'},
        {'code': 'U5', 'title': 'Post-1991 Ethiopia & Regional Integration', 'weight': '14% EUEE'},
      ],
    };

    final list = defaults[subjectCode] ?? defaults['PHY']!;
    return list.map((item) {
      final code = item['code']!;
      final title = item['title']!;
      final weight = item['weight']!;
      final unitCode = '$subjectCode-G${grade.toString().padLeft(2, '0')}-$code';
      final isDone = AuthStorage.instance.completedUnitsNotifier.value.contains(unitCode);
      return StudyUnit(
        id: unitCode,
        code: code,
        unitCode: unitCode,
        title: title,
        examWeight: '$weight • 15 Questions',
        expanded: false,
        topics: const [],
        isCompleted: isDone,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    // Full-screen shimmer skeleton until both subjects and active units finish
    if (_isLoading && (_curriculumMap.isEmpty || _activeSubject.units.isEmpty)) {
      return AcedexStudySkeleton(isGridMode: _isGridView);
    }

    // Error State
    if (_errorMessage != null && _curriculumMap.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 60),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedAlertCircle,
                    color: isDark ? AppColors.darkError : AppColors.error,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Curriculum Unavailable',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isDark ? AppColors.darkSecondaryText : AppColors.lightSecondaryText,
                ),
              ),
              const SizedBox(height: 18),
              AcedexBounceable(
                onTap: _fetchLiveCurriculum,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.accentDark : AppColors.emerald,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Retry Connection',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final subj = _activeSubject;
    final subjectsList = _curriculumMap.values.toList();
    final bookmarkedCount = _getBookmarkedCount(subj);
    final lastTopicLabel = _getLastTopicLabel(subj);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: MediaQuery.paddingOf(context).top + 10,
        bottom: MediaQuery.paddingOf(context).bottom + 156,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 0. Editorial Header (Title + Grade Selector)
          _buildEditorialHeader(theme, isDark, primaryColor),

          const SizedBox(height: 12),

          // 1. Subject Switcher & Filter Bar
          SubjectPillRailAndSearch(
            subjects: subjectsList,
            activeSubjectId: _activeSubjectId,
            onSelectSubject: (id) async {
              setState(() => _activeSubjectId = id);
              if (_curriculumMap[id]?.units.isEmpty ?? true) {
                setState(() => _loadingUnitsSubjectId = id);
                await _fetchUnitsForSubject(_curriculumMap[id]!);
                if (mounted) {
                  setState(() => _loadingUnitsSubjectId = null);
                }
              }
            },
            activeFilter: _selectedFilter,
            onFilterChanged: (filter) {
              setState(() => _selectedFilter = filter);
            },
            bookmarkedCount: bookmarkedCount,
          ),

          const SizedBox(height: 12),

          // 3. Compact Next Action Bar
          CurriculumHeroCard(
            subject: subj,
            grade: _selectedGrade,
            lastTopicLabel: lastTopicLabel,
            ctaLabel: 'Explore',
            onResumeNote: () async {
              if (subj.units.isNotEmpty) {
                final targetUnit = subj.units.firstWhere(
                  (u) => u.id == subj.lastTopicId || u.code == subj.lastTopicId,
                  orElse: () => subj.units.first,
                );
                await _handleTakeUnitAssessment(targetUnit);
              }
            },
          ),

          const SizedBox(height: 12),

          // 3.5 Mock Exams Entry Card
          AcedexBounceable(
            key: const Key('study_mock_exams_entry_card'),
            scaleFactor: 0.98,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => MockExamsHubScreen(user: widget.user),
                ),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.cardBackground(context),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border(context)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: 3.5,
                      child: ColoredBox(color: primaryColor),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.accentSoftDark
                                  : AppColors.accentSoftLight,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedFile02,
                              color: primaryColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              'Mock Exams',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            color: isDark
                                ? AppColors.darkSubtext
                                : AppColors.lightSubtext,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 4. Syllabus Units (2-column Grid default with Grid/List toggle)
          SyllabusUnitAccordion(
            subject: subj,
            isGridMode: _isGridView,
            onToggleViewMode: _onToggleViewMode,
            isLoading: _loadingUnitsSubjectId == subj.id || (_isLoading && subj.units.isEmpty),
            searchQuery: '',
            activeFilter: _selectedFilter,
            showNotesButton: FeatureFlags.enableSmartNotes,
            onToggleUnitExpand: _toggleUnitExpand,
            onToggleUnitComplete: _toggleUnitCompletion,
            onToggleTopicComplete: _toggleTopicCompletion,
            onOpenNotes: (topicId) {
              final topic = _findTopicById(topicId);
              if (topic != null) {
                _launchNotesSheet(topic);
              }
            },
            onOpenUnitQuickNotes: _handleOpenUnitQuickNotes,
            onUnlockUnitAssessment: _handleUnlockUnitAssessment,
            onTakeUnitAssessment: _handleTakeUnitAssessment,
            onResetFilters: () {
              setState(() {
                _selectedFilter = 'all';
              });
            },
          ),
        ],
      ),
    );
  }
}
