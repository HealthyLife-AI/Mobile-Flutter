import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../core/errors/app_exception.dart';
import '../../core/logging/app_logger.dart';
import '../../core/storage/patient_cache.dart';
import '../../core/storage/storage_service.dart';

/// What the store needs from the network: an authenticated read of bytes
/// (`FileTransferClient.getBytes`).
typedef RecipePhotoSource = Future<Uint8List> Function(String path);

/// Recipe photos for the meal screen. The server serves each one behind the
/// patient's login (`GET foods/{id}/recipe-photo`), so it is fetched with the
/// session, shrunk once to [maxSide] px and kept on the device, which is what
/// lets it show offline next to the cached plan.
///
/// The newest [maxKept] photos are kept; sign-out removes all of them
/// ([PatientCache]), like the plan they belong to.
class RecipePhotoStore implements PatientCache {
  RecipePhotoStore(this._storage, this._source);

  /// Longest side kept on the device.
  static const maxSide = 640;
  static const maxKept = 24;
  static const _quality = 72;
  static const _key = StorageKeys.recipePhotos;

  final StorageService _storage;
  final RecipePhotoSource? _source;
  Map<String, String>? _photos;

  /// The photo of the recipe food [foodId], or null when there is none and
  /// the network cannot give one (never an error: the card shows no photo).
  Future<Uint8List?> photoFor(int foodId) async {
    final photos = await _load();
    final stored = photos['$foodId'];
    if (stored != null) return base64Decode(stored);

    final source = _source;
    if (source == null) return null;
    try {
      final bytes = compress(await source('foods/$foodId/recipe-photo'));
      photos['$foodId'] = base64Encode(bytes);
      while (photos.length > maxKept) {
        photos.remove(photos.keys.first);
      }
      await _save(photos);
      return bytes;
    } catch (error) {
      const DefaultAppLogger().warn('Recipe photo not available', error: error);
      return null;
    }
  }

  /// Shrinks [bytes] to at most [maxSide] px on the long side and re-encodes
  /// it as a JPEG. A smaller photo keeps its size.
  static Uint8List compress(Uint8List bytes) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw const FormatException('Not an image');
    final longest =
        decoded.width > decoded.height ? decoded.width : decoded.height;
    final scaled = longest <= maxSide
        ? decoded
        : img.copyResize(decoded,
            width: decoded.width >= decoded.height ? maxSide : null,
            height: decoded.height > decoded.width ? maxSide : null);
    return Uint8List.fromList(img.encodeJpg(scaled, quality: _quality));
  }

  @override
  Future<void> forgetPatientData() async {
    _photos = {};
    await _storage.remove(_key);
  }

  Future<Map<String, String>> _load() async {
    final cached = _photos;
    if (cached != null) return cached;
    Map<String, dynamic>? raw;
    try {
      raw = await _storage.readMap(_key);
    } on StorageException {
      raw = null;
    }
    return _photos = {
      for (final e in (raw ?? const <String, dynamic>{}).entries)
        if (e.value is String) e.key: e.value as String,
    };
  }

  Future<void> _save(Map<String, String> photos) async {
    try {
      await _storage.writeMap(_key, photos);
    } catch (error) {
      const DefaultAppLogger().warn('Recipe photo not kept', error: error);
    }
  }
}
