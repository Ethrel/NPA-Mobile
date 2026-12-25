import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:neptunes_pride_agent_mobile/agent_assets.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('npam_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  AgentAssetLoader loader(MockClientHandler handler, {String base = 'https://example.com/agent/'}) => AgentAssetLoader(
        baseUri: Uri.parse(base),
        cacheDirectory: dir,
        client: MockClient(handler),
        timeout: const Duration(milliseconds: 200),
      );

  Future<http.Response> ok(http.Request request) async =>
      http.Response('body of ${request.url.pathSegments.last}', 200, headers: {'etag': '"v1"'});

  test('downloads both files', () async {
    final assets = await loader(ok).load();
    expect(assets.js, 'body of intel.js');
    expect(assets.css, 'body of intel.css');
  });

  test('revalidates by ETag and reuses the cache on 304', () async {
    await loader(ok).load();
    final etags = <String?>[];
    final assets = await loader((request) async {
      etags.add(request.headers['If-None-Match']);
      return http.Response('', 304);
    }).load();
    expect(etags, ['"v1"', '"v1"']);
    expect(assets.js, 'body of intel.js');
  });

  test('revalidates by date when there is no ETag', () async {
    const date = 'Thu, 22 Oct 2026 11:12:22 GMT';
    await loader((_) async => http.Response('dated', 200, headers: {'last-modified': date})).load();
    final assets = await loader((request) async {
      expect(request.headers['If-Modified-Since'], date);
      return http.Response('', 304);
    }).load();
    expect(assets.js, 'dated');
  });

  test('picks up a new version', () async {
    await loader(ok).load();
    expect((await loader((_) async => http.Response('new', 200)).load()).js, 'new');
    expect((await loader((_) async => http.Response('', 500)).load()).js, 'new');
  });

  test('falls back to the cache on errors and timeouts', () async {
    await loader(ok).load();
    for (final handler in <MockClientHandler>[
      (_) async => http.Response('Not found', 404),
      (_) async => throw const SocketException('offline'),
      (_) => Future.delayed(const Duration(seconds: 1), () => http.Response('late', 200)),
    ]) {
      expect((await loader(handler).load()).js, 'body of intel.js');
    }
  });

  test('waits longer when nothing is cached', () async {
    final assets = await loader((_) => Future.delayed(const Duration(milliseconds: 500), () => http.Response('slow', 200))).load();
    expect(assets.js, 'slow');
  });

  test('ignores a corrupt cache, or one from another source', () async {
    await loader(ok).load();
    Future<http.Response> fail(http.Request _) async => http.Response('', 500);
    await expectLater(loader(fail, base: 'https://other.example/').load(), throwsA(isA<HttpException>()));
    File('${dir.path}/intel.js.json').writeAsStringSync('{"uri":');
    await expectLater(loader(fail).load(), throwsA(isA<HttpException>()));
    expect((await loader(ok).load()).js, 'body of intel.js');
  });

  test('retries after a failure, but shares a success', () async {
    var online = false;
    var requests = 0;
    final agent = loader((request) async {
      requests++;
      return online ? await ok(request) : http.Response('', 500);
    });
    await expectLater(agent.load(), throwsA(isA<HttpException>()));
    online = true;
    await agent.load();
    final afterSuccess = requests;
    await agent.load();
    expect(requests, afterSuccess);
  });
}
