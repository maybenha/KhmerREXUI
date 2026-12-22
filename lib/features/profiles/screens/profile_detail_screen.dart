import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/localization/translation_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../data/profile_repository.dart';
import '../models/profile_model.dart';

class ProfileDetailScreen extends ConsumerStatefulWidget {
  final bool isAdmin;

  const ProfileDetailScreen({super.key, this.isAdmin = false});

  @override
  ConsumerState<ProfileDetailScreen> createState() =>
      _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends ConsumerState<ProfileDetailScreen> {
  final Color _darkGreen = const Color(0xFF1B3A1B);
  final Color _lightGreen = const Color(0xFF6BB558);
  final Color _buttonGreen = const Color(0xFF7AC35D);
  final Color _gradientStart = const Color(0xFF41592B);
  final Color _gradientEnd = const Color(0xFF334E32);
  final Color _surfaceDark = const Color(0xFF2C3E27);

  final _formKey = GlobalKey<FormState>();

  bool _isEditing = false;
  bool _isLoading = false;
  File? _pickedImage;
  String? _imageUrlInput;
  bool _avatarCleared = false;

  final _fullName = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _gender = TextEditingController();
  final _dob = TextEditingController();
  final _placeOfBirth = TextEditingController();
  final _occupation = TextEditingController();
  final _nationality = TextEditingController();
  final _idCard = TextEditingController();
  final _address = TextEditingController();
  final _telegram = TextEditingController();
  final _facebook = TextEditingController();
  final _instagram = TextEditingController();

  String _tr(String text) {
    return ref.watch(translatedTextProvider(text)).valueOrNull ?? text;
  }

  bool _isUserNotFoundError(Object e) {
    final msg = e.toString().toLowerCase();
    return msg.contains('not found') || msg.contains('404');
  }

  @override
  void dispose() {
    _fullName.dispose();
    _username.dispose();
    _email.dispose();
    _phone.dispose();
    _gender.dispose();
    _dob.dispose();
    _placeOfBirth.dispose();
    _occupation.dispose();
    _nationality.dispose();
    _idCard.dispose();
    _address.dispose();
    _telegram.dispose();
    _facebook.dispose();
    _instagram.dispose();
    super.dispose();
  }

  void _populateControllers(UserProfileModel profile) {
    _fullName.text = profile.fullName;
    _username.text = profile.username;
    _email.text = profile.email ?? '';
    _phone.text = profile.phoneNumber ?? '';
    _gender.text = profile.gender ?? '';
    _dob.text = profile.dateOfBirth != null
        ? DateFormat('yyyy-MM-dd').format(profile.dateOfBirth!)
        : '';
    _placeOfBirth.text = profile.placeOfBirth ?? '';
    _occupation.text = profile.occupation ?? '';
    _nationality.text = profile.nationality ?? '';
    _idCard.text = profile.identityCardNumber ?? '';
    _address.text = profile.address ?? '';
    _telegram.text = profile.telegramUsername ?? '';
    _facebook.text = profile.facebookUsername ?? '';
    _instagram.text = profile.instagramUsername ?? '';
    _imageUrlInput = profile.avatarUrl;
    _avatarCleared = false;
  }

  UserProfileModel _buildAdminProfile(UserProfileModel? remote) {
    final auth = ref.read(authControllerProvider);
    final authUser = auth is AuthAuthenticated ? auth.user : null;
    final local = ref.read(adminProfileLocalProvider);

    final baseFullName = (remote != null && remote.fullName.isNotEmpty)
        ? remote.fullName
        : (authUser?.fullName ?? 'Admin');
    final baseUsername = (remote != null && remote.username.isNotEmpty)
        ? remote.username
        : (authUser?.username ?? 'admin');

    return UserProfileModel(
      fullName: baseFullName,
      username: baseUsername,
      email: local?.email ?? remote?.email,
      phoneNumber: local?.phoneNumber ?? remote?.phoneNumber,
      avatarUrl: local?.avatarUrl ?? remote?.avatarUrl,
    );
  }

  String? _resolveDisplayUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var url = raw.trim();
    if (url.startsWith('/')) {
      url = 'http://10.0.2.2:8080$url';
    } else if (url.contains('localhost')) {
      url = url.replaceAll('localhost', '10.0.2.2');
    } else if (url.contains('127.0.0.1')) {
      url = url.replaceAll('127.0.0.1', '10.0.2.2');
    }
    return url;
  }

  // --- REUSABLE LOADING PROGRESS -> GREEN VERIFIED TICK POPUP ---
  Future<bool> _runWithProgressPopup({
    required String loadingTitle,
    required String loadingSubtitle,
    required String successMessage,
    required Future<void> Function() task,
  }) async {
    int phase = 0; // 0 = loading, 1 = verified success
    String? errorMessage;
    StateSetter? modalSetState;
    bool dialogOpen = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.65),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            modalSetState = setModalState;
            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 300,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.85), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.45),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: phase == 0
                        ? Column(
                      key: const ValueKey('loading'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 54,
                          height: 54,
                          child: CircularProgressIndicator(
                            strokeWidth: 4,
                            color: _buttonGreen,
                            backgroundColor:
                            Colors.white.withOpacity(0.18),
                          ),
                        ),
                        const SizedBox(height: 18),
                        TrText(
                          loadingTitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TrText(
                          loadingSubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.75),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            minHeight: 6,
                            backgroundColor:
                            Colors.white.withOpacity(0.15),
                            color: _buttonGreen,
                          ),
                        ),
                      ],
                    )
                        : Column(
                      key: const ValueKey('verified'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFF4CAF50)
                                .withOpacity(0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFF8CE06C),
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF8CE06C),
                            size: 52,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const TrText(
                          'Success',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TrText(
                          successMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 14,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              if (dialogOpen &&
                                  Navigator.of(dialogCtx).canPop()) {
                                dialogOpen = false;
                                Navigator.of(dialogCtx).pop();
                              }
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: _buttonGreen,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: const BorderSide(
                                    color: Colors.white, width: 1.2),
                              ),
                            ),
                            child: const TrText(
                              'Done',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    try {
      await task();
      if (mounted && modalSetState != null) {
        modalSetState!(() => phase = 1);
        await Future.delayed(const Duration(milliseconds: 1400));
      }
      if (mounted &&
          dialogOpen &&
          Navigator.of(context, rootNavigator: true).canPop()) {
        dialogOpen = false;
        Navigator.of(context, rootNavigator: true).pop();
      }
      return true;
    } catch (e) {
      errorMessage = e.toString().replaceFirst('Exception: ', '');
      if (mounted &&
          dialogOpen &&
          Navigator.of(context, rootNavigator: true).canPop()) {
        dialogOpen = false;
        Navigator.of(context, rootNavigator: true).pop();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TrText('Error: $errorMessage'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return false;
    }
  }

  // --- SAVE PROFILE FIELDS ---
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    UserProfileModel? updated;

    final ok = await _runWithProgressPopup(
      loadingTitle: 'Saving Profile',
      loadingSubtitle: 'Updating your profile information...',
      successMessage: 'Profile updated successfully!',
      task: () async {
        final repo = await ref.read(profileRepositoryProvider.future);
        String? avatarToSave = _avatarCleared ? '' : _imageUrlInput;

        if (widget.isAdmin) {
          try {
            if (_pickedImage != null) {
              final uploaded = await repo.uploadAvatar(_pickedImage!);
              avatarToSave = uploaded.avatarUrl;
            }

            updated = await repo.updateProfile({
              'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
              'phoneNumber':
              _phone.text.trim().isEmpty ? null : _phone.text.trim(),
              if (avatarToSave != null) 'avatarUrl': avatarToSave,
            });

            ref.read(adminProfileLocalProvider.notifier).state = null;
            ref.invalidate(profileProvider);
            try {
              await ref.read(profileProvider.future);
            } catch (_) {}
          } catch (e) {
            if (_isUserNotFoundError(e)) {
              final prev = ref.read(adminProfileLocalProvider) ??
                  const AdminLocalProfile();
              ref.read(adminProfileLocalProvider.notifier).state =
                  prev.copyWith(
                    email: _email.text.trim(),
                    phoneNumber: _phone.text.trim(),
                    avatarUrl: _avatarCleared ? null : avatarToSave,
                    localAvatarPath: _pickedImage?.path ?? prev.localAvatarPath,
                    clearAvatar: _avatarCleared,
                  );
            } else {
              rethrow;
            }
          }
          return;
        }

        if (_pickedImage != null) {
          final uploaded = await repo.uploadAvatar(_pickedImage!);
          avatarToSave = uploaded.avatarUrl;
        }

        updated = await repo.updateProfile({
          'fullName': _fullName.text.trim(),
          'email': _email.text.trim().isEmpty ? null : _email.text.trim(),
          if (avatarToSave != null) 'avatarUrl': avatarToSave,
          'gender': _gender.text.trim().isEmpty ? null : _gender.text.trim(),
          'placeOfBirth': _placeOfBirth.text.trim().isEmpty
              ? null
              : _placeOfBirth.text.trim(),
          'dateOfBirth': _dob.text.trim().isNotEmpty ? _dob.text.trim() : null,
          'occupation':
          _occupation.text.trim().isEmpty ? null : _occupation.text.trim(),
          'identityCardNumber':
          _idCard.text.trim().isEmpty ? null : _idCard.text.trim(),
          'nationality': _nationality.text.trim().isEmpty
              ? null
              : _nationality.text.trim(),
          'address':
          _address.text.trim().isEmpty ? null : _address.text.trim(),
          'telegramUsername':
          _telegram.text.trim().isEmpty ? null : _telegram.text.trim(),
          'facebookUsername':
          _facebook.text.trim().isEmpty ? null : _facebook.text.trim(),
          'instagramUsername':
          _instagram.text.trim().isEmpty ? null : _instagram.text.trim(),
        });

        ref.invalidate(profileProvider);
        await ref.read(profileProvider.future);
      },
    );

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      if (ok) {
        _isEditing = false;
        _pickedImage = null;
        _imageUrlInput = updated?.avatarUrl ?? _imageUrlInput;
        _avatarCleared = false;
      }
    });
  }

  // --- PICK IMAGE -> OPEN ZOOM/PAN ADJUST POPUP -> UPLOAD & SHOW VERIFIED TICK ---
  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1400,
      imageQuality: 90,
    );
    if (picked == null || !mounted) return;

    final adjustedFile = await _showAdjustImageDialog(File(picked.path));
    if (adjustedFile == null || !mounted) return;

    setState(() {
      _pickedImage = adjustedFile;
      _avatarCleared = false;
    });

    UserProfileModel? uploaded;
    bool savedLocally = false;
    final ok = await _runWithProgressPopup(
      loadingTitle: 'Uploading Photo',
      loadingSubtitle: 'Saving your adjusted profile image...',
      successMessage: 'Profile image updated successfully!',
      task: () async {
        final repo = await ref.read(profileRepositoryProvider.future);
        if (widget.isAdmin) {
          try {
            uploaded = await repo.uploadAvatar(adjustedFile);
            ref.invalidate(profileProvider);
            try {
              await ref.read(profileProvider.future);
            } catch (_) {}
          } catch (e) {
            if (_isUserNotFoundError(e)) {
              savedLocally = true;
              final prev = ref.read(adminProfileLocalProvider) ??
                  const AdminLocalProfile();
              ref.read(adminProfileLocalProvider.notifier).state =
                  prev.copyWith(localAvatarPath: adjustedFile.path);
            } else {
              rethrow;
            }
          }
          return;
        }

        uploaded = await repo.uploadAvatar(adjustedFile);
        ref.invalidate(profileProvider);
        await ref.read(profileProvider.future);
      },
    );

    if (ok && mounted) {
      setState(() {
        if (!savedLocally) {
          _pickedImage = null;
          _imageUrlInput = uploaded?.avatarUrl;
        }
        _avatarCleared = false;
      });
    }
  }

  // --- ZOOM IN / ZOOM OUT & PAN ADJUST DIALOG ---
  Future<File?> _showAdjustImageDialog(File rawFile) async {
    final GlobalKey cropKey = GlobalKey();
    final TransformationController transformCtrl = TransformationController();
    double zoom = 1.0;
    bool capturing = false;

    const double boxSize = 260.0;

    final result = await showDialog<File?>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.75),
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            void applyZoom(double targetZoom) {
              final clamped = targetZoom.clamp(1.0, 4.0);
              final currentScale = transformCtrl.value.getMaxScaleOnAxis();
              final factor = clamped / (currentScale == 0 ? 1.0 : currentScale);
              const center = Offset(boxSize / 2, boxSize / 2);
              final Matrix4 next = Matrix4.identity()
                ..translate(center.dx, center.dy)
                ..scale(factor)
                ..translate(-center.dx, -center.dy)
                ..multiply(transformCtrl.value);
              transformCtrl.value = next;
              setDialogState(() => zoom = clamped);
            }

            return Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_gradientStart, _gradientEnd],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.85), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.45),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const TrText(
                        'Adjust Profile Photo',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TrText(
                        'Drag to position & pinch or slide to zoom',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.7), fontSize: 12),
                      ),
                      const SizedBox(height: 18),

                      // CROP FRAME
                      SizedBox(
                        width: boxSize,
                        height: boxSize,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            ClipOval(
                              child: RepaintBoundary(
                                key: cropKey,
                                child: Container(
                                  width: boxSize,
                                  height: boxSize,
                                  color: Colors.black,
                                  child: InteractiveViewer(
                                    transformationController: transformCtrl,
                                    minScale: 1.0,
                                    maxScale: 4.0,
                                    boundaryMargin: const EdgeInsets.all(140),
                                    onInteractionUpdate: (_) {
                                      setDialogState(() {
                                        zoom = transformCtrl.value
                                            .getMaxScaleOnAxis()
                                            .clamp(1.0, 4.0);
                                      });
                                    },
                                    child: Image.file(
                                      rawFile,
                                      width: boxSize,
                                      height: boxSize,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            IgnorePointer(
                              child: Container(
                                width: boxSize,
                                height: boxSize,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2.5),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ZOOM CONTROLS (- / SLIDER / +)
                      Row(
                        children: [
                          IconButton(
                            tooltip: _tr('Zoom Out'),
                            onPressed: () => applyZoom(zoom - 0.25),
                            icon:
                            const Icon(Icons.zoom_out, color: Colors.white),
                          ),
                          Expanded(
                            child: Slider(
                              value: zoom,
                              min: 1.0,
                              max: 4.0,
                              activeColor: _buttonGreen,
                              inactiveColor: Colors.white24,
                              onChanged: applyZoom,
                            ),
                          ),
                          IconButton(
                            tooltip: _tr('Zoom In'),
                            onPressed: () => applyZoom(zoom + 0.25),
                            icon:
                            const Icon(Icons.zoom_in, color: Colors.white),
                          ),
                        ],
                      ),
                      Text(
                        '${zoom.toStringAsFixed(1)}x',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // CANCEL & SAVE BUTTONS
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: capturing
                                  ? null
                                  : () => Navigator.pop(dialogCtx, null),
                              style: TextButton.styleFrom(
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                      color: Colors.white.withOpacity(0.45),
                                      width: 1.5),
                                ),
                              ),
                              child: const TrText(
                                'Cancel',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: capturing
                                  ? null
                                  : () async {
                                setDialogState(() => capturing = true);
                                try {
                                  final boundary = cropKey.currentContext
                                      ?.findRenderObject()
                                  as RenderRepaintBoundary?;
                                  if (boundary != null) {
                                    final ui.Image img = await boundary
                                        .toImage(pixelRatio: 2.5);
                                    final ByteData? byteData =
                                    await img.toByteData(
                                        format:
                                        ui.ImageByteFormat.png);
                                    if (byteData != null) {
                                      final dir =
                                      await getTemporaryDirectory();
                                      final outFile = File(
                                        '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.png',
                                      );
                                      await outFile.writeAsBytes(
                                          byteData.buffer.asUint8List());
                                      if (dialogCtx.mounted) {
                                        Navigator.pop(dialogCtx, outFile);
                                      }
                                      return;
                                    }
                                  }
                                  if (dialogCtx.mounted) {
                                    Navigator.pop(dialogCtx, rawFile);
                                  }
                                } catch (_) {
                                  if (dialogCtx.mounted) {
                                    Navigator.pop(dialogCtx, rawFile);
                                  }
                                }
                              },
                              style: FilledButton.styleFrom(
                                backgroundColor: _buttonGreen,
                                padding:
                                const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: const BorderSide(
                                      color: Colors.white, width: 1.5),
                                ),
                              ),
                              child: capturing
                                  ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const TrText(
                                'Save',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    transformCtrl.dispose();
    return result;
  }

  // --- SET INTERNET URL -> SAVE & SHOW LOADING + VERIFIED TICK ---
  void _setImageUrl() {
    final urlCtrl = TextEditingController(text: _imageUrlInput ?? '');
    String? urlError;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: _gradientStart,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.white.withOpacity(0.75), width: 1.5),
          ),
          title: const TrText('Use Image URL',
              style: TextStyle(color: Colors.white)),
          content: TextField(
            controller: urlCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'https://example.com/photo.jpg',
              labelStyle: const TextStyle(color: Colors.white60),
              errorText: urlError,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white38),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _buttonGreen),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const TrText('Cancel',
                  style: TextStyle(color: Colors.white70)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _buttonGreen),
              onPressed: () async {
                final val = urlCtrl.text.trim();
                final uri = Uri.tryParse(val);
                if (val.isEmpty ||
                    uri == null ||
                    !(uri.scheme == 'http' || uri.scheme == 'https')) {
                  setDialogState(() =>
                  urlError = _tr('Enter a valid http:// or https:// URL'));
                  return;
                }
                Navigator.pop(ctx);

                UserProfileModel? updated;
                final ok = await _runWithProgressPopup(
                  loadingTitle: 'Updating Photo',
                  loadingSubtitle: 'Saving your profile image URL...',
                  successMessage: 'Profile image updated successfully!',
                  task: () async {
                    final repo =
                    await ref.read(profileRepositoryProvider.future);
                    if (widget.isAdmin) {
                      try {
                        updated = await repo.updateProfile({'avatarUrl': val});
                        ref.invalidate(profileProvider);
                        try {
                          await ref.read(profileProvider.future);
                        } catch (_) {}
                      } catch (e) {
                        if (_isUserNotFoundError(e)) {
                          final prev = ref.read(adminProfileLocalProvider) ??
                              const AdminLocalProfile();
                          ref.read(adminProfileLocalProvider.notifier).state =
                              AdminLocalProfile(
                                email: prev.email,
                                phoneNumber: prev.phoneNumber,
                                avatarUrl: val,
                                localAvatarPath: null,
                              );
                        } else {
                          rethrow;
                        }
                      }
                      return;
                    }

                    updated = await repo.updateProfile({'avatarUrl': val});
                    ref.invalidate(profileProvider);
                    await ref.read(profileProvider.future);
                  },
                );

                if (ok && mounted) {
                  setState(() {
                    _imageUrlInput = updated?.avatarUrl ?? val;
                    _pickedImage = null;
                    _avatarCleared = false;
                  });
                }
              },
              child: const TrText('Save',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // --- AVATAR OPTIONS BOTTOM SHEET (UPLOAD / CAMERA / URL / REMOVE) ---
  void _showAvatarOptionsSheet(String? resolvedUrl, File? localAvatarFile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: _gradientStart,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.white),
              title: const TrText('Choose from Gallery',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.white),
              title: const TrText('Take a Photo',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link, color: Colors.white),
              title: const TrText('Use Internet Image URL',
                  style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _setImageUrl();
              },
            ),
            if (_pickedImage != null ||
                localAvatarFile != null ||
                resolvedUrl != null)
              ListTile(
                leading:
                const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const TrText('Remove Photo',
                    style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  Navigator.pop(context);
                  final ok = await _runWithProgressPopup(
                    loadingTitle: 'Removing Photo',
                    loadingSubtitle: 'Updating your profile image...',
                    successMessage: 'Profile image removed successfully!',
                    task: () async {
                      final repo =
                      await ref.read(profileRepositoryProvider.future);
                      if (widget.isAdmin) {
                        try {
                          await repo.updateProfile({'avatarUrl': ''});
                          ref.invalidate(profileProvider);
                          try {
                            await ref.read(profileProvider.future);
                          } catch (_) {}
                        } catch (e) {
                          if (_isUserNotFoundError(e)) {
                            final prev = ref.read(adminProfileLocalProvider) ??
                                const AdminLocalProfile();
                            ref.read(adminProfileLocalProvider.notifier).state =
                                prev.copyWith(clearAvatar: true);
                          } else {
                            rethrow;
                          }
                        }
                        return;
                      }

                      await repo.updateProfile({'avatarUrl': ''});
                      ref.invalidate(profileProvider);
                      await ref.read(profileProvider.future);
                    },
                  );
                  if (ok && mounted) {
                    setState(() {
                      _pickedImage = null;
                      _imageUrlInput = null;
                      _avatarCleared = true;
                    });
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  // --- VIEW PROFILE PHOTO IN FULL-SIZE ZOOM POPUP ---
  void _showViewAvatarPopup(
      String? resolvedUrl,
      UserProfileModel profile,
      File? localAvatarFile,
      ) {
    final activeFile = _pickedImage ?? localAvatarFile;
    if (activeFile == null && resolvedUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('No profile photo yet. Tap + on avatar to add one.'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.85),
      builder: (dialogCtx) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_gradientStart, _gradientEnd],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                  color: Colors.white.withOpacity(0.85), width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.fullName.isNotEmpty
                                ? profile.fullName
                                : '@${profile.username}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '@${profile.username}',
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.7),
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(dialogCtx),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: SizedBox(
                    width: 280,
                    height: 280,
                    child: InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 4.0,
                      child: activeFile != null
                          ? Image.file(activeFile, fit: BoxFit.contain)
                          : Image.network(
                        resolvedUrl!,
                        fit: BoxFit.contain,
                        headers: const {'User-Agent': 'Mozilla/5.0'},
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image_outlined,
                              color: Colors.white70, size: 64),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TrText(
                  'Pinch to zoom',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.6), fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- PROFILE AVATAR WITH ZOOM TAP & GRADIENT GREEN "+" BADGE ---
  Widget _buildAvatar(
      UserProfileModel profile,
      String? resolvedUrl,
      File? localAvatarFile,
      ) {
    final activeFile = _pickedImage ?? localAvatarFile;

    Widget avatarContent;
    if (activeFile != null) {
      avatarContent = ClipOval(
        child: Image.file(
          activeFile,
          width: 114,
          height: 114,
          fit: BoxFit.cover,
        ),
      );
    } else if (resolvedUrl != null) {
      avatarContent = ClipOval(
        child: Image.network(
          resolvedUrl,
          key: ValueKey(resolvedUrl),
          width: 114,
          height: 114,
          fit: BoxFit.cover,
          headers: const {'User-Agent': 'Mozilla/5.0'},
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 2),
            );
          },
          errorBuilder: (_, error, __) {
            debugPrint('AVATAR IMAGE LOAD ERROR ($resolvedUrl): $error');
            return const Icon(Icons.broken_image_outlined,
                size: 46, color: Colors.white70);
          },
        ),
      );
    } else {
      avatarContent = const Icon(Icons.person, size: 58, color: Colors.white);
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomRight,
      children: [
        // Tap profile image to zoom / view full size
        GestureDetector(
          onTap: () =>
              _showViewAvatarPopup(resolvedUrl, profile, localAvatarFile),
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: _surfaceDark,
              shape: BoxShape.circle,
              border:
              Border.all(color: Colors.white.withOpacity(0.85), width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 15,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Center(child: avatarContent),
          ),
        ),
        // Bottom-right gradient green "+" icon to add / change photo
        Positioned(
          right: -2,
          bottom: -2,
          child: GestureDetector(
            onTap: () => _showAvatarOptionsSheet(resolvedUrl, localAvatarFile),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_buttonGreen, _gradientStart],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(
                Icons.add,
                size: 20,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // --- GRADIENT GREEN ACTION BUTTON ---
  Widget _buildGradientButton({
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required List<Color> colors,
    bool isLoading = false,
  }) {
    return Expanded(
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.28),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isLoading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  else ...[
                    Icon(icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: TrText(
                          label,
                          maxLines: 1,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _pickDob() async {
    final initial =
        DateTime.tryParse(_dob.text.trim()) ?? DateTime(2000, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dob.text = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Widget _buildProfileContent(UserProfileModel profile) {
    if (!_isEditing) _populateControllers(profile);

    final localAdmin = widget.isAdmin
        ? ref.watch(adminProfileLocalProvider)
        : null;
    final File? localAvatarFile = (!_avatarCleared &&
        localAdmin?.localAvatarPath != null &&
        File(localAdmin!.localAvatarPath!).existsSync())
        ? File(localAdmin.localAvatarPath!)
        : null;

    final resolvedUrl =
    _avatarCleared ? null : _resolveDisplayUrl(_imageUrlInput);

    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        padding:
        const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 40),
        child: Column(
          children: [
            // --- PROFILE AVATAR WITH ZOOM & "+" ---
            _buildAvatar(profile, resolvedUrl, localAvatarFile),
            const SizedBox(height: 12),

            // --- USERNAME ---
            Text(
              '@${profile.username}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 16),

            // --- VIEW & EDIT PROFILE GRADIENT GREEN BUTTONS ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _isEditing
                  ? Row(
                children: [
                  _buildGradientButton(
                    label: 'Cancel',
                    icon: Icons.close,
                    colors: [_gradientStart, _gradientEnd],
                    onTap: _isLoading
                        ? null
                        : () {
                      _populateControllers(profile);
                      setState(() {
                        _isEditing = false;
                        _pickedImage = null;
                      });
                    },
                  ),
                  const SizedBox(width: 12),
                  _buildGradientButton(
                    label: 'Save Profile',
                    icon: Icons.check_circle_outline,
                    colors: [_buttonGreen, _gradientStart],
                    isLoading: _isLoading,
                    onTap: _isLoading ? null : _save,
                  ),
                ],
              )
                  : Row(
                children: [
                  _buildGradientButton(
                    label: 'View Photo',
                    icon: Icons.zoom_in,
                    colors: [_gradientStart, _gradientEnd],
                    onTap: () => _showViewAvatarPopup(
                        resolvedUrl, profile, localAvatarFile),
                  ),
                  const SizedBox(width: 12),
                  _buildGradientButton(
                    label: 'Edit Profile',
                    icon: Icons.edit_outlined,
                    colors: [_buttonGreen, _gradientStart],
                    onTap: () {
                      _populateControllers(profile);
                      setState(() => _isEditing = true);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            if (widget.isAdmin) ...[
              // --- ADMIN: ONLY FULL NAME, USERNAME (READ-ONLY), EMAIL & PHONE (EDITABLE) ---
              _buildSectionCard(
                title: 'Personal Information',
                children: [
                  _buildField(
                    label: 'Full Name',
                    controller: _fullName,
                    icon: Icons.person,
                    enabled: false,
                  ),
                  _buildField(
                    label: 'Username',
                    controller: _username,
                    icon: Icons.alternate_email,
                    enabled: false,
                  ),
                  _buildField(
                    label: 'Email',
                    controller: _email,
                    icon: Icons.email,
                    hint: 'e.g. admin@gmail.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(v.trim())) {
                        return _tr('Enter a valid email address');
                      }
                      return null;
                    },
                  ),
                  _buildField(
                    label: 'Phone',
                    controller: _phone,
                    icon: Icons.phone,
                    hint: 'e.g. 012345678',
                    keyboardType: TextInputType.phone,
                    enabled: true,
                  ),
                ],
              ),
            ] else ...[
              _buildSectionCard(
                title: 'Personal Information',
                children: [
                  _buildField(
                    label: 'Full Name',
                    controller: _fullName,
                    icon: Icons.person,
                    hint: '${_tr('e.g.')} Sok Dara',
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? _tr('Full name is required')
                        : null,
                  ),
                  _buildField(
                    label: 'Email',
                    controller: _email,
                    icon: Icons.email,
                    hint: 'e.g. sokdara@gmail.com',
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      if (!RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$')
                          .hasMatch(v.trim())) {
                        return _tr('Enter a valid email address');
                      }
                      return null;
                    },
                  ),
                  _buildField(
                    label: 'Phone',
                    controller: _phone,
                    icon: Icons.phone,
                    hint: 'e.g. 012345678',
                    enabled: false,
                  ),
                  _buildField(
                    label: 'Occupation',
                    controller: _occupation,
                    icon: Icons.work,
                    hint: _tr('e.g. Software Developer'),
                  ),
                  _buildField(
                    label: 'Nationality',
                    controller: _nationality,
                    icon: Icons.flag,
                    hint: _tr('e.g. Khmer'),
                  ),
                  _buildField(
                    label: 'Address',
                    controller: _address,
                    icon: Icons.home,
                    hint: _tr('e.g. Phnom Penh, Cambodia'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                title: 'Identity & Origin',
                children: [
                  _buildField(
                    label: 'Gender',
                    controller: _gender,
                    icon: Icons.wc,
                    hint: _tr('e.g. Male / Female'),
                  ),
                  _buildField(
                    label: 'Date of Birth',
                    controller: _dob,
                    icon: Icons.cake,
                    hint: 'YYYY-MM-DD',
                    suffixIcon: _isEditing
                        ? IconButton(
                      icon: const Icon(Icons.calendar_today,
                          color: Colors.white70, size: 18),
                      onPressed: _pickDob,
                    )
                        : null,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      try {
                        DateFormat('yyyy-MM-dd').parseStrict(v.trim());
                      } catch (_) {
                        return _tr('Use format: YYYY-MM-DD');
                      }
                      return null;
                    },
                  ),
                  _buildField(
                    label: 'Place of Birth',
                    controller: _placeOfBirth,
                    icon: Icons.location_city,
                    hint: _tr('e.g. Kandal'),
                  ),
                  _buildField(
                    label: 'ID Card Number',
                    controller: _idCard,
                    icon: Icons.credit_card,
                    hint: 'e.g. 010234567',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                title: 'Social Media',
                children: [
                  _buildField(
                    label: 'Telegram',
                    controller: _telegram,
                    icon: Icons.telegram,
                    hint: '@username',
                  ),
                  _buildField(
                    label: 'Facebook',
                    controller: _facebook,
                    icon: Icons.facebook,
                    hint: 'username',
                  ),
                  _buildField(
                    label: 'Instagram',
                    controller: _instagram,
                    icon: Icons.camera_alt,
                    hint: 'username',
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(profileProvider);
    if (widget.isAdmin) {
      ref.watch(adminProfileLocalProvider);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: TrText(
          _isEditing ? 'Edit Profile' : 'My Profile',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
          const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/farm_background.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: _darkGreen),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  _darkGreen.withOpacity(0.90),
                  _darkGreen.withOpacity(0.75),
                  _lightGreen.withOpacity(0.45),
                ],
              ),
            ),
          ),
          SafeArea(
            child: async.when(
              loading: () => const Center(
                  child: CircularProgressIndicator(color: Colors.white)),
              error: (e, _) {
                if (widget.isAdmin) {
                  return _buildProfileContent(_buildAdminProfile(null));
                }
                return Center(
                  child: Text('${_tr('Failed')}: $e',
                      style: const TextStyle(color: Colors.white)),
                );
              },
              data: (profile) => _buildProfileContent(
                widget.isAdmin ? _buildAdminProfile(profile) : profile,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard(
      {required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_gradientStart, _gradientEnd],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                decoration: BoxDecoration(
                  color: _buttonGreen,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: TrText(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool enabled = true,
    String? hint,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: Colors.white.withOpacity(0.6)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TrText(
                      label,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextFormField(
              controller: controller,
              enabled: _isEditing && enabled,
              keyboardType: keyboardType,
              validator: validator,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                isDense: true,
                hintText: hint,
                hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.3), fontSize: 13),
                suffixIcon: suffixIcon,
                contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                filled: true,
                fillColor: Colors.black.withOpacity(0.2),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: Colors.white.withOpacity(0.1), width: 1),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  BorderSide(color: Colors.white.withOpacity(0.4), width: 1),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: _buttonGreen, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  const BorderSide(color: Colors.redAccent, width: 1.5),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                  const BorderSide(color: Colors.redAccent, width: 2),
                ),
                errorStyle: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}