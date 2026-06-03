class ApiConfig {
  ApiConfig._();

  static const String baseUrl =
      'https://faseeh65-plantpulse-backend-v2.hf.space';

  static const String healthEndpoint = 'health';
  static const String predictEndpoint = 'predict';
  static const String identifyEndpoint = 'identify';
  static const String treatmentEndpoint = 'treatment';
  static const String historyEndpoint = 'history';
  static const String statsEndpoint = 'stats';
  static const String remindersEndpoint = 'reminders';
  static const String profileEndpoint = 'profile';

  static final Uri _baseUri = Uri.parse(baseUrl);

  static Uri uri(
    String path, {
    Map<String, Object?> queryParameters = const {},
  }) {
    final pathSegments = path
        .split('/')
        .where((segment) => segment.trim().isNotEmpty)
        .toList(growable: false);

    return fromSegments(pathSegments, queryParameters: queryParameters);
  }

  static Uri fromSegments(
    Iterable<String> segments, {
    Map<String, Object?> queryParameters = const {},
  }) {
    final baseSegments = _baseUri.pathSegments.where(
      (segment) => segment.isNotEmpty,
    );
    final cleanSegments = segments.where(
      (segment) => segment.trim().isNotEmpty,
    );
    final query = _stringifyQuery(queryParameters);

    return _baseUri.replace(
      pathSegments: [...baseSegments, ...cleanSegments],
      queryParameters: query.isEmpty ? null : query,
    );
  }

  static Uri healthUri() => fromSegments([healthEndpoint]);

  static Uri predictUri() => fromSegments([predictEndpoint]);

  static Uri identifyUri() => fromSegments([identifyEndpoint]);

  static Uri treatmentUri(String diseaseId, {double acres = 1.0}) =>
      fromSegments(
        [treatmentEndpoint, diseaseId],
        queryParameters: {'acres': acres},
      );

  static Uri historyUri([String? userId]) =>
      fromSegments([historyEndpoint, ?userId]);

  static Uri statsUri(String userId) =>
      fromSegments([statsEndpoint], queryParameters: {'user_id': userId});

  static Uri remindersUri({
    String? reminderId,
    String? action,
    String? userId,
  }) => fromSegments(
    [remindersEndpoint, ?reminderId, ?action],
    queryParameters: {'user_id': ?userId},
  );

  static Uri profileUri(String userId) =>
      fromSegments([profileEndpoint, userId]);

  static Uri profileSyncUri() => fromSegments([profileEndpoint, 'sync']);

  static Map<String, String> _stringifyQuery(
    Map<String, Object?> queryParameters,
  ) {
    return queryParameters.map((key, value) => MapEntry(key, value.toString()))
      ..removeWhere((_, value) => value.isEmpty || value == 'null');
  }
}
