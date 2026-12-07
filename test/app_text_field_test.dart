// 공통 입력칸의 숫자 입력과 여러 줄 입력을 확인해요.
// 새 옵션을 생략한 기존 입력칸도 한 줄과 글자 수 제한을 유지하는지 검사해요.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/widgets/app_text_field.dart';

/// 테스트할 입력칸 하나를 화면에 띄워요.
Widget _testApp(AppTextField field) {
  return MaterialApp(home: Scaffold(body: field));
}

void main() {
  testWidgets('숫자 키보드를 설정하고 붙여 넣은 글자에서 숫자 세 자리만 남겨요', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _testApp(
        AppTextField(
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 3,
        ),
      ),
    );

    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).keyboardType, TextInputType.number);
    await tester.enterText(field, 'A12B34');
    expect(controller.text, '123');
  });

  testWidgets('여러 줄을 설정하면 줄바꿈 내용을 그대로 유지해요', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _testApp(AppTextField(controller: controller, maxLines: 4)),
    );

    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).maxLines, 4);
    await tester.enterText(field, '첫째 줄\n둘째 줄');
    expect(controller.text, '첫째 줄\n둘째 줄');
  });

  testWidgets('새 옵션을 생략하면 기존 한 줄과 최대 글자 수를 유지해요', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _testApp(AppTextField(controller: controller, maxLength: 5)),
    );

    final field = find.byType(TextField);
    expect(tester.widget<TextField>(field).maxLines, 1);
    await tester.enterText(field, '가나다라마바사');
    expect(controller.text, '가나다라마');
  });
}