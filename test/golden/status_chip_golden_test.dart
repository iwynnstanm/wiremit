import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wm_ui/wm_ui.dart';

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('WmStatusChip golden (${brightness.name})', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildWmTheme(brightness),
          home: Scaffold(
            body: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  WmStatusChip(label: 'Pending', status: WmStatusType.pending),
                  SizedBox(width: 8),
                  WmStatusChip(label: 'Active', status: WmStatusType.paidOrActive),
                  SizedBox(width: 8),
                  WmStatusChip(label: 'Failed', status: WmStatusType.failed),
                ],
              ),
            ),
          ),
        ),
      );

      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/wm_status_chip_${brightness.name}.png'),
      );
    });
  }
}
