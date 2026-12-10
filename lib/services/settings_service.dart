import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';

class SettingsService {
  SharedPreferences? _prefs;

  SettingsService([this._prefs]);

  Future<SharedPreferences> get _instance async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<bool> getUse24Hour() async {
    final prefs = await _instance;
    return prefs.getBool(AppConstants.keyUse24Hour) ?? false;
  }

  Future<void> setUse24Hour(bool value) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyUse24Hour, value);
  }

  Future<String> getDateFormat() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyDateFormat) ?? 'dd/MM/yyyy';
  }

  Future<void> setDateFormat(String format) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyDateFormat, format);
  }

  Future<String?> getLastBackupDate() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyLastBackupDate);
  }

  Future<String?> getLastBackupFile() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyLastBackupFile);
  }

  Future<void> setLastBackupInfo(String isoDate, String fileName) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyLastBackupDate, isoDate);
    await prefs.setString(AppConstants.keyLastBackupFile, fileName);
  }

  Future<String?> getUpiId() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyUpiId);
  }

  Future<void> setUpiId(String upiId) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyUpiId, upiId.trim());
  }

  Future<String> getUpiPayeeName() async {
    final prefs = await _instance;
    final val = prefs.getString(AppConstants.keyUpiPayeeName);
    return (val != null && val.trim().isNotEmpty) ? val.trim() : AppConstants.appName;
  }

  Future<void> setUpiPayeeName(String name) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyUpiPayeeName, name.trim());
  }

  Future<String> getUpiRedirectUrl() async {
    final prefs = await _instance;
    final saved = prefs.getString(AppConstants.keyUpiRedirectUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      return saved.trim();
    }
    return AppConstants.defaultUpiRedirectUrl;
  }

  Future<void> setUpiRedirectUrl(String url) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyUpiRedirectUrl, url.trim());
  }

  Future<String> getLanguageCode() async {
    final prefs = await _instance;
    final val = prefs.getString(AppConstants.keyLanguageCode);
    return (val == 'ta') ? 'ta' : 'en';
  }

  Future<void> setLanguageCode(String code) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyLanguageCode, code == 'ta' ? 'ta' : 'en');
  }

  Future<String> getProfileName() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyProfileName) ?? '';
  }

  Future<void> setProfileName(String value) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyProfileName, value.trim());
  }

  Future<String> getProfileCompanyName() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyProfileCompanyName) ?? '';
  }

  Future<void> setProfileCompanyName(String value) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyProfileCompanyName, value.trim());
  }

  Future<String> getProfileImagePath() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyProfileImagePath) ?? '';
  }

  Future<void> setProfileImagePath(String value) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyProfileImagePath, value.trim());
  }

  Future<bool> getShowProfileNameInPdf() async {
    final prefs = await _instance;
    return prefs.getBool(AppConstants.keyShowProfileNameInPdf) ?? false;
  }

  Future<void> setShowProfileNameInPdf(bool value) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyShowProfileNameInPdf, value);
  }

  Future<bool> getShowProfileCompanyInPdf() async {
    final prefs = await _instance;
    return prefs.getBool(AppConstants.keyShowProfileCompanyInPdf) ?? false;
  }

  Future<void> setShowProfileCompanyInPdf(bool value) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyShowProfileCompanyInPdf, value);
  }

  Future<bool> getShowProfilePhotoInPdf() async {
    final prefs = await _instance;
    return prefs.getBool(AppConstants.keyShowProfilePhotoInPdf) ?? false;
  }

  Future<void> setShowProfilePhotoInPdf(bool value) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyShowProfilePhotoInPdf, value);
  }

  Future<String> getThemePreset() async {
    final prefs = await _instance;
    return prefs.getString(AppConstants.keyThemePreset) ?? 'classic_green';
  }

  Future<void> setThemePreset(String presetId) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyThemePreset, presetId);
  }

  Future<Map<String, dynamic>> exportSettings() async {
    return {
      AppConstants.keyUse24Hour: await getUse24Hour(),
      AppConstants.keyDateFormat: await getDateFormat(),
      AppConstants.keyUpiId: await getUpiId() ?? '',
      AppConstants.keyUpiPayeeName: await getUpiPayeeName(),
      AppConstants.keyUpiRedirectUrl: await getUpiRedirectUrl(),
      AppConstants.keyLanguageCode: await getLanguageCode(),
      AppConstants.keyProfileName: await getProfileName(),
      AppConstants.keyProfileCompanyName: await getProfileCompanyName(),
      AppConstants.keyShowProfileNameInPdf: await getShowProfileNameInPdf(),
      AppConstants.keyShowProfileCompanyInPdf: await getShowProfileCompanyInPdf(),
      AppConstants.keyShowProfilePhotoInPdf: await getShowProfilePhotoInPdf(),
      AppConstants.keyThemePreset: await getThemePreset(),
    };
  }

  Future<void> importSettings(Map<String, dynamic> settings) async {
    if (settings.containsKey(AppConstants.keyUse24Hour)) {
      await setUse24Hour(settings[AppConstants.keyUse24Hour] == true);
    }
    if (settings.containsKey(AppConstants.keyDateFormat) &&
        settings[AppConstants.keyDateFormat] is String) {
      await setDateFormat(settings[AppConstants.keyDateFormat] as String);
    }
    if (settings.containsKey(AppConstants.keyUpiId) &&
        settings[AppConstants.keyUpiId] is String) {
      await setUpiId(settings[AppConstants.keyUpiId] as String);
    }
    if (settings.containsKey(AppConstants.keyUpiPayeeName) &&
        settings[AppConstants.keyUpiPayeeName] is String) {
      await setUpiPayeeName(settings[AppConstants.keyUpiPayeeName] as String);
    }
    if (settings.containsKey(AppConstants.keyUpiRedirectUrl) &&
        settings[AppConstants.keyUpiRedirectUrl] is String) {
      await setUpiRedirectUrl(settings[AppConstants.keyUpiRedirectUrl] as String);
    }
    if (settings.containsKey(AppConstants.keyLanguageCode) &&
        settings[AppConstants.keyLanguageCode] is String) {
      await setLanguageCode(settings[AppConstants.keyLanguageCode] as String);
    }
    if (settings.containsKey(AppConstants.keyProfileName) &&
        settings[AppConstants.keyProfileName] is String) {
      await setProfileName(settings[AppConstants.keyProfileName] as String);
    }
    if (settings.containsKey(AppConstants.keyProfileCompanyName) &&
        settings[AppConstants.keyProfileCompanyName] is String) {
      await setProfileCompanyName(settings[AppConstants.keyProfileCompanyName] as String);
    }
    if (settings.containsKey(AppConstants.keyShowProfileNameInPdf)) {
      await setShowProfileNameInPdf(settings[AppConstants.keyShowProfileNameInPdf] == true);
    }
    if (settings.containsKey(AppConstants.keyShowProfileCompanyInPdf)) {
      await setShowProfileCompanyInPdf(settings[AppConstants.keyShowProfileCompanyInPdf] == true);
    }
    if (settings.containsKey(AppConstants.keyShowProfilePhotoInPdf)) {
      await setShowProfilePhotoInPdf(settings[AppConstants.keyShowProfilePhotoInPdf] == true);
    }
    if (settings.containsKey(AppConstants.keyThemePreset) &&
        settings[AppConstants.keyThemePreset] is String) {
      await setThemePreset(settings[AppConstants.keyThemePreset] as String);
    }
  }
}

