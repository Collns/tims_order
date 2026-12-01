import 'package:flutter_test/flutter_test.dart';

import 'package:tims_order/app.dart';

void main() {
  testWidgets('App shows its name and the three tabs', (tester) async {
    await tester.pumpWidget(const TimsOrderApp());

    expect(find.text(TimsOrderApp.appName), findsOneWidget);
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Plan Order'), findsOneWidget);
    expect(find.text('Order Plans'), findsOneWidget);
  });
}
