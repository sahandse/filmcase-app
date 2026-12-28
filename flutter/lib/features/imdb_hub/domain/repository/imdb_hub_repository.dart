/// Contract for cinema hub data.
abstract class ImdbHubRepository {
  Future<ImdbHubResult> load(int tab, {bool refresh = false});
}

/// Result of a cinema hub load.
class ImdbHubResult {
  const ImdbHubResult({
    required this.rows,
    required this.cached,
    required this.updated,
  });

  final List<Map<String, dynamic>> rows;
  final bool cached;
  final DateTime? updated;
}
