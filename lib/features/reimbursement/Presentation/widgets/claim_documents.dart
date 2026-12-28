import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

/// Must match the limits on the server.
const int maxClaimDocuments = 5;
const int _maxBytes = 10 * 1024 * 1024;

class ClaimDocument {
  const ClaimDocument({required this.path, required this.name});

  final String path;
  final String name;

  bool get isPdf => name.toLowerCase().endsWith('.pdf');
}

/// Adds, previews and removes the receipts of one claim.
class ClaimDocuments extends StatefulWidget {
  const ClaimDocuments({
    super.key,
    required this.documents,
    required this.onChanged,
  });

  final List<ClaimDocument> documents;
  final ValueChanged<List<ClaimDocument>> onChanged;

  @override
  State<ClaimDocuments> createState() => _ClaimDocumentsState();
}

enum _Source { camera, gallery, pdf }

class _ClaimDocumentsState extends State<ClaimDocuments> {
  // Large enough to read a receipt, and a fraction of the original size.
  static const double _maxSide = 2000;
  static const int _quality = 80;

  final _imagePicker = ImagePicker();
  bool _isPicking = false;

  int get _left => maxClaimDocuments - widget.documents.length;

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _add() async {
    if (_isPicking || _left <= 0) return;

    final source = await showModalBottomSheet<_Source>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, _Source.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose photos'),
              onTap: () => Navigator.pop(sheetContext, _Source.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf_outlined),
              title: const Text('Choose a PDF'),
              onTap: () => Navigator.pop(sheetContext, _Source.pdf),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    _isPicking = true;
    try {
      await _accept(await _pick(source));
    } on PlatformException {
      _show('Could not open it. Check the app permissions in your settings.');
    } finally {
      _isPicking = false;
    }
  }

  Future<List<ClaimDocument>> _pick(_Source source) async {
    switch (source) {
      case _Source.camera:
        return _fromImages([await _pickOneImage(ImageSource.camera)]);

      case _Source.gallery:
        // The picker does not allow a limit of 1.
        if (_left == 1) {
          return _fromImages([await _pickOneImage(ImageSource.gallery)]);
        }
        return _fromImages(
          await _imagePicker.pickMultiImage(
            maxWidth: _maxSide,
            maxHeight: _maxSide,
            imageQuality: _quality,
            limit: _left,
          ),
        );

      case _Source.pdf:
        final file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: ['pdf'],
        );
        final path = file?.path;
        if (file == null || path == null) return [];
        return [ClaimDocument(path: path, name: file.name)];
    }
  }

  Future<XFile?> _pickOneImage(ImageSource source) => _imagePicker.pickImage(
    source: source,
    maxWidth: _maxSide,
    maxHeight: _maxSide,
    imageQuality: _quality,
  );

  List<ClaimDocument> _fromImages(List<XFile?> images) => [
    for (final image in images)
      if (image != null) ClaimDocument(path: image.path, name: image.name),
  ];

  Future<void> _accept(List<ClaimDocument> picked) async {
    if (picked.isEmpty) return;

    final accepted = <ClaimDocument>[];
    String? problem;

    for (final document in picked) {
      if (widget.documents.any((d) => d.path == document.path)) continue;
      if (accepted.length == _left) {
        // Some phones ignore the picker's limit.
        problem = 'You can attach up to $maxClaimDocuments documents';
        break;
      }
      if (await File(document.path).length() > _maxBytes) {
        problem = '"${document.name}" is larger than 10MB';
        continue;
      }
      accepted.add(document);
    }

    if (!mounted) return;
    if (accepted.isNotEmpty) {
      widget.onChanged([...widget.documents, ...accepted]);
    }
    if (problem != null) _show(problem);
  }

  void _remove(ClaimDocument document) {
    widget.onChanged([
      for (final d in widget.documents)
        if (d != document) d,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final document in widget.documents) _tile(document, scheme),
        if (_left > 0) _addButton(scheme),
        const SizedBox(height: 6),
        Text(
          '${widget.documents.length} of $maxClaimDocuments added',
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _tile(ClaimDocument document, ColorScheme scheme) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 44,
              height: 44,
              child: document.isPdf
                  ? Icon(Icons.picture_as_pdf_outlined, color: scheme.primary)
                  : Image.file(
                      File(document.path),
                      fit: BoxFit.cover,
                      cacheWidth: 132,
                      errorBuilder: (_, _, _) =>
                          Icon(Icons.image_outlined, color: scheme.primary),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              document.name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: scheme.onSurface),
            ),
          ),
          IconButton(
            tooltip: 'Remove ${document.name}',
            icon: Icon(Icons.close, size: 18, color: scheme.error),
            onPressed: () => _remove(document),
          ),
        ],
      ),
    );
  }

  Widget _addButton(ColorScheme scheme) {
    final isFirst = widget.documents.isEmpty;

    return Material(
      color: scheme.primary.withValues(alpha: 0.05),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.3)),
      ),
      child: InkWell(
        onTap: _add,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: isFirst ? 22 : 14),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Icon(
                  Icons.cloud_upload_outlined,
                  color: scheme.primary,
                  size: isFirst ? 32 : 22,
                ),
                const SizedBox(height: 4),
                Text(
                  isFirst ? 'Add receipts or prescriptions' : 'Add another',
                  style: TextStyle(
                    color: scheme.onSurface.withValues(alpha: 0.7),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
