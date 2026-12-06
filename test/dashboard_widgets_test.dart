// 확인 바텀시트의 버튼 동작과 오프라인 안내 띠의 표시를 확인해요.
// 실제 Firebase에 연결하지 않고, 위젯에 가짜 확인 작업을 넘겨요.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missed_moment/theme/app_theme.dart';
import 'package:missed_moment/widgets/confirm_sheet.dart';
import 'package:missed_moment/widgets/offline_banner.dart';

const _sheetTitle = '수업을 종료할까요?';
const _sheetError = '수업을 종료하지 못했어요. 다시 시도해 주세요';

/// 앱을 띄우고 버튼을 눌러 확인 바텀시트를 열어요.
Future<void> _openConfirmSheet(
  WidgetTester tester, {
  required ValueChanged<bool?> onClosed,
  Future<void> Function()? onConfirm,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await showModalBottomSheet<bool>(
                context: context,
                builder: (_) => ConfirmSheet(
                  title: _sheetTitle,
                  message: '학생들은 더 기록할 수 없어요',
                  cancelLabel: '취소',
                  confirmLabel: '종료하기',
                  onConfirm: onConfirm,
                  errorMessage: _sheetError,
                ),
              );
              onClosed(result);
            },
            child: const Text('바텀시트 열기'),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('바텀시트 열기'));
  // 바텀시트가 올라오는 애니메이션이 끝날 때까지 기다려요.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('취소를 누르면 시트가 닫히고 false를 돌려줘요', (tester) async {
    bool? result;
    await _openConfirmSheet(tester, onClosed: (value) => result = value);

    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();

    expect(result, isFalse);
    expect(find.text(_sheetTitle), findsNothing);
  });

  testWidgets('확인 작업이 성공하면 시트가 닫히고 true를 돌려줘요', (tester) async {
    bool? result;
    var confirmCalls = 0;
    await _openConfirmSheet(
      tester,
      onClosed: (value) => result = value,
      onConfirm: () async {
        confirmCalls++;
      },
    );

    await tester.tap(find.text('종료하기'));
    await tester.pumpAndSettle();

    expect(confirmCalls, 1);
    expect(result, isTrue);
    expect(find.text(_sheetTitle), findsNothing);
  });

  testWidgets('확인 작업이 실패하면 시트에 오류를 보여 줘요', (tester) async {
    await _openConfirmSheet(
      tester,
      onClosed: (_) => fail('오류가 나면 시트가 열려 있어야 해요'),
      onConfirm: () async {
        throw StateError('테스트에서 확인 작업 실패를 흉내 내요');
      },
    );

    await tester.tap(find.text('종료하기'));
    await tester.pumpAndSettle();

    expect(find.text(_sheetTitle), findsOneWidget);
    expect(find.text(_sheetError), findsOneWidget);
  });

  testWidgets('오프라인 띠는 visible 값에 따라 보였다가 사라져요', (tester) async {
    Widget appWithBanner(bool visible) => MaterialApp(
      home: Scaffold(body: OfflineBanner(visible: visible)),
    );

    final message = find.text('인터넷 연결이 끊겼어요');
    await tester.pumpWidget(appWithBanner(true));
    await tester.pumpAndSettle();
    expect(message, findsOneWidget);

    await tester.pumpWidget(appWithBanner(false));
    await tester.pumpAndSettle();
    expect(message, findsNothing);
  });
}