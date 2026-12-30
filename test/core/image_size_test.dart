import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:urclinic_clinic_app/core/media/image_size.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads the size of a picture', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawPaint(ui.Paint());
    final image = await recorder.endRecording().toImage(40, 20);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);

    expect(await readImageSize(png!.buffer.asUint8List()), (
      width: 40,
      height: 20,
    ));
  });

  test('bytes that are not a picture have no size', () async {
    expect(await readImageSize(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
