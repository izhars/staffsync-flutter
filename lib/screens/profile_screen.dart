import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:intl/intl.dart';
import '../services/avatar_api.dart';
import '../services/auth_service.dart';
import '../services/face_service.dart';
import '../models/user.dart';
import 'face/face_enrollment_screen.dart';
import 'face/face_verify_screen.dart';
import 'edit_profile_screen.dart';

// Palette
const _ink = Color(0xFF0F3D3E);
const _teal = Color(0xFF0E8C7F);
const _mint = Color(0xFFDDF3EE);
const _wash = Color(0xFFF1F6F5);
const _text = Color(0xFF132A2B);
const _muted = Color(0xFF6F8584);
const _coral = Color(0xFFE5484D);
const _amber = Color(0xFFB7791F);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  final _picker = ImagePicker();

  User? _user;
  File? _avatar;
  FaceStatusResult? _faceStatus;
  bool _loading = true;
  bool _uploading = false;
  bool _loadingFace = false;
  bool _showSalary = false;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadFaceStatus();
  }

  // ===================== DATA =====================

  Future<void> _loadProfile() async {
    try {
      final user = await _authService.fetchMe(forceRefresh: true);
      final File? local = await AvatarService.hasLocalAvatar()
          ? await AvatarService.getAvatar()
          : null;
      if (!mounted) return;
      setState(() {
        _user = user;
        _avatar = local;
        _loading = false;
      });
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (!mounted) return;
      setState(() => _loading = false);
      _snack('Failed to load profile. Please try again.', error: true);
    }
  }

  bool get _isSiteEngineer => _user?.isSiteEmployee == true;

  Future<void> _loadFaceStatus() async {
    if (!mounted) return;
    if (_user != null && !_isSiteEngineer) {
      setState(() {
        _faceStatus = null;
        _loadingFace = false;
      });
      return;
    }
    setState(() => _loadingFace = true);
    try {
      final status = await FaceService().getStatusDetailed();
      if (mounted) setState(() => _faceStatus = status);
    } catch (e) {
      debugPrint('Error loading face status: $e');
    } finally {
      if (mounted) setState(() => _loadingFace = false);
    }
  }

  // ===================== AVATAR =====================

  Future<void> _pick(ImageSource source) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 90,
      );
      if (image == null) return;
      final cropped = await ImageCropper().cropImage(
        sourcePath: image.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop photo',
            toolbarColor: _ink,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: _teal,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(title: 'Crop photo'),
        ],
      );
      if (cropped != null) await _upload(File(cropped.path));
    } catch (e) {
      debugPrint('Image error: $e');
      _snack('Could not process the image', error: true);
    }
  }

  Future<void> _upload(File file) async {
    if (await file.length() > 5 * 1024 * 1024) {
      _snack('Select an image under 5MB', error: true);
      return;
    }
    if (!mounted) return;
    setState(() => _uploading = true);
    try {
      await AvatarService.saveAvatar(file);
      final result = await _authService.uploadProfilePicture(file);
      if (result == null || result['success'] != true) {
        throw Exception(result?['message'] ?? 'Upload failed');
      }
      if (!mounted) return;
      setState(() {
        _avatar = file;
        if (result['user'] != null) _user = User.fromJson(result['user']);
      });
      _snack('Profile picture updated');
    } catch (e) {
      debugPrint('Upload error: $e');
      if (!mounted) return;
      setState(() => _avatar = file);
      final msg = e.toString();
      if (msg.contains('Invalid file type') ||
          msg.contains('Only image files')) {
        _snack('Select a JPEG, PNG or GIF image', error: true);
      } else if (msg.contains('file size')) {
        _snack('Select an image under 5MB', error: true);
      } else {
        _snack('Saved on this device. Server sync failed.', error: true);
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removeAvatar() async {
    if (!await _confirm('Remove photo',
        'Remove the profile picture saved on this device?', 'Remove')) {
      return;
    }
    try {
      await AvatarService.deleteAvatar();
      if (!mounted) return;
      setState(() => _avatar = null);
      _snack('Profile picture removed');
    } catch (_) {
      _snack('Failed to remove picture', error: true);
    }
  }

  void _photoOptions() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheet) {
        Widget option(IconData icon, String label, VoidCallback action,
            [Color color = _text]) =>
            ListTile(
              leading: Icon(icon, color: color),
              title: Text(label,
                  style:
                  TextStyle(color: color, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(sheet);
                action();
              },
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(Icons.photo_library_outlined, 'Choose from gallery',
                      () => _pick(ImageSource.gallery)),
              option(Icons.camera_alt_outlined, 'Take photo',
                      () => _pick(ImageSource.camera)),
              if (_avatar != null)
                option(Icons.delete_outline, 'Remove picture', _removeAvatar,
                    _coral),
            ],
          ),
        );
      },
    );
  }

  ImageProvider? get _image {
    if (_avatar != null) return FileImage(_avatar!);
    final url = _user?.profilePicture ?? '';
    return url.isEmpty ? null : NetworkImage(url);
  }

  void _openPhoto() {
    final image = _image;
    if (image == null) return _photoOptions();
    Navigator.push(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
              backgroundColor: Colors.black, foregroundColor: Colors.white),
          body: SizedBox.expand(
            child: InteractiveViewer(
              maxScale: 4,
              child: Image(image: image, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }

  // ===================== ACTIONS =====================

  Future<void> _edit() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditProfileScreen(user: _user!)),
    );
    if (result == true) {
      await _loadProfile();
      _snack('Profile updated');
    }
  }

  Future<void> _logout() async {
    if (!await _confirm('Logout', 'Are you sure you want to logout?', 'Logout')) {
      return;
    }
    await _authService.logout();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel', style: TextStyle(color: _muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(action, style: const TextStyle(color: _coral)),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? _coral : _ink,
      behavior: SnackBarBehavior.floating,
    ));
  }

  // ===================== FORMAT =====================

  String _date(DateTime? d) =>
      d == null ? 'Not specified' : DateFormat('d MMM yyyy').format(d);

  String _cap(String? s) => (s == null || s.isEmpty)
      ? '—'
      : s[0].toUpperCase() + s.substring(1).toLowerCase();

  String _money(num? amount) {
    if (amount == null) return '—';
    final code = _user?.salary?.currency;
    const symbols = {'INR': '₹', 'USD': '\$', 'EUR': '€', 'GBP': '£'};
    return '${symbols[code?.toUpperCase()] ?? code ?? ''}'
        '${NumberFormat('#,##0').format(amount)}';
  }

  String? _mask(String? acc) => (acc == null || acc.length < 4)
      ? acc
      : '•••• ${acc.substring(acc.length - 4)}';

  // ===================== BUILD =====================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: _teal)),
      );
    }
    if (_user == null) return _errorState();

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          RefreshIndicator(
            color: _teal,
            edgeOffset: MediaQuery.of(context).padding.top + kToolbarHeight,
            onRefresh: () async {
              await Future.wait([_loadProfile(), _loadFaceStatus()]);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                _hero(),
                SliverToBoxAdapter(child: _identity()),
                SliverToBoxAdapter(child: _tabs()),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate(
                      [_personal(), _work(), _pay()][_tab],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_uploading)
            const ColoredBox(
              color: Colors.black54,
              child: Center(
                  child: CircularProgressIndicator(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  // ===================== HERO =====================

  Widget _hero() {
    final image = _image;
    final name = _user!.fullName;
    final Widget fallback = Container(
      color: _teal,
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? 'U' : name[0].toUpperCase(),
        style: TextStyle(
          fontSize: 160,
          fontWeight: FontWeight.w900,
          color: Colors.white.withOpacity(0.25),
        ),
      ),
    );

    return SliverAppBar(
      pinned: true,
      stretch: true,
      expandedHeight: 360,
      backgroundColor: _ink,
      foregroundColor: Colors.white,
      actions: [
        IconButton.filled(
          tooltip: 'Change photo',
          style: IconButton.styleFrom(backgroundColor: Colors.black26),
          icon: const Icon(Icons.camera_alt_outlined, size: 20),
          onPressed: _photoOptions,
        ),
        IconButton.filled(
          tooltip: 'Edit profile',
          style: IconButton.styleFrom(backgroundColor: Colors.black26),
          icon: const Icon(Icons.edit_outlined, size: 20),
          onPressed: _edit,
        ),
        IconButton.filled(
          tooltip: 'Logout',
          style: IconButton.styleFrom(backgroundColor: Colors.black26),
          icon: const Icon(Icons.logout_rounded, size: 20),
          onPressed: _logout,
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(
            start: 20, bottom: 16, end: 150),
        expandedTitleScale: 1.4,
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
        ),
        background: GestureDetector(
          onTap: _openPhoto,
          child: Stack(
            fit: StackFit.expand,
            children: [
              image == null
                  ? fallback
                  : Image(
                image: image,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                errorBuilder: (_, __, ___) => fallback,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, _ink.withOpacity(0.92)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _identity() {
    final u = _user!;
    final active = u.status.toLowerCase() == 'active';
    final subtitle = [u.designation ?? 'Employee', u.department?.name ?? '']
        .where((s) => s.isNotEmpty)
        .join(', ');

    return Container(
      color: _wash,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(subtitle,
                style: const TextStyle(
                    color: _text, fontWeight: FontWeight.w700)),
          ),
          Icon(Icons.circle, size: 9, color: active ? _teal : _amber),
          const SizedBox(width: 6),
          Text(_cap(u.status), style: const TextStyle(color: _muted)),
        ],
      ),
    );
  }

  Widget _tabs() {
    const labels = ['Personal', 'Work', 'Pay'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[i]),
                selected: _tab == i,
                showCheckmark: false,
                shape: const StadiumBorder(),
                side: BorderSide.none,
                backgroundColor: _wash,
                selectedColor: _ink,
                labelStyle: TextStyle(
                  color: _tab == i ? Colors.white : _text,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() {
                  _tab = i;
                  _showSalary = false;
                }),
              ),
            ),
        ],
      ),
    );
  }

  // ===================== TAB CONTENT =====================

  List<Widget> _personal() {
    final u = _user!;
    final a = u.address;
    final address = [a?.street, a?.city, a?.state, a?.country, a?.postalCode]
        .where((s) => s != null && s.isNotEmpty)
        .join(', ');

    return [
      ..._section('Contact', [
        ('Email', u.email),
        ('Phone', u.phone),
        if (address.isNotEmpty) ('Address', address),
      ]),
      ..._section('About', [
        ('Date of birth', _date(u.dateOfBirth)),
        ('Gender', _cap(u.gender)),
        ('Blood group', u.bloodGroup),
        ('Marital status', _cap(u.maritalStatus)),
        if (u.spouseDetails != null)
          ('Spouse working', u.spouseDetails?.isWorking == true ? 'Yes' : 'No'),
      ]),
      ..._section('Account', [
        ('Created', _date(u.createdAt)),
        ('Updated', _date(u.updatedAt)),
        ('Last login', _date(u.lastLogin)),
        ('Verified', u.isVerified ? 'Yes' : 'No'),
      ]),
    ];
  }

  List<Widget> _work() {
    final u = _user!;
    final s = u.shift;
    final lb = u.leaveBalance;

    return [
      if (lb != null) ...[
        const SizedBox(height: 12),
        Row(
          children: [
            _tile('${lb.casual ?? 0}', 'Casual leave days'),
            const SizedBox(width: 10),
            _tile('${lb.combo ?? 0}', 'Combo off days'),
          ],
        ),
      ],
      if (_isSiteEngineer) ...[
        const SizedBox(height: 12),
        _faceBanner(),
      ],
      ..._section('Employment', [
        ('Employee ID', u.employeeId),
        ('Joined', _date(u.dateOfJoining)),
        ('Type', _cap(u.employmentType)),
        ('Role', _cap(u.role)),
        ('Probation', u.isOnProbation == true ? 'On probation' : 'Completed'),
        if (u.isOnProbation == true && u.probationPeriodMonths != null)
          ('Probation Term', '${u.probationPeriodMonths} months'),
        if (u.isOnProbation == true && u.probationDaysRemaining != null)
          ('Days Remaining', '${u.probationDaysRemaining} days'),
        if (u.highestQualification != null && u.highestQualification!.isNotEmpty)
          ('Qualification', u.highestQualification),
        if (u.totalExperienceYears != null)
          ('Total Experience', '${u.totalExperienceYears} yrs'),
      ]),
      if (u.workExperience.isNotEmpty) ...[
        const Padding(
          padding: EdgeInsets.only(top: 22, bottom: 8),
          child: Text('Work Experience',
              style: TextStyle(
                  fontSize: 17, fontWeight: FontWeight.w800, color: _ink)),
        ),
        for (final exp in u.workExperience)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _wash,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exp.designation.isNotEmpty ? exp.designation : 'Role',
                  style: const TextStyle(
                      fontSize: 14.5, fontWeight: FontWeight.w700, color: _ink),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    if (exp.companyName.isNotEmpty) exp.companyName,
                    if (exp.location != null && exp.location!.isNotEmpty) exp.location!,
                  ].join(' • '),
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w600, color: _text),
                ),
                if (exp.fromDate != null || exp.toDate != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${exp.fromDate != null ? _date(exp.fromDate) : '—'} – ${exp.toDate != null ? _date(exp.toDate) : 'Present'}',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
                if (exp.description != null && exp.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    exp.description!,
                    style: const TextStyle(fontSize: 12.5, color: _text),
                  ),
                ],
              ],
            ),
          ),
      ],
      if (s != null)
        ..._section('Shift', [
          ('Name', s.name),
          ('Timing', _formatShiftRange(s.startTime, s.endTime, s.displayTiming)),
          ('Code', s.code),
          ('Break', '${s.breakDuration} minutes'),
          ('Grace period', '${s.gracePeriod} minutes'),
        ]),
    ];
  }

  String _formatShiftTime(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1].replaceAll(RegExp(r'[^0-9]'), ''));
    if (h == null || m == null) return raw;
    final period = h >= 12 ? 'PM' : 'AM';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return '${h12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} $period';
  }

  String _formatShiftRange(String? start, String? end, String? fallback) {
    final s = (start ?? '').trim();
    final e = (end ?? '').trim();
    if (s.isNotEmpty && e.isNotEmpty) {
      return '${_formatShiftTime(s)} - ${_formatShiftTime(e)}';
    }
    return fallback ?? '';
  }

  List<Widget> _pay() {
    final u = _user!;
    final sal = u.salary;
    final b = u.bankDetails;
    String hide(num? v) => _showSalary ? _money(v) : '••••';

    return [
      if (sal != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: _ink, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net salary, ${_cap(sal.payFrequency)}',
                        style: const TextStyle(color: _mint)),
                    const SizedBox(height: 6),
                    Text(hide(sal.netSalary),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              IconButton(
                tooltip: _showSalary ? 'Hide salary' : 'Show salary',
                color: Colors.white,
                icon: Icon(_showSalary
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => _showSalary = !_showSalary),
              ),
            ],
          ),
        ),
        if (_showSalary) ...[
          ..._section('Earnings', [
            ('Basic', _money(sal.basic)),
            ('HRA', _money(sal.hra)),
            ('Medical conveyance', _money(sal.medicalConveyance)),
            ('Conveyance', _money(sal.conveyanceAllowance)),
            ('Special allowance', _money(sal.specialAllowance)),
            ('Gross salary', _money(sal.grossSalary)),
          ]),
          ..._section('Deductions', [
            ('Employee EPF', _money(sal.employeeEPF)),
            ('Benevolent fund', _money(sal.benevolentFund)),
          ]),
          ..._section('Employer contributions', [
            ('Employer EPF', _money(sal.employerEPF)),
            ('Gratuity', _money(sal.gratuity)),
            ('Cost to company', _money(sal.costToCompany)),
          ]),
        ],
      ],
      if (b != null)
        ..._section('Bank', [
          ('Account holder', b.accountHolderName),
          ('Bank', b.bankName),
          ('Account number', _mask(b.accountNumber)),
          ('IFSC', b.ifscCode),
        ]),
      ..._section('Statutory', [
        ('PF number', u.pfNumber),
        ('UAN', u.uanNumber),
        ('PAN', u.panNumber),
      ]),
    ];
  }

  // ===================== PIECES =====================

  List<Widget> _section(String title, List<(String, String?)> rows) => [
    Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 4),
      child: Text(title,
          style: const TextStyle(
              fontSize: 17, fontWeight: FontWeight.w800, color: _ink)),
    ),
    for (final (label, value) in rows)
      Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: _wash, width: 1.5))),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
                flex: 2,
                child: Text(label,
                    style: const TextStyle(color: _muted, fontSize: 13))),
            Expanded(
              flex: 3,
              child: Text(
                (value == null || value.isEmpty) ? '—' : value,
                textAlign: TextAlign.right,
                style: const TextStyle(
                    color: _text,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
  ];

  Widget _tile(String value, String label) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: _mint, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _ink)),
          Text(label,
              style: const TextStyle(fontSize: 12, color: _ink)),
        ],
      ),
    ),
  );

  Widget _faceBanner() {
    if (!_isSiteEngineer) return const SizedBox.shrink();
    final s = _faceStatus;
    final enrolled = s?.registered == true && s?.isActive == true;
    final inactive = s?.hasRecord == true && s?.isActive == false;

    final (String title, String body, Color color) = _loadingFace
        ? ('Checking face status', 'Please wait', _muted)
        : enrolled
        ? (
    'Face enrolled',
    s?.enrolledAt != null
        ? 'Since ${DateFormat('d MMM yyyy, h:mm a').format(s!.enrolledAt!)}'
        : 'Enrolled in a previous session',
    _teal
    )
        : inactive
        ? (
    'Re-enrollment permitted',
    'HR has reset your biometric. Register again.',
    _amber
    )
        : (
    'Face not enrolled',
    'Register to check in with your face.',
    _coral
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.4), width: 1.5),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.face_retouching_natural_rounded,
                  color: color, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: color, fontWeight: FontWeight.w800)),
                    Text(body,
                        style: const TextStyle(color: _muted, fontSize: 12)),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh status',
                onPressed: _loadingFace ? null : _loadFaceStatus,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (enrolled) ...[
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: _teal),
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const FaceVerifyScreen(
                              action: 'verify', stayOnSuccess: true),
                        ),
                      );
                      if (mounted) _loadFaceStatus();
                    },
                    child: const Text('Test face'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _ink),
                  onPressed: () async {
                    final result =
                    await Navigator.push<FaceEnrollmentResult>(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const FaceEnrollmentScreen()),
                    );
                    if (mounted && result == FaceEnrollmentResult.success) {
                      _loadFaceStatus();
                    }
                  },
                  child: Text(enrolled ? 'Re-enroll' : 'Enroll face'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _errorState() => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(backgroundColor: Colors.white),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_rounded, size: 56, color: _teal),
          const SizedBox(height: 12),
          const Text('Could not load your profile',
              style: TextStyle(
                  fontWeight: FontWeight.w800, color: _text)),
          const SizedBox(height: 4),
          const Text('Check your connection and try again.',
              style: TextStyle(color: _muted)),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _ink),
            onPressed: () {
              setState(() => _loading = true);
              _loadProfile();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    ),
  );
}