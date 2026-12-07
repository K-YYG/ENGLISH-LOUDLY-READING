import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:readspeak/screens/edit_text_screen.dart';

void main() {
  // 회귀 시험: 문장 입력창에 글자 수 제한이 있으면, 제한보다 긴 인식 문장을
  // 한 글자만 고쳐도 뒷부분이 잘려 나가요. (v4.0의 200자 제한 문제)
  testWidgets('긴 인식 문장을 한 글자 고쳐도 잘리지 않아요', (t) async {
    final long = List.filled(60, 'word').join(' '); // 299자
    final c = TextEditingController(text: long);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EditSentenceField(controller: c)),
      ),
    );
    await t.tap(find.byType(TextField));
    await t.pump();
    // 맨 앞 단어를 한 글자 고치는 편집 (word -> Word)
    await t.enterText(find.byType(TextField), 'W${long.substring(1)}');
    await t.pump();
    expect(c.text.length, long.length, reason: '한 글자만 고쳤는데 길이가 바뀌면 안 됨');
  });
}
