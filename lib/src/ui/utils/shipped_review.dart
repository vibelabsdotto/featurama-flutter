import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../featurama_client.dart';
import '../../models/feature_request.dart';
import '../../models/review_links_config.dart';
import '../../platform/platform.dart'
    if (dart.library.ui) '../../platform/platform_flutter.dart';

const _storageKey = 'featurama_shipped_review';
const _minInterval = Duration(days: 90);
const _maxStoredIds = 1000;
const _donePageSize = 100;
const _maxDonePages = 3;

/// A request of this device that is live now.
typedef ShippedRequest = ({FeatureRequest request, bool isOwn});

bool _hasHost(String url, String host) =>
    RegExp(
      '^https://([^/?#]+)',
      caseSensitive: false,
    ).firstMatch(url)?[1]?.toLowerCase() ==
    host;

/// The store link for the running [platform], or null when the review card
/// must stay hidden.
String? storeReviewUrl(ReviewLinksConfig? links, TargetPlatform platform) {
  if (kIsWeb) return null;
  if (platform == TargetPlatform.iOS) {
    final url = links?.appStoreUrl;
    if (url == null || !_hasHost(url, 'apps.apple.com')) return null;
    if (RegExp(r'[?&]action=write-review(?:[&#]|$)').hasMatch(url)) return url;
    final hashIndex = url.indexOf('#');
    final base = hashIndex < 0 ? url : url.substring(0, hashIndex);
    final hash = hashIndex < 0 ? '' : url.substring(hashIndex);
    final separator = !base.contains('?')
        ? '?'
        : base.endsWith('?') || base.endsWith('&')
        ? ''
        : '&';
    return '$base${separator}action=write-review$hash';
  }
  if (platform == TargetPlatform.android) {
    final url = links?.playStoreUrl;
    return url != null && _hasHost(url, 'play.google.com') ? url : null;
  }
  return null;
}

({FeaturamaClient client, String viewer, Future<ShippedRequest?> result})?
_inFlight;

/// Compares the Done list with the previous board visit and returns at most
/// one request this device submitted or voted for.
///
/// The first visit only records a baseline. The result is offered again on the
/// next visit until [markShippedShown] is called, so a card nobody saw does not
/// use up the 90-day limit.
Future<ShippedRequest?> findShippedRequest(
  FeaturamaClient client,
  String viewer, {
  required bool canNotify,
  DateTime? now,
}) {
  // A second screen during the check must reuse it. Otherwise it would find the
  // request already marked as shown.
  final running = _inFlight;
  if (running != null && running.client == client && running.viewer == viewer) {
    return running.result;
  }
  final result = _check(client, viewer, canNotify, now ?? DateTime.now());
  final entry = (client: client, viewer: viewer, result: result);
  _inFlight = entry;
  return result.whenComplete(() {
    if (_inFlight == entry) _inFlight = null;
  });
}

Future<ShippedRequest?> _check(
  FeaturamaClient client,
  String viewer,
  bool canNotify,
  DateTime now,
) async {
  final done = await _fetchDone(client, viewer);
  final doneIds = [for (final request in done) request.id];
  final previous = await _readState();
  if (previous == null) {
    await _writeState(known: _merge([], doneIds), shown: [], lastShownAt: null);
    return null;
  }

  final candidates = [
    for (final request in done)
      if (!previous.known.contains(request.id) &&
          !previous.shown.contains(request.id))
        (request: request, isOwn: request.submitterIdentifier == viewer),
  ].where((item) => item.isOwn || item.request.hasVoted);
  final lastShownAt = previous.lastShownAt;
  final allowed =
      canNotify &&
      (lastShownAt == null ||
          now.millisecondsSinceEpoch - lastShownAt >=
              _minInterval.inMilliseconds);
  final shipped = allowed
      ? candidates.where((item) => item.isOwn).firstOrNull ??
            candidates.firstOrNull
      : null;

  await _writeState(
    known: _merge(previous.known, [
      for (final id in doneIds)
        if (id != shipped?.request.id) id,
    ]),
    shown: previous.shown,
    lastShownAt: lastShownAt,
  );
  return shipped;
}

/// Records that the user saw the card for [requestId]. Starts the 90 days.
Future<void> markShippedShown(String requestId, {DateTime? now}) async {
  final previous = await _readState();
  await _writeState(
    known: _merge(previous?.known ?? [], [requestId]),
    shown: _merge(previous?.shown ?? [], [requestId]),
    lastShownAt: (now ?? DateTime.now()).millisecondsSinceEpoch,
  );
}

Future<List<FeatureRequest>> _fetchDone(
  FeaturamaClient client,
  String viewer,
) async {
  final items = <FeatureRequest>[];
  for (var page = 1; page <= _maxDonePages; page++) {
    final response = await client.getRequests(
      page: page,
      pageSize: _donePageSize,
      filter: 'done',
      submitterIdentifier: viewer,
    );
    items.addAll(response.items);
    if (page * _donePageSize >= response.totalCount || response.items.isEmpty) {
      break;
    }
  }
  return [
    for (final item in items)
      if (item.status == FeatureRequestStatus.done) item,
  ];
}

typedef _State = ({List<String> known, List<String> shown, int? lastShownAt});

Future<_State?> _readState() async {
  final raw = await readValue(_storageKey);
  if (raw == null) return null;
  try {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return (
      known: _strings(json['knownDoneIds']),
      shown: _strings(json['shownIds']),
      lastShownAt: json['lastShownAt'] is int
          ? json['lastShownAt'] as int
          : null,
    );
  } catch (_) {
    return null;
  }
}

List<String> _strings(Object? value) => [
  if (value is List) ...value.whereType<String>(),
];

Future<void> _writeState({
  required List<String> known,
  required List<String> shown,
  required int? lastShownAt,
}) => writeValue(
  _storageKey,
  jsonEncode({
    'knownDoneIds': known,
    'shownIds': shown,
    'lastShownAt': lastShownAt,
  }),
);

List<String> _merge(List<String> previous, List<String> added) {
  final merged = {...previous, ...added}.toList();
  return merged.length <= _maxStoredIds
      ? merged
      : merged.sublist(merged.length - _maxStoredIds);
}
