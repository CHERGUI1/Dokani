import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../data/hive_database.dart';
import '../theme/app_theme.dart';

class AppPreferencesState extends Equatable {
  final Locale locale;
  final Color primaryColor;

  const AppPreferencesState({
    required this.locale,
    required this.primaryColor,
  });

  AppPreferencesState copyWith({
    Locale? locale,
    Color? primaryColor,
  }) {
    return AppPreferencesState(
      locale: locale ?? this.locale,
      primaryColor: primaryColor ?? this.primaryColor,
    );
  }

  @override
  List<Object?> get props => [locale, primaryColor];
}

class AppPreferencesCubit extends Cubit<AppPreferencesState> {
  static const String _keyLanguage = 'language_code';
  static const String _keyColor = 'primary_color_value';

  AppPreferencesCubit() : super(_loadInitialPreferences());

  static AppPreferencesState _loadInitialPreferences() {
    final box = HiveDatabase.settingsBox;
    final savedLang = box.get(_keyLanguage, defaultValue: 'ar') as String;
    final savedColorValue = box.get(
      _keyColor,
      defaultValue: AppTheme.defaultPrimaryColor.toARGB32(),
    ) as int;

    return AppPreferencesState(
      locale: Locale(savedLang == 'fr' ? 'fr' : 'ar'),
      primaryColor: Color(savedColorValue),
    );
  }

  void setLanguage(String languageCode) {
    final validCode = languageCode == 'fr' ? 'fr' : 'ar';
    HiveDatabase.settingsBox.put(_keyLanguage, validCode);
    emit(state.copyWith(locale: Locale(validCode)));
  }

  void setPrimaryColor(Color color) {
    HiveDatabase.settingsBox.put(_keyColor, color.toARGB32());
    emit(state.copyWith(primaryColor: color));
  }
}
