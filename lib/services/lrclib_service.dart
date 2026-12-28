import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'storage_service.dart';

class LrcLibService {
  static final LrcLibService _instance = LrcLibService._internal();
  factory LrcLibService() => _instance;
  LrcLibService._internal();

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://lrclib.net/api',
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 6),
      headers: {
        'User-Agent': 'Musly/1.0 (https://github.com/musly)',
      },
    ),
  );

  final Map<String, Map<String, dynamic>> _cache = {};

  static final List<RegExp> _noiseRegexes = [
    RegExp(
        r'\((?:official|music|video|audio|lyrics?|lyric video|visualizer|hd|4k|remastered|live|explicit|clip|video oficial|clip officiel).*?\)',
        caseSensitive: false),
    RegExp(
        r'\[(?:official|music|video|audio|lyrics?|lyric video|visualizer|hd|4k|remastered|live|explicit|clip|video oficial|clip officiel).*?\]',
        caseSensitive: false),
    RegExp(r'\((?:feat\.|ft\.|featuring).*?\)', caseSensitive: false),
    RegExp(r'\[(?:feat\.|ft\.|featuring).*?\]', caseSensitive: false),
    RegExp(r'(?:feat\.|ft\.|featuring).*$', caseSensitive: false),
    RegExp(r'\(prod\..*?\)', caseSensitive: false),
    RegExp(r'\[prod\..*?\]', caseSensitive: false),
  ];

  static final RegExp _multiSpaceRegex = RegExp(r'\s+');
  static final RegExp _topicRegex =
      RegExp(r'\s*-\s*Topic$', caseSensitive: false);
  static final RegExp _vevoRegex = RegExp(r'\s*VEVO$', caseSensitive: false);
  static final RegExp _officialRegex =
      RegExp(r'\s*Official$', caseSensitive: false);
  static final RegExp _featRegex =
      RegExp(r'(?:feat\.|ft\.|featuring).*$', caseSensitive: false);
  static final RegExp _bracketsRegex = RegExp(r'[\(\[\{].*?[\)\]\}]');
  static final RegExp _nonWordRegex =
      RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
  static final RegExp _artistSeparatorRegex =
      RegExp(r'[,;/&]|\b(?:feat|ft|with|x)\b', caseSensitive: false);

  static String cleanTitle(String rawTitle) {
    final dash = rawTitle.indexOf(' - ');
    final title =
        _removeNoise(dash < 0 ? rawTitle : rawTitle.substring(dash + 3));

    return title.isNotEmpty ? title : rawTitle;
  }

  static String _removeNoise(String title) {
    for (final reg in _noiseRegexes) {
      title = title.replaceAll(reg, ' ');
    }

    return title
        .replaceAll('"', '')
        .replaceAll("'", '')
        .replaceAll(_multiSpaceRegex, ' ')
        .trim();
  }

  static String cleanArtist(String rawArtist) {
    var artist = rawArtist;
    artist = artist.replaceAll(_topicRegex, '');
    artist = artist.replaceAll(_vevoRegex, '');
    artist = artist.replaceAll(_officialRegex, '');
    artist = artist.replaceAll(_featRegex, '');
    return artist.trim().isNotEmpty ? artist.trim() : rawArtist;
  }

  /// The words of [text] in lower case, with a space around each of them.
  static String _words(String text) {
    final words = text
        .toLowerCase()
        .replaceAll(RegExp("['’]"), '')
        .replaceAll(_nonWordRegex, ' ')
        .trim();
    return words.isEmpty ? '' : ' $words ';
  }

  static bool _sameArtist(String a, String b) {
    final first = _words(a);
    final second = _words(b);
    if (first.isEmpty || second.isEmpty) return false;
    return first.contains(second) ||
        second.contains(first) ||
        first.replaceAll(' ', '') == second.replaceAll(' ', '');
  }

  /// Whether a search result of LRCLIB is the song with this [artist] and
  /// [title]. The search also returns other songs that share a few words.
  static bool _isSameSong(
    Map<String, dynamic> result, {
    String? artist,
    required String title,
  }) {
    final resultArtist = result['artistName'] as String? ?? '';
    final resultTitle = result['trackName'] as String? ?? '';

    String withoutBrackets(String text) {
      final words = _words(_removeNoise(text).replaceAll(_bracketsRegex, ' '));
      return words.isNotEmpty ? words : _words(text);
    }

    bool names(String text) => resultArtist
        .split(_artistSeparatorRegex)
        .map(_words)
        .any((name) => name.isNotEmpty && _words(text).contains(name));

    final track = withoutBrackets(resultTitle);
    if (track.isEmpty) return false;

    var wanted = _words(title);
    if (!wanted.contains(track)) wanted = withoutBrackets(title);
    if (!wanted.contains(track)) return false;

    // "Queen - Bohemian Rhapsody" is not a song with the name "Queen", but
    // "Bad Company - Bad Company" is.
    final dash = title.indexOf(' - ');
    final song = dash < 0 ? wanted : withoutBrackets(title.substring(dash + 3));
    if (wanted != track &&
        song != track &&
        _sameArtist(track, resultArtist)) {
      return false;
    }

    final isArtist = artist == null || _sameArtist(artist, resultArtist);
    if (dash < 1) {
      // The artist of a video is the channel, the real one is in the title.
      return isArtist || names(wanted.replaceFirst(track, ' '));
    }

    final beforeDash = title.substring(0, dash);
    if (_sameArtist(beforeDash, resultArtist) || names(beforeDash)) return true;

    // No artist before the dash, so it has to be the song.
    final isSong = _words(beforeDash).contains(track) ||
        track.contains(withoutBrackets(beforeDash));
    return isSong && (isArtist || names(title.substring(dash + 3)));
  }

  Future<Map<String, dynamic>?> searchLyrics({
    String? artist,
    required String title,
    int? durationSeconds,
  }) async {
    final isEnabled = await StorageService().getLrcLibFallback();
    if (!isEnabled) return null;

    if (title.trim().isEmpty) return null;

    final cleanedTitle = cleanTitle(title);
    final cleanedArtist =
        (artist != null && artist.isNotEmpty) ? cleanArtist(artist) : null;
    final cacheKey =
        '${cleanedArtist?.toLowerCase() ?? ''}|${title.trim().toLowerCase()}'
        '|${durationSeconds ?? ''}';

    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey];
    }

    // " - " follows the artist in the title of a video ("Eminem - Houdini"),
    // but the song in the tags of a file ("Ogre Battle - Remastered 2011").
    final dash = title.indexOf(' - ');
    final beforeDash = dash > 0 ? title.substring(0, dash) : null;

    final getPairs = <MapEntry<String, String>>[
      if (beforeDash != null) MapEntry(cleanArtist(beforeDash), cleanedTitle),
      if (cleanedArtist != null) ...[
        MapEntry(cleanedArtist, _removeNoise(title)),
        if (beforeDash != null && !_sameArtist(beforeDash, cleanedArtist))
          MapEntry(cleanedArtist, _removeNoise(beforeDash)),
      ],
    ]..removeWhere((pair) => pair.key.isEmpty || pair.value.isEmpty);

    for (final pair in getPairs) {
      try {
        final response = await _dio.get(
          '/get',
          queryParameters: {
            'artist_name': pair.key,
            'track_name': pair.value,
          },
        );

        if (response.statusCode == 200 &&
            response.data != null &&
            response.data is Map) {
          final result =
              _parseLrcLibResponse(response.data as Map<String, dynamic>);
          if (result != null) {
            _cache[cacheKey] = result;
            debugPrint(
                '[LRCLIB] Exact match found for "${pair.key} - ${pair.value}"');
            return result;
          }
        }
      } catch (_) {}
    }

    final searchQueries = <String>{
      for (final pair in getPairs) '${pair.key} ${pair.value}',
      cleanedTitle,
      title
          .replaceAll(_bracketsRegex, ' ')
          .replaceAll(_multiSpaceRegex, ' ')
          .trim(),
    };

    for (final query in searchQueries) {
      if (query.isEmpty) continue;
      try {
        final searchResp = await _dio.get(
          '/search',
          queryParameters: {
            'q': query,
          },
        );

        if (searchResp.statusCode == 200 && searchResp.data is List) {
          Map<String, dynamic>? bestMatch;
          num bestScore = double.infinity;
          for (final item in searchResp.data as List) {
            if (item is! Map<String, dynamic> ||
                !_isSameSong(item, artist: cleanedArtist, title: title)) {
              continue;
            }
            final score = _score(item, durationSeconds);
            if (score < bestScore) {
              bestMatch = item;
              bestScore = score;
            }
          }

          if (bestMatch != null) {
            final result = _parseLrcLibResponse(bestMatch);
            if (result != null) {
              _cache[cacheKey] = result;
              debugPrint('[LRCLIB] Search match found for query "$query"');
              return result;
            }
          }
        }
      } catch (e) {
        debugPrint('[LRCLIB] Search query "$query" error: $e');
      }
    }

    return null;
  }

  /// Lower is better: synced lyrics first, then the version closest in length.
  static num _score(Map<String, dynamic> item, int? durationSeconds) {
    final synced = item['syncedLyrics'] as String?;
    final plain = item['plainLyrics'] as String?;
    final hasSynced = synced != null && synced.trim().isNotEmpty;
    if (!hasSynced && (plain == null || plain.trim().isEmpty)) {
      return double.infinity;
    }

    final duration = item['duration'] as num?;
    final num difference;
    if (durationSeconds == null) {
      difference = 0;
    } else if (duration == null) {
      difference = 100000;
    } else {
      difference = (duration - durationSeconds).abs();
    }
    return difference + (hasSynced ? 0 : 1000000);
  }

  Map<String, dynamic>? _parseLrcLibResponse(Map<String, dynamic> data) {
    final synced = data['syncedLyrics'] as String?;
    if (synced != null && synced.isNotEmpty) {
      return _buildStructuredLyrics(synced);
    }

    final plain = data['plainLyrics'] as String?;
    if (plain != null && plain.isNotEmpty) {
      return {'value': plain};
    }

    return null;
  }

  Map<String, dynamic> _buildStructuredLyrics(String lrcText) {
    final lines = <Map<String, dynamic>>[];
    for (final raw in LineSplitter.split(lrcText)) {
      final line = raw.trim();
      if (line.isEmpty) continue;

      final match =
          RegExp(r'\[(\d+):(\d{2})\.(\d{2,3})\](.*)').firstMatch(line);
      if (match == null) continue;

      final minutes = int.parse(match.group(1)!);
      final seconds = int.parse(match.group(2)!);
      final fracStr = match.group(3)!;
      final text = match.group(4)!.trim();
      if (text.isEmpty) continue;

      final fracMs =
          fracStr.length == 2 ? int.parse(fracStr) * 10 : int.parse(fracStr);

      final startMs = (minutes * 60 + seconds) * 1000 + fracMs.clamp(0, 999);

      lines.add({
        'start': startMs,
        'value': text,
      });
    }

    if (lines.isEmpty) {
      return {'value': lrcText};
    }

    return {
      'value': lrcText,
      'structuredLyrics': [
        {
          'synced': true,
          'line': lines,
        },
      ],
    };
  }
}
