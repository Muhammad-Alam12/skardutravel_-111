import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/widgets/app_network_image.dart';
import 'package:skardu_travel/features/auth/presentation/controllers/session_controller.dart';

class _Slide {
  final String image;
  final IconData icon;
  final String titleKey;
  final String bodyKey;
  const _Slide(this.image, this.icon, this.titleKey, this.bodyKey);
}

const _wm = 'https://upload.wikimedia.org/wikipedia/commons/thumb';
const _slides = [
  _Slide('$_wm/8/88/Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg/1280px-Lower_Kachura_Lake_%28Shangrila_Lake%29%2C_Skardu.jpg',
      Icons.explore_outlined, 'onb_1_title', 'onb_1_body'),
  _Slide('$_wm/d/de/Deosai_Plateau_2.jpg/1280px-Deosai_Plateau_2.jpg', Icons.auto_awesome, 'onb_2_title', 'onb_2_body'),
  _Slide('$_wm/3/35/Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg/1280px-Fairy_Meadows_and_the_view_of_Nanga_Parbat.jpg',
      Icons.shield_outlined, 'onb_3_title', 'onb_3_body'),
];

/// First-launch welcome: three full-screen slides, then the login screen. Shown once.
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pc = PageController();
  int _i = 0;

  Future<void> _finish() async {
    await Get.find<LocalStorage>().setOnboarded();
    Get.offAllNamed(Get.find<SessionController>().loginRoute);
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final last = _i == _slides.length - 1;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: _pc,
          itemCount: _slides.length,
          onPageChanged: (i) => setState(() => _i = i),
          itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
            AppNetworkImage(_slides[i].image, radius: 0),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0xEE000000)],
                  stops: [0.3, 1],
                ),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 150,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(_slides[i].icon, color: Colors.white, size: 40),
                const SizedBox(height: 12),
                Text(_slides[i].titleKey.tr,
                    style: t.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                Text(_slides[i].bodyKey.tr,
                    style: t.bodyLarge?.copyWith(color: Colors.white.withValues(alpha: 0.9), height: 1.4)),
              ]),
            ),
          ]),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: TextButton(
              onPressed: _finish,
              child: Text('skip'.tr, style: const TextStyle(color: Colors.white)),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 48,
          child: Row(children: [
            ...List.generate(
              _slides.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.only(right: 6),
                width: i == _i ? 24 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _i ? Colors.white : Colors.white38,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const Spacer(),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
              onPressed: last
                  ? _finish
                  : () => _pc.nextPage(duration: const Duration(milliseconds: 350), curve: Curves.easeOut),
              child: Text(last ? 'get_started'.tr : 'next'.tr),
            ),
          ]),
        ),
      ]),
    );
  }
}
