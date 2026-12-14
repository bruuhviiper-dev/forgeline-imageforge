import 'dart:io';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/widgets.dart' as pw;

class ImageService {
  Future<String> _outputDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final out = Directory(p.join(dir.path, 'imageforge_output'));
    if (!out.existsSync()) out.createSync(recursive: true);
    return out.path;
  }

  String _outPath(String suffix) =>
      '${DateTime.now().millisecondsSinceEpoch}_$suffix';

  Future<String> resize(String inputPath, int width, int height, {int quality = 90}) async {
    final bytes = await File(inputPath).readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Cannot decode image');
    final resized = img.copyResize(src, width: width, height: height,
        interpolation: img.Interpolation.linear);
    final ext = p.extension(inputPath).toLowerCase();
    final outDir = await _outputDir();
    final outPath = p.join(outDir, _outPath('resize$ext'));
    await _encodeAndSave(resized, outPath, quality);
    return outPath;
  }

  Future<String> compress(String inputPath, int quality) async {
    final bytes = await File(inputPath).readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Cannot decode image');
    final ext = p.extension(inputPath).toLowerCase();
    final outDir = await _outputDir();
    final suffix = ext.isNotEmpty ? 'compress$ext' : 'compress.jpg';
    final outPath = p.join(outDir, _outPath(suffix));
    final encoded = ext == '.png'
        ? img.encodePng(src, level: ((100 - quality) / 11).round())
        : img.encodeJpg(src, quality: quality);
    await File(outPath).writeAsBytes(encoded);
    return outPath;
  }

  Future<String> rotate(String inputPath, int degrees) async {
    final bytes = await File(inputPath).readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Cannot decode image');
    final rotated = img.copyRotate(src, angle: degrees.toDouble());
    final ext = p.extension(inputPath).toLowerCase();
    final outDir = await _outputDir();
    final outPath = p.join(outDir, _outPath('rotate$ext'));
    await _encodeAndSave(rotated, outPath, 92);
    return outPath;
  }

  Future<String> flip(String inputPath, bool horizontal) async {
    final bytes = await File(inputPath).readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Cannot decode image');
    final flipped = img.flip(src,
        direction: horizontal ? img.FlipDirection.horizontal : img.FlipDirection.vertical);
    final ext = p.extension(inputPath).toLowerCase();
    final outDir = await _outputDir();
    final outPath = p.join(outDir, _outPath('flip$ext'));
    await _encodeAndSave(flipped, outPath, 92);
    return outPath;
  }

  Future<String> convertFormat(String inputPath, String format, {int quality = 90}) async {
    final bytes = await File(inputPath).readAsBytes();
    final src = img.decodeImage(bytes);
    if (src == null) throw Exception('Cannot decode image');
    final outDir = await _outputDir();
    final outPath = p.join(outDir, _outPath('convert.$format'));
    List<int> encoded;
    switch (format) {
      case 'png':
        encoded = img.encodePng(src);
        break;
      case 'webp':
        encoded = img.encodeNamedImage(outPath, src) ?? img.encodeJpg(src, quality: quality);
        break;
      default:
        encoded = img.encodeJpg(src, quality: quality);
    }
    await File(outPath).writeAsBytes(encoded);
    return outPath;
  }

  Future<String> toPdf(List<String> imagePaths) async {
    final document = pw.Document();
    for (final path in imagePaths) {
      final bytes = await File(path).readAsBytes();
      final pdfImage = pw.MemoryImage(bytes);
      document.addPage(pw.Page(
        build: (ctx) => pw.Center(
          child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
        ),
      ));
    }
    final outDir = await _outputDir();
    final outPath = p.join(outDir, _outPath('imageforge.pdf'));
    await File(outPath).writeAsBytes(await document.save());
    return outPath;
  }

  Future<void> _encodeAndSave(img.Image image, String outPath, int quality) async {
    final ext = p.extension(outPath).toLowerCase();
    List<int> encoded;
    if (ext == '.png') {
      encoded = img.encodePng(image);
    } else if (ext == '.webp') {
      encoded = img.encodeNamedImage(outPath, image) ?? img.encodeJpg(image, quality: quality);
    } else {
      encoded = img.encodeJpg(image, quality: quality);
    }
    await File(outPath).writeAsBytes(encoded);
  }
}
