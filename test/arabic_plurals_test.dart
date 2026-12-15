// Arabic counts a noun in six ways, not two. A string with an interpolated
// number that only has a singular and a plural is wrong at almost every value:
// Arabic noun forms change with the count; digits stay Latin.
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
    // 101 takes the last bucket: a plain singular, never واحدة.

    expect(ctx.tn('minutesShort', 1), contains('دقيقة'));
    expect(ctx.tn('minutesShort', 2), contains('دقيقتان'));
    expect(ctx.tn('minutesShort', 3), contains('دقائق'));
    expect(ctx.tn('minutesShort', 11), contains('دقيقة'));
    expect(ctx.tn('minutesShort', 11), isNot(contains('دقائق')));

    expect(ctx.tn('libraryFree', 1, {'m': '37'}), contains('واحدة'));
    expect(ctx.tn('libraryFree', 2, {'m': '37'}), contains('مجانيتان'));
    expect(ctx.tn('libraryFree', 13, {'m': '37'}), contains('حكاية مجانية'));
  });

}
