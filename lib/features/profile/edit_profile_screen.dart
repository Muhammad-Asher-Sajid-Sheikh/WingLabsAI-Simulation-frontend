import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_colors.dart';
import '../../core/widgets/primary_button.dart';
import '../auth/utils/validators.dart';
import '../home/widgets/home_common.dart';
import '../home/widgets/home_interactive.dart';
import 'data/profile_service.dart';
import 'models/profile_models.dart';
import 'profile_options.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_common.dart';

/// Edit Profile. [initial] diya ho to foran dikhta hai, warna backend se load.
/// Save ke baad true return karta hai (Profile tab taza ho jata hai).
class EditProfileScreen extends StatefulWidget {
  final UserProfile? initial;
  const EditProfileScreen({super.key, this.initial});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _university = TextEditingController();
  final _about = TextEditingController();

  UserProfile? _original;
  String _degree = '';
  String _semester = '';
  String _preference = '';
  String _avatar = 'initial';

  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _university, _about]) {
      c.addListener(_refresh);
    }
    if (widget.initial != null) {
      _apply(widget.initial!);
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _university.dispose();
    _about.dispose();
    super.dispose();
  }

  bool _applying = false;

  void _refresh() {
    if (_applying || !mounted) return;
    setState(() {});
  }

  void _apply(UserProfile p) {
    _original = p;
    _applying = true; // text set karte waqt listener setState na chalaye
    _name.text = p.name;
    _university.text = p.university;
    _about.text = p.about;
    _applying = false;
    _degree = p.degree;
    _semester = p.semester;
    _preference = p.learningPreference;
    _avatar = p.avatarKey;
    _loading = false;
    _error = null;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await ProfileService.repo.getProfile();
      if (!mounted) return;
      setState(() => _apply(p));
    } on ProfileException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Something went wrong. Please try again.';
      });
    }
  }

  bool get _dirty {
    final o = _original;
    if (o == null) return false;
    return _name.text.trim() != o.name ||
        _university.text.trim() != o.university ||
        _about.text.trim() != o.about ||
        _degree != o.degree ||
        _semester != o.semester ||
        _preference != o.learningPreference ||
        _avatar != o.avatarKey;
  }

  void _reset() {
    final o = _original;
    if (o == null) return;
    HapticFeedback.selectionClick();
    FocusScope.of(context).unfocus();
    setState(() => _apply(o));
    // Purane red errors hata do (values ab original hain).
    _formKey.currentState?.validate();
  }

  Future<void> _pick(String title, List<String> options, String current,
      ValueChanged<String> onPicked) async {
    FocusScope.of(context).unfocus();
    final v = await showOptionPicker(context,
        title: title, options: options, current: current);
    if (v != null && mounted) setState(() => onPicked(v));
  }

  Future<void> _pickAvatar() async {
    FocusScope.of(context).unfocus();
    final k = await showAvatarPicker(context,
        name: _name.text, current: _avatar);
    if (k != null && mounted) setState(() => _avatar = k);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (_saving || !_dirty) return;
    if (!_formKey.currentState!.validate()) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final o = _original!;
    setState(() => _saving = true);
    try {
      await ProfileService.repo.updateProfile(UpdateProfileInput(
        name: _name.text.trim(),
        university: _university.text.trim(),
        degree: _degree,
        semester: _semester,
        learningPreference: _preference,
        about: _about.text.trim(),
      ));
      if (_avatar != o.avatarKey) {
        await ProfileService.repo.updateAvatar(_avatar);
      }
      if (!mounted) return;
      HapticFeedback.lightImpact();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.snack,
          content: Text('Profile updated'),
        ));
      navigator.pop(true);
    } on ProfileException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      profileSnack(context, e.message, error: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      profileSnack(context, 'Could not save. Please try again.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = !_loading && _error == null && _original != null;
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await confirmDialog(
          context,
          title: 'Discard changes?',
          message: 'You have unsaved changes. If you leave now they will be lost.',
          confirmText: 'Discard',
          cancelText: 'Keep editing',
          danger: true,
        );
        if (leave && mounted) Navigator.of(context).pop();
      },
      child: SubPageScaffold(
        title: 'Edit Profile',
        bottom: ready ? _bottomBar() : null,
        child: _loading
            ? const Column(children: [
                SkeletonBox(height: 120),
                SizedBox(height: 14),
                SkeletonBox(height: 300),
              ])
            : _error != null
                ? ErrorRetry(message: _error!, onRetry: _load)
                : _form(),
      ),
    );
  }

  Widget _bottomBar() {
    final enabled = _dirty && !_saving;
    return Row(
      children: [
        Expanded(
          child: Opacity(
            opacity: _dirty && !_saving ? 1 : 0.45,
            child: Pressable(
              onTap: enabled ? _reset : null,
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: AppColors.primary, width: 1.5),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.refresh_rounded,
                        color: AppColors.primary, size: 21),
                    SizedBox(width: 6),
                    Text('Reset',
                        style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Opacity(
            opacity: _dirty || _saving ? 1 : 0.45,
            child: PrimaryButton(
              text: 'Save Changes',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: _dirty ? _save : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _form() {
    final o = _original!;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ProfileAvatar(name: _name.text, avatarKey: _avatar, size: 96),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Pressable(
                    scale: 0.9,
                    onTap: _pickAvatar,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2.5),
                      ),
                      child: const Icon(Icons.edit_rounded,
                          color: Colors.white, size: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text('Update your information to get the best experience.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: AppColors.textGrey)),
          ),
          const SizedBox(height: 22),
          const FieldLabel('Full Name'),
          TextFormField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            validator: Validators.name,
            style: _inputStyle,
            decoration: profileInputDecoration(
                hint: 'Your name', icon: Icons.person_outline_rounded),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Email Address'),
          TextFormField(
            initialValue: o.email,
            enabled: false,
            style: _inputStyle.copyWith(color: AppColors.textGrey),
            decoration: profileInputDecoration(icon: Icons.mail_outline_rounded)
                .copyWith(
              suffixIcon: Icon(Icons.lock_outline_rounded,
                  size: 20, color: AppColors.textGrey),
            ),
          ),
          const SizedBox(height: 16),
          const FieldLabel('University'),
          TextFormField(
            controller: _university,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            style: _inputStyle,
            decoration: profileInputDecoration(
                hint: 'e.g. NED University', icon: Icons.account_balance_rounded),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Degree'),
          PickerField(
            icon: Icons.school_rounded,
            value: _degree,
            onTap: () => _pick('Select degree', kDegrees, _degree,
                (v) => _degree = v),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Semester'),
          PickerField(
            icon: Icons.calendar_month_rounded,
            value: _semester,
            onTap: () => _pick('Select semester', kSemesters, _semester,
                (v) => _semester = v),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Learning Preference'),
          PickerField(
            icon: Icons.psychology_alt_rounded,
            value: _preference,
            onTap: () => _pick('Learning preference', kLearningPreferences,
                _preference, (v) => _preference = v),
          ),
          const SizedBox(height: 16),
          const FieldLabel('About Me'),
          TextFormField(
            controller: _about,
            maxLines: 4,
            minLines: 3,
            maxLength: kAboutMaxLength,
            textCapitalization: TextCapitalization.sentences,
            style: _inputStyle,
            decoration: profileInputDecoration(
                hint: 'Tell us a little about yourself'),
          ),
        ],
      ),
    );
  }

  static TextStyle get _inputStyle => TextStyle(
      fontSize: 16, fontWeight: FontWeight.w500, color: AppColors.navy);
}
