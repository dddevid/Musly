import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:musly/services/lrclib_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sends every connection to a server on this machine.
class _LocalOnly extends HttpOverrides {
  _LocalOnly(this.port);

  final int port;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (_, __, ___) =>
            Socket.startConnect(InternetAddress.loopbackIPv4, port);
}

Map<String, dynamic> _song(String artist, String track, int? duration) => {
      'artistName': artist,
      'trackName': track,
      'duration': duration,
      'syncedLyrics': '[00:01.00] $track by $artist, $duration s',
    };

final _songs = [
  // LRCLIB really has a record with this name, it is "Party" by Queen.
  _song('Queen', 'Remastered 2011', 145),
  _song('Queen', 'Ogre Battle', 250),
  _song('Queen', 'Flash (Remastered 2011)', 168),
  _song('KIAN', 'Sunbeam', 207),
  _song('Wild Orchid', 'Fire', 209),
  _song('Eminem', 'Houdini', 227),
  _song('Pretenders', 'Hymn to Her', 297),
  _song('Queen', 'Queen', 100),
  _song('Bad Company', 'Bad Company (Remastered)', 290),
  _song('Nena', '99 Luftballons (Demo)', null),
  _song('Nena', '99 Luftballons (Live)', 301),
  _song('Nena', '99 Luftballons (New Version)', 234),
];

Set<String> _words(String text) => text
    .toLowerCase()
    .split(RegExp('[^a-z0-9]+'))
    .where((word) => word.isNotEmpty)
    .toSet();

/// Like LRCLIB: /get wants the exact names, /search returns every song that has
/// all words of the query in its names.
Object? _answer(Uri uri) {
  final query = uri.queryParameters;
  if (uri.path == '/api/get') {
    for (final song in _songs) {
      if (song['artistName'] == query['artist_name'] &&
          song['trackName'] == query['track_name']) {
        return song;
      }
    }
    return null;
  }
  final wanted = _words(query['q']!);
  return _songs
      .where((song) => _words('${song['artistName']} ${song['trackName']}')
          .containsAll(wanted))
      .toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HttpServer server;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      final answer = _answer(request.uri);
      request.response
        ..statusCode = answer == null ? 404 : 200
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(answer))
        ..close();
    });
    HttpOverrides.global = _LocalOnly(server.port);
  });

  tearDownAll(() => server.close(force: true));

  Future<String?> lyrics(String artist, String title, {int? duration}) async {
    final result = await LrcLibService().searchLyrics(
      artist: artist,
      title: title,
      durationSeconds: duration,
    );
    return (result?['value'] as String?)?.substring('[00:01.00] '.length);
  }

  group('LrcLibService search', () {
    test('keeps the song name when a version note follows it', () async {
      expect(
        await lyrics('Queen', 'Ogre Battle - Remastered 2011', duration: 248),
        'Ogre Battle by Queen, 250 s',
      );
    });

    test('does not repeat the lyrics for the next song of a remaster',
        () async {
      await lyrics('Queen', 'Ogre Battle - Remastered 2011', duration: 248);
      expect(
        await lyrics('Queen', 'Flash - Remastered 2011', duration: 168),
        'Flash (Remastered 2011) by Queen, 168 s',
      );
    });

    test('shows nothing when only other songs are found', () async {
      expect(await lyrics('Hallman', 'Sunbeam', duration: 170), isNull);
      expect(await lyrics('Travel Light', 'Wild Fire', duration: 184), isNull);
      expect(
        await lyrics('Queen', 'Dreamers Ball - Remastered 2011', duration: 210),
        isNull,
      );
    });

    test('takes the version closest in length', () async {
      expect(
        await lyrics('Nena', '99 Luftballons', duration: 233),
        '99 Luftballons (New Version) by Nena, 234 s',
      );
      // Another version of the same song, it must not come from the cache.
      expect(
        await lyrics('Nena', '99 Luftballons', duration: 300),
        '99 Luftballons (Live) by Nena, 301 s',
      );
    });

    test('still understands the titles of videos', () async {
      expect(
        await lyrics('Music Zone', 'Eminem - Houdini (Official Video)'),
        'Houdini by Eminem, 227 s',
      );
      expect(
        await lyrics(
            'TheRover98TB', 'Hymn to Her [Official video] - Pretenders'),
        'Hymn to Her by Pretenders, 297 s',
      );
      expect(
        await lyrics('Music Zone', 'Bad Company - Bad Company'),
        'Bad Company (Remastered) by Bad Company, 290 s',
      );
      expect(await lyrics('Music Zone', 'Queen - Queen of Hearts'), isNull);
    });
  });
}
