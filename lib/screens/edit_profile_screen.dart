// screens/edit_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user.dart';
import '../services/auth_service.dart';

class ReportDesign {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const double radiusSm = 10;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 24;

  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryDark = Color(0xFF4338CA);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color primaryLight = Color(0xFFC7D2FE);

  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF8FAFC);
  static const Color bg = Color(0xFFF6F7FB);
  static const Color border = Color(0xFFEAECEF);

  static const Color textPrimary = Color(0xFF1A1D26);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);

  static const Color present = Color(0xFF059669);
  static const Color presentSoft = Color(0xFFECFDF5);
  static const Color presentBorder = Color(0xFFA7F3D0);

  static const Color late = Color(0xFFD97706);
  static const Color lateSoft = Color(0xFFFFFBEB);
  static const Color lateBorder = Color(0xFFFDE68A);

  static const Color short = Color(0xFFEA580C);
  static const Color shortSoft = Color(0xFFFFF7ED);
  static const Color shortBorder = Color(0xFFFED7AA);

  static const Color absent = Color(0xFFDC2626);
  static const Color absentSoft = Color(0xFFFEF2F2);
  static const Color absentBorder = Color(0xFFFECACA);

  static const Color leave = Color(0xFF7C3AED);
  static const Color leaveSoft = Color(0xFFF5F3FF);
  static const Color leaveBorder = Color(0xFFDDD6FE);

  static const Color holiday = Color(0xFF2563EB);
  static const Color holidaySoft = Color(0xFFEFF6FF);
  static const Color holidayBorder = Color(0xFFBFDBFE);

  static const Color comboOff = Color(0xFF0D9488);
  static const Color comboOffSoft = Color(0xFFF0FDFA);
  static const Color comboOffBorder = Color(0xFF99F6E4);

  static const Color neutral = Color(0xFF6B7280);
  static const Color neutralSoft = Color(0xFFF3F4F6);
  static const Color neutralBorder = Color(0xFFE5E7EB);

  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.04),
      blurRadius: 14,
      offset: const Offset(0, 4),
      spreadRadius: -2,
    ),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withOpacity(0.06),
      blurRadius: 22,
      offset: const Offset(0, 8),
      spreadRadius: -6,
    ),
  ];
}

class EditProfileScreen extends StatefulWidget {
  final User user;

  const EditProfileScreen({Key? key, required this.user}) : super(key: key);

  @override
  _EditProfileScreenState createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final AuthService _authService = AuthService();
  final _formKey = GlobalKey<FormState>();

  // Controllers
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _dateOfBirthController;
  late final TextEditingController _marriageAnniversaryController;
  late final TextEditingController _bloodGroupController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _countryController;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _emergencyNameController;
  late final TextEditingController _emergencyPhoneController;

  String? _selectedGender;
  String? _selectedMaritalStatus;
  bool? _spouseIsWorking;

  bool _isSaving = false;
  bool _isCheckingPending = true;
  Map<String, dynamic>? _pendingRequest;

  bool get _hasPendingRequest => _pendingRequest != null;

  final List<String> _genderOptions = const ['male', 'female', 'other'];
  final List<String> _maritalStatusOptions =
  const ['single', 'married', 'divorced', 'widowed'];
  final List<String> _bloodGroupOptions =
  const ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  void initState() {
    super.initState();
    _initializeFormData();
    _loadPendingRequest();
  }

  Future<void> _loadPendingRequest() async {
    try {
      final requests = await _authService.getMyProfileRequests();
      Map<String, dynamic>? pending;
      for (final req in requests) {
        if (req['status']?.toString() == 'pending') {
          pending = req;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _pendingRequest = pending;
        _isCheckingPending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isCheckingPending = false);
    }
  }

  void _initializeFormData() {
    final u = widget.user;
    _firstNameController = TextEditingController(text: u.firstName);
    _lastNameController = TextEditingController(text: u.lastName);
    _emailController = TextEditingController(text: u.email);
    _phoneController = TextEditingController(text: u.phone);
    _dateOfBirthController = TextEditingController(
      text: u.dateOfBirth != null
          ? DateFormat('yyyy-MM-dd').format(u.dateOfBirth!)
          : '',
    );
    _marriageAnniversaryController = TextEditingController(
      text: u.marriageAnniversary != null
          ? DateFormat('yyyy-MM-dd').format(u.marriageAnniversary!)
          : '',
    );
    _bloodGroupController = TextEditingController(text: u.bloodGroup ?? '');

    _selectedGender = u.gender;
    _selectedMaritalStatus = u.maritalStatus;

    _streetController = TextEditingController(text: u.address?.street ?? '');
    _cityController = TextEditingController(text: u.address?.city ?? '');
    _stateController = TextEditingController(text: u.address?.state ?? '');
    _countryController = TextEditingController(text: u.address?.country ?? '');
    _postalCodeController =
        TextEditingController(text: u.address?.postalCode ?? '');

    _emergencyNameController =
        TextEditingController(text: u.emergencyContact?.name ?? '');
    _emergencyPhoneController =
        TextEditingController(text: u.emergencyContact?.phone ?? '');

    _spouseIsWorking = u.spouseDetails?.isWorking ?? false;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    _marriageAnniversaryController.dispose();
    _bloodGroupController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _countryController.dispose();
    _postalCodeController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _selectDate(
      BuildContext context, TextEditingController controller) async {
    final parsed = controller.text.isNotEmpty
        ? DateFormat('yyyy-MM-dd').parse(controller.text)
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: ReportDesign.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
            onSurface: ReportDesign.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      controller.text = DateFormat('yyyy-MM-dd').format(picked);
    }
  }

  /// Builds the update payload — only includes fields that actually changed.
  Map<String, dynamic>? _buildUpdatePayload() {
    final u = widget.user;
    final updateData = <String, dynamic>{};

    // Personal
    final first = _firstNameController.text.trim();
    final last = _lastNameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final blood = _bloodGroupController.text.trim();
    final dob = _dateOfBirthController.text.trim();
    final origDob = u.dateOfBirth != null
        ? DateFormat('yyyy-MM-dd').format(u.dateOfBirth!)
        : '';

    if (first.isNotEmpty && first != u.firstName.trim()) {
      updateData['firstName'] = first;
    }
    if (last.isNotEmpty && last != u.lastName.trim()) {
      updateData['lastName'] = last;
    }
    if (email.isNotEmpty && email.toLowerCase() != u.email.trim().toLowerCase()) {
      updateData['email'] = email;
    }
    if (phone.isNotEmpty && phone != u.phone.trim()) {
      updateData['phone'] = phone;
    }
    if (_selectedGender != null && _selectedGender != u.gender) {
      updateData['gender'] = _selectedGender;
    }
    if (blood.isNotEmpty && blood != (u.bloodGroup ?? '').trim()) {
      updateData['bloodGroup'] = blood;
    }
    if (dob.isNotEmpty && dob != origDob) {
      updateData['dateOfBirth'] = dob;
    }

    // Marital
    if (_selectedMaritalStatus != null) {
      final maritalChanged = _selectedMaritalStatus != u.maritalStatus;
      if (_selectedMaritalStatus == 'married') {
        final anniv = _marriageAnniversaryController.text.trim();
        final origAnniv = u.marriageAnniversary != null
            ? DateFormat('yyyy-MM-dd').format(u.marriageAnniversary!)
            : '';
        if (anniv.isEmpty) {
          _showErrorSnackBar(
              'Marriage anniversary is required for married status');
          return null;
        }
        if (maritalChanged) updateData['maritalStatus'] = _selectedMaritalStatus;
        if (anniv != origAnniv) updateData['marriageAnniversary'] = anniv;
        if ((_spouseIsWorking ?? false) != (u.spouseDetails?.isWorking ?? false)) {
          updateData['spouseDetails'] = {
            'isWorking': _spouseIsWorking ?? false,
          };
        }
      } else if (maritalChanged) {
        updateData['maritalStatus'] = _selectedMaritalStatus;
        updateData['spouseDetails'] = {};
      }
    }

    // Address — only send sub-fields that actually changed
    final addressDiff = <String, String>{};
    if (_streetController.text.trim() != (u.address?.street ?? '').trim()) {
      addressDiff['street'] = _streetController.text.trim();
    }
    if (_cityController.text.trim() != (u.address?.city ?? '').trim()) {
      addressDiff['city'] = _cityController.text.trim();
    }
    if (_stateController.text.trim() != (u.address?.state ?? '').trim()) {
      addressDiff['state'] = _stateController.text.trim();
    }
    if (_countryController.text.trim() != (u.address?.country ?? '').trim()) {
      addressDiff['country'] = _countryController.text.trim();
    }
    if (_postalCodeController.text.trim() != (u.address?.postalCode ?? '').trim()) {
      addressDiff['postalCode'] = _postalCodeController.text.trim();
    }
    if (addressDiff.isNotEmpty) {
      updateData['address'] = addressDiff;
    }

    // Emergency contact — only send sub-fields that actually changed
    final emergencyDiff = <String, String>{};
    if (_emergencyNameController.text.trim() != (u.emergencyContact?.name ?? '').trim()) {
      emergencyDiff['name'] = _emergencyNameController.text.trim();
    }
    if (_emergencyPhoneController.text.trim() != (u.emergencyContact?.phone ?? '').trim()) {
      emergencyDiff['phone'] = _emergencyPhoneController.text.trim();
    }
    if (emergencyDiff.isNotEmpty) {
      updateData['emergencyContact'] = emergencyDiff;
    }

    return updateData;
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final payload = _buildUpdatePayload();
    if (payload == null) return; // validation short-circuit
    if (payload.isEmpty) {
      _showErrorSnackBar('No changes to save');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final res = await _authService.updateProfile(payload); // ← API lives in service
      if (!mounted) return;
      final isPending = res['pendingApproval'] == true;
      final msg = res['message']?.toString() ??
          (isPending
              ? 'Profile update submitted for HR confirmation!'
              : 'Profile updated successfully!');
      _showSuccessSnackBar(msg);
      Navigator.of(context).pop(true);
    } on AuthException catch (e) {
      if (!mounted) return;
      _showErrorSnackBar(e.message);
    } catch (e) {
      if (!mounted) return;
      _showErrorSnackBar('Failed to update profile: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        backgroundColor: ReportDesign.present,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
        ),
        margin: const EdgeInsets.all(ReportDesign.md),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        backgroundColor: ReportDesign.absent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
        ),
        margin: const EdgeInsets.all(ReportDesign.md),
      ),
    );
  }

  // ===================== UI HELPERS (ReportScreen style) =====================

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: ReportDesign.md),
      padding: const EdgeInsets.all(ReportDesign.md),
      decoration: BoxDecoration(
        color: ReportDesign.surface,
        borderRadius: BorderRadius.circular(ReportDesign.radiusLg),
        border: Border.all(color: ReportDesign.border, width: 1),
        boxShadow: ReportDesign.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: ReportDesign.primarySoft,
                  borderRadius:
                  BorderRadius.circular(ReportDesign.radiusSm - 2),
                  border: Border.all(
                    color: ReportDesign.primaryLight,
                    width: 1,
                  ),
                ),
                child: Icon(icon, color: ReportDesign.primary, size: 16),
              ),
              const SizedBox(width: ReportDesign.sm + 2),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: ReportDesign.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: ReportDesign.md),
          ...children,
        ],
      ),
    );
  }

  Widget _buildTextFormField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
    VoidCallback? onTap,
    bool readOnly = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ReportDesign.sm + 2),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        onTap: onTap,
        readOnly: readOnly || onTap != null,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: ReportDesign.textPrimary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: ReportDesign.textSecondary,
          ),
          floatingLabelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: ReportDesign.primary,
          ),
          filled: true,
          fillColor: ReportDesign.surfaceMuted,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: ReportDesign.md,
            vertical: ReportDesign.sm + 6,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide: const BorderSide(color: ReportDesign.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide: const BorderSide(color: ReportDesign.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide:
            const BorderSide(color: ReportDesign.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide:
            const BorderSide(color: ReportDesign.absent, width: 1.2),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide:
            const BorderSide(color: ReportDesign.absent, width: 1.5),
          ),
          suffixIcon: onTap != null
              ? const Icon(Icons.calendar_today_rounded,
              size: 16, color: ReportDesign.textMuted)
              : null,
        ),
      ),
    );
  }

  Widget _buildDropdownFormField({
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ReportDesign.sm + 2),
      child: DropdownButtonFormField<String>(
        value: value,
        validator: validator,
        onChanged: onChanged,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: ReportDesign.textPrimary,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: ReportDesign.textSecondary,
          ),
          filled: true,
          fillColor: ReportDesign.surfaceMuted,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: ReportDesign.md,
            vertical: ReportDesign.sm + 6,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide: const BorderSide(color: ReportDesign.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide: const BorderSide(color: ReportDesign.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
            borderSide:
            const BorderSide(color: ReportDesign.primary, width: 1.5),
          ),
        ),
        items: items
            .map((v) => DropdownMenuItem<String>(
          value: v,
          child: Text(v.replaceAll('_', ' ').toUpperCase(),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              )),
        ))
            .toList(),
      ),
    );
  }

  // ===================== BUILD =====================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ReportDesign.bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  ReportDesign.md,
                  ReportDesign.md,
                  ReportDesign.md,
                  ReportDesign.xl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      if (_hasPendingRequest) _buildPendingBanner(),
                      AbsorbPointer(
                        absorbing: _hasPendingRequest,
                        child: Opacity(
                          opacity: _hasPendingRequest ? 0.6 : 1.0,
                          child: Column(
                            children: [
                              // ── Personal Information ──
                      _buildSectionCard(
                        title: 'Personal Information',
                        icon: Icons.person_outline_rounded,
                        children: [
                          _buildTextFormField(
                            controller: _firstNameController,
                            label: 'First Name *',
                            validator: (v) =>
                            (v == null || v.trim().isEmpty)
                                ? 'First name is required'
                                : null,
                          ),
                          _buildTextFormField(
                            controller: _lastNameController,
                            label: 'Last Name *',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Last name is required'
                                : null,
                          ),
                          _buildTextFormField(
                            controller: _emailController,
                            label: 'Email Address',
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) {
                              if (v != null && v.trim().isNotEmpty) {
                                if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(v.trim())) {
                                  return 'Enter a valid email address';
                                }
                              }
                              return null;
                            },
                          ),
                          _buildTextFormField(
                            controller: _phoneController,
                            label: 'Phone Number *',
                            keyboardType: TextInputType.phone,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Phone number is required';
                              }
                              if (!RegExp(r'^[0-9]{10}$').hasMatch(v)) {
                                return 'Enter a valid 10-digit phone number';
                              }
                              return null;
                            },
                          ),
                          _buildDropdownFormField(
                            label: 'Gender',
                            value: _selectedGender,
                            items: _genderOptions,
                            onChanged: (v) =>
                                setState(() => _selectedGender = v),
                          ),
                          _buildTextFormField(
                            controller: _bloodGroupController,
                            label: 'Blood Group',
                            validator: (v) {
                              if (v != null &&
                                  v.isNotEmpty &&
                                  !_bloodGroupOptions.contains(v)) {
                                return 'Please select a valid blood group';
                              }
                              return null;
                            },
                          ),
                          _buildTextFormField(
                            controller: _dateOfBirthController,
                            label: 'Date of Birth',
                            onTap: () =>
                                _selectDate(context, _dateOfBirthController),
                          ),
                        ],
                      ),

                      // ── Marital Status ──
                      _buildSectionCard(
                        title: 'Marital Status',
                        icon: Icons.favorite_border_rounded,
                        children: [
                          _buildDropdownFormField(
                            label: 'Marital Status',
                            value: _selectedMaritalStatus,
                            items: _maritalStatusOptions,
                            onChanged: (v) => setState(
                                    () => _selectedMaritalStatus = v),
                          ),
                          if (_selectedMaritalStatus == 'married') ...[
                            _buildTextFormField(
                              controller: _marriageAnniversaryController,
                              label: 'Marriage Anniversary *',
                              onTap: () => _selectDate(
                                  context, _marriageAnniversaryController),
                              validator: (v) =>
                              (v == null || v.isEmpty)
                                  ? 'Marriage anniversary is required'
                                  : null,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: ReportDesign.sm + 2,
                                vertical: ReportDesign.xs,
                              ),
                              decoration: BoxDecoration(
                                color: ReportDesign.surfaceMuted,
                                borderRadius: BorderRadius.circular(
                                    ReportDesign.radiusSm),
                                border: Border.all(
                                    color: ReportDesign.border, width: 1),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.work_outline_rounded,
                                    size: 16,
                                    color: ReportDesign.textSecondary,
                                  ),
                                  const SizedBox(width: ReportDesign.sm),
                                  const Expanded(
                                    child: Text(
                                      'Is Spouse Working?',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: ReportDesign.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Switch(
                                    value: _spouseIsWorking ?? false,
                                    activeColor: ReportDesign.primary,
                                    onChanged: (v) => setState(
                                            () => _spouseIsWorking = v),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),

                      // ── Address ──
                      _buildSectionCard(
                        title: 'Address',
                        icon: Icons.location_on_outlined,
                        children: [
                          _buildTextFormField(
                            controller: _streetController,
                            label: 'Street',
                            maxLines: 2,
                          ),
                          _buildTextFormField(
                              controller: _cityController, label: 'City'),
                          _buildTextFormField(
                              controller: _stateController, label: 'State'),
                          _buildTextFormField(
                              controller: _countryController,
                              label: 'Country'),
                          _buildTextFormField(
                            controller: _postalCodeController,
                            label: 'Postal Code',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              if (v != null &&
                                  v.isNotEmpty &&
                                  !RegExp(r'^[0-9]{6}$').hasMatch(v)) {
                                return 'Enter a valid 6-digit postal code';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),

                      // ── Emergency Contact ──
                      _buildSectionCard(
                        title: 'Emergency Contact',
                        icon: Icons.emergency_outlined,
                        children: [
                          _buildTextFormField(
                              controller: _emergencyNameController,
                              label: 'Name'),
                          _buildTextFormField(
                            controller: _emergencyPhoneController,
                            label: 'Phone',
                            keyboardType: TextInputType.phone,
                            validator: (v) {
                              if (v != null &&
                                  v.isNotEmpty &&
                                  !RegExp(r'^[0-9]{10}$').hasMatch(v)) {
                                return 'Enter a valid 10-digit phone number';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                            ],
                          ),
                        ),
                      ),

                      // ── Save ──
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: (_isSaving || _isCheckingPending || _hasPendingRequest)
                              ? null
                              : _saveProfile,
                          icon: _isSaving
                              ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Icon(
                                  _hasPendingRequest
                                      ? Icons.hourglass_top_rounded
                                      : Icons.check_rounded,
                                  size: 18,
                                ),
                          label: Text(
                              _hasPendingRequest
                                  ? 'Awaiting HR Approval'
                                  : _isSaving
                                      ? 'Submitting...'
                                      : 'Submit for HR Approval',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.1,
                              )),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: ReportDesign.primary,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                            ReportDesign.primary.withOpacity(0.5),
                            padding: const EdgeInsets.symmetric(
                                vertical: ReportDesign.md),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  ReportDesign.radiusMd),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingBanner() {
    final changes = _pendingRequest?['requestedChanges'];
    final fields = changes is Map ? changes.keys.map((e) => e.toString()).join(', ') : '';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: ReportDesign.md),
      padding: const EdgeInsets.all(ReportDesign.md),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(ReportDesign.radiusMd),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.hourglass_top_rounded,
              color: Color(0xFFD97706), size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Profile Update Pending HR Review',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'You cannot submit new changes until HR approves or rejects your current request.${fields.isNotEmpty ? ' Pending fields: $fields' : ''}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [ReportDesign.primary, ReportDesign.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(ReportDesign.radiusXl),
        ),
        boxShadow: [
          BoxShadow(
            color: ReportDesign.primary.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            ReportDesign.md,
            ReportDesign.sm,
            ReportDesign.md,
            ReportDesign.md,
          ),
          child: Row(
            children: [
              Material(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
                child: InkWell(
                  borderRadius: BorderRadius.circular(ReportDesign.radiusSm),
                  onTap: () => Navigator.pop(context),
                  child: const SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(Icons.arrow_back_rounded,
                        color: Colors.white, size: 20),
                  ),
                ),
              ),
              const SizedBox(width: ReportDesign.sm + 4),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Update your personal details',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white70,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isSaving)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white),
                ),
            ],
          ),
        ),
      ),
    );
  }
}