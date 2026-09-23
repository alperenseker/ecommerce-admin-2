import 'package:flutter/material.dart';

import 'package:t_utils/t_utils.dart';

import '../theme/widget_themes/appbar_theme.dart';
import '../theme/widget_themes/bottom_sheet_theme.dart';
import '../theme/widget_themes/checkbox_theme.dart';
import '../theme/widget_themes/chip_theme.dart';
import '../theme/widget_themes/elevated_button_theme.dart';
import '../theme/widget_themes/outlined_button_theme.dart';
import '../theme/widget_themes/text_field_theme.dart';
import '../theme/widget_themes/text_theme.dart';

class TAppTheme {
  TAppTheme._();

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Urbanist',
    disabledColor: TColors().grey,
    brightness: Brightness.light,
    primaryColor: TColors().primary,
    // colorScheme verilmeyince Material 3 varsayılan mor şemayı kullanıyor:
    // dialoglar pembe/lila zeminli, TextButton ve Switch mor çıkıyordu.
    // Şema marka renginden türetiliyor; yüzeyler düz beyaz, renk karışımı yok.
    colorScheme: ColorScheme.fromSeed(
      seedColor: TColors().primary,
      primary: TColors().primary,
      surface: TColors().white,
      surfaceTint: Colors.transparent,
    ).copyWith(
      surfaceContainerLowest: TColors().white,
      surfaceContainerLow: TColors().white,
      surfaceContainer: TColors().white,
      surfaceContainerHigh: TColors().white,
      surfaceContainerHighest: TColors().lightBackground,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: TColors().white,
      surfaceTintColor: Colors.transparent,
    ),
    textTheme: TTextTheme.lightTextTheme,
    chipTheme: TChipTheme.lightChipTheme,
    appBarTheme: TAppBarTheme.lightAppBarTheme,
    checkboxTheme: TCheckboxTheme.lightCheckboxTheme,
    scaffoldBackgroundColor: TColors().lightBackground,
    // iconButtonTheme: TIconButtonTheme.lightIconButtonTheme,
    bottomSheetTheme: TBottomSheetTheme.lightBottomSheetTheme,
    elevatedButtonTheme: TElevatedButtonTheme.lightElevatedButtonTheme,
    outlinedButtonTheme: TOutlinedButtonTheme.lightOutlinedButtonTheme,
    inputDecorationTheme: TTextFormFieldTheme.lightInputDecorationTheme,
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    fontFamily: 'Urbanist',
    disabledColor: TColors().grey,
    brightness: Brightness.dark,
    primaryColor: TColors().primary,
    textTheme: TTextTheme.darkTextTheme,
    chipTheme: TChipTheme.darkChipTheme,
    appBarTheme: TAppBarTheme.darkAppBarTheme,
    checkboxTheme: TCheckboxTheme.darkCheckboxTheme,
    // iconButtonTheme: TIconButtonTheme.darkIconButtonTheme,
    bottomSheetTheme: TBottomSheetTheme.darkBottomSheetTheme,
    scaffoldBackgroundColor: TColors().primary.withValues(alpha: 0.1),
    elevatedButtonTheme: TElevatedButtonTheme.darkElevatedButtonTheme,
    outlinedButtonTheme: TOutlinedButtonTheme.darkOutlinedButtonTheme,
    inputDecorationTheme: TTextFormFieldTheme.darkInputDecorationTheme,
  );
}
