import 'package:fenmark/app/theme/app_theme.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:fenmark/features/watchlist/application/watchlist_providers.dart';
import 'package:fenmark/features/watchlist/presentation/widgets/watchlist_toggle_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('已自选：星标用 warning，文字用 warningText', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          watchlistContainsProvider.overrideWith((ref, thscode) async => true),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: WatchlistToggleButton(thscode: '600519.SH'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final palette = AppPalette.light;
    final label = tester.widget<Text>(find.text('已自选'));
    expect(label.style?.color, palette.warningText);
    final icon = tester.widget<Icon>(find.byIcon(Icons.star_rounded));
    expect(icon.color, palette.warning);
  });
}
