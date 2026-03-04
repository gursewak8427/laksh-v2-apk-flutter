import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/document_upload_service.dart';

// ─── Document metadata ────────────────────────────────────────────────────────

class _DocItem {
  final String fieldName;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final bool isRequired;
  final List<String> allowedExtensions;
  final String category;

  const _DocItem({
    required this.fieldName,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    this.isRequired = false,
    this.allowedExtensions = const ['jpg', 'jpeg', 'png', 'pdf'],
    required this.category,
  });
}

const _docItems = [
  // Identity — must be PDF
  _DocItem(
    fieldName: 'aadhaarFront',
    title: 'Aadhaar Card (Front)',
    subtitle: 'Front side of your Aadhaar card (PDF)',
    icon: Icons.credit_card_rounded,
    iconColor: Color(0xFF1565C0),
    isRequired: true,
    allowedExtensions: ['pdf'],
    category: 'Identity Documents',
  ),
  _DocItem(
    fieldName: 'aadhaarBack',
    title: 'Aadhaar Card (Back)',
    subtitle: 'Back side of your Aadhaar card (PDF)',
    icon: Icons.credit_card_outlined,
    iconColor: Color(0xFF1976D2),
    allowedExtensions: ['pdf'],
    category: 'Identity Documents',
  ),
  _DocItem(
    fieldName: 'pan',
    title: 'PAN Card',
    subtitle: 'For tax & identity verification in forms (PDF)',
    icon: Icons.assignment_ind_rounded,
    iconColor: Color(0xFF2E7D32),
    allowedExtensions: ['pdf'],
    category: 'Identity Documents',
  ),
  // Education — must be PDF
  _DocItem(
    fieldName: 'tenth',
    title: '10th Marksheet',
    subtitle: 'Board, year, percentage / CGPA (PDF)',
    icon: Icons.school_rounded,
    iconColor: Color(0xFF6A1B9A),
    allowedExtensions: ['pdf'],
    category: 'Education Documents',
  ),
  _DocItem(
    fieldName: 'twelfth',
    title: '12th Marksheet',
    subtitle: 'Board, stream, year, percentage / CGPA (PDF)',
    icon: Icons.school_outlined,
    iconColor: Color(0xFF7B1FA2),
    allowedExtensions: ['pdf'],
    category: 'Education Documents',
  ),
  _DocItem(
    fieldName: 'graduation',
    title: 'Graduation Certificate',
    subtitle: 'University, degree, year, percentage (PDF)',
    icon: Icons.workspace_premium_rounded,
    iconColor: Color(0xFF880E4F),
    allowedExtensions: ['pdf'],
    category: 'Education Documents',
  ),
  // Assets — must be JPEG
  _DocItem(
    fieldName: 'photo',
    title: 'Passport Size Photo',
    subtitle: 'JPEG photo, passport style',
    icon: Icons.portrait_rounded,
    iconColor: Color(0xFFE65100),
    isRequired: false,
    allowedExtensions: ['jpg', 'jpeg'],
    category: 'Photo & Signature',
  ),
  _DocItem(
    fieldName: 'englishSignature',
    title: 'English Signature',
    subtitle: 'Scanned or photographed signature in English (JPEG)',
    icon: Icons.draw_rounded,
    iconColor: Color(0xFFBF360C),
    allowedExtensions: ['jpg', 'jpeg'],
    category: 'Photo & Signature',
  ),
  _DocItem(
    fieldName: 'hindiSignature',
    title: 'Hindi Signature',
    subtitle: 'Scanned or photographed signature in Hindi (JPEG)',
    icon: Icons.edit_rounded,
    iconColor: Color(0xFFB71C1C),
    allowedExtensions: ['jpg', 'jpeg'],
    category: 'Photo & Signature',
  ),
];

// ─── Screen ───────────────────────────────────────────────────────────────────

class DocumentUploadScreen extends StatefulWidget {
  final VoidCallback? onUploadComplete;

  const DocumentUploadScreen({super.key, this.onUploadComplete});

  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, PlatformFile> _selectedFiles = {};
  bool _isUploading = false;
  double _uploadProgress = 0;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _pickFile(_DocItem item) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: item.allowedExtensions,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        setState(() => _selectedFiles[item.fieldName] = result.files.first);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking file: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _removeFile(String fieldName) {
    setState(() => _selectedFiles.remove(fieldName));
  }

  Future<void> _uploadAll() async {
    if (_selectedFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one document'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });

    try {
      // Build DocumentFile list
      final docFiles = <DocumentFile>[];
      for (final entry in _selectedFiles.entries) {
        final pFile = entry.value;
        Uint8List? bytes = pFile.bytes;

        // Fallback: read from path if bytes not available
        if (bytes == null && pFile.path != null) {
          bytes = await DocumentUploadService.readFileBytes(pFile.path!);
        }

        if (bytes == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Could not read file: ${pFile.name}'),
                backgroundColor: Colors.red,
              ),
            );
          }
          continue;
        }

        docFiles.add(DocumentFile(
          fieldName: entry.key,
          fileName: pFile.name,
          bytes: bytes,
          mimeType: DocumentUploadService.getMimeType(pFile.name),
        ));
      }

      if (docFiles.isEmpty) {
        setState(() => _isUploading = false);
        return;
      }

      final result = await DocumentUploadService.uploadDocuments(
        docFiles,
        (progress) => setState(() => _uploadProgress = progress),
      );

      if (mounted) {
        if (result.success) {
          widget.onUploadComplete?.call();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result.message), backgroundColor: Colors.red),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  int get _selectedCount => _selectedFiles.length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isUploading) return _buildUploadingScreen(theme);

    // Group docs by category
    final categories = <String, List<_DocItem>>{};
    for (final doc in _docItems) {
      categories.putIfAbsent(doc.category, () => []).add(doc);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: CustomScrollView(
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1B5E20), Color(0xFF388E3C)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                const Text(
                  'Upload Documents',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Upload your documents once — reuse across all government forms.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildStatChip('${_selectedCount} selected', Icons.attach_file),
                  ],
                ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Document categories ──────────────────────────────────────────
          for (final entry in categories.entries) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
                child: Text(
                  entry.key,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey.shade500,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildDocCard(entry.value[i]),
                  ),
                  childCount: entry.value.length,
                ),
              ),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildStatChip(String label, IconData icon, {Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color ?? Colors.white, size: 13),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(color: color ?? Colors.white, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildDocCard(_DocItem item) {
    final isSelected = _selectedFiles.containsKey(item.fieldName);
    final selectedFile = _selectedFiles[item.fieldName];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? Colors.green.shade400 : Colors.grey.shade200,
          width: isSelected ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? Colors.green.withOpacity(0.08)
                : Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _pickFile(item),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Icon box
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: item.iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: item.iconColor, size: 24),
                ),
                const SizedBox(width: 14),

                // Text
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (item.isRequired) ...[
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade50,
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: Colors.green.shade200),
                                              ),
                                              child: Text(
                                                'Required',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.green.shade700,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      if (isSelected && selectedFile != null)
                        Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green.shade500, size: 14),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                selectedFile.name,
                                style: TextStyle(
                                  color: Colors.green.shade600,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          item.subtitle,
                          style: TextStyle(color: Colors.grey.shade500, fontSize: 12.5),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Action button
                if (isSelected)
                  GestureDetector(
                    onTap: () => _removeFile(item.fieldName),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.close, color: Colors.red.shade400, size: 16),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.add, color: Colors.grey.shade500, size: 16),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final hasFiles = _selectedFiles.isNotEmpty;
    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).padding.bottom + 16,
        top: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, -3)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: hasFiles ? _uploadAll : null,
              icon: const Icon(Icons.cloud_upload_rounded),
              label: Text(
                hasFiles
                    ? 'Upload $_selectedCount Document${_selectedCount != 1 ? 's' : ''}'
                    : 'Select Documents to Upload',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade200,
                disabledForegroundColor: Colors.grey.shade400,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadingScreen(ThemeData theme) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated icon
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _uploadProgress < 1.0
                        ? Icons.cloud_upload_rounded
                        : Icons.check_circle_rounded,
                    color: Colors.green.shade600,
                    size: 48,
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Text(
                _uploadProgress < 1.0 ? 'Uploading Documents...' : 'Upload Complete!',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _uploadProgress < 1.0
                    ? 'Please wait while we securely upload your files'
                    : 'All documents saved. Fill in your details next.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              ),
              const SizedBox(height: 36),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: _uploadProgress,
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor: AlwaysStoppedAnimation(Colors.green.shade500),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${(_uploadProgress * 100).toInt()}%',
                style: TextStyle(
                  color: Colors.green.shade600,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
