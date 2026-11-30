import 'package:flutter_test/flutter_test.dart';

import 'package:vaani/main.dart';
import 'package:vaani/utils/constants.dart';

void main() {
  testWidgets('VaaniApp renders title and tagline', (WidgetTester tester) async {
    await tester.pumpWidget(const VaaniApp());

    expect(find.text(AppConstants.appName), findsWidgets);
    expect(find.text(AppConstants.tagline), findsOneWidget);
  });
}
