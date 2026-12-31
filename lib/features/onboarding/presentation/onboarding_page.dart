import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_tokens.dart';
import '../application/onboarding_provider.dart';

class OnboardingPage extends ConsumerStatefulWidget {
  const OnboardingPage({super.key});

  @override
  ConsumerState<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends ConsumerState<OnboardingPage> {
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isSaving = false;

  static const _slides = [
    _OnboardingSlide(
      icon: Icons.location_city_rounded,
      eyebrow: 'Built around your community',
      title: 'Better decisions begin with listening.',
      description: 'Surveyra gives neighborhoods a simple place to share local priorities and ideas.',
    ),
    _OnboardingSlide(
      icon: Icons.how_to_vote_rounded,
      eyebrow: 'A voice for every neighbor',
      title: 'Take part in the conversations that matter.',
      description: 'Browse published surveys and send your feedback in a few clear steps.',
    ),
    _OnboardingSlide(
      icon: Icons.insights_rounded,
      eyebrow: 'Your input stays with you',
      title: 'See how your voice adds up.',
      description: 'Keep your completed responses close and help your community make informed choices.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isLastPage = _currentPage == _slides.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.spaceMd,
                vertical: AppTokens.spaceSm,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.forum_rounded, color: colors.primary),
                      const SizedBox(width: AppTokens.spaceXs),
                      Text(
                        'Surveyra',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _isSaving ? null : _completeOnboarding,
                        child: const Text('Skip'),
                      ),
                    ],
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _slides.length,
                      onPageChanged: (index) =>
                          setState(() => _currentPage = index),
                      itemBuilder: (context, index) =>
                          _OnboardingSlideView(slide: _slides[index]),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      _slides.length,
                      (index) => AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: index == _currentPage ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: index == _currentPage
                              ? colors.primary
                              : colors.outlineVariant,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceLg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isSaving
                          ? null
                          : isLastPage
                          ? _completeOnboarding
                          : _showNextPage,
                      icon: Icon(isLastPage ? Icons.arrow_forward : Icons.east),
                      label: Text(isLastPage ? 'Get Started' : 'Next'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showNextPage() async {
    await _pageController.nextPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeOnboarding() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(onboardingProvider.notifier).complete();
      if (mounted) context.go('/');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your onboarding choice.')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String description;
}

class _OnboardingSlideView extends StatelessWidget {
  const _OnboardingSlideView({required this.slide});

  final _OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AppTokens.compactBreakpoint;
        final illustration = _OnboardingIllustration(icon: slide.icon);
        final copy = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: isWide
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Text(
              slide.eyebrow.toUpperCase(),
              textAlign: isWide ? TextAlign.left : TextAlign.center,
              style: textTheme.labelLarge?.copyWith(
                color: colors.primary,
                letterSpacing: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              slide.title,
              textAlign: isWide ? TextAlign.left : TextAlign.center,
              style: textTheme.headlineMedium,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              slide.description,
              textAlign: isWide ? TextAlign.left : TextAlign.center,
              style: textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        );

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: AppTokens.spaceMd),
            child: isWide
                ? Row(
                    children: [
                      Expanded(child: illustration),
                      const SizedBox(width: AppTokens.spaceXl),
                      Expanded(child: copy),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      illustration,
                      const SizedBox(height: AppTokens.spaceXl),
                      copy,
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _OnboardingIllustration extends StatelessWidget {
  const _OnboardingIllustration({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Container(
        width: 208,
        height: 208,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          borderRadius: BorderRadius.circular(48),
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(alpha: 0.12),
              blurRadius: 32,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: 24,
              right: 24,
              child: Icon(
                Icons.circle,
                size: 14,
                color: colors.tertiary.withValues(alpha: 0.7),
              ),
            ),
            Positioned(
              bottom: 26,
              left: 26,
              child: Icon(
                Icons.circle,
                size: 9,
                color: colors.secondary.withValues(alpha: 0.65),
              ),
            ),
            Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                color: colors.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 62, color: colors.primary),
            ),
          ],
        ),
      ),
    );
  }
}
