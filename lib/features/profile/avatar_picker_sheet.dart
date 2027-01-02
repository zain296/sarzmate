import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sarzmate/app/widgets/auth_field.dart';
import 'package:sarzmate/app/widgets/common.dart';
import 'package:sarzmate/core/services.dart';
import 'package:sarzmate/data/models/app_user.dart';
import 'package:sarzmate/data/repositories/auth_repository.dart';

/// Opens a Chess.com-style modal sheet letting the player upload a photo from
/// their phone gallery or camera, pick a built-in chess-piece DP, paste an
/// image link, or reset back to initials.
Future<void> showAvatarPickerSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _AvatarPickerSheet(),
  );
}

class _AvatarPickerSheet extends StatefulWidget {
  const _AvatarPickerSheet();

  @override
  State<_AvatarPickerSheet> createState() => _AvatarPickerSheetState();
}

class _AvatarPickerSheetState extends State<_AvatarPickerSheet> {
  final _picker = ImagePicker();
  final _urlCtl = TextEditingController();
  bool _saving = false;
  bool _showUrlField = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final current = CurrentUser.value?.avatarUrl ?? '';
    if (current.startsWith('http://') || current.startsWith('https://')) {
      _urlCtl.text = current;
    }
  }

  @override
  void dispose() {
    _urlCtl.dispose();
    super.dispose();
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    if (_saving) return;
    setState(() => _error = null);

    XFile? picked;
    try {
      picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 78,
      );
    } on PlatformException {
      if (!mounted) return;
      setState(() {
        _error = source == ImageSource.camera
            ? 'Camera permission is needed to take a photo.'
            : 'Photo access is needed to pick a picture.';
      });
      return;
    }

    if (picked == null) return;

    setState(() => _saving = true);
    try {
      final bytes = await picked.readAsBytes();
      if (bytes.length > 2 * 1024 * 1024) {
        if (!mounted) return;
        setState(() {
          _saving = false;
          _error = 'Image is too large (max 2 MB).';
        });
        return;
      }

      final name = picked.name.toLowerCase();
      final ext = name.endsWith('.png')
          ? 'png'
          : (name.endsWith('.webp') ? 'webp' : 'jpg');

      await authRepository.uploadAvatarBytes(bytes, extension: ext);
      if (mounted) Navigator.of(context).pop();
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Could not upload photo. Please try again.';
      });
    }
  }

  Future<void> _select(String value) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await authRepository.updateAvatar(value);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _applyUrl() async {
    final raw = _urlCtl.text.trim();
    if (raw.isEmpty) {
      await _select('');
      return;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http')) {
      setState(() => _error = 'Enter a valid http/https image link.');
      return;
    }
    await _select(raw);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final user = CurrentUser.value;
    final current = user?.avatarUrl ?? '';
    final presets = avatarPresetColors.keys.toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  InitialsBadge(
                    user?.displayName ?? 'P',
                    avatarUrl: current,
                    size: 52,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Profile picture', style: text.headlineSmall),
                        Text(
                          'Upload a photo or choose a chess avatar',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  if (_saving)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Upload from phone (gallery + camera)
              Row(
                children: [
                  Expanded(
                    child: PrimaryButton(
                      label: 'Upload photo',
                      icon: Icons.photo_library_outlined,
                      loading: _saving,
                      onPressed: () => _pickAndUpload(ImageSource.gallery),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _saving
                          ? null
                          : () => _pickAndUpload(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined, size: 18),
                      label: const Text('Camera'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: scheme.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    _error!,
                    style: text.bodySmall?.copyWith(color: scheme.error),
                  ),
                ),
              ],

              const SizedBox(height: 18),
              Text('CHESS AVATARS', style: text.labelSmall),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: presets.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemBuilder: (context, i) {
                  final key = presets[i];
                  final selected = current == key;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _saving ? null : () => _select(key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: selected ? scheme.primary : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: InitialsBadge(
                        user?.displayName ?? 'P',
                        avatarUrl: key,
                        size: 64,
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 14),
              if (_showUrlField) ...[
                AuthField(
                  controller: _urlCtl,
                  hint: 'https://example.com/photo.jpg',
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _applyUrl(),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.tonal(
                    onPressed: _saving ? null : _applyUrl,
                    child: const Text('Save link'),
                  ),
                ),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _showUrlField = !_showUrlField),
                    icon: const Icon(Icons.link, size: 16),
                    label: Text(_showUrlField ? 'Hide link' : 'Use image link'),
                  ),
                  TextButton(
                    onPressed: _saving ? null : () => _select(''),
                    child: const Text('Use initials'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
