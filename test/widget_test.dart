import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_ocr/main.dart';

void main() {
  testWidgets('shows scanner navigation', (tester) async {
    await tester.pumpWidget(const OcrQrApp());

    expect(find.text('Escáner QR'), findsOneWidget);
    expect(find.text('QR'), findsOneWidget);
    expect(find.text('OCR'), findsOneWidget);

    await tester.tap(find.text('OCR'));
    await tester.pumpAndSettle();

    expect(find.text('Escáner de documentos'), findsOneWidget);
  });
}
