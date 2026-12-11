import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/utils/app_services.dart';
import '../../core/utils/translation_keys.dart';

enum _ImageSourceChoice { camera, files }

/// Every image the app uploads is picked here: a bottom sheet asks
/// "Take a picture" or "Choose from files", then
/// - camera: the system camera, resized by image_picker;
/// - files: the system file browser (Files on iOS, the file manager on
///   Android), then re-encoded as JPEG on the device. That keeps uploads
///   under the server's size limits and turns HEIC photos into a format the
///   server accepts (JPG / PNG / WebP only).
class AppImagePicker {
  AppImagePicker._();

  static final _camera = ImagePicker();
  static const _fileExtensions = ['jpg', 'jpeg', 'png', 'webp', 'heic', 'heif'];

  /// One image, or null when the user cancels.
  static Future<File?> pickOne({int quality = 85, int maxSide = 1600}) async {
    final files = await _pick(
      multiple: false,
      quality: quality,
      maxSide: maxSide,
    );
    return files.isEmpty ? null : files.first;
  }

  /// Several images from files (the camera gives one). Empty when cancelled.
  static Future<List<File>> pickMany({int quality = 85, int maxSide = 1600}) =>
      _pick(multiple: true, quality: quality, maxSide: maxSide);

  static Future<List<File>> _pick({
    required bool multiple,
    required int quality,
    required int maxSide,
  }) async {
    final choice = await _askSource();
    if (choice == null) return const [];

    try {
      if (choice == _ImageSourceChoice.camera) {
        final shot = await _camera.pickImage(
          source: ImageSource.camera,
          imageQuality: quality,
          maxWidth: maxSide.toDouble(),
          maxHeight: maxSide.toDouble(),
        );
        return shot == null ? const [] : [File(shot.path)];
      }

      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: _fileExtensions,
        allowMultiple: multiple,
      );
      final paths =
          result?.files.map((f) => f.path).whereType<String>().toList() ??
          const [];
      final files = <File>[];
      for (var i = 0; i < paths.length; i++) {
        files.add(await _shrink(paths[i], i, quality, maxSide));
      }
      return files;
    } on PlatformException catch (e) {
      final denied =
          e.code.contains('access_denied') || e.code.contains('permission');
      AppServices.showWarning(
        denied ? TKeys.cameraPermissionDenied.tr : TKeys.imagePickFailed.tr,
      );
      return const [];
    } catch (_) {
      AppServices.showWarning(TKeys.imagePickFailed.tr);
      return const [];
    }
  }

  /// Re-encodes a picked file as a JPEG at most [maxSide] px on its shorter
  /// side. Falls back to the original file if compression isn't possible.
  static Future<File> _shrink(
    String path,
    int index,
    int quality,
    int maxSide,
  ) async {
    try {
      final target =
          '${Directory.systemTemp.path}/pick_${DateTime.now().microsecondsSinceEpoch}_$index.jpg';
      final out = await FlutterImageCompress.compressAndGetFile(
        path,
        target,
        minWidth: maxSide,
        minHeight: maxSide,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      return out == null ? File(path) : File(out.path);
    } catch (_) {
      return File(path);
    }
  }

  static Future<_ImageSourceChoice?> _askSource() {
    return Get.bottomSheet<_ImageSourceChoice>(
      const _ImageSourceSheet(),
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
    );
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // The sheet's colour runs to the bottom edge, under the gesture bar,
    // instead of leaving a strip of the dimmed page there; only the content
    // is lifted above it.
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: theme.bottomSheetTheme.backgroundColor ?? colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: colors.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  TKeys.addPhoto.tr,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Get.back(),
                icon: Icon(Icons.close, color: colors.onSurfaceVariant),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Two equal tiles side by side
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _SourceButton(
                    icon: Icons.photo_camera_outlined,
                    label: TKeys.takePicture.tr,
                    onTap: () => Get.back(result: _ImageSourceChoice.camera),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SourceButton(
                    icon: Icons.photo_library_outlined,
                    label: TKeys.chooseFromFiles.tr,
                    onTap: () => Get.back(result: _ImageSourceChoice.files),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.primary.withValues(alpha: 0.18)),
    );

    // A tile: round icon on top, label centred under it
    return Material(
      color: colors.primary.withValues(alpha: 0.05),
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: colors.primary),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
