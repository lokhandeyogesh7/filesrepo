import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:archive/archive.dart';

class ScormManager {
  final String scormUrl = "https://raw.githubusercontent.com/lokhandeyogesh7/filesrepo/master/POSH%20Essentials%20for%20IC.zip";

  Future<String?> downloadAndExtractCourse(Function(double) onProgress) async {
    try {
      // 1. Get the local Application Documents directory path securely
      Directory appDocDir = await getApplicationDocumentsDirectory();
      String baseDirectoryPath = "${appDocDir.path}/scorm_courses";
      String courseExtractionPath = "$baseDirectoryPath/posh_essentials";
      String zipFilePath = "$baseDirectoryPath/course.zip";

      // Ensure directory branches exist on the device file system
      await Directory(baseDirectoryPath).create(recursive: true);

      // Clean historical data to avoid file write access conflicts
      Directory extractionDir = Directory(courseExtractionPath);
      if (await extractionDir.exists()) {
        await extractionDir.delete(recursive: true);
      }
      await extractionDir.create(recursive: true);

      // 2. Network Download via DIO
      Dio dio = Dio();
      await dio.download(
        scormUrl,
        zipFilePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            onProgress(received / total);
          }
        },
      );

      // 3. Unzip content directly into device storage
      final bytes = File(zipFilePath).readAsBytesSync();
      final decodedArchive = ZipDecoder().decodeBytes(bytes);

      for (final entity in decodedArchive) {
        final entityPath = '$courseExtractionPath/${entity.name}';

        // Block directory traversal safety risks (macOS/iOS specific requirement)
        if (entity.name.contains('..')) continue;

        if (entity.isFile) {
          final data = entity.content as List<int>;
          File(entityPath)
            ..createSync(recursive: true)
            ..writeAsBytesSync(data);
        } else {
          await Directory(entityPath).create(recursive: true);
        }
      }

      // 4. Clean up the zip file from system storage
      File zipFile = File(zipFilePath);
      if (await zipFile.exists()) {
        await zipFile.delete();
      }

      // Verify the file exists natively as an io.File, NOT a Flutter compiled asset
      File indexFile = File("$courseExtractionPath/story.html");
      if (await indexFile.exists()) {
        print("SCORM Player Target Verified at App Storage: ${indexFile.path}");
        return indexFile.path; // Absolute system file path string
      } else {
        print("Extraction completed but index.html was not found in the root directory.");
        return null;
      }
    } catch (e) {
      print("SCORM Extraction Engine Failure: $e");
      return null;
    }
  }
}