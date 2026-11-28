import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../utils/app_haptics.dart';

class FacultyUploadNotesScreen extends StatefulWidget {
  final bool isTab;

  const FacultyUploadNotesScreen({super.key, this.isTab = false});

  @override
  State<FacultyUploadNotesScreen> createState() => _FacultyUploadNotesScreenState();
}

class _FacultyUploadNotesScreenState extends State<FacultyUploadNotesScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedSubject;
  String _visibility = 'All Students';
  PlatformFile? _pickedFile;
  bool _isUploading = false;

  final List<String> _visibilityOptions = const [
    'All Students',
    'BCA 2nd Sem - Section A',
    'BCA 2nd Sem - Section B',
    'Only Enrolled Students',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    AppHaptics.light(context);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'ppt', 'pptx', 'png', 'jpg'],
      );
      if (result != null && result.files.isNotEmpty) {
        if (!mounted) return;
        setState(() => _pickedFile = result.files.first);
        AppHaptics.selection(context);
      }
    } catch (e) {
      debugPrint('File picker error: $e');
    }
  }

  Future<void> _handleUpload() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _showToast('Please enter a note title', isError: true);
      return;
    }
    if (_selectedSubject == null) {
      _showToast('Please select a subject', isError: true);
      return;
    }

    AppHaptics.medium(context);
    setState(() => _isUploading = true);

    // Simulate upload
    await Future.delayed(const Duration(milliseconds: 1400));
    if (!mounted) return;

    setState(() {
      _isUploading = false;
      _titleController.clear();
      _descriptionController.clear();
      _pickedFile = null;
      _selectedSubject = null;
    });

    AppHaptics.heavy(context);
    _showToast('Study material uploaded successfully!');
  }

  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        backgroundColor: isError ? const Color(0xFFEF4444) : const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: widget.isTab
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                color: const Color(0xFF0F1E4A),
                onPressed: () => Navigator.pop(context),
              ),
        title: Text(
          'Upload Notes',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF0F1E4A),
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Upload Dropzone Card matching image
              _buildUploadBox(),

              const SizedBox(height: 24),

              // Title Field
              _buildLabel('Title'),
              const SizedBox(height: 6),
              _buildTextField(
                controller: _titleController,
                hintText: 'Enter note title',
                prefixIcon: Icons.title_rounded,
              ),

              const SizedBox(height: 18),

              // Subject Dropdown
              _buildLabel('Subject'),
              const SizedBox(height: 6),
              _buildSubjectDropdown(),

              const SizedBox(height: 18),

              // Description (Optional)
              _buildLabel('Description (Optional)'),
              const SizedBox(height: 6),
              _buildTextField(
                controller: _descriptionController,
                hintText: 'Add a short description...',
                maxLines: 3,
              ),

              const SizedBox(height: 18),

              // Make it visible to
              _buildLabel('Make it visible to'),
              const SizedBox(height: 6),
              _buildVisibilityDropdown(),

              const SizedBox(height: 32),

              // Upload Button
              Container(
                width: double.infinity,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(27),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isUploading ? null : _handleUpload,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(27),
                    ),
                  ),
                  child: _isUploading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Upload',
                          style: GoogleFonts.outfit(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUploadBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _pickedFile != null
              ? const Color(0xFF2563EB)
              : const Color(0xFFCBD5E1),
          width: 1.5,
          strokeAlign: BorderSide.strokeAlignCenter,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x06000000),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFEFF6FF),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2563EB).withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.cloud_upload_rounded,
                color: Color(0xFF2563EB),
                size: 32,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Upload Study Material',
            style: GoogleFonts.outfit(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0F1E4A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'PDF, Docs, Images (Max 50MB)',
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 18),

          if (_pickedFile != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.insert_drive_file_rounded,
                    size: 18,
                    color: Color(0xFF2563EB),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(
                      _pickedFile!.name,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1E40AF),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => setState(() => _pickedFile = null),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // "Choose File" Button
          Container(
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              color: const Color(0xFF2563EB),
            ),
            child: ElevatedButton(
              onPressed: _pickFile,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                padding: const EdgeInsets.symmetric(horizontal: 22),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
              child: Text(
                _pickedFile != null ? 'Change File' : 'Choose File',
                style: GoogleFonts.outfit(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: const Color(0xFF0F1E4A),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    IconData? prefixIcon,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x04000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        style: GoogleFonts.outfit(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: const Color(0xFF0F1E4A),
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: GoogleFonts.outfit(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: const Color(0xFF94A3B8),
          ),
          prefixIcon: prefixIcon != null
              ? Icon(prefixIcon, size: 20, color: const Color(0xFF64748B))
              : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildSubjectDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x04000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedSubject,
          hint: Text(
            'Select subject',
            style: GoogleFonts.outfit(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: const Color(0xFF94A3B8),
            ),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
          style: GoogleFonts.outfit(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0F1E4A),
          ),
          items: const [
            DropdownMenuItem(value: 'Data Structures using C', child: Text('Data Structures using C')),
            DropdownMenuItem(value: 'Web Designing', child: Text('Web Designing')),
            DropdownMenuItem(value: 'Python Programming', child: Text('Python Programming')),
            DropdownMenuItem(value: 'Operating System', child: Text('Operating System')),
            DropdownMenuItem(value: 'AI & Machine Learning', child: Text('AI & Machine Learning')),
            DropdownMenuItem(value: 'Computer Networks', child: Text('Computer Networks')),
          ],
          onChanged: (val) {
            setState(() => _selectedSubject = val);
          },
        ),
      ),
    );
  }

  Widget _buildVisibilityDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0x04000000),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _visibility,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF64748B)),
          style: GoogleFonts.outfit(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF0F1E4A),
          ),
          items: _visibilityOptions.map((opt) {
            return DropdownMenuItem(
              value: opt,
              child: Text(opt),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null) setState(() => _visibility = val);
          },
        ),
      ),
    );
  }
}
