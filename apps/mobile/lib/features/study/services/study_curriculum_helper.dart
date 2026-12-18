import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../models/study_models.dart';

/// Stateless helper functions for mapping curriculum API/offline payloads into
/// typed Study screen models cleanly without inflating UI widget classes.
class StudyCurriculumHelper {
  StudyCurriculumHelper._();

  static List<List<dynamic>> resolveSubjectIcon(String code) {
    switch (code) {
      case 'PHY':
        return HugeIcons.strokeRoundedAtom01;
      case 'MAT':
        return HugeIcons.strokeRoundedCalculate;
      case 'CHE':
        return HugeIcons.strokeRoundedTestTube01;
      case 'BIO':
        return HugeIcons.strokeRoundedDna01;
      case 'ENG':
        return HugeIcons.strokeRoundedBookOpen01;
      case 'ECO':
        return HugeIcons.strokeRoundedAnalytics01;
      case 'GEO':
        return HugeIcons.strokeRoundedMapsLocation01;
      case 'HIS':
        return HugeIcons.strokeRoundedHourglass;
      default:
        return HugeIcons.strokeRoundedBook02;
    }
  }

  static Color resolveSubjectColor(String code) {
    switch (code) {
      case 'PHY':
        return AppColors.emerald;
      case 'MAT':
        return const Color(0xFF2563EB);
      case 'CHE':
        return const Color(0xFF0D9488);
      case 'BIO':
        return const Color(0xFF16A34A);
      case 'ENG':
        return const Color(0xFFEA580C);
      case 'ECO':
        return const Color(0xFFCA8A04);
      case 'GEO':
        return const Color(0xFF0284C7);
      case 'HIS':
        return const Color(0xFF9333EA);
      default:
        return AppColors.emerald;
    }
  }

  static Map<String, SubjectCurriculum> buildSubjectsMap(
    List<dynamic> subjData, {
    required String? studentStream,
    required Map<String, SubjectCurriculum> existingMap,
  }) {
    final Map<String, SubjectCurriculum> newMap = {};

    for (final s in subjData) {
      final streamCategory = (s['streamCategory'] as String? ?? '').toLowerCase();
      if (streamCategory.isNotEmpty) {
        if (studentStream == 'natural' && streamCategory == 'social') continue;
        if (studentStream == 'social' && streamCategory == 'natural') continue;
      }

      final code = (s['code'] as String? ?? '').toUpperCase();
      final name = s['name'] as String? ?? '';
      final slug = (s['slug'] as String? ?? name.toLowerCase()).trim();
      final existing = existingMap[slug] ?? existingMap[code.toLowerCase()];

      newMap[slug] = SubjectCurriculum(
        id: slug,
        name: name,
        mastery: existing?.mastery ?? 0,
        lastTopicId: existing?.lastTopicId ?? '$slug-u1',
        iconData: existing?.iconData ?? resolveSubjectIcon(code),
        color: existing?.color ?? resolveSubjectColor(code),
        units: existing?.units ?? [],
      );
    }

    return newMap;
  }

  static ({
    List<StudyUnit> units,
    List<String> completedIds,
    List<String> uncompletedIds,
    int masteryPct,
  }) buildUnitsList(
    List<dynamic> unitsData, {
    required SubjectCurriculum subject,
    required int grade,
    required Set<String> locallyCompleted,
  }) {
    final completedIds = <String>[];
    final uncompletedIds = <String>[];

    final units = unitsData.map((raw) {
      final unitNum = raw['unitNumber'] as int? ?? 1;
      final code = 'U$unitNum';
      final unitCode = raw['code'] as String? ??
          '${subject.subjectCode}-G${grade.toString().padLeft(2, '0')}-U${unitNum.toString().padLeft(2, '0')}';
      final title = raw['title'] as String? ?? 'Unit $unitNum';
      final qCount = raw['questionCount'] as int? ?? 15;
      final unitId = raw['_id'] as String? ?? unitCode;
      final hasServerStatus =
          raw.containsKey('isStudyCompleted') || raw.containsKey('passed');
      final serverDone =
          raw['isStudyCompleted'] == true || raw['passed'] == true;
      final isDone = hasServerStatus
          ? serverDone
          : (locallyCompleted.contains(unitId) ||
                locallyCompleted.contains(unitCode));

      if (hasServerStatus) {
        if (serverDone) {
          completedIds..add(unitId)..add(unitCode);
        } else {
          uncompletedIds..add(unitId)..add(unitCode);
        }
      }

      final bestScore = raw['bestScore'] as int?;
      return StudyUnit(
        id: unitId,
        code: code,
        unitCode: unitCode,
        title: title,
        examWeight: '$qCount Questions',
        expanded: false,
        topics: const [],
        isCompleted: isDone,
        assessmentScore: bestScore != null && bestScore > 0 ? bestScore : null,
      );
    }).toList();

    final doneCount = units.where((u) => u.isCompleted).length;
    final masteryPct = units.isNotEmpty
        ? ((doneCount / units.length) * 100).round().clamp(0, 100)
        : 0;

    return (
      units: units,
      completedIds: completedIds,
      uncompletedIds: uncompletedIds,
      masteryPct: masteryPct,
    );
  }

  static List<DrillQuestionItem> parseQuestions(
    List<dynamic> data,
    StudyUnit unit,
    String unitCode,
  ) {
    return data.map((raw) {
      final optionsRaw = raw['options'] as List? ?? [];
      final optionsList = optionsRaw.map((o) {
        if (o is Map) {
          return '${o['id']}. ${o['text']}';
        }
        return o.toString();
      }).toList();

      final correctOpt = raw['correctOptionId'] as String? ?? 'A';
      final correctIdx = correctOpt == 'B'
          ? 1
          : (correctOpt == 'C' ? 2 : (correctOpt == 'D' ? 3 : 0));

      return DrillQuestionItem(
        topicCode: raw['id'] ?? raw['externalId'] ?? unitCode,
        difficulty: (raw['difficulty'] as String? ?? 'Standard'),
        q: raw['question'] as String? ?? '',
        options: optionsList,
        correctIndex: correctIdx,
        explanation: raw['explanation'] as String? ?? '',
        topicTitle: '${unit.code} • ${unit.title}',
        sourceReference: raw['sourceReference'] as String?,
      );
    }).toList();
  }
}
