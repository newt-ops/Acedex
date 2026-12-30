import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'acedex_shimmer.dart';

export 'acedex_shimmer.dart';

/// Unified zero-glow shimmer wrapper.
///
/// Replaces the legacy opacity pulse with [AcedexShimmerScope] so every
/// descendant bone sweeps smoothly in a single synchronized wave.
class AcedexSkeleton extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const AcedexSkeleton({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1350),
  });

  @override
  Widget build(BuildContext context) {
    return AcedexShimmerScope(
      duration: duration,
      child: child,
    );
  }
}

/// Unit Accordion / List Row Card Skeleton
class AcedexSkeletonUnitCard extends StatelessWidget {
  const AcedexSkeletonUnitCard({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: const Row(
        children: [
          AcedexSkeletonBox(width: 30, height: 30, borderRadius: 9),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AcedexSkeletonBox(width: 152, height: 12, borderRadius: 4),
                SizedBox(height: 6),
                Row(
                  children: [
                    AcedexSkeletonBox(width: 68, height: 9, borderRadius: 4),
                    SizedBox(width: 8),
                    AcedexSkeletonBox(width: 44, height: 9, borderRadius: 4),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          AcedexSkeletonBox(width: 24, height: 24, borderRadius: 7),
        ],
      ),
    );
  }
}

/// Generic Card Skeleton
class AcedexSkeletonCard extends StatelessWidget {
  final double height;

  const AcedexSkeletonCard({
    super.key,
    this.height = 92,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return Container(
      height: height,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AcedexSkeletonBox(width: 32, height: 32, borderRadius: 10),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AcedexSkeletonBox(width: 120, height: 11, borderRadius: 4),
                    SizedBox(height: 5),
                    AcedexSkeletonBox(width: 72, height: 9, borderRadius: 4),
                  ],
                ),
              ),
            ],
          ),
          Spacer(),
          AcedexSkeletonBox(width: double.infinity, height: 9, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Skeleton List Container
class AcedexSkeletonList extends StatelessWidget {
  final int itemCount;
  final double spacing;
  final Widget Function(BuildContext context, int index)? itemBuilder;

  const AcedexSkeletonList({
    super.key,
    this.itemCount = 4,
    this.spacing = 10,
    this.itemBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return AcedexSkeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(itemCount, (index) {
          final child = itemBuilder != null
              ? itemBuilder!(context, index)
              : const AcedexSkeletonUnitCard();
          return Padding(
            padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : spacing),
            child: child,
          );
        }),
      ),
    );
  }
}

/// Shared 2-column unit grid skeleton used by StudyScreen and AcedexStudySkeleton
class AcedexStudyUnitsSkeleton extends StatelessWidget {
  final bool isGridMode;
  final int itemCount;

  const AcedexStudyUnitsSkeleton({
    super.key,
    this.isGridMode = true,
    this.itemCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    final content = isGridMode
        ? _buildGrid(context)
        : Column(
            children: List.generate(
              itemCount,
              (index) => Padding(
                padding: EdgeInsets.only(bottom: index == itemCount - 1 ? 0 : 10),
                child: const AcedexSkeletonUnitCard(),
              ),
            ),
          );

    if (AcedexShimmerScope.maybeOf(context) != null) return content;
    return AcedexShimmerScope(child: content);
  }

  Widget _buildGrid(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);
    final rows = <Widget>[];
    for (int i = 0; i < itemCount; i += 2) {
      rows.add(
        Row(
          children: [
            Expanded(child: _UnitGridBone(cardBg: cardBg, border: border)),
            const SizedBox(width: 10),
            Expanded(
              child: i + 1 < itemCount
                  ? _UnitGridBone(cardBg: cardBg, border: border)
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
      if (i + 2 < itemCount) rows.add(const SizedBox(height: 10));
    }
    return Column(children: rows);
  }
}

class _UnitGridBone extends StatelessWidget {
  final Color cardBg;
  final Color border;

  const _UnitGridBone({required this.cardBg, required this.border});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 136,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AcedexSkeletonBox(width: 34, height: 22, borderRadius: 7),
              AcedexSkeletonCircle(size: 20),
            ],
          ),
          SizedBox(height: 14),
          AcedexSkeletonBox(width: double.infinity, height: 12, borderRadius: 4),
          SizedBox(height: 6),
          AcedexSkeletonBox(width: 82, height: 10, borderRadius: 4),
          Spacer(),
          AcedexSkeletonBox(width: 64, height: 8, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Home / Dashboard Screen Skeleton (Tab 0)
/// Matches: HeroCountdownCard (3 flip tiles) + 2×2 Curriculum Pulse + Study Plan
class AcedexDashboardSkeleton extends StatelessWidget {
  const AcedexDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 148),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Hero Countdown Card (3 split-flap tiles + readiness bar)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      AcedexSkeletonCircle(size: 7),
                      SizedBox(width: 7),
                      AcedexSkeletonBox(width: 132, height: 10, borderRadius: 4),
                      Spacer(),
                      AcedexSkeletonBox(width: 44, height: 10, borderRadius: 4),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(child: _flipTileBone()),
                      const SizedBox(width: 12),
                      Expanded(child: _flipTileBone()),
                      const SizedBox(width: 12),
                      Expanded(child: _flipTileBone()),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.only(top: 11),
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: border)),
                    ),
                    child: const Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            AcedexSkeletonBox(width: 68, height: 11, borderRadius: 4),
                            AcedexSkeletonBox(width: 82, height: 10, borderRadius: 4),
                          ],
                        ),
                        SizedBox(height: 7),
                        AcedexSkeletonBox(width: double.infinity, height: 6, borderRadius: 999),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 2. Curriculum Pulse 2×2 Grid
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 126, height: 14, borderRadius: 5),
                AcedexSkeletonBox(width: 52, height: 11, borderRadius: 4),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _pulseTileBone(cardBg, border)),
                const SizedBox(width: 10),
                Expanded(child: _pulseTileBone(cardBg, border)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _pulseTileBone(cardBg, border)),
                const SizedBox(width: 10),
                Expanded(child: _pulseTileBone(cardBg, border)),
              ],
            ),

            const SizedBox(height: 18),

            // 3. Today's Study Plan
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 140, height: 15, borderRadius: 5),
                AcedexSkeletonBox(width: 62, height: 26, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 10),
            ...List.generate(
              3,
              (index) => Padding(
                padding: EdgeInsets.only(bottom: index == 2 ? 0 : 9),
                child: Container(
                  height: 62,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: const Row(
                    children: [
                      AcedexSkeletonBox(width: 22, height: 22, borderRadius: 7),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AcedexSkeletonBox(width: 164, height: 11.5, borderRadius: 4),
                            SizedBox(height: 6),
                            AcedexSkeletonBox(width: 82, height: 9, borderRadius: 4),
                          ],
                        ),
                      ),
                      AcedexSkeletonBox(width: 42, height: 18, borderRadius: 999),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _flipTileBone() {
    return const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AcedexSkeletonBox(width: double.infinity, height: 72, borderRadius: 16),
        SizedBox(height: 7),
        AcedexSkeletonBox(width: 34, height: 8, borderRadius: 3),
      ],
    );
  }

  static Widget _pulseTileBone(Color cardBg, Color border) {
    return Container(
      height: 102,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AcedexSkeletonBox(width: 28, height: 28, borderRadius: 9),
              AcedexSkeletonBox(width: 40, height: 10, borderRadius: 4),
            ],
          ),
          Spacer(),
          AcedexSkeletonBox(width: 68, height: 19, borderRadius: 5),
          SizedBox(height: 6),
          AcedexSkeletonBox(width: 82, height: 9, borderRadius: 4),
        ],
      ),
    );
  }
}

/// Study Screen Skeleton (Tab 1)
/// Matches: Editorial Header + Subject Pill Rail + Hero Bar + Mock Exams Card + Units Grid/List
class AcedexStudySkeleton extends StatelessWidget {
  final bool isGridMode;

  const AcedexStudySkeleton({
    super.key,
    this.isGridMode = true,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + 10,
          bottom: MediaQuery.paddingOf(context).bottom + 156,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Editorial header + Grade selector pill
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 96, height: 26, borderRadius: 7),
                AcedexSkeletonBox(width: 94, height: 32, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 12),

            // Subject pill rail
            const SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  AcedexSkeletonBox(width: 86, height: 34, borderRadius: 999),
                  SizedBox(width: 8),
                  AcedexSkeletonBox(width: 96, height: 34, borderRadius: 999),
                  SizedBox(width: 8),
                  AcedexSkeletonBox(width: 90, height: 34, borderRadius: 999),
                  SizedBox(width: 8),
                  AcedexSkeletonBox(width: 84, height: 34, borderRadius: 999),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Compact Hero Next Action Bar
            Container(
              height: 76,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  AcedexSkeletonBox(width: 40, height: 40, borderRadius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AcedexSkeletonBox(width: 132, height: 12, borderRadius: 4),
                        SizedBox(height: 6),
                        AcedexSkeletonBox(width: 96, height: 9, borderRadius: 4),
                      ],
                    ),
                  ),
                  AcedexSkeletonBox(width: 68, height: 30, borderRadius: 999),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Mock Exams Left-Stripe Entry Card
            const AcedexSkeletonStripeCard(
              borderRadius: 18,
              padding: EdgeInsets.fromLTRB(16, 12, 14, 12),
              child: Row(
                children: [
                  AcedexSkeletonBox(width: 38, height: 38, borderRadius: 11),
                  SizedBox(width: 11),
                  Expanded(
                    child: AcedexSkeletonBox(width: 108, height: 13, borderRadius: 4),
                  ),
                  AcedexSkeletonBox(width: 18, height: 18, borderRadius: 5),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Section Header + View Toggle
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 102, height: 13, borderRadius: 4),
                AcedexSkeletonBox(width: 58, height: 28, borderRadius: 9),
              ],
            ),
            const SizedBox(height: 10),

            // Syllabus Units Grid / List
            AcedexStudyUnitsSkeleton(isGridMode: isGridMode, itemCount: 4),
          ],
        ),
      ),
    );
  }
}

/// AI Topic Study Program Skeleton (Tab 2)
/// Matches: Study Program Header + Focus Hero (w/ Up Next) + 2×2 Priority & Subjects Grids
class AcedexAiStudySkeleton extends StatelessWidget {
  const AcedexAiStudySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + 14,
          bottom: 132,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 164, height: 24, borderRadius: 6),
                AcedexSkeletonBox(width: 96, height: 30, borderRadius: 999),
              ],
            ),
            const SizedBox(height: 14),

            // Primary Focus Hero Card + Integrated Up Next Row
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 15, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            AcedexSkeletonBox(width: 88, height: 11, borderRadius: 4),
                            AcedexSkeletonBox(width: 72, height: 11, borderRadius: 4),
                          ],
                        ),
                        SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            AcedexSkeletonBox(width: 68, height: 28, borderRadius: 6),
                            SizedBox(width: 10),
                            AcedexSkeletonBox(width: 96, height: 12, borderRadius: 4),
                          ],
                        ),
                        SizedBox(height: 14),
                        Row(
                          children: [
                            AcedexSkeletonBox(width: 58, height: 10, borderRadius: 4),
                            SizedBox(width: 18),
                            AcedexSkeletonBox(width: 58, height: 10, borderRadius: 4),
                            Spacer(),
                            AcedexSkeletonBox(width: 86, height: 10, borderRadius: 4),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, thickness: 1, color: border),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        AcedexSkeletonBox(width: 30, height: 30, borderRadius: 9),
                        SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AcedexSkeletonBox(width: 148, height: 11.5, borderRadius: 4),
                              SizedBox(height: 5),
                              AcedexSkeletonBox(width: 86, height: 9, borderRadius: 4),
                            ],
                          ),
                        ),
                        AcedexSkeletonBox(width: 18, height: 18, borderRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Priority 2-col Grid
            const AcedexSkeletonBox(width: 66, height: 13, borderRadius: 4),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _subjectCardBone(cardBg, border)),
                const SizedBox(width: 10),
                Expanded(child: _subjectCardBone(cardBg, border)),
              ],
            ),
            const SizedBox(height: 18),

            // Other Subjects 2-col Grid
            const AcedexSkeletonBox(width: 108, height: 13, borderRadius: 4),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _subjectCardBone(cardBg, border)),
                const SizedBox(width: 10),
                Expanded(child: _subjectCardBone(cardBg, border)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Widget _subjectCardBone(Color cardBg, Color border) {
    return Container(
      height: 118,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(13, 13, 13, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AcedexSkeletonBox(width: 34, height: 34, borderRadius: 10),
                    AcedexSkeletonBox(width: 36, height: 16, borderRadius: 5),
                  ],
                ),
                SizedBox(height: 14),
                AcedexSkeletonBox(width: 84, height: 12, borderRadius: 4),
                SizedBox(height: 6),
                AcedexSkeletonBox(width: 68, height: 9, borderRadius: 4),
              ],
            ),
          ),
          const AcedexSkeletonBox(width: double.infinity, height: 3.5, borderRadius: 0),
        ],
      ),
    );
  }
}

/// Full-screen Subject Modules Skeleton (`AiSubjectModulesScreen`)
class AcedexAiModulesSkeleton extends StatelessWidget {
  const AcedexAiModulesSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AcedexShimmerScope(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.generate(
          4,
          (i) => Padding(
            padding: EdgeInsets.only(bottom: i == 3 ? 0 : 10),
            child: const AcedexSkeletonStripeCard(
              borderRadius: 18,
              padding: EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexSkeletonBox(width: 70, height: 16, borderRadius: 5),
                      AcedexSkeletonBox(width: 52, height: 12, borderRadius: 4),
                    ],
                  ),
                  SizedBox(height: 10),
                  AcedexSkeletonBox(width: 210, height: 13, borderRadius: 4),
                  SizedBox(height: 6),
                  AcedexSkeletonBox(width: 150, height: 10, borderRadius: 4),
                  SizedBox(height: 12),
                  AcedexSkeletonBox(width: double.infinity, height: 5, borderRadius: 999),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Progress Screen Skeleton (Tab 3)
/// Matches: Title + Segmented Switcher + Units Hero + EUEE Goal + Challenge + Chart + 4×7 Heatmap
class AcedexProgressSkeleton extends StatelessWidget {
  const AcedexProgressSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + 12,
          bottom: MediaQuery.paddingOf(context).bottom + 96,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            const Align(
              alignment: Alignment.centerLeft,
              child: AcedexSkeletonBox(width: 112, height: 26, borderRadius: 7),
            ),
            const SizedBox(height: 12),

            // 3-Tab Segmented Timeframe Switcher
            Container(
              height: 34,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  Expanded(child: AcedexSkeletonBox(height: 26, borderRadius: 8)),
                  SizedBox(width: 6),
                  Expanded(child: AcedexSkeletonBox(height: 26, borderRadius: 8)),
                  SizedBox(width: 6),
                  Expanded(child: AcedexSkeletonBox(height: 26, borderRadius: 8)),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 1: Units Covered Hero
            Container(
              height: 128,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  AcedexSkeletonCircle(size: 76),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AcedexSkeletonBox(width: 120, height: 14, borderRadius: 5),
                        SizedBox(height: 8),
                        AcedexSkeletonBox(width: 92, height: 11, borderRadius: 4),
                        SizedBox(height: 10),
                        AcedexSkeletonBox(width: double.infinity, height: 7, borderRadius: 999),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 2: EUEE Goal & Standing
            Container(
              height: 108,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AcedexSkeletonBox(width: 98, height: 11, borderRadius: 4),
                        SizedBox(height: 10),
                        AcedexSkeletonBox(width: 112, height: 24, borderRadius: 6),
                        SizedBox(height: 8),
                        AcedexSkeletonBox(width: 132, height: 9, borderRadius: 4),
                      ],
                    ),
                  ),
                  AcedexSkeletonBox(width: 78, height: 34, borderRadius: 999),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 3: Active Challenge Card
            const AcedexSkeletonStripeCard(
              height: 82,
              borderRadius: 20,
              padding: EdgeInsets.fromLTRB(17, 14, 14, 14),
              child: Row(
                children: [
                  AcedexSkeletonBox(width: 40, height: 40, borderRadius: 12),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AcedexSkeletonBox(width: 136, height: 13, borderRadius: 4),
                        SizedBox(height: 6),
                        AcedexSkeletonBox(width: 96, height: 10, borderRadius: 4),
                      ],
                    ),
                  ),
                  AcedexSkeletonBox(width: 58, height: 28, borderRadius: 999),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 4: Study Analytics Chart
            Container(
              height: 196,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexSkeletonBox(width: 118, height: 13, borderRadius: 4),
                      AcedexSkeletonBox(width: 64, height: 22, borderRadius: 999),
                    ],
                  ),
                  SizedBox(height: 14),
                  Expanded(
                    child: AcedexSkeletonBox(width: double.infinity, height: 92, borderRadius: 12),
                  ),
                  SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexSkeletonBox(width: 56, height: 10, borderRadius: 4),
                      AcedexSkeletonBox(width: 56, height: 10, borderRadius: 4),
                      AcedexSkeletonBox(width: 56, height: 10, borderRadius: 4),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Card 5: 28-Day Consistency Heatmap (4×7)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexSkeletonBox(width: 128, height: 13, borderRadius: 4),
                      AcedexSkeletonBox(width: 66, height: 11, borderRadius: 4),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...List.generate(
                    4,
                    (r) => Padding(
                      padding: EdgeInsets.only(bottom: r == 3 ? 0 : 7),
                      child: Row(
                        children: List.generate(
                          7,
                          (c) => Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: c == 6 ? 0 : 7),
                              child: const AcedexSkeletonBox(height: 24, borderRadius: 7),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Profile Screen Skeleton (Tab 4)
/// Matches: Header (Share QR + Edit) + Left-Stripe Identity Hero + Grouped Settings + Sign Out
class AcedexProfileSkeleton extends StatelessWidget {
  const AcedexProfileSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + 14,
          bottom: MediaQuery.paddingOf(context).bottom + 148,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header Row
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexSkeletonBox(width: 90, height: 26, borderRadius: 7),
                Row(
                  children: [
                    AcedexSkeletonBox(width: 82, height: 32, borderRadius: 999),
                    SizedBox(width: 8),
                    AcedexSkeletonBox(width: 62, height: 32, borderRadius: 999),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 2. Left-Stripe Identity Hero Card
            const AcedexSkeletonStripeCard(
              borderRadius: 20,
              padding: EdgeInsets.fromLTRB(17, 16, 16, 16),
              child: Row(
                children: [
                  AcedexSkeletonCircle(size: 64),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AcedexSkeletonBox(width: 148, height: 16, borderRadius: 5),
                        SizedBox(height: 7),
                        AcedexSkeletonBox(width: 112, height: 11, borderRadius: 4),
                        SizedBox(height: 6),
                        AcedexSkeletonBox(width: 164, height: 10, borderRadius: 4),
                        SizedBox(height: 7),
                        AcedexSkeletonBox(width: 84, height: 10, borderRadius: 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 3. Security & Reminders Grouped Card
            _groupedRowsBone(cardBg, border, titleWidth: 132, rowCount: 3),
            const SizedBox(height: 16),

            // 4. Appearance Card
            Container(
              padding: const EdgeInsets.fromLTRB(16, 13, 16, 14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AcedexSkeletonBox(width: 84, height: 13, borderRadius: 4),
                  SizedBox(height: 12),
                  AcedexSkeletonBox(width: double.infinity, height: 42, borderRadius: 14),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5. App Grouped Card
            _groupedRowsBone(cardBg, border, titleWidth: 44, rowCount: 3),
            const SizedBox(height: 18),

            // 6. Sign Out Button Bone
            const AcedexSkeletonBox(width: double.infinity, height: 48, borderRadius: 14),
          ],
        ),
      ),
    );
  }

  static Widget _groupedRowsBone(
    Color cardBg,
    Color border, {
    required double titleWidth,
    required int rowCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: AcedexSkeletonBox(width: titleWidth, height: 13, borderRadius: 4),
          ),
          ...List.generate(rowCount, (i) {
            return Column(
              children: [
                if (i > 0) Divider(height: 1, thickness: 1, color: border),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      AcedexSkeletonBox(width: 24, height: 24, borderRadius: 8),
                      SizedBox(width: 12),
                      AcedexSkeletonBox(width: 128, height: 12, borderRadius: 4),
                      Spacer(),
                      AcedexSkeletonBox(width: 34, height: 18, borderRadius: 999),
                    ],
                  ),
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// Challenge Calendar Screen Skeleton
class AcedexChallengeCalendarSkeleton extends StatelessWidget {
  const AcedexChallengeCalendarSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Progress Card
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexSkeletonBox(width: 112, height: 22, borderRadius: 6),
                      AcedexSkeletonBox(width: 66, height: 24, borderRadius: 999),
                    ],
                  ),
                  SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: AcedexSkeletonBox(height: 44, borderRadius: 12)),
                      SizedBox(width: 8),
                      Expanded(child: AcedexSkeletonBox(height: 44, borderRadius: 12)),
                      SizedBox(width: 8),
                      Expanded(child: AcedexSkeletonBox(height: 44, borderRadius: 12)),
                    ],
                  ),
                  SizedBox(height: 14),
                  AcedexSkeletonBox(width: double.infinity, height: 5, borderRadius: 999),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // 7-Column Calendar Grid Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const AcedexSkeletonBox(width: 96, height: 12, borderRadius: 4),
                  const SizedBox(height: 12),
                  ...List.generate(
                    5,
                    (row) => Padding(
                      padding: EdgeInsets.only(bottom: row == 4 ? 0 : 8),
                      child: Row(
                        children: List.generate(
                          7,
                          (col) => Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(right: col == 6 ? 0 : 7),
                              child: const AcedexSkeletonBox(height: 36, borderRadius: 10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Today's Daily Check-in Card Bone
            const AcedexSkeletonStripeCard(
              height: 86,
              borderRadius: 20,
              padding: EdgeInsets.fromLTRB(17, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AcedexSkeletonBox(width: 118, height: 13, borderRadius: 4),
                  SizedBox(height: 8),
                  AcedexSkeletonBox(width: 196, height: 10, borderRadius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Mock Exams Hub Level 1 (2-Column Subjects Grid) Skeleton
class AcedexMockExamsGridSkeleton extends StatelessWidget {
  const AcedexMockExamsGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.12,
        ),
        itemCount: 6,
        itemBuilder: (context, _) {
          return Container(
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          AcedexSkeletonBox(width: 38, height: 38, borderRadius: 12),
                          AcedexSkeletonBox(width: 22, height: 22, borderRadius: 6),
                        ],
                      ),
                      SizedBox(height: 16),
                      AcedexSkeletonBox(width: 96, height: 14, borderRadius: 4),
                      SizedBox(height: 6),
                      AcedexSkeletonBox(width: 68, height: 10, borderRadius: 4),
                    ],
                  ),
                ),
                AcedexSkeletonBox(width: double.infinity, height: 3.5, borderRadius: 0),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Mock Exams Hub Level 2 (Exam Versions List) Skeleton
class AcedexMockExamsVersionsSkeleton extends StatelessWidget {
  const AcedexMockExamsVersionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return AcedexShimmerScope(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        itemCount: 3,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, _) {
          return const AcedexSkeletonStripeCard(
            borderRadius: 20,
            padding: EdgeInsets.fromLTRB(17, 14, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AcedexSkeletonBox(width: 42, height: 22, borderRadius: 7),
                    SizedBox(width: 8),
                    Expanded(
                      child: AcedexSkeletonBox(width: 140, height: 14, borderRadius: 4),
                    ),
                    AcedexSkeletonBox(width: 58, height: 22, borderRadius: 999),
                  ],
                ),
                SizedBox(height: 10),
                AcedexSkeletonBox(width: 168, height: 10, borderRadius: 4),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: AcedexSkeletonBox(height: 38, borderRadius: 12),
                    ),
                    SizedBox(width: 10),
                    AcedexSkeletonBox(width: 78, height: 38, borderRadius: 12),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Wallet Sheet Balance + Transaction History Skeleton
class AcedexWalletTransactionsSkeleton extends StatelessWidget {
  const AcedexWalletTransactionsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);

    return AcedexShimmerScope(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 112,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: const Row(
                children: [
                  AcedexSkeletonBox(width: 44, height: 44, borderRadius: 14),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AcedexSkeletonBox(width: 82, height: 10, borderRadius: 4),
                        SizedBox(height: 8),
                        AcedexSkeletonBox(width: 120, height: 24, borderRadius: 6),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const AcedexSkeletonBox(width: 108, height: 12, borderRadius: 4),
            const SizedBox(height: 10),
            ...List.generate(
              3,
              (i) => Padding(
                padding: EdgeInsets.only(bottom: i == 2 ? 0 : 10),
                child: Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: border),
                  ),
                  child: const Row(
                    children: [
                      AcedexSkeletonCircle(size: 32),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AcedexSkeletonBox(width: 126, height: 11, borderRadius: 4),
                            SizedBox(height: 5),
                            AcedexSkeletonBox(width: 72, height: 9, borderRadius: 4),
                          ],
                        ),
                      ),
                      AcedexSkeletonBox(width: 44, height: 12, borderRadius: 4),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
