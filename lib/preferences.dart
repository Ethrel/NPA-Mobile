import 'package:shared_preferences/shared_preferences.dart';

/// The app's saved settings. Keys must not change, or users lose their values.
class Preferences {
  Preferences(this._store);

  static Future<Preferences> load() async => Preferences(await SharedPreferences.getInstance());

  static const String gameHost = 'np.ironhelmet.com';

  static const String _lastVisitedUrl = 'lastVisitedURI';
  static const String _agentBaseUrl = 'npaInjectURI';
  static const String _labelsVisible = 'labelsVisible';
  static const String _pinnedActions = 'pinnedActions';
  static const String _policyVersion = 'policyVersion';

  final SharedPreferences _store;

  /// The page to reopen on launch.
  String get lastVisitedUrl => _store.getString(_lastVisitedUrl) ?? 'https://$gameHost';
  set lastVisitedUrl(String url) => _store.setString(_lastVisitedUrl, url);

  /// The folder the Agent's files are downloaded from. Must end with a slash.
  String get agentBaseUrl =>
      _store.getString(_agentBaseUrl) ?? 'https://bitbucket.org/osrictheknight/iosnpagent/raw/HEAD/';

  bool get labelsVisible => _store.getBool(_labelsVisible) ?? true;

  /// The buttons on the quick action bar, as JSON. Null until they're changed.
  String? get pinnedActions => _store.getString(_pinnedActions);
  set pinnedActions(String? json) =>
      json == null ? _store.remove(_pinnedActions) : _store.setString(_pinnedActions, json);

  /// Whether the player used the app before [version] of the privacy policy
  /// and hasn't been told about it. New players have nothing to compare it with.
  bool needsPolicyNotice(int version) {
    if (!_store.containsKey(_lastVisitedUrl)) policyVersion = version;
    return policyVersion < version;
  }

  /// The latest version of the privacy policy the player was told about. 0 if none.
  int get policyVersion => _store.getInt(_policyVersion) ?? 0;
  set policyVersion(int version) => _store.setInt(_policyVersion, version);
}
