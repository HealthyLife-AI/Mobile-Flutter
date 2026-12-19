import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:healthylife_ai/core/storage/storage_service.dart';
import 'package:healthylife_ai/data/repositories/recipe_photo_store.dart';

Uint8List _jpeg(int width, int height) => Uint8List.fromList(
    img.encodeJpg(img.Image(width: width, height: height), quality: 90));

class _Files {
  _Files(this.bytes);
  Uint8List? bytes;
  final paths = <String>[];

  Future<Uint8List> getBytes(String path) async {
    paths.add(path);
    final b = bytes;
    if (b == null) throw Exception('offline');
    return b;
  }
}

void main() {
  test('downscales a large photo and keeps it as a JPEG', () {
    final out = RecipePhotoStore.compress(_jpeg(1600, 1200));
    final decoded = img.decodeJpg(out)!;
    expect(decoded.width, RecipePhotoStore.maxSide);
    expect(decoded.height, 480);
  });

  test('a small photo is not enlarged', () {
    final decoded = img.decodeJpg(RecipePhotoStore.compress(_jpeg(200, 100)))!;
    expect(decoded.width, 200);
  });

  test('fetches once, then serves memory and storage without the network',
      () async {
    final storage = MemoryStorageService();
    final files = _Files(_jpeg(900, 600));
    final store = RecipePhotoStore(storage, files.getBytes);

    final first = await store.photoFor(7);
    expect(first, isNotNull);
    expect(files.paths, ['foods/7/recipe-photo']);

    await store.photoFor(7);
    expect(files.paths, hasLength(1));

    // A new run (empty memory) with no network still shows it.
    files.bytes = null;
    final later = await RecipePhotoStore(storage, files.getBytes).photoFor(7);
    expect(later, first);
  });

  test('offline with nothing stored gives null, not an error', () async {
    final store =
        RecipePhotoStore(MemoryStorageService(), _Files(null).getBytes);
    expect(await store.photoFor(9), isNull);
  });

  test('sign-out forgets every photo, in memory and on disk', () async {
    final storage = MemoryStorageService();
    final files = _Files(_jpeg(300, 300));
    final store = RecipePhotoStore(storage, files.getBytes);
    await store.photoFor(1);

    await store.forgetPatientData();
    files.bytes = null;
    expect(await store.photoFor(1), isNull);
    expect(await RecipePhotoStore(storage, files.getBytes).photoFor(1), isNull);
  });

  test('keeps only the most recent photos', () async {
    final storage = MemoryStorageService();
    final files = _Files(_jpeg(100, 100));
    final store = RecipePhotoStore(storage, files.getBytes);
    for (var id = 1; id <= RecipePhotoStore.maxKept + 3; id++) {
      await store.photoFor(id);
    }
    files.bytes = null;
    final fresh = RecipePhotoStore(storage, files.getBytes);
    expect(await fresh.photoFor(1), isNull);
    expect(await fresh.photoFor(RecipePhotoStore.maxKept + 3), isNotNull);
  });
}
