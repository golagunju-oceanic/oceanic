import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/core/provider/core_provider.dart';

import 'attachments.dart';

/// Lab results and chat documents of one consultation. The enrollee can add
/// lab results here. The doctor and Oceanic Health can see them.
Future<void> showConsultationFiles(
  BuildContext context,
  String appointmentId, {
  required bool isDoctor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _ConsultationFiles(appointmentId: appointmentId, isDoctor: isDoctor),
  );
}

class _ConsultationFiles extends ConsumerStatefulWidget {
  const _ConsultationFiles({
    required this.appointmentId,
    required this.isDoctor,
  });

  final String appointmentId;
  final bool isDoctor;

  @override
  ConsumerState<_ConsultationFiles> createState() => _ConsultationFilesState();
}

class _ConsultationFilesState extends ConsumerState<_ConsultationFiles> {
  late Future<List<dynamic>> _files = _load();
  bool _isUploading = false;
  String? _error;

  String get _path => '/telemedicine/appointments/${widget.appointmentId}/files';

  Future<List<dynamic>> _load() async {
    final response = await ref.read(apiClientProvider).get(_path);
    return response.data['data'] as List<dynamic>;
  }

  void _reload() {
    final again = _load();
    setState(() => _files = again);
  }

  Future<void> _upload() async {
    final file = await pickAttachment(context);
    if (file == null || !mounted) return;

    setState(() {
      _isUploading = true;
      _error = null;
    });
    try {
      await uploadAttachment(ref.read(apiClientProvider), _path, file);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) setState(() => _error = messageOf(error));
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.65,
      child: Column(
        children: [
          ListTile(
            title: Text(
              'Lab results and documents',
              style: theme.textTheme.titleLarge,
            ),
            trailing: IconButton(
              tooltip: 'Close',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: _files,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: _reload,
                      child: const Text('Could not load. Tap to try again'),
                    ),
                  );
                }
                final files = snapshot.data!;
                if (files.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        widget.isDoctor
                            ? 'The patient has not sent any document yet.'
                            : 'No documents yet. Add your lab result and your '
                                  'doctor will be told.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  itemCount: files.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) => _row(files[index] as Map),
                );
              },
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          if (!widget.isDoctor)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isUploading ? null : _upload,
                  icon: const Icon(Icons.upload_file),
                  label: Text(_isUploading ? 'Sending...' : 'Add lab result'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(Map<dynamic, dynamic> file) {
    final isImage = file['fileType'] == 'IMAGE';
    final isLab = file['kind'] == 'LAB_RESULT';
    final url = fullFileUrl(file['fileUrl']?.toString());
    final at = DateTime.tryParse('${file['createdAt']}')?.toLocal();

    return ListTile(
      leading: Icon(
        isImage ? Icons.image_outlined : Icons.description_outlined,
      ),
      title: Text(
        '${file['fileName']}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          isLab ? 'Lab result' : 'Sent in the chat',
          if (at != null) '${at.day}/${at.month}/${at.year}',
        ].join(', '),
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: url == null
          ? null
          : () => openAttachment(context, url: url, isImage: isImage),
    );
  }
}
