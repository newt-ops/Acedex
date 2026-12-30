import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/ads/ads.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/ui/ui.dart';
import '../../study/models/study_models.dart';
import '../../study/widgets/unit_quick_notes_sheet.dart';
import '../models/ai_study_models.dart';
import '../screens/ai_calibration_screen.dart';
import '../services/ai_study_service.dart';
import '../widgets/ai_module_detail_sheet.dart';
import '../widgets/ai_topic_workspace_view.dart';
import '../widgets/ai_welcome_view.dart';

enum _AiStudyPhase { welcome, workspace }

/// Tab 2: AI Cross-Grade Topic Study Program Screen.
///
/// Orchestrates Phase 0 ([AiWelcomeView]) and Phase 2 ([AiTopicWorkspaceView]),
/// pushing [AiCalibrationScreen] as a full-screen route (no header/footer bar)
/// when generating or recalibrating an AI study program.
class AiStudyScreen extends StatefulWidget {
  final UserProfile? user;
  final int reloadToken;
  final AiStudyRepository? repository;
  final AcedexAdsRepository? adsRepository;
  final AiTopicProgramOverview? initialOverview;
  final Map<String, List<TopicModuleItem>>? initialModulesBySubject;

  const AiStudyScreen({
    super.key,
    this.user,
    this.reloadToken = 0,
    this.repository,
    this.adsRepository,
    this.initialOverview,
    this.initialModulesBySubject,
  });

  @override
  State<AiStudyScreen> createState() => _AiStudyScreenState();
}

class _AiStudyScreenState extends State<AiStudyScreen> {
  late final AiStudyRepository _repository;

  _AiStudyPhase _phase = _AiStudyPhase.welcome;
  bool _initialLoading = true;
  bool _loadingModules = false;
  bool _isOfflineWithoutProgram = false;
  bool _retryingConnection = false;
  String? _modulesError;

  AiTopicProgramOverview? _overview;
  String _selectedSubjectCode = '';
  final ValueNotifier<int> _detailRevision = ValueNotifier<int>(0);
  final Map<String, List<TopicModuleItem>> _modulesBySubject = {};

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AiStudyService.instance;
    AuthStorage.instance.completedUnitsNotifier.addListener(
      _onExternalUnitCompletionsChanged,
    );

    if (widget.initialModulesBySubject != null) {
      _modulesBySubject.addAll(widget.initialModulesBySubject!);
    }

    if (widget.initialOverview != null) {
      _applyOverview(widget.initialOverview!);
      _initialLoading = false;
    } else {
      unawaited(_bootstrap());
    }
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (mounted) {
      _detailRevision.value++;
    }
  }

  @override
  void didUpdateWidget(AiStudyScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      unawaited(_bootstrap(forceSkeleton: true));
    }
  }

  @override
  void dispose() {
    AuthStorage.instance.completedUnitsNotifier.removeListener(
      _onExternalUnitCompletionsChanged,
    );
    _detailRevision.dispose();
    super.dispose();
  }

  void _onExternalUnitCompletionsChanged() {
    if (!mounted || _modulesBySubject.isEmpty) return;
    final completedSet = AuthStorage.instance.completedUnitsNotifier.value;
    var anyChanged = false;

    final updatedBySubject = <String, List<TopicModuleItem>>{};
    for (final entry in _modulesBySubject.entries) {
      var listChanged = false;
      final updatedList = entry.value.map((mod) {
        var modChanged = false;
        final updatedRefs = mod.references.map((r) {
          final code = r.unitCode.toUpperCase().trim();
          final shouldDone = completedSet.contains(code);
          if (r.isUnitCompleted != shouldDone) {
            modChanged = true;
            listChanged = true;
            anyChanged = true;
            return r.copyWith(isUnitCompleted: shouldDone);
          }
          return r;
        }).toList();
        return modChanged ? mod.copyWith(references: updatedRefs) : mod;
      }).toList();

      updatedBySubject[entry.key] = listChanged ? updatedList : entry.value;
    }

    if (anyChanged) {
      setState(() {
        _modulesBySubject
          ..clear()
          ..addAll(updatedBySubject);
      });
    }
  }

  Future<void> _bootstrap({bool forceSkeleton = false}) async {
    if (forceSkeleton && mounted && !_initialLoading) {
      setState(() => _initialLoading = true);
    }

    // Load cached overview into memory without dismissing skeleton prematurely;
    // wait for live API (capped at 7s) so nothing jumps after reveal.
    final cachedOverview = await _repository.getCachedOverview();
    if (cachedOverview != null && mounted && _overview == null) {
      _applyOverview(cachedOverview);
      if (_selectedSubjectCode.isNotEmpty) {
        final cachedMods = await _repository.getCachedSubjectModules(
          _selectedSubjectCode,
        );
        if (cachedMods != null && cachedMods.isNotEmpty) {
          _modulesBySubject[_selectedSubjectCode] = cachedMods;
        }
      }
    }

    try {
      final liveOverview = await _repository
          .fetchProgramOverview()
          .timeout(const Duration(seconds: 7));
      if (!mounted) return;
      _applyOverview(liveOverview);
      if (_phase == _AiStudyPhase.workspace &&
          _selectedSubjectCode.isNotEmpty) {
        await _loadSubjectModules(_selectedSubjectCode).timeout(
          const Duration(seconds: 7),
          onTimeout: () {},
        );
      }
      if (!mounted) return;
      setState(() {
        _initialLoading = false;
        _isOfflineWithoutProgram = false;
        _retryingConnection = false;
      });
    } catch (e) {
      if (!mounted) return;
      final hadProgram = _overview?.hasProgram ?? false;
      final isNetErr = e is ApiException ? e.isNetworkError : true;
      _overview ??= AiTopicProgramOverview(
        hasProgram: false,
        canGenerateToday: true,
        requiresAd: true,
        subjectSummaries: AiStudyPresets.subjectsForStream(widget.user?.stream)
            .map(
              (s) => AiTopicSubjectSummary(
                subjectCode: s.code,
                subjectName: s.name,
                totalModules: 10,
                completedModules: 0,
                masteryPercentage: 0,
                hasTopicBank: true,
              ),
            )
            .toList(),
      );
      setState(() {
        _initialLoading = false;
        _retryingConnection = false;
        _isOfflineWithoutProgram = !hadProgram && isNetErr;
      });
    }
  }

  Future<void> _retryConnection() async {
    if (_retryingConnection) return;
    setState(() => _retryingConnection = true);
    await _bootstrap();
  }

  void _applyOverview(AiTopicProgramOverview overview) {
    _overview = overview;
    if (overview.hasProgram && overview.program != null) {
      _phase = _AiStudyPhase.workspace;
      if (_selectedSubjectCode.isEmpty ||
          !overview.subjectSummaries.any(
            (s) =>
                s.subjectCode.toUpperCase() ==
                _selectedSubjectCode.toUpperCase(),
          )) {
        _selectedSubjectCode = overview.subjectSummaries.isNotEmpty
            ? overview.subjectSummaries.first.subjectCode
            : (overview.program!.calibration.weakSubjectCodes.isNotEmpty
                  ? overview.program!.calibration.weakSubjectCodes.first
                  : 'PHY');
      }
    } else {
      _phase = _AiStudyPhase.welcome;
    }
  }

  Future<void> _loadSubjectModules(String subjectCode) async {
    final normalized = subjectCode.toUpperCase().trim();
    if (normalized.isEmpty) return;

    setState(() {
      _selectedSubjectCode = normalized;
      _modulesError = null;
      _loadingModules = true;
    });

    if (!_modulesBySubject.containsKey(normalized)) {
      final cachedFirst = await _repository.getCachedSubjectModules(normalized);
      if (!mounted || _selectedSubjectCode != normalized) return;
      if (cachedFirst != null && cachedFirst.isNotEmpty) {
        setState(() {
          _modulesBySubject[normalized] = cachedFirst;
        });
      }
    }

    try {
      final modules = await _repository.fetchSubjectModules(normalized);
      if (!mounted) return;
      setState(() {
        _modulesBySubject[normalized] = modules;
        if (_selectedSubjectCode == normalized) {
          _modulesError = null;
          _loadingModules = false;
        }
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      final cached = await _repository.getCachedSubjectModules(normalized);
      if (!mounted) return;
      setState(() {
        if (cached != null && cached.isNotEmpty) {
          _modulesBySubject[normalized] = cached;
        }
        if (_selectedSubjectCode == normalized) {
          final hasAny =
              (_modulesBySubject[normalized] ?? const []).isNotEmpty;
          _modulesError = hasAny ? null : e.message;
          _loadingModules = false;
        }
      });
    } catch (_) {
      if (!mounted) return;
      final cached = await _repository.getCachedSubjectModules(normalized);
      if (!mounted) return;
      setState(() {
        if (cached != null && cached.isNotEmpty) {
          _modulesBySubject[normalized] = cached;
        }
        if (_selectedSubjectCode == normalized) {
          final hasAny =
              (_modulesBySubject[normalized] ?? const []).isNotEmpty;
          _modulesError = hasAny
              ? null
              : 'Unable to load topic modules for $normalized right now.';
          _loadingModules = false;
        }
      });
    }
  }

  Future<void> _openSubjectDetail(String subjectCode) async {
    final normalized = subjectCode.toUpperCase().trim();
    if (normalized.isEmpty) return;

    unawaited(_loadSubjectModules(normalized));

    await Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (ctx) => AiSubjectModulesScreen(
          revisionListenable: _detailRevision,
          getOverview: () =>
              _overview ??
              const AiTopicProgramOverview(
                hasProgram: false,
                canGenerateToday: true,
                requiresAd: true,
                subjectSummaries: [],
              ),
          subjectCode: normalized,
          getModules: () => _modulesBySubject[normalized] ?? const [],
          getIsLoadingModules: () =>
              _loadingModules &&
              _selectedSubjectCode.toUpperCase() == normalized,
          getModulesError: () =>
              _selectedSubjectCode.toUpperCase() == normalized
                  ? _modulesError
                  : null,
          onRetryLoadModules: () => _loadSubjectModules(normalized),
          onOpenModule: _openModuleDetail,
          onToggleModuleMastered: (mod, completed) =>
              _updateModuleProgress(mod, isCompleted: completed),
          onOpenQuickNotes: _openQuickNotesForReference,
        ),
      ),
    );
  }

  void _openQuickNotesForReference(
    TopicModuleItem module,
    TopicReadingReference ref,
  ) {
    final unit = StudyUnit(
      id: ref.unitCode,
      code: 'U${ref.unitNumber}',
      title: ref.unitTitle,
      examWeight: ref.pages,
      expanded: true,
      topics: const [],
      unitCode: ref.unitCode,
    );
    final subject = SubjectCurriculum(
      id: module.subjectCode.toLowerCase(),
      name: module.subjectName,
      mastery: module.progressPercentage,
      lastTopicId: module.moduleId,
      iconData: AiStudyPresets.iconForSubjectCode(module.subjectCode),
      color: Theme.of(context).colorScheme.primary,
      units: const [],
    );

    UnitQuickNotesSheet.show(
      context,
      unit: unit,
      subject: subject,
      primaryActionLabel: 'Done Reading Notes',
      onCompleteAndUnlockAssessment: () {},
    );
  }

  Future<void> _openDailyTask(AiDailyTaskItem task) async {
    final code = task.subjectCode.toUpperCase().trim();
    if (code.isEmpty) return;

    final loadFuture = (code != _selectedSubjectCode.toUpperCase() ||
            (_modulesBySubject[code] ?? const []).isEmpty)
        ? _loadSubjectModules(code)
        : Future<void>.value();

    unawaited(_openSubjectDetail(code));
    await loadFuture;

    if (!mounted) return;
    final list = _modulesBySubject[code] ?? const [];
    if (list.isEmpty) return;

    final match = list.firstWhere(
      (m) => m.moduleId.toUpperCase() == task.moduleId.toUpperCase(),
      orElse: () => list.first,
    );
    _openModuleDetail(match);
  }

  Future<TopicModuleItem?> _updateModuleProgress(
    TopicModuleItem target, {
    required bool isCompleted,
  }) async {
    try {
      final updated = await _repository.updateModuleProgress(
        moduleId: target.moduleId,
        existingModule: target,
        isCompleted: isCompleted,
      );

      if (!mounted) return updated;

      final code = updated.subjectCode.toUpperCase();
      final list = List<TopicModuleItem>.from(_modulesBySubject[code] ?? []);
      setState(() {
        final idx = list.indexWhere((m) => m.moduleId == updated.moduleId);
        if (idx != -1) {
          list[idx] = updated;
        } else {
          list.add(updated);
        }
        _modulesBySubject[code] = list;

        if (_overview != null) {
          final updatedSummaries = _overview!.subjectSummaries.map((s) {
            if (s.subjectCode.toUpperCase() != code) return s;
            final completedCount = list.where((m) => m.isCompleted).length;
            final avgPct = list.isEmpty
                ? s.masteryPercentage
                : (list.fold<int>(0, (acc, m) => acc + m.progressPercentage) /
                          list.length)
                      .round();
            return AiTopicSubjectSummary(
              subjectCode: s.subjectCode,
              subjectName: s.subjectName,
              totalModules: list.isNotEmpty ? list.length : s.totalModules,
              completedModules: completedCount,
              masteryPercentage: avgPct,
              priorityRank: s.priorityRank,
              hasTopicBank: s.hasTopicBank,
            );
          }).toList();

          _overview = AiTopicProgramOverview(
            hasProgram: _overview!.hasProgram,
            canGenerateToday: _overview!.canGenerateToday,
            nextAllowedAt: _overview!.nextAllowedAt,
            requiresAd: _overview!.requiresAd,
            program: _overview!.program,
            subjectSummaries: updatedSummaries,
          );
        }
      });

      unawaited(_repository.saveCachedSubjectModules(code, list));
      if (_overview != null) {
        unawaited(_repository.saveCachedOverview(_overview!));
      }

      unawaited(
        AuthStorage.instance.addDailyFocusMinutes(isCompleted ? 15 : -15),
      );

      if (mounted &&
          updated.coinsAwarded != null &&
          updated.coinsAwarded! > 0) {
        AcedexToast.show(
          context,
          message: '+${updated.coinsAwarded} Ace Coins earned!',
          type: AcedexToastType.success,
        );
      }

      return updated;
    } on ApiException catch (e) {
      if (mounted) {
        AcedexToast.show(
          context,
          message: e.message,
          type: AcedexToastType.error,
        );
      }
      return null;
    } catch (_) {
      if (mounted) {
        AcedexToast.show(
          context,
          message: 'Unable to save progress right now.',
          type: AcedexToastType.error,
        );
      }
      return null;
    }
  }

  Future<TopicModuleItem?> _toggleReferencedUnitMastery(
    TopicModuleItem target,
    TopicReadingReference ref,
    bool completed,
  ) async {
    final unitCode = ref.unitCode.toUpperCase().trim();
    try {
      await AuthStorage.instance.setUnitCompletion(unitCode, completed);

      final result = await _repository.toggleUnitMastery(
        unitCode: unitCode,
        completed: completed,
        moduleId: target.moduleId,
      );

      if (!mounted) return null;

      TopicModuleItem? refreshedTarget;
      final touchedSubjects = <String>{};

      setState(() {
        for (final entry in _modulesBySubject.entries) {
          var listChanged = false;
          final updatedList = entry.value.map((mod) {
            var modChanged = false;
            final updatedRefs = mod.references.map((r) {
              if (r.unitCode.toUpperCase().trim() == unitCode) {
                modChanged = true;
                return r.copyWith(isUnitCompleted: result.isStudyCompleted);
              }
              return r;
            }).toList();

            var nextMod = modChanged ? mod.copyWith(references: updatedRefs) : mod;

            if (mod.moduleId == target.moduleId &&
                (result.updatedModuleCompleted != null ||
                    result.updatedProgressPercentage != null)) {
              modChanged = true;
              nextMod = nextMod.copyWith(
                isCompleted: result.updatedModuleCompleted ?? nextMod.isCompleted,
                progressPercentage:
                    result.updatedProgressPercentage ?? nextMod.progressPercentage,
              );
            } else if (modChanged) {
              final refs = nextMod.references;
              final doneRefs = refs.where((r) => r.isUnitCompleted).length;
              final pct = nextMod.isCompleted
                  ? 100
                  : (refs.isNotEmpty
                        ? ((doneRefs / refs.length) * 100).round().clamp(0, 99)
                        : 0);
              nextMod = nextMod.copyWith(progressPercentage: pct);
            }

            if (modChanged) {
              listChanged = true;
            }
            if (nextMod.moduleId == target.moduleId) {
              refreshedTarget = nextMod;
            }
            return nextMod;
          }).toList();

          if (listChanged) {
            _modulesBySubject[entry.key] = updatedList;
            touchedSubjects.add(entry.key);
          }
        }

        if (_overview != null) {
          final targetCode = target.subjectCode.toUpperCase();
          final targetList = _modulesBySubject[targetCode] ?? const [];
          if (targetList.isNotEmpty) {
            final updatedSummaries = _overview!.subjectSummaries.map((s) {
              if (s.subjectCode.toUpperCase() != targetCode) return s;
              final completedCount = targetList.where((m) => m.isCompleted).length;
              final avgPct =
                  (targetList.fold<int>(0, (acc, m) => acc + m.progressPercentage) /
                          targetList.length)
                      .round();
              return AiTopicSubjectSummary(
                subjectCode: s.subjectCode,
                subjectName: s.subjectName,
                totalModules: targetList.length,
                completedModules: completedCount,
                masteryPercentage: avgPct,
                priorityRank: s.priorityRank,
                hasTopicBank: s.hasTopicBank,
              );
            }).toList();

            _overview = AiTopicProgramOverview(
              hasProgram: _overview!.hasProgram,
              canGenerateToday: _overview!.canGenerateToday,
              nextAllowedAt: _overview!.nextAllowedAt,
              requiresAd: _overview!.requiresAd,
              program: _overview!.program,
              subjectSummaries: updatedSummaries,
            );
          }
        }
      });

      for (final subjCode in touchedSubjects) {
        final list = _modulesBySubject[subjCode];
        if (list != null) {
          unawaited(_repository.saveCachedSubjectModules(subjCode, list));
        }
      }
      if (_overview != null) {
        unawaited(_repository.saveCachedOverview(_overview!));
      }

      unawaited(
        AuthStorage.instance.addDailyFocusMinutes(completed ? 15 : -15),
      );

      if (mounted &&
          result.coinsAwarded != null &&
          result.coinsAwarded! > 0) {
        AcedexToast.show(
          context,
          message: '+${result.coinsAwarded} Ace Coins earned!',
          type: AcedexToastType.success,
        );
      }

      return refreshedTarget;
    } on ApiException catch (e) {
      await AuthStorage.instance.setUnitCompletion(unitCode, !completed);
      if (mounted) {
        AcedexToast.show(
          context,
          message: e.message,
          type: AcedexToastType.error,
        );
      }
      return null;
    } catch (_) {
      await AuthStorage.instance.setUnitCompletion(unitCode, !completed);
      if (mounted) {
        AcedexToast.show(
          context,
          message: 'Unable to sync unit mastery right now.',
          type: AcedexToastType.error,
        );
      }
      return null;
    }
  }

  void _openModuleDetail(TopicModuleItem module) {
    AiModuleDetailSheet.show(
      context,
      module: module,
      onToggleMastered: (completed) =>
          _updateModuleProgress(module, isCompleted: completed),
      onToggleUnitMastery: (ref, completed) =>
          _toggleReferencedUnitMastery(module, ref, completed),
    );
  }

  /// Pushes the full-screen calibration route without app header or bottom nav bar.
  Future<void> _openFullScreenCalibration() async {
    final overview = _overview;
    final canGen = overview?.canGenerateToday ?? true;
    if (!canGen) {
      AcedexToast.show(
        context,
        message:
            'You can generate a new AI plan once per day. Resets tomorrow.',
        type: AcedexToastType.info,
      );
      return;
    }

    final generatedOverview = await Navigator.of(context, rootNavigator: true)
        .push<AiTopicProgramOverview>(
          MaterialPageRoute<AiTopicProgramOverview>(
            fullscreenDialog: true,
            builder: (_) => AiCalibrationScreen(
              user: widget.user,
              repository: _repository,
              adsRepository: widget.adsRepository,
              canGenerateToday: canGen,
              requiresAd: overview?.requiresAd ?? true,
              initialCalibration: overview?.program?.calibration,
            ),
          ),
        );

    if (!mounted || generatedOverview == null) return;
    setState(() {
      _applyOverview(generatedOverview);
      _phase = _AiStudyPhase.workspace;
    });
    if (_selectedSubjectCode.isNotEmpty) {
      unawaited(_loadSubjectModules(_selectedSubjectCode));
    }
  }

  @override
  Widget build(BuildContext context) {
    final overview =
        _overview ??
        const AiTopicProgramOverview(
          hasProgram: false,
          canGenerateToday: true,
          requiresAd: true,
          subjectSummaries: [],
        );

    final Widget content;
    switch (_phase) {
      case _AiStudyPhase.welcome:
        if (_isOfflineWithoutProgram) {
          content = AcedexNoInternetView(
            message: 'Connect to generate your AI plan',
            isRetrying: _retryingConnection,
            onRetry: _retryConnection,
          );
        } else {
          content = AiWelcomeView(
            user: widget.user,
            canGenerateToday: overview.canGenerateToday,
            requiresAd: overview.requiresAd,
            onStartCalibration: _openFullScreenCalibration,
          );
        }
        break;

      case _AiStudyPhase.workspace:
        final currentModules =
            _modulesBySubject[_selectedSubjectCode.toUpperCase()] ?? const [];
        content = AiTopicWorkspaceView(
          overview: overview,
          selectedSubjectCode: _selectedSubjectCode,
          isSubjectDetailOpen: false,
          modules: currentModules,
          isLoadingModules: _loadingModules,
          modulesError: _modulesError,
          onSelectSubject: _openSubjectDetail,
          onBackToProgram: null,
          onRetryLoadModules: () => _loadSubjectModules(_selectedSubjectCode),
          onOpenDailyTask: _openDailyTask,
          onOpenModule: _openModuleDetail,
          onToggleModuleMastered: (mod, completed) =>
              _updateModuleProgress(mod, isCompleted: completed),
          onOpenQuickNotes: _openQuickNotesForReference,
          onRecalibrate: _openFullScreenCalibration,
        );
        break;
    }

    return AcedexHydrationSwitcher(
      isLoading: _initialLoading,
      skeleton: const AcedexAiStudySkeleton(),
      child: content,
    );
  }
}
