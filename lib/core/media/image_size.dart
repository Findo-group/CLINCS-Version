import 'dart:typed_data';
import 'dart:ui' as ui;

typedef ImageSize = ({int width, int height});

typedef ReadImageSize = Future<ImageSize?> Function(Uint8List bytes);

/// The width and height of a picked picture, turned as it will be shown, or
/// null when the bytes are not a picture.
Future<ImageSize?> readImageSize(Uint8List bytes) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? image;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    image = await ui.ImageDescriptor.encoded(buffer);
    return (width: image.width, height: image.height);
  } on Exception {
    return null;
  } finally {
    image?.dispose();
    buffer?.dispose();
  }
}
