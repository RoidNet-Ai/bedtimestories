// One language, one face, and the theme is where that is decided. This pins it
// where a widget test can see it: the body text and the two styles the theme
// sets by hand all name Almarai, so nothing here is left to the device.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bedtimestories/core/theme/app_theme.dart';

void main() {
  final light = AppTheme.build(Brightness.light);
  final dark = AppTheme.build(Brightness.dark);

  test('every style the theme sets names the bundled face', () {
    expect(light.textTheme.bodyMedium?.fontFamily, 'Almarai');
    expect(dark.textTheme.bodyMedium?.fontFamily, 'Almarai');
    expect(
      light.filledButtonTheme.style?.textStyle?.resolve({})?.fontFamily,
      'Almarai',
    );
    expect(
      dark.navigationBarTheme.labelTextStyle?.resolve({})?.fontFamily,
      'Almarai',
    );
  });
}
