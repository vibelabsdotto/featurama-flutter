import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show compute;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../featurama_client.dart';
import '../../models/project_config.dart';
import '../strings/featurama_strings.dart';

const _maxImageEdge = 2048;
const _jpegQuality = 80;

/// An image the user selected, already in the format that is uploaded.
class PickedImage {
  PickedImage(this.bytes, this.contentType);

  final Uint8List bytes;
  final String contentType;

  /// Set once the upload succeeded, so a retry does not upload it again.
  String? attachmentId;
}

/// Lets the user choose up to [limit] images. No permission is required.
Future<({List<PickedImage> images, String? error})> pickImages({
  required int limit,
  required UploadsConfig config,
  required FeaturamaStrings strings,
}) async {
  final images = <PickedImage>[];
  String? error;
  try {
    final picker = ImagePicker();
    final List<XFile> files;
    if (limit == 1) {
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      files = [?file];
    } else {
      files = await picker.pickMultiImage(
        limit: limit,
        requestFullMetadata: false,
      );
    }
    // Some platforms ignore the limit.
    for (final file in files.take(limit)) {
      final image = await prepareImage(await file.readAsBytes());
      if (image.bytes.length > config.maxBytes) {
        error = strings.imageTooLarge;
      } else {
        images.add(image);
      }
    }
  } catch (_) {
    error = strings.imageAddError;
  }
  return (images: images, error: error);
}

/// Uploads all [images] that are not uploaded yet and returns their IDs.
Future<List<String>> uploadImages(
  FeaturamaClient client,
  List<PickedImage> images,
) async => [
  for (final image in images)
    image.attachmentId ??= await client.uploadImage(
      image.bytes,
      contentType: image.contentType,
    ),
];

/// Scales [source] down to 2048 px and converts it to JPEG. GIFs stay as is to
/// keep their animation.
Future<PickedImage> prepareImage(Uint8List source) async {
  if (source.length > 3 && String.fromCharCodes(source, 0, 3) == 'GIF') {
    return PickedImage(source, 'image/gif');
  }
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(source),
    getTargetSize: (width, height) {
      final scale = min(1.0, _maxImageEdge / max(width, height));
      return ui.TargetImageSize(
        width: max(1, (width * scale).round()),
        height: max(1, (height * scale).round()),
      );
    },
  );
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  // JPEG has no transparency. Draw on white instead of getting black areas.
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder)
    ..drawColor(const ui.Color(0xFFFFFFFF), ui.BlendMode.src)
    ..drawImage(image, ui.Offset.zero, ui.Paint());
  final picture = recorder.endRecording();
  final flat = await picture.toImage(image.width, image.height);
  final pixels = (await flat.toByteData())!;
  final result = await compute(_encodeJpeg, (
    pixels: pixels,
    width: flat.width,
    height: flat.height,
  ));
  picture.dispose();
  image.dispose();
  flat.dispose();
  return PickedImage(result, 'image/jpeg');
}

Uint8List _encodeJpeg(({ByteData pixels, int width, int height}) input) =>
    img.encodeJpg(
      img.Image.fromBytes(
        width: input.width,
        height: input.height,
        bytes: input.pixels.buffer,
        bytesOffset: input.pixels.offsetInBytes,
        numChannels: 4,
      ),
      quality: _jpegQuality,
      chroma: img.JpegChroma.yuv420,
    );
