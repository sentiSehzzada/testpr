import 'package:flutter_test/flutter_test.dart';

import 'package:private_family_messenger/core/app.dart';

void main() {
  testWidgets('Messenger application initializes', (tester) async {
    await tester.pumpWidget(const MessengerApp());

    expect(
      find.text('Securing device...'),
      findsOneWidget,
    );
  });
}
