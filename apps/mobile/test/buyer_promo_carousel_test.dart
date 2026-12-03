import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foodrescue/core/data/mock/repository_registry.dart';
import 'package:foodrescue/core/theme/app_theme.dart';
import 'package:foodrescue/features/auth/data/auth_manager.dart';
import 'package:foodrescue/features/buyer/data/cart_manager.dart';
import 'package:foodrescue/features/chat/data/chat_manager.dart';
import 'package:foodrescue/features/home/presentation/pages/buyer_home_screen.dart';
import 'package:foodrescue/features/home/presentation/widgets/promo_banner.dart';
import 'package:foodrescue/features/profile/data/user_profile_manager.dart';

void main() {
  Future<void> resetSeededRuntime() async {
    RepositoryRegistry.instance.restoreDefaultMockRuntime();
    await RepositoryRegistry.instance.resetAll();
    CartManager().restoreDefaultSeedRuntime();
    AuthManager().resetToDefault();
    UserProfileManager().resetToDefault();
    ChatManager().reset();
  }

  group('PromoBanner 4-Slide Carousel Widget Tests', () {
    testWidgets(
      'Renders 4 slides, dot indicators, and updates active indicator on swipe & tap',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: PromoBanner(
                  enableAutoSlide: false,
                  lowestPricePerKg: null,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Slide 1 content + no fake price when lowestPricePerKg is null
        expect(find.text('Halo, Peternakan Berkah 🌾'), findsOneWidget);
        expect(find.text('Hemat s.d 70%'), findsOneWidget);
        expect(find.text('Cek Surplus Hari Ini'), findsOneWidget);
        expect(find.textContaining('Zero-Waste', findRichText: true),
            findsOneWidget);
        expect(find.textContaining('Rp500'), findsNothing);

        // Check active indicator 0 (outer width 18+6=24) vs 1 (6+6=12)
        expect(tester.getSize(find.byKey(const Key('promo_dot_0'))).width, 24);
        expect(tester.getSize(find.byKey(const Key('promo_dot_1'))).width, 12);

        // Manual swipe left -> Slide 2
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Temukan Surplus Pakan Hari Ini'), findsOneWidget);
        expect(find.text('Jelajahi Surplus'), findsOneWidget);

        expect(tester.getSize(find.byKey(const Key('promo_dot_0'))).width, 12);
        expect(tester.getSize(find.byKey(const Key('promo_dot_1'))).width, 24);

        // Manual swipe left -> Slide 3
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Selamatkan Pangan, Beri Manfaat 🌱'), findsOneWidget);
        expect(find.text('Lihat Kategori'), findsOneWidget);

        // Manual swipe left -> Slide 4
        await tester.drag(find.byType(PageView), const Offset(-300, 0));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Cari, Pesan, dan Ambil!'), findsOneWidget);
        expect(find.text('Mulai Sekarang'), findsOneWidget);

        // Manual swipe right back -> Slide 3
        await tester.drag(find.byType(PageView), const Offset(300, 0));
        await tester.pumpAndSettle();
        expect(find.text('Selamatkan Pangan, Beri Manfaat 🌱'), findsOneWidget);

        // Tap dot 0 -> smoothly jumps back to Slide 1
        await tester.tap(find.byKey(const Key('promo_dot_0')));
        await tester.pumpAndSettle();
        expect(find.text('Halo, Peternakan Berkah 🌾'), findsOneWidget);
      },
    );

    testWidgets(
      'Auto-slide advances every 4 seconds, loops back to slide 1, and pauses on lifecycle/inactive',
      (WidgetTester tester) async {
        bool isActive = true;
        late StateSetter outerSetState;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: StatefulBuilder(
              builder: (context, setState) {
                outerSetState = setState;
                return Scaffold(
                  body: PromoBanner(
                    isActive: isActive,
                    lowestPricePerKg: 1000,
                    autoSlideInterval: const Duration(seconds: 4),
                  ),
                );
              },
            ),
          ),
        );

        // Dynamic price displays actual price when provided
        expect(find.textContaining('Rp1.000', findRichText: true), findsOneWidget);
        expect(find.text('Halo, Peternakan Berkah 🌾'), findsOneWidget);

        // Advance 4s -> Slide 2
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Temukan Surplus Pakan Hari Ini'), findsOneWidget);

        // Pause via AppLifecycleState.paused -> should NOT advance during background
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
        expect(find.text('Temukan Surplus Pakan Hari Ini'), findsOneWidget);

        // Resume lifecycle -> resumes auto-slide after 4s to Slide 3
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Selamatkan Pangan, Beri Manfaat 🌱'), findsOneWidget);

        // Pause via tab switch (isActive = false) -> stays on Slide 3
        outerSetState(() {
          isActive = false;
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
        expect(find.text('Selamatkan Pangan, Beri Manfaat 🌱'), findsOneWidget);

        // Reactivate tab -> advances to Slide 4, then loops back to Slide 1
        outerSetState(() {
          isActive = true;
        });
        await tester.pump();
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Cari, Pesan, dan Ambil!'), findsOneWidget);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Halo, Peternakan Berkah 🌾'), findsOneWidget);
      },
    );

    testWidgets(
      'Manual swipe resets auto-slide cleanly without fighting gesture or leaking timer on dispose',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: PromoBanner(
                autoSlideInterval: Duration(seconds: 4),
              ),
            ),
          ),
        );

        // Swipe manually from Slide 1 -> Slide 2 at 2s mark (>50% of 800dp viewport)
        await tester.pump(const Duration(seconds: 2));
        await tester.drag(find.byType(PageView), const Offset(-500, 0));
        await tester.pumpAndSettle();
        expect(find.text('Temukan Surplus Pakan Hari Ini'), findsOneWidget);

        // Full 4s interval still runs cleanly to Slide 3 after drag completion
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Selamatkan Pangan, Beri Manfaat 🌱'), findsOneWidget);

        // Unmount widget cleanly -> ensures Timer.periodic & PageController dispose without leaks
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Each slide CTA button invokes distinct navigation target callback',
      (WidgetTester tester) async {
        var checkCalls = 0;
        var exploreCalls = 0;
        var categoryCalls = 0;
        var startCalls = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: PromoBanner(
                enableAutoSlide: false,
                onCheckSurplusTap: () => checkCalls++,
                onExploreSurplusTap: () => exploreCalls++,
                onViewCategoriesTap: () => categoryCalls++,
                onStartNowTap: () => startCalls++,
              ),
            ),
          ),
        );

        // Slide 1 CTA
        await tester.tap(find.byKey(const Key('promo_cta_0')));
        expect(checkCalls, 1);

        // Slide 2 CTA
        await tester.tap(find.byKey(const Key('promo_dot_1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('promo_cta_1')));
        expect(exploreCalls, 1);

        // Slide 3 CTA
        await tester.tap(find.byKey(const Key('promo_dot_2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('promo_cta_2')));
        expect(categoryCalls, 1);

        // Slide 4 CTA
        await tester.tap(find.byKey(const Key('promo_dot_3')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('promo_cta_3')));
        expect(startCalls, 1);
      },
    );

    testWidgets(
      'BuyerHomeScreen integrates 4-slide PromoBanner CTAs smoothly with vertical scrolling',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        await resetSeededRuntime();
        addTearDown(() async {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
          await resetSeededRuntime();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const BuyerHomeScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Slide 1 CTA resets active query & scrolls to recommendations
        await tester.enterText(find.byType(TextField), 'Ampas');
        await tester.pump();
        await tester.tap(find.byKey(const Key('promo_cta_0')));
        await tester.pumpAndSettle();
        expect(find.text('Rekomendasi Terdekat'), findsOneWidget);
        expect(tester.widget<TextField>(find.byType(TextField)).controller?.text,
            isEmpty);

        // Slide 3 dot + CTA scrolls cleanly back to Kategori Pakan
        await tester.ensureVisible(find.byType(PromoBanner));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('promo_dot_2')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('promo_cta_2')));
        await tester.pumpAndSettle();
        expect(find.text('Kategori Pakan'), findsOneWidget);
      },
    );
  });
}
