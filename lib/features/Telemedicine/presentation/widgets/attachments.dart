import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:oceanic/core/network/api_client.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_config.dart';
import 'package:url_launcher/url_launcher.dart';

/// A photo or document chosen on this phone.
class PickedAttachment {
  const PickedAttachment({required this.path, required this.name});

  final String path;
  final String name;
}

enum _Source { camera, gallery, document }

/// Asks where the file is, then opens the camera, photos or files.
/// Returns null if the person changed their mind.
Future<PickedAttachment?> pickAttachment(
  BuildContext context, {
  bool allowCamera = true,
}) async {
  final source = await showModalBottomSheet<_Source>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          if (allowCamera)
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, _Source.camera),
            )
          else
            const ListTile(
              enabled: false,
              leading: Icon(Icons.camera_alt_outlined),
              title: Text('Take a photo'),
              subtitle: Text('Turn off your video first'),
            ),
          ListTile(
            leading: const Icon(Icons.photo_outlined),
            title: const Text('Choose a photo'),
            onTap: () => Navigator.pop(sheetContext, _Source.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Choose a document'),
            subtitle: const Text('PDF, JPG or PNG, up to 10 MB'),
            onTap: () => Navigator.pop(sheetContext, _Source.document),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (source == null) return null;

  if (source == _Source.document) {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final path = file?.path;
    if (file == null || path == null) return null;
    return PickedAttachment(path: path, name: file.name);
  }

  final image = await ImagePicker().pickImage(
    source: source == _Source.camera ? ImageSource.camera : ImageSource.gallery,
    // Small enough for mobile data, clear enough to read a lab result.
    imageQuality: 80,
    maxWidth: 2000,
    maxHeight: 2000,
  );
  if (image == null) return null;
  return PickedAttachment(path: image.path, name: image.name);
}

/// Sends one file and returns what the server saved: id, fileUrl, fileName.
Future<Map<String, dynamic>> uploadAttachment(
  ApiClient client,
  String path,
  PickedAttachment file, {
  Map<String, String> fields = const {},
}) async {
  final form = FormData.fromMap({
    // Before the file, so the server knows which chat it is for.
    ...fields,
    'file': await MultipartFile.fromFile(file.path, filename: file.name),
  });
  final response = await client.postFormData(path, body: form);
  return Map<String, dynamic>.from(response.data['data'] as Map);
}

/// The server sends "/files/...". This adds the server's address.
String? fullFileUrl(String? url) {
  if (url == null || url.isEmpty) return null;
  return url.startsWith('/') ? '$telemedicineServerUrl$url' : url;
}

String messageOf(Object error) {
  final text = error.toString().replaceFirst('Exception: ', '').trim();
  return text.isEmpty ? 'Something went wrong. Please try again' : text;
}

Future<void> openAttachment(
  BuildContext context, {
  required String url,
  required bool isImage,
}) async {
  if (isImage) {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _PhotoPage(url: url),
      ),
    );
    return;
  }

  final messenger = ScaffoldMessenger.maybeOf(context);
  final opened = await launchUrl(
    Uri.parse(url),
    mode: LaunchMode.externalApplication,
  ).catchError((_) => false);
  if (!opened) {
    messenger?.showSnackBar(
      const SnackBar(content: Text('No app on this phone can open the file')),
    );
  }
}

/// A photo, or a row with the document's name. Tapping it opens the file.
class AttachmentPreview extends StatelessWidget {
  const AttachmentPreview({
    super.key,
    required this.url,
    required this.isImage,
    required this.color,
    this.name,
  });

  final String url;
  final bool isImage;
  final String? name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: isImage ? 'Open photo' : 'Open document',
      child: InkWell(
        onTap: () => openAttachment(context, url: url, isImage: isImage),
        child: isImage
            ? ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: Image.network(
                    url,
                    fit: BoxFit.cover,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const SizedBox(
                            width: 160,
                            height: 120,
                            child: Center(child: CircularProgressIndicator()),
                          ),
                    errorBuilder: (_, _, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.broken_image_outlined, color: color),
                        const SizedBox(width: 8),
                        Text(
                          'Photo not available',
                          style: TextStyle(color: color),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.description_outlined, color: color),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        name ?? 'Document',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          decoration: TextDecoration.underline,
                          decorationColor: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _PhotoPage extends StatelessWidget {
  const _PhotoPage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 5,
          child: Image.network(
            url,
            errorBuilder: (_, _, _) => const Text(
              'Photo not available',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
