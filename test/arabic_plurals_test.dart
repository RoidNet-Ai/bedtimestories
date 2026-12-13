// Arabic counts a noun in six ways, not two. A string with an interpolated
// number that only has a singular and a plural is wrong at almost every value:
// قرأت ٣ حكاية is wrong, and so is قرأت ١١ حكايات.
import 'package:bedtimestories/core/l10n/strings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the form for a count follows the Arabic rules', () {
    expect(arCountForm(0), 'zero');
    expect(arCountForm(1), 'one');
    expect(arCountForm(2), 'two');
    expect(arCountForm(3), 'few');
    expect(arCountForm(10), 'few');
    expect(arCountForm(11), 'many');
    expect(arCountForm(99), 'many');
    expect(arCountForm(100), 'other');
    expect(arCountForm(100), 'other');
    expect(arCountForm(101), 'other');
    expect(arCountForm(102), 'other');
    expect(arCountForm(103), 'few');
    expect(arCountForm(111), 'many');
  });

  test('a count string picks the right noun for one, two, three, '
      'eleven and a hundred', () {
    final ctx = Strings('ar');
    // The form each count must take. The assertion is on the noun, not the
    // digits, because the digits were never the problem.
    expect(ctx.tn('readCount', 1), contains('واحدة'));
    expect(ctx.tn('readCount', 2), contains('حكايتين'));
    expect(ctx.tn('readCount', 3), contains('حكايات'));
    expect(ctx.tn('readCount', 11), contains('حكاية'));
    expect(ctx.tn('readCount', 11), isNot(contains('حكايات')));
    expect(ctx.tn('readCount', 100), contains('حكاية'));
    // 101 takes the last bucket: a plain singular, never واحدة.
    expect(ctx.tn('readCount', 101), contains('حكاية'));
    expect(ctx.tn('readCount', 101), isNot(contains('واحدة')));
    expect(ctx.tn('readCount', 103), contains('حكايات'));
    expect(ctx.tn('readCount', 111), contains('حكاية'));
    expect(ctx.tn('readCount', 111), isNot(contains('حكايات')));
    expect(ctx.tn('readCount', 0), contains('بعد'));

    expect(ctx.tn('minutesShort', 1), contains('دقيقة'));
    expect(ctx.tn('minutesShort', 2), contains('دقيقتان'));
    expect(ctx.tn('minutesShort', 3), contains('دقائق'));
    expect(ctx.tn('minutesShort', 11), contains('دقيقة'));
    expect(ctx.tn('minutesShort', 11), isNot(contains('دقائق')));

    expect(ctx.tn('libraryFree', 1, {'m': '٣٧'}), contains('واحدة'));
    expect(ctx.tn('libraryFree', 2, {'m': '٣٧'}), contains('مجانيتان'));
    expect(ctx.tn('libraryFree', 13, {'m': '٣٧'}), contains('حكاية مجانية'));
  });

  test('English falls back to one and other', () {
    final ctx = Strings('en');
    expect(ctx.tn('readCount', 1), contains('One story'));
    expect(ctx.tn('readCount', 3), contains('3 stories'));
    expect(ctx.tn('minutesShort', 3), contains('min'));
  });
}
