import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:metrolist_flutter/services/live_search.dart';

void main() {
  test('debounces typing and searches only the latest query', () async {
    final requested = <String>[];
    final results = <List<String>>[];
    final search = LiveSearch<String>(
      search: (query) async {
        requested.add(query);
        return [query];
      },
      onResults: results.add,
      onError: (error) => fail('$error'),
      onLoading: (_) {},
      onEmpty: () {},
      debounceDuration: const Duration(milliseconds: 5),
    );

    search.query('blue');
    search.query('blue moon');
    await Future<void>.delayed(const Duration(milliseconds: 30));
    search.dispose();

    expect(requested, ['blue moon']);
    expect(results, [
      ['blue moon'],
    ]);
  });

  test('ignores a slow response after a newer query completes', () async {
    final pending = <String, Completer<List<String>>>{};
    final results = <List<String>>[];
    final search = LiveSearch<String>(
      search: (query) => (pending[query] = Completer<List<String>>()).future,
      onResults: results.add,
      onError: (error) => fail('$error'),
      onLoading: (_) {},
      onEmpty: () {},
    );

    search.query('older', immediate: true);
    search.query('newer', immediate: true);
    pending['newer']!.complete(['new result']);
    await Future<void>.delayed(Duration.zero);
    pending['older']!.complete(['stale result']);
    await Future<void>.delayed(Duration.zero);
    search.dispose();

    expect(results, [
      ['new result'],
    ]);
  });

  test(
    'clearing invalidates pending requests and restores empty state',
    () async {
      final pending = Completer<List<String>>();
      var emptyCalls = 0;
      final results = <List<String>>[];
      final search = LiveSearch<String>(
        search: (_) => pending.future,
        onResults: results.add,
        onError: (error) => fail('$error'),
        onLoading: (_) {},
        onEmpty: () => emptyCalls++,
      );

      search.query('song', immediate: true);
      search.query('');
      pending.complete(['stale']);
      await Future<void>.delayed(Duration.zero);
      search.dispose();

      expect(emptyCalls, 1);
      expect(results, isEmpty);
    },
  );
}
