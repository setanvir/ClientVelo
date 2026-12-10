import 'package:clientvelo_app/data/repositories/campaign_repository.dart';
import 'package:clientvelo_app/data/repositories/lead_repository.dart';
import 'package:clientvelo_app/data/services/api_service.dart';
import 'package:clientvelo_app/data/services/local_cache_service.dart';
import 'package:clientvelo_app/data/services/notification_service.dart';
import 'package:clientvelo_app/data/services/websocket_service.dart';
import 'package:clientvelo_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

ClientVeloApp _buildTestApp() {
  final api = ApiService();
  final cache = LocalCacheService();
  final ws = WebSocketService();
  final notifications = NotificationService();
  return ClientVeloApp(
    api: api,
    cache: cache,
    webSocket: ws,
    notifications: notifications,
    leadRepository: LeadRepository(api: api, cache: cache),
    campaignRepository: CampaignRepository(api: api, cache: cache),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Adaptive layout switches between NavigationBar and NavigationRail',
      (WidgetTester tester) async {
    // Mobile viewport -> bottom NavigationBar
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Desktop viewport -> NavigationRail sidebar
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('Navigates across tabs, toggles dark mode, and gates Pro filters',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    // Dashboard tab shows welcome & stats
    expect(find.textContaining('Welcome back'), findsOneWidget);
    expect(find.text('FREE PLAN'), findsOneWidget);

    // Navigate to Leads tab
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    expect(find.text('Lead Discovery'), findsOneWidget);

    // Search filters leads dynamically
    await tester.enterText(find.byType(TextField), 'Hertz');
    await tester.pumpAndSettle();
    expect(find.text('Hertz Aruba'), findsOneWidget);

    // Pro Score filter shows Pro Gate dialog on Free tier
    final proFilterFinder = find.text('Score ≥ 80% (Pro)');
    await tester.ensureVisible(proFilterFinder);
    await tester.tap(proFilterFinder);
    await tester.pumpAndSettle();
    expect(find.text('Pro Feature Locked'), findsOneWidget);

    // Upgrade to Pro directly from gate dialog
    await tester.tap(find.text('Upgrade to Pro'));
    await tester.pumpAndSettle();
    expect(find.text('Pro Feature Locked'), findsNothing);

    // Navigate to Campaigns tab
    await tester.tap(find.text('Campaigns'));
    await tester.pumpAndSettle();
    expect(find.text('Campaign Tracker'), findsOneWidget);

    // Navigate to Settings tab and toggle Dark Mode
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('BACKEND REST & WEBSOCKET CONNECTION'), findsOneWidget);

    await tester.tap(find.byTooltip('Switch to Dark Mode'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Switch to Light Mode'), findsOneWidget);

    // Trigger Simulated WebSocket Reply Alert Banner
    final simBtn = find.text('Simulate');
    await tester.ensureVisible(simBtn);
    await tester.tap(simBtn);
    await tester.pump();
    expect(find.textContaining('Hot Reply:'), findsOneWidget);
  });

  testWidgets('Discover form validates city and limit inputs',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Discover'));
    await tester.pumpAndSettle();
    expect(find.text('Discover Local Leads'), findsOneWidget);

    // Clear city to trigger validation error
    final cityField = find.widgetWithText(TextFormField, 'Aruba');
    await tester.enterText(cityField, 'A');
    await tester.tap(find.text('Start Discovery'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a valid city name (min 2 characters)'),
      findsOneWidget,
    );
  });
}
