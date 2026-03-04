import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../config/api_config.dart';
import '../models/full_profile.dart';
import '../services/full_profile_service.dart';
import '../services/autofill_service.dart';
import 'document_upload_screen.dart';

// ─── Main profile screen ──────────────────────────────────────────────────────

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _status = 'loading';

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  Future<void> _checkStatus() async {
    setState(() => _status = 'loading');
    try {
      final data = await FullProfileService.getStatus();
      final s = data['processingStatus'] as String? ?? 'not_started';
      if (mounted) setState(() => _status = s);
    } catch (_) {
      if (mounted) setState(() => _status = 'not_started');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_status == 'loading') {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_status == 'not_started') {
      return DocumentUploadScreen(onUploadComplete: _checkStatus);
    }
    return _ProfileEditView(onProfileSaved: _checkStatus);
  }
}

// ─── Profile edit view ────────────────────────────────────────────────────────

class _ProfileEditView extends StatefulWidget {
  final VoidCallback? onProfileSaved;
  const _ProfileEditView({this.onProfileSaved});

  @override
  State<_ProfileEditView> createState() => _ProfileEditViewState();
}

class _ProfileEditViewState extends State<_ProfileEditView>
    with TickerProviderStateMixin {
  late TabController _tabController;
  FullProfile _profile = FullProfile.empty();
  bool _loading = true;
  bool _saving = false;

  static const _tabs = ['Personal', 'Contact', 'Address', 'Education', 'Documents'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _loadProfile();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    try {
      final profile = await FullProfileService.getProfile();
      if (profile != null && mounted) {
        setState(() => _profile = profile);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    try {
      final result = await FullProfileService.saveProfile(_profile);
      if (mounted) {
        if (result.success) {
          AutofillService.clearCache();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text('Profile saved'),
              ]),
              backgroundColor: Colors.green.shade600,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to save'), backgroundColor: Colors.red),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickDate() async {
    final parsed = _tryParseDate(_profile.basicInfo.dateOfBirth);
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? DateTime(2000),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: ColorScheme.light(
            primary: Colors.green.shade600,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _profile = _profile.copyWith(
          basicInfo: _profile.basicInfo.copyWith(
            dateOfBirth: DateFormat('dd/MM/yyyy').format(picked),
          ),
        );
      });
    }
  }

  DateTime? _tryParseDate(String? dob) {
    if (dob == null) return null;
    try {
      return DateFormat('dd/MM/yyyy').parse(dob);
    } catch (_) {
      try {
        return DateTime.parse(dob);
      } catch (_) {
        return null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 20,
        title: const Text(
          'My Profile',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.black87),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(40),
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: Colors.green.shade700,
            unselectedLabelColor: Colors.grey.shade400,
            labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
            indicatorColor: Colors.green.shade600,
            indicatorWeight: 2,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            tabs: _tabs.map((t) => Tab(text: t, height: 40)).toList(),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildPersonalTab(),
            _buildContactTab(),
            _buildAddressTab(),
            _buildEducationTab(),
            _buildDocumentsTab(),
          ],
        ),
      ),
      bottomNavigationBar: _buildSaveBar(),
    );
  }

  Widget _buildSaveBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -2)),
        ],
      ),
      child: SizedBox(
        height: 48,
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _saving ? null : _saveProfile,
          icon: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation(Colors.white)))
              : const Icon(Icons.save_rounded, size: 18),
          label: Text(_saving ? 'Saving…' : 'Save Profile',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade600,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.grey.shade200,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
        ),
      ),
    );
  }

  // ── Personal tab ─────────────────────────────────────────────────────────────

  Widget _buildPersonalTab() {
    return _tabScroll([
      _section('Name', Icons.person_outline_rounded),
      _row([
        _field('First Name', _profile.basicInfo.firstName,
            (v) => _updateBasic(firstName: v)),
        _field('Last Name', _profile.basicInfo.lastName,
            (v) => _updateBasic(lastName: v)),
      ]),
      _field("Father's Name", _profile.basicInfo.fatherName,
          (v) => _updateBasic(fatherName: v)),
      _field("Mother's Name", _profile.basicInfo.motherName,
          (v) => _updateBasic(motherName: v)),
      _section('Personal Details', Icons.badge_outlined),
      _dateTile('Date of Birth', _profile.basicInfo.dateOfBirth, _pickDate),
      _dropdown('Gender', _profile.basicInfo.gender,
          ['Male', 'Female', 'Transgender'],
          (v) => _updateBasic(gender: v)),
      _dropdown('Marital Status', _profile.basicInfo.maritalStatus,
          ['Single', 'Married', 'Divorced', 'Widowed'],
          (v) => _updateBasic(maritalStatus: v)),
      _field('Nationality', _profile.basicInfo.nationality ?? 'Indian',
          (v) => _updateBasic(nationality: v)),
      _section('Background', Icons.category_outlined),
      _dropdown('Category', _profile.basicInfo.category,
          ['General', 'OBC', 'SC', 'ST', 'EWS'],
          (v) => _updateBasic(category: v)),
      _dropdown('Religion', _profile.basicInfo.religion,
          ['Hindu', 'Muslim', 'Christian', 'Sikh', 'Buddhist', 'Jain', 'Other'],
          (v) => _updateBasic(religion: v)),
      _field('Domicile State', _profile.basicInfo.domicileState,
          (v) => _updateBasic(domicileState: v)),
      _section('Identification Marks', Icons.visibility_outlined),
      _identificationMarksField(),
    ]);
  }

  Widget _identificationMarksField() {
    final marks = _profile.basicInfo.identificationMarks;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Identification Marks',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                color: Colors.green.shade600,
                onPressed: () => _addIdentificationMark(),
                tooltip: 'Add mark',
              ),
            ],
          ),
          if (marks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'No identification marks added',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            )
          else
            ...marks.asMap().entries.map((entry) {
              final index = entry.key;
              final mark = entry.value;
              return Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        mark.isEmpty ? '(Empty)' : mark,
                        style: TextStyle(
                          fontSize: 13,
                          color: mark.isEmpty ? Colors.grey.shade400 : Colors.grey.shade800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      color: Colors.blue.shade600,
                      onPressed: () => _editIdentificationMark(index),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      color: Colors.red.shade600,
                      onPressed: () => _removeIdentificationMark(index),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Future<void> _addIdentificationMark() async {
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _IdentificationMarkDialog(),
    );
    if (result != null && result.isNotEmpty) {
      setState(() {
        final updated = List<String>.from(_profile.basicInfo.identificationMarks)..add(result);
        _profile = _profile.copyWith(
          basicInfo: _profile.basicInfo.copyWith(identificationMarks: updated),
        );
      });
    }
  }

  Future<void> _editIdentificationMark(int index) async {
    final current = _profile.basicInfo.identificationMarks[index];
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _IdentificationMarkDialog(initialValue: current),
    );
    if (result != null) {
      setState(() {
        final updated = List<String>.from(_profile.basicInfo.identificationMarks);
        if (result.isEmpty) {
          updated.removeAt(index);
        } else {
          updated[index] = result;
        }
        _profile = _profile.copyWith(
          basicInfo: _profile.basicInfo.copyWith(identificationMarks: updated),
        );
      });
    }
  }

  void _removeIdentificationMark(int index) {
    setState(() {
      final updated = List<String>.from(_profile.basicInfo.identificationMarks)..removeAt(index);
      _profile = _profile.copyWith(
        basicInfo: _profile.basicInfo.copyWith(identificationMarks: updated),
      );
    });
  }

  void _updateBasic({
    String? firstName, String? lastName, String? fatherName, String? motherName,
    String? dateOfBirth, String? gender, String? maritalStatus, String? nationality,
    String? category, String? religion, String? domicileState,
  }) {
    setState(() {
      _profile = _profile.copyWith(
        basicInfo: _profile.basicInfo.copyWith(
          firstName: firstName != null ? (firstName.isEmpty ? null : firstName) : _profile.basicInfo.firstName,
          lastName: lastName != null ? (lastName.isEmpty ? null : lastName) : _profile.basicInfo.lastName,
          fatherName: fatherName != null ? (fatherName.isEmpty ? null : fatherName) : _profile.basicInfo.fatherName,
          motherName: motherName != null ? (motherName.isEmpty ? null : motherName) : _profile.basicInfo.motherName,
          dateOfBirth: dateOfBirth ?? _profile.basicInfo.dateOfBirth,
          gender: gender ?? _profile.basicInfo.gender,
          maritalStatus: maritalStatus ?? _profile.basicInfo.maritalStatus,
          nationality: nationality != null ? (nationality.isEmpty ? null : nationality) : _profile.basicInfo.nationality,
          category: category ?? _profile.basicInfo.category,
          religion: religion ?? _profile.basicInfo.religion,
          domicileState: domicileState != null ? (domicileState.isEmpty ? null : domicileState) : _profile.basicInfo.domicileState,
        ),
      );
    });
  }

  // ── Contact tab ──────────────────────────────────────────────────────────────

  Widget _buildContactTab() {
    return _tabScroll([
      _section('Mobile', Icons.phone_outlined),
      _field('Primary Mobile', _profile.contactInfo.primaryMobile, (v) => setState(() {
        _profile = _profile.copyWith(
            contactInfo: _profile.contactInfo.copyWith(primaryMobile: v.isEmpty ? null : v));
      }), type: TextInputType.phone),
      _field('Alternate Mobile', _profile.contactInfo.alternateMobile, (v) => setState(() {
        _profile = _profile.copyWith(
            contactInfo: _profile.contactInfo.copyWith(alternateMobile: v.isEmpty ? null : v));
      }), type: TextInputType.phone),
      _section('Email', Icons.email_outlined),
      _field('Primary Email', _profile.contactInfo.primaryEmail, (v) => setState(() {
        _profile = _profile.copyWith(
            contactInfo: _profile.contactInfo.copyWith(primaryEmail: v.isEmpty ? null : v));
      }), type: TextInputType.emailAddress),
      _field('Alternate Email', _profile.contactInfo.alternateEmail, (v) => setState(() {
        _profile = _profile.copyWith(
            contactInfo: _profile.contactInfo.copyWith(alternateEmail: v.isEmpty ? null : v));
      }), type: TextInputType.emailAddress),
    ]);
  }

  // ── Address tab ──────────────────────────────────────────────────────────────

  Widget _buildAddressTab() {
    final p = _profile.address.permanent;
    return _tabScroll([
      _section('Permanent Address', Icons.home_outlined),
      _field('House / Flat No.', p.house, (v) => _setPerm(house: v.isEmpty ? null : v)),
      _field('Street / Colony', p.street, (v) => _setPerm(street: v.isEmpty ? null : v)),
      _row([
        _field('Village / City', p.villageOrCity, (v) => _setPerm(villageOrCity: v.isEmpty ? null : v)),
        _field('District', p.district, (v) => _setPerm(district: v.isEmpty ? null : v)),
      ]),
      _row([
        _field('State', p.state, (v) => _setPerm(state: v.isEmpty ? null : v)),
        _field('PIN Code', p.pinCode, (v) => _setPerm(pinCode: v.isEmpty ? null : v),
            type: TextInputType.number),
      ]),
      _field('Police Station', p.policeStation,
          (v) => _setPerm(policeStation: v.isEmpty ? null : v)),
      _field('Post Office', p.postOffice,
          (v) => _setPerm(postOffice: v.isEmpty ? null : v)),
      const SizedBox(height: 4),
      _sameAddressToggle(),
    ]);
  }

  void _setPerm({String? house, String? street, String? villageOrCity, String? district,
      String? state, String? pinCode, String? policeStation, String? postOffice}) {
    setState(() {
      _profile = _profile.copyWith(
        address: _profile.address.copyWith(
          permanent: _profile.address.permanent.copyWith(
            house: house,
            street: street,
            villageOrCity: villageOrCity,
            district: district,
            state: state,
            pinCode: pinCode,
            policeStation: policeStation,
            postOffice: postOffice,
          ),
        ),
      );
    });
  }

  Widget _sameAddressToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.sync_alt_rounded, color: Colors.green.shade600, size: 18),
          const SizedBox(width: 10),
          const Expanded(
            child: Text('Same as permanent address',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
          ),
          Switch(
            value: _profile.address.sameAsPermanent,
            activeColor: Colors.green.shade600,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: (v) => setState(() {
              _profile = _profile.copyWith(
                  address: _profile.address.copyWith(sameAsPermanent: v));
            }),
          ),
        ],
      ),
    );
  }

  // ── Education tab ─────────────────────────────────────────────────────────────

  Widget _buildEducationTab() {
    return _tabScroll([
      _section('10th Standard', Icons.school_outlined),
      _row([
        _field('Board', _profile.education.tenth.board, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  tenth: _profile.education.tenth.copyWith(board: v.isEmpty ? null : v)));
        })),
        _field('Roll No.', _profile.education.tenth.rollNumber, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  tenth: _profile.education.tenth.copyWith(rollNumber: v.isEmpty ? null : v)));
        })),
      ]),
      _row([
        _field('Passing Year', _profile.education.tenth.passingYear, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  tenth: _profile.education.tenth.copyWith(passingYear: v.isEmpty ? null : v)));
        }), type: TextInputType.number),
        _field('% / CGPA', _profile.education.tenth.percentageOrCGPA, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  tenth: _profile.education.tenth.copyWith(percentageOrCGPA: v.isEmpty ? null : v)));
        }), type: TextInputType.number),
      ]),
      _section('12th Standard', Icons.school_rounded),
      _row([
        _field('Board', _profile.education.twelfth.board, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  twelfth: _profile.education.twelfth.copyWith(board: v.isEmpty ? null : v)));
        })),
        _field('Stream', _profile.education.twelfth.stream, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  twelfth: _profile.education.twelfth.copyWith(stream: v.isEmpty ? null : v)));
        })),
      ]),
      _row([
        _field('Passing Year', _profile.education.twelfth.passingYear, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  twelfth: _profile.education.twelfth.copyWith(passingYear: v.isEmpty ? null : v)));
        }), type: TextInputType.number),
        _field('% / CGPA', _profile.education.twelfth.percentageOrCGPA, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  twelfth: _profile.education.twelfth.copyWith(percentageOrCGPA: v.isEmpty ? null : v)));
        }), type: TextInputType.number),
      ]),
      _section('Graduation', Icons.workspace_premium_outlined),
      _row([
        _field('University', _profile.education.graduation.university, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  graduation: _profile.education.graduation.copyWith(university: v.isEmpty ? null : v)));
        })),
        _field('Degree', _profile.education.graduation.degree, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  graduation: _profile.education.graduation.copyWith(degree: v.isEmpty ? null : v)));
        })),
      ]),
      _row([
        _field('Stream', _profile.education.graduation.stream, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  graduation: _profile.education.graduation.copyWith(stream: v.isEmpty ? null : v)));
        })),
        _field('Passing Year', _profile.education.graduation.passingYear, (v) => setState(() {
          _profile = _profile.copyWith(
              education: _profile.education.copyWith(
                  graduation: _profile.education.graduation.copyWith(passingYear: v.isEmpty ? null : v)));
        }), type: TextInputType.number),
      ]),
      _field('% / CGPA', _profile.education.graduation.percentageOrCGPA, (v) => setState(() {
        _profile = _profile.copyWith(
            education: _profile.education.copyWith(
                graduation: _profile.education.graduation.copyWith(percentageOrCGPA: v.isEmpty ? null : v)));
      }), type: TextInputType.number),
    ]);
  }

  // ── Documents tab ─────────────────────────────────────────────────────────────

  Widget _buildDocumentsTab() {
    return _tabScroll([
      _section('Identity Numbers', Icons.fingerprint_rounded),
      _field('Aadhaar Number', _profile.identityDocuments.aadhaarNumber, (v) => setState(() {
        _profile = _profile.copyWith(
            identityDocuments: _profile.identityDocuments.copyWith(aadhaarNumber: v.isEmpty ? null : v));
      }), type: TextInputType.number, maxLen: 12),
      _field('PAN Number', _profile.identityDocuments.panNumber, (v) => setState(() {
        _profile = _profile.copyWith(
            identityDocuments: _profile.identityDocuments.copyWith(panNumber: v.isEmpty ? null : v));
      })),
      _field('Voter ID', _profile.identityDocuments.voterIdNumber, (v) => setState(() {
        _profile = _profile.copyWith(
            identityDocuments: _profile.identityDocuments.copyWith(voterIdNumber: v.isEmpty ? null : v));
      })),
      _field('Passport Number', _profile.identityDocuments.passportNumber, (v) => setState(() {
        _profile = _profile.copyWith(
            identityDocuments: _profile.identityDocuments.copyWith(passportNumber: v.isEmpty ? null : v));
      })),
      const SizedBox(height: 16),
      _section('Uploaded Documents', Icons.insert_drive_file_rounded),
      _documentTile(
        title: 'Aadhaar Front (PDF)',
        info: _profile.uploadedFiles.aadhaarFront,
      ),
      _documentTile(
        title: 'Aadhaar Back (PDF)',
        info: _profile.uploadedFiles.aadhaarBack,
      ),
      _documentTile(
        title: 'PAN Card (PDF)',
        info: _profile.uploadedFiles.pan,
      ),
      _documentTile(
        title: '10th Marksheet (PDF)',
        info: _profile.uploadedFiles.tenth,
      ),
      _documentTile(
        title: '12th Marksheet (PDF)',
        info: _profile.uploadedFiles.twelfth,
      ),
      _documentTile(
        title: 'Graduation Certificate (PDF)',
        info: _profile.uploadedFiles.graduation,
      ),
      _documentTile(
        title: 'Passport Photo (JPEG)',
        info: _profile.uploadedFiles.photo,
      ),
      _documentTile(
        title: 'English Signature (JPEG)',
        info: _profile.uploadedFiles.englishSignature,
      ),
      _documentTile(
        title: 'Hindi Signature (JPEG)',
        info: _profile.uploadedFiles.hindiSignature,
      ),
    ]);
  }

  // ─── Shared layout helpers ────────────────────────────────────────────────────

  Widget _tabScroll(List<Widget> children) {
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, MediaQuery.of(context).padding.bottom + 80),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => children[i],
    );
  }

  Widget _section(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.green.shade600),
          const SizedBox(width: 6),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade400,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(List<Widget> children) {
    return Row(
      children: children
          .expand((w) => [Expanded(child: w), const SizedBox(width: 10)])
          .toList()
        ..removeLast(),
    );
  }

  Widget _field(String label, String? value, ValueChanged<String> onChanged,
      {TextInputType? type, int? maxLen}) {
    return TextFormField(
      initialValue: value ?? '',
      decoration: _dec(label),
      keyboardType: type,
      maxLength: maxLen,
      buildCounter: maxLen != null
          ? (_, {required currentLength, required isFocused, maxLength}) => Text(
                '$currentLength/$maxLength',
                style: TextStyle(fontSize: 10, color: Colors.grey.shade400))
          : null,
      style: const TextStyle(fontSize: 14),
      onChanged: onChanged,
    );
  }

  Widget _dateTile(String label, String? value, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: _dec(label)
            .copyWith(suffixIcon: const Icon(Icons.calendar_today_rounded, size: 16)),
        child: Text(
          value ?? 'Select date',
          style: TextStyle(
              fontSize: 14,
              color: value != null ? Colors.black87 : Colors.grey.shade400),
        ),
      ),
    );
  }

  Widget _dropdown(String label, String? value, List<String> items,
      ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: items.contains(value) ? value : null,
      decoration: _dec(label),
      style: const TextStyle(fontSize: 14, color: Colors.black87),
      items: items.map((i) => DropdownMenuItem(value: i, child: Text(i))).toList(),
      onChanged: onChanged,
    );
  }

  InputDecoration _dec(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade200)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.grey.shade200)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.green.shade500, width: 1.5)),
      labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13.5),
    );
  }

  Widget _documentTile({required String title, UploadedFileInfo? info}) {
    final hasFile = info != null && (info.url != null || info.path != null);
    final fileName = info?.originalName ??
        (info?.path != null ? info!.path!.split('/').last : null);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Icon(
            hasFile ? Icons.check_circle_rounded : Icons.cloud_upload_outlined,
            color: hasFile ? Colors.green.shade600 : Colors.grey.shade400,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  hasFile
                      ? (fileName ?? 'Uploaded')
                      : 'Not uploaded yet',
                  style: TextStyle(
                    fontSize: 12,
                    color: hasFile ? Colors.green.shade700 : Colors.grey.shade500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (hasFile)
            TextButton(
              onPressed: () {
                _showDocumentPreview(title: title, info: info);
              },
              child: const Text('View', style: TextStyle(fontSize: 12)),
            )
          else
            OutlinedButton(
              onPressed: () {
                // Navigate to document upload screen so user can upload/update
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const DocumentUploadScreen(),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                side: BorderSide(color: Colors.green.shade600),
              ),
              child: Text(
                hasFile ? 'Update' : 'Upload',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  void _showDocumentPreview({required String title, required UploadedFileInfo info}) {
    final raw = info.url ?? info.path;
    if (raw == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No preview available for this file')),
      );
      return;
    }

    // Ensure we have a fully-qualified URL using the same host as the API config
    final url = raw.startsWith('http')
        ? raw
        : '${ApiConfig.baseUrl}${raw.startsWith('/') ? raw : '/$raw'}';

    final lowerUrl = url.toLowerCase();
    final isPdf = lowerUrl.endsWith('.pdf') || (info.mimeType == 'application/pdf');

    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: SizedBox(
            width: MediaQuery.of(ctx).size.width * 0.9,
            height: MediaQuery.of(ctx).size.height * 0.7,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: isPdf
                      ? _PdfPreview(url: url)
                      : InteractiveViewer(
                          minScale: 0.8,
                          maxScale: 4,
                          child: Center(
                            child: Image.network(
                              url,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text('Could not load image preview'),
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Lightweight PDF preview using an in-dialog WebView with Google Docs viewer.
  /// This avoids needing a native PDF viewer and works for remote URLs.
  Widget _PdfPreview({required String url}) {
    final viewerUrl =
        'https://docs.google.com/gview?embedded=1&url=${Uri.encodeComponent(url)}';
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(viewerUrl));

    return WebViewWidget(controller: controller);
  }
}

// ─── Identification Mark Dialog ────────────────────────────────────────────────

class _IdentificationMarkDialog extends StatefulWidget {
  final String? initialValue;
  const _IdentificationMarkDialog({this.initialValue});

  @override
  State<_IdentificationMarkDialog> createState() => _IdentificationMarkDialogState();
}

class _IdentificationMarkDialogState extends State<_IdentificationMarkDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.initialValue == null ? 'Add Identification Mark' : 'Edit Identification Mark'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Mark Description',
          hintText: 'e.g., Mole on left cheek, Scar on right hand',
          border: OutlineInputBorder(),
        ),
        maxLines: 2,
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _save() {
    Navigator.of(context).pop(_controller.text.trim());
  }
}
