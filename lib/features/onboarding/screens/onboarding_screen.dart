import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:safo/di/injection.dart';
import 'package:safo/ui/theme/app_colors.dart';
import 'package:safo/ui/theme/app_spacing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;

  static const _slides = [
    _SlideData(
      icon: Icons.shield_outlined,
      accentColor: AppColors.accent,
      title: 'Bảo mật tuyệt đối',
      subtitle:
          'Dữ liệu được mã hóa AES-256 ngay trên máy bạn.\nKhông có server, không có rủi ro rò rỉ.',
    ),
    _SlideData(
      icon: Icons.document_scanner_outlined,
      accentColor: AppColors.accentGold,
      title: 'Quét trong vài giây',
      subtitle:
          'Chụp CCCD, bằng lái, hộ chiếu bằng camera.\nML Kit tự động căn chỉnh và làm phẳng ảnh.',
    ),
    _SlideData(
      icon: Icons.cloud_off_outlined,
      accentColor: AppColors.textSecondary,
      title: 'Sao lưu ẩn danh',
      subtitle:
          'Sao lưu lên cloud chỉ là blob mã hóa.\nChúng tôi không thể đọc dữ liệu của bạn.\n(Tính năng sắp ra mắt)',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _SkipButton(onSkip: _finish),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, index) =>
                    _SlidePage(data: _slides[index]),
              ),
            ),
            _DotsIndicator(
              count: _slides.length,
              current: _currentPage,
            ),
            const SizedBox(height: AppSpacing.lg),
            _NavigationButtons(
              isLast: _currentPage == _slides.length - 1,
              onNext: _nextPage,
              onDone: _finish,
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  void _nextPage() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finish() async {
    final prefs = getIt<SharedPreferences>();
    await prefs.setBool('onboarding_done', true);
    if (mounted) context.go('/');
  }
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onSkip});

  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: onSkip,
        child: const Text(
          'Bỏ qua',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      ),
    );
  }
}

class _SlidePage extends StatelessWidget {
  const _SlidePage({required this.data});

  final _SlideData data;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: data.accentColor.withValues(alpha: 0.12),
            ),
            child: Icon(
              data.icon,
              size: 56,
              color: data.accentColor,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            data.title,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            data.subtitle,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppColors.textSecondary, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _DotsIndicator extends StatelessWidget {
  const _DotsIndicator({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? AppColors.accent : AppColors.textSecondary.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

class _NavigationButtons extends StatelessWidget {
  const _NavigationButtons({
    required this.isLast,
    required this.onNext,
    required this.onDone,
  });

  final bool isLast;
  final VoidCallback onNext;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: isLast ? onDone : onNext,
          child: Text(isLast ? 'Bắt đầu ngay' : 'Tiếp tục'),
        ),
      ),
    );
  }
}

class _SlideData {
  const _SlideData({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final String subtitle;
}
