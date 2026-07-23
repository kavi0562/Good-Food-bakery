class AppLocations {
  static const String jbiet = 'jbiet';
  static const String architecture = 'architecture';
  static const String jbrec = jbiet; // legacy alias
  static const String legacyId = 'jbrec';

  static const List<String> all = [jbiet, architecture];

  static String normalize(String? locationId) {
    if (locationId == null) return '';
    return locationId == legacyId ? jbiet : locationId;
  }

  static String displayName(String locationId) {
    switch (normalize(locationId)) {
      case jbiet:
        return 'JBIET';
      case architecture:
        return 'ARCHITECTURE';
      default:
        return locationId;
    }
  }

  static String subtitle(String locationId) {
    switch (normalize(locationId)) {
      case jbiet:
        return 'JBIET Campus Canteen';
      case architecture:
        return 'Architecture Campus Canteen';
      default:
        return '';
    }
  }

  static String icon(String locationId) {
    switch (normalize(locationId)) {
      case jbiet:
        return '🏫';
      case architecture:
        return '🏛️';
      default:
        return '🍽️';
    }
  }
}
