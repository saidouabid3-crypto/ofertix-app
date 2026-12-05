/// In-memory banner feed for one app session.
///
/// Home was opening a new stream on every rebuild, so `/ads/banners` fired
/// again before the first response landed. This cache shares that in-flight
/// request and then serves the same list without another network call.
class BannerSessionCache {
  BannerSessionCache._();

  static final BannerSessionCache instance = BannerSessionCache._();

  final Map<String, List<Object>> _values = {};
  final Map<String, Future<List<Object>>> _inflight = {};
  final Set<String> _impressions = {};

  Future<List<T>> getOrLoad<T extends Object>(
    String key,
    Future<List<T>> Function() load,
  ) async {
    final cached = _values[key];
    if (cached != null) return cached.cast<T>();

    final pending = _inflight[key];
    if (pending != null) {
      final items = await pending;
      return items.cast<T>();
    }

    final future = load().then<List<Object>>((items) => items);
    _inflight[key] = future;
    try {
      final items = await future;
      _values[key] = items;
      return items.cast<T>();
    } finally {
      _inflight.remove(key);
    }
  }

  /// True only the first time [adId] is recorded this session.
  bool claimImpression(String adId) {
    final id = adId.trim();
    if (id.isEmpty) return false;
    return _impressions.add(id);
  }

  void reset() {
    _values.clear();
    _inflight.clear();
    _impressions.clear();
  }
}
