import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:valco/models/menu_preview_item.dart';
import 'package:valco/models/our_story_content.dart';
import 'package:valco/screens/home_screen.dart';
import 'package:valco/services/api_service.dart';
import 'package:valco/state/auth_controller.dart';

class _FakeHomeApiService extends ApiService {
  @override
  Future<List<MenuPreviewItem>> fetchMenuPreview() async {
    return const [
      MenuPreviewItem(
        id: 1,
        name: 'Signature Latte',
        price: 149.0,
        description: 'A simple menu item used to keep the homepage stable.',
        categoryName: 'Coffee',
        isAvailable: true,
      ),
    ];
  }

  @override
  Future<OurStoryContent> fetchOurStoryContent() async {
    return const OurStoryContent(
      label: 'ABOUT VALCO CAFE',
      title: 'A calm place for coffee and conversation.',
      descriptionParagraph1:
          'Valco Cafe is designed to feel warm, composed, and easy to settle into.',
      descriptionParagraph2:
          'This test fixture exists only to verify that the homepage sections render.',
      imageAltText: 'Valco Cafe story image',
      usesDefaultImage: true,
    );
  }
}

void main() {
  testWidgets('mobile homepage keeps all sections in the tree', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
    });

    final authController = AuthController(apiService: _FakeHomeApiService());

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: HomeScreen(
            apiService: _FakeHomeApiService(),
            authController: authController,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Where every sip'), findsOneWidget);
    expect(find.text('FEATURED MENU'), findsOneWidget);
    expect(find.text('ABOUT VALCO CAFE'), findsOneWidget);
    expect(find.text('HOW ORDERING WORKS'), findsOneWidget);
    expect(
      find.text('(c) 2026 Valco Cafe. All rights reserved.'),
      findsOneWidget,
    );
  });
}
