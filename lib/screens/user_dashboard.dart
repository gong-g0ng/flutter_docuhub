import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import '../providers/auth_provider.dart';
import '../providers/requirements_provider.dart';
import '../models/requirement.dart';
import '../screens/login_screen.dart';

class UserDashboard extends StatefulWidget {
  @override
  _UserDashboardState createState() => _UserDashboardState();
}

class _UserDashboardState extends State<UserDashboard> {
  final ImagePicker _picker = ImagePicker();

  // Track uploaded files for preview
  Map<String, List<File>> _pendingUploads = {};
  Map<String, List<String>> _uploadedDataUrls = {};

  // Available documents for request
  final List<String> _availableDocuments = [
    'Senior High School diploma / certificate of graduation',
    'Grades (GWA requirement varies per school)',
    'Transcript of Records (if transferee)',
    'Honorable Dismissal (if transferee)',
    'ALS certification & Exam Result (if ALS passer)',
    'Birth certificate (PSA)',
    'Form 138 / Report Card (Senior High School Card)',
    'Certificate of Good Moral Character',
    '2×2 or 1×1 ID pictures (varies: 2–6 pcs)',
    'Copy of valid ID',
    'Application form (from the school)',
    'Course Syllabus',
    'Enrollment Form',
    'Scholarship Application Form',
    'Medical Certificate',
    'Parent\'s Consent Form',
  ];

  @override
  void initState() {
    super.initState();
    // Use addPostFrameCallback to ensure context is available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeData();
    });
  }

  @override
  void dispose() {
    // Clear any requirements when dashboard is disposed
    final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);
    reqProvider.clearRequirements();
    super.dispose();
  }

  Future<void> _initializeData() async {
    await _loadRequirements();
    _checkForNotifications();
  }

  Future<void> _loadRequirements() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);

      if (auth.currentUser != null && mounted) { // ADDED mounted check
        reqProvider.loadRequirements(auth.currentUser!.id); // REMOVED await
      }
    } catch (e) {
      print('Error loading requirements: $e');
      if (mounted) { // ADDED mounted check
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading requirements: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // NEW: Check for notifications and due date reminders
  void _checkForNotifications() {
    final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);
    final requirements = reqProvider.requirements;

    for (final req in requirements) {
      // Show completion notification
      if (req.status == 'complete' && !req.notificationShown) {
        _showCompletionNotification(req);
      }

      // Show due date notification if due soon
      if (req.isDueSoon && !req.notificationShown) {
        _showDueDateNotification(req);
      }
    }
  }

  // NEW: Show completion notification
  void _showCompletionNotification(Requirement req) {
    if (!mounted) return; // ADDED mounted check

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.celebration, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text('🎉 "${req.name}" has been approved!'),
            ),
          ],
        ),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 5),
      ),
    );

    // Mark notification as shown
    final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);
    reqProvider.markNotificationShown(req.id);
  }

  // NEW: Show due date notification
  void _showDueDateNotification(Requirement req) {
    if (!mounted) return; // ADDED mounted check

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.warning, color: Colors.white),
            SizedBox(width: 8),
            Expanded(
              child: Text('⏰ "${req.name}" is due in ${req.daysLeft} days!'),
            ),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: Duration(seconds: 5),
      ),
    );

    // Mark notification as shown
    final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);
    reqProvider.markNotificationShown(req.id);
  }

  // FIXED LOGOUT METHOD
  Future<void> _logout() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      await auth.signOut();

      if (mounted) { // ADDED mounted check
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => LoginScreen()),
              (route) => false,
        );
      }
    } catch (e) {
      if (mounted) { // ADDED mounted check
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Logout failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // NEW: Delete requirement (only for student-requested)
  Future<void> _deleteRequirement(String requirementId, String requirementName) async {
    final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24), // Flexible padding
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.85, // Responsive max width
            maxHeight: MediaQuery.of(context).size.height * 0.4, // Prevent too tall
          ),
          child: SingleChildScrollView( // Allow scrolling if content is too long
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min, // Take only needed space
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red, size: 24),
                      SizedBox(width: 8),
                      Flexible( // Flexible text to prevent overflow
                        child: Text(
                          'Delete Requirement',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16),

                  // Content
                  Text(
                    'Are you sure you want to delete:',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Text(
                      '"$requirementName"',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.red[700],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'This action cannot be undone.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  SizedBox(height: 24),

                  // Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible( // Flexible buttons for small screens
                        child: TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          child: Text('Cancel'),
                        ),
                      ),
                      SizedBox(width: 8),
                      Flexible(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onPressed: () async {
                            Navigator.pop(context);
                            try {
                              await reqProvider.deleteRequirement(requirementId);
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('"$requirementName" deleted successfully!'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error deleting requirement: $e'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            }
                          },
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.delete, size: 18),
                              SizedBox(width: 4),
                              Text('Delete'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // NEW: Document Request Feature with Due Date
  void _showRequestDocumentDialog() {
    final TextEditingController customController = TextEditingController();
    final TextEditingController noteController = TextEditingController();
    final Set<String> selectedDocuments = <String>{};
    DateTime? selectedDueDate;
    String? priorityLevel = 'normal';
    String selectedType = 'other'; // Default type

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          return Dialog(
            insetPadding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.9,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.request_quote, color: Colors.purple),
                        const SizedBox(width: 8),
                        const Text(
                          'Request Documents',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Content
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Requirement Type
                          const Text(
                            'Requirement Type:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: selectedType,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: 'Select requirement type',
                            ),
                            items: const [
                              DropdownMenuItem(value: 'transfer', child: Text('Transfer Documents')),
                              DropdownMenuItem(value: 'scholarship', child: Text('Scholarship Requirements')),
                              DropdownMenuItem(value: 'graduation', child: Text('Graduation Requirements')),
                              DropdownMenuItem(value: 'other', child: Text('Other Documents')),
                            ],
                            onChanged: (value) => setState(() => selectedType = value!),
                          ),
                          const SizedBox(height: 16),

                          // Priority Selection
                          const Text(
                            'Priority Level:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: priorityLevel,
                            items: [
                              DropdownMenuItem(
                                value: 'low',
                                child: Row(
                                  children: [
                                    Icon(Icons.arrow_downward, color: Colors.green, size: 16),
                                    SizedBox(width: 8),
                                    Text('Low Priority'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'normal',
                                child: Row(
                                  children: [
                                    Icon(Icons.remove, color: Colors.orange, size: 16),
                                    SizedBox(width: 8),
                                    Text('Normal Priority'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'urgent',
                                child: Row(
                                  children: [
                                    Icon(Icons.arrow_upward, color: Colors.red, size: 16),
                                    SizedBox(width: 8),
                                    Text('Urgent Priority'),
                                  ],
                                ),
                              ),
                            ],
                            onChanged: (value) => setState(() => priorityLevel = value),
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: 'Select priority',
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Custom Requirement Input
                          const Text(
                            'Or enter custom requirement:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: customController,
                            decoration: const InputDecoration(
                              labelText: 'Custom Requirement Name',
                              border: OutlineInputBorder(),
                              hintText: 'Enter a custom requirement name...',
                            ),
                            maxLines: 2,
                            onChanged: (value) {
                              // Clear selected documents when typing custom text
                              if (value.isNotEmpty) {
                                setState(() {
                                  selectedDocuments.clear();
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 16),

                          // Due Date Section
                          const Text(
                            'When do you need this by?',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Let us know your deadline so we can prioritize your request',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: () async {
                              final DateTime? picked = await showDatePicker(
                                context: context,
                                initialDate: DateTime.now().add(const Duration(days: 7)),
                                firstDate: DateTime.now(),
                                lastDate: DateTime(DateTime.now().year + 1),
                              );
                              if (picked != null) {
                                setState(() {
                                  selectedDueDate = picked;
                                });
                              }
                            },
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                                color: selectedDueDate == null ? null : Colors.blue[50],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    color: selectedDueDate == null ? Colors.grey : Colors.blue,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      selectedDueDate == null
                                          ? 'Select when you need these documents'
                                          : 'I need these by: ${_formatDate(selectedDueDate!)}',
                                      style: TextStyle(
                                        color: selectedDueDate == null ? Colors.grey : Colors.blue[700],
                                        fontWeight: selectedDueDate == null ? FontWeight.normal : FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (selectedDueDate != null)
                                    IconButton(
                                      icon: const Icon(Icons.clear, size: 18),
                                      onPressed: () {
                                        setState(() {
                                          selectedDueDate = null;
                                        });
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // Documents Selection (only show if no custom requirement)
                          if (customController.text.isEmpty) ...[
                            const Text(
                              'Select from common documents:',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'You can select multiple documents',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                            const SizedBox(height: 12),

                            // Documents List
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey[300]!),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Scrollbar(
                                child: ListView.builder(
                                  itemCount: _availableDocuments.length,
                                  itemBuilder: (context, index) {
                                    final document = _availableDocuments[index];
                                    return Card(
                                      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      elevation: 1,
                                      child: CheckboxListTile(
                                        title: Text(
                                          document,
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                        value: selectedDocuments.contains(document),
                                        onChanged: (bool? value) {
                                          setState(() {
                                            if (value == true) {
                                              selectedDocuments.add(document);
                                              customController.clear(); // Clear custom when selecting predefined
                                            } else {
                                              selectedDocuments.remove(document);
                                            }
                                          });
                                        },
                                        controlAffinity: ListTileControlAffinity.leading,
                                        dense: true,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Additional Notes
                          const Text(
                            'Additional Notes (Optional):',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: noteController,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              hintText: 'Add any specific instructions or reasons for your request...',
                              alignLabelWithHint: true,
                            ),
                            maxLines: 3,
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Selected Documents Preview
                  // Selected Documents Preview - UNIVERSAL: One layout for all screens
                  if (selectedDocuments.isNotEmpty) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header with Wrap (automatically adapts)
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Documents to request:',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Chip(
                                label: Text(
                                  '${selectedDocuments.length} selected',
                                  style: const TextStyle(fontSize: 10),
                                ),
                                backgroundColor: Colors.purple[100],
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              if (selectedDueDate != null)
                                Chip(
                                  label: Text(
                                    'Due: ${_formatDate(selectedDueDate!)}',
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                  backgroundColor: Colors.blue[100],
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              if (priorityLevel != 'normal')
                                Chip(
                                  label: Text(
                                    priorityLevel == 'urgent' ? 'URGENT' : 'LOW',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: priorityLevel == 'urgent' ? Colors.red : Colors.green,
                                    ),
                                  ),
                                  backgroundColor: priorityLevel == 'urgent'
                                      ? Colors.red[50]
                                      : Colors.green[50],
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          // Documents list
                          Text(
                            'Selected documents:',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 40,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: selectedDocuments.length,
                              itemBuilder: (context, index) {
                                final doc = selectedDocuments.elementAt(index);
                                return Container(
                                  margin: const EdgeInsets.only(right: 8),
                                  child: Chip(
                                    label: ConstrainedBox(
                                      constraints: BoxConstraints(maxWidth: 120),
                                      child: Text(
                                        doc.length > 15 ? '${doc.substring(0, 15)}...' : doc,
                                        style: const TextStyle(fontSize: 10),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    backgroundColor: Colors.purple[50],
                                    deleteIcon: const Icon(Icons.close, size: 14),
                                    onDeleted: () {
                                      setState(() {
                                        selectedDocuments.remove(doc);
                                      });
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ],

                  // Actions
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.purple,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            if (customController.text.trim().isEmpty && selectedDocuments.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter a requirement or select documents'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            if (selectedDueDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please specify when you need these documents'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                              return;
                            }

                            _submitDocumentRequests(
                              selectedDocuments.toList(),
                              customController.text.trim(),
                              selectedDueDate!,
                              priorityLevel!,
                              selectedType,
                              noteController.text.trim(),
                            );
                            Navigator.pop(context);
                          },
                          child: const Text('Send Request'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // NEW: Submit document requests
  void _submitDocumentRequests(
      List<String> documents,
      String customDocument,
      DateTime dueDate,
      String priority,
      String type,
      String note,
      ) async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);

      if (auth.currentUser == null) return;

      final userId = auth.currentUser!.id;

      if (documents.isNotEmpty) {
        // Create multiple requirements for selected documents
        for (final documentName in documents) {
          await reqProvider.createStudentRequirementWithDueDate(
            documentName,
            type,
            dueDate,
            priority,
            note.isNotEmpty ? note : null,
          );
        }
      } else if (customDocument.isNotEmpty) {
        // Create single custom requirement
        await reqProvider.createStudentRequirementWithDueDate(
          customDocument,
          type,
          dueDate,
          priority,
          note.isNotEmpty ? note : null,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                documents.isNotEmpty
                    ? '${documents.length} document request${documents.length > 1 ? 's' : ''} sent successfully!'
                    : 'Custom requirement request sent successfully!'
            ),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Reload requirements to show the new requests
      await _loadRequirements();

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send requests: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Rest of your existing methods remain the same...
  Future<void> _uploadAttachment(String requirementId, {bool fromCamera = false}) async {
    try {
      if (fromCamera) {
        PermissionStatus cameraStatus = await Permission.camera.status;
        if (cameraStatus.isDenied) {
          cameraStatus = await Permission.camera.request();
        }
        if (!cameraStatus.isGranted) {
          if (mounted) { // ADDED mounted check
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Camera permission is required to take photos'),
                backgroundColor: Colors.red,
              ),
            );
          }
          return;
        }
      }

      PermissionStatus storageStatus = await Permission.storage.status;
      if (storageStatus.isDenied) {
        storageStatus = await Permission.storage.request();
      }

      PermissionStatus photosStatus = await Permission.photos.status;
      if (photosStatus.isDenied) {
        photosStatus = await Permission.photos.request();
      }

      if (storageStatus.isGranted || photosStatus.isGranted || fromCamera) {
        final XFile? file = await _picker.pickImage(
          source: fromCamera ? ImageSource.camera : ImageSource.gallery,
          maxWidth: 1920,
          maxHeight: 1080,
          imageQuality: 85,
        );

        if (file != null) {
          final fileImage = File(file.path);
          if (mounted) { // ADDED mounted check
            setState(() {
              _pendingUploads.putIfAbsent(requirementId, () => []).add(fileImage);
            });
          }
          _showUploadConfirmation(requirementId, fileImage);
        }
      } else {
        if (mounted) { // ADDED mounted check
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Storage permission is required to upload documents'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) { // ADDED mounted check
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting document: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showUploadConfirmation(String requirementId, File file) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.photo, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text(
                      'Review Document',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        Navigator.pop(context);
                        if (mounted) { // ADDED mounted check
                          setState(() {
                            _pendingUploads[requirementId]?.remove(file);
                            if (_pendingUploads[requirementId]?.isEmpty ?? true) {
                              _pendingUploads.remove(requirementId);
                            }
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Image.file(
                    file,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error, size: 64, color: Colors.red),
                            SizedBox(height: 16),
                            Text('Failed to load image'),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          if (mounted) { // ADDED mounted check
                            setState(() {
                              _pendingUploads[requirementId]?.remove(file);
                              if (_pendingUploads[requirementId]?.isEmpty ?? true) {
                                _pendingUploads.remove(requirementId);
                              }
                            });
                          }
                          if (mounted) { // ADDED mounted check
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Document discarded'),
                                backgroundColor: Colors.orange,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Discard'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(context);
                          await _saveToFirestore(requirementId, file);
                        },
                        icon: const Icon(Icons.save),
                        label: const Text('Save Document'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<String> _convertImageToBase64(File file) async {
    final bytes = await file.readAsBytes();
    final base64String = base64Encode(bytes);
    return 'data:image/jpeg;base64,$base64String';
  }

  Future<void> _saveToFirestore(String requirementId, File file) async {
    try {
      final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);

      if (mounted) { // ADDED mounted check
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(width: 12),
                Text('Converting and saving document...'),
              ],
            ),
            duration: Duration(seconds: 30),
          ),
        );
      }

      final dataUrl = await _convertImageToBase64(file);
      final requirement = reqProvider.requirements.firstWhere((req) => req.id == requirementId);
      final updatedAttachments = List<String>.from(requirement.attachments)..add(dataUrl);

      await reqProvider.updateRequirementAttachments(requirementId, updatedAttachments);

      if (mounted) { // ADDED mounted check
        setState(() {
          _pendingUploads[requirementId]?.remove(file);
          if (_pendingUploads[requirementId]?.isEmpty ?? true) {
            _pendingUploads.remove(requirementId);
          }
          _uploadedDataUrls.putIfAbsent(requirementId, () => []).add(dataUrl);
        });

        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Document saved successfully!'),
              ],
            ),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }

    } catch (e) {
      if (mounted) { // ADDED mounted check
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving document: $e'),
            backgroundColor: Colors.red,
          ),
        );

        setState(() {
          _pendingUploads[requirementId]?.remove(file);
          if (_pendingUploads[requirementId]?.isEmpty ?? true) {
            _pendingUploads.remove(requirementId);
          }
        });
      }
    }
  }

  void _showUploadOptions(String requirementId) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Upload Document',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue, size: 28),
              title: const Text('Choose from Gallery'),
              subtitle: const Text('Select from your photo gallery'),
              onTap: () {
                Navigator.pop(context);
                _uploadAttachment(requirementId, fromCamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green, size: 28),
              title: const Text('Take a Photo'),
              subtitle: const Text('Use your camera to capture a document'),
              onTap: () {
                Navigator.pop(context);
                _uploadAttachment(requirementId, fromCamera: true);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red, size: 28),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showPendingUploads(String requirementId) {
    final pendingFiles = _pendingUploads[requirementId] ?? [];
    final uploadedDataUrls = _uploadedDataUrls[requirementId] ?? [];

    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.upload, color: Colors.blue),
                    const SizedBox(width: 8),
                    const Text(
                      'Upload Status',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              if (pendingFiles.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(Icons.pending, color: Colors.orange, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Pending Upload',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orange),
                      ),
                    ],
                  ),
                ),
                ...pendingFiles.map((file) => ListTile(
                  leading: const Icon(Icons.pending_actions, color: Colors.orange),
                  title: const Text('Waiting to save...'),
                  trailing: IconButton(
                    icon: const Icon(Icons.save, color: Colors.green),
                    onPressed: () => _saveToFirestore(requirementId, file),
                  ),
                )).toList(),
              ],
              if (uploadedDataUrls.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Successfully Saved',
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                      ),
                    ],
                  ),
                ),
                ...uploadedDataUrls.asMap().entries.map((entry) => ListTile(
                  leading: const Icon(Icons.check_circle, color: Colors.green),
                  title: Text('Document ${entry.key + 1}'),
                  subtitle: const Text('Saved successfully'),
                  trailing: IconButton(
                    icon: const Icon(Icons.visibility, color: Colors.blue),
                    onPressed: () => _viewAttachment(entry.value, 'Saved Document ${entry.key + 1}'),
                  ),
                )).toList(),
              ],
              if (pendingFiles.isEmpty && uploadedDataUrls.isEmpty) ...[
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(Icons.upload_file, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No documents uploaded yet',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // UPDATED: Keep the original request dialog but add a new button for document requests
  void _showRequestRequirementDialog() {
    final controller = TextEditingController();
    String selectedType = 'transfer';

    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.request_quote, color: Colors.purple),
                      SizedBox(width: 8),
                      Text(
                        'Request New Requirement',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Requirement Name',
                      hintText: 'e.g., Transfer Certificate, Good Moral Certificate...',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Requirement Type',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'transfer', child: Text('Transfer Documents')),
                      DropdownMenuItem(value: 'scholarship', child: Text('Scholarship Requirements')),
                      DropdownMenuItem(value: 'graduation', child: Text('Graduation Requirements')),
                      DropdownMenuItem(value: 'other', child: Text('Other Documents')),
                    ],
                    onChanged: (value) => setState(() => selectedType = value!),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.purple),
                        onPressed: () async {
                          if (controller.text.trim().isEmpty) {
                            if (mounted) { // ADDED mounted check
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter a requirement name'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                            return;
                          }

                          final reqProvider = Provider.of<RequirementsProvider>(context, listen: false);
                          await reqProvider.createStudentRequirement(controller.text.trim(), selectedType);
                          if (mounted) { // ADDED mounted check
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Requirement requested successfully!'),
                                backgroundColor: Colors.purple,
                              ),
                            );
                          }
                        },
                        child: const Text('Request', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Need to request multiple documents with specific deadlines?',
                    style: TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showRequestDocumentDialog();
                      },
                      icon: const Icon(Icons.schedule),
                      label: const Text('Request Documents with Due Date'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.blue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _viewAttachment(String dataUrl, String documentName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(10),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
            maxWidth: MediaQuery.of(context).size.width * 0.95,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(documentName),
                backgroundColor: Colors.blue[700],
                foregroundColor: Colors.white,
                actions: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: _buildBase64ImageViewer(dataUrl, documentName),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                        label: const Text('Close'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        if (mounted) { // ADDED mounted check
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Download feature coming soon!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.download),
                      label: const Text('Download'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBase64ImageViewer(String dataUrl, String documentName) {
    try {
      if (dataUrl.isEmpty || !dataUrl.contains('base64,')) {
        return _buildErrorView('Invalid image data format');
      }

      final base64String = dataUrl.split(',').last;
      final imageBytes = base64Decode(base64String);

      return InteractiveViewer(
        panEnabled: true,
        minScale: 0.5,
        maxScale: 3.0,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Image.memory(
            imageBytes,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return _buildErrorView('Failed to load image: $error');
            },
          ),
        ),
      );
    } catch (e) {
      return _buildErrorView('Error loading image: $e');
    }
  }

  Widget _buildErrorView(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text('Failed to load document'),
          Text(
            message,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final reqProvider = Provider.of<RequirementsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Requirements'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: () {
                  _showAllUploadsStatus();
                },
                icon: const Icon(Icons.upload),
                tooltip: 'View Upload Status',
              ),
              if (_hasPendingUploads())
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 12,
                      minHeight: 12,
                    ),
                  ),
                ),
            ],
          ),
          // UPDATED: Changed icon and tooltip to indicate both options
          IconButton(
            onPressed: _showRequestRequirementDialog,
            icon: const Icon(Icons.request_quote),
            tooltip: 'Request Requirements',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: reqProvider.requirements.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
        onRefresh: () async {
          await _loadRequirements();
          _checkForNotifications();
        },
        child: ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: reqProvider.requirements.length,
          itemBuilder: (ctx, i) {
            final req = reqProvider.requirements[i];
            return _buildRequirementCard(req, reqProvider);
          },
        ),
      ),
    );
  }

  bool _hasPendingUploads() {
    return _pendingUploads.values.any((files) => files.isNotEmpty);
  }

  void _showAllUploadsStatus() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Upload Status Overview',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
              Expanded(
                child: _pendingUploads.isEmpty && _uploadedDataUrls.isEmpty
                    ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.upload_file, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No upload activity'),
                    ],
                  ),
                )
                    : ListView(
                  children: [
                    if (_pendingUploads.isNotEmpty) ...[
                      const ListTile(
                        leading: Icon(Icons.pending, color: Colors.orange),
                        title: Text('Pending Uploads'),
                        subtitle: Text('Documents waiting to be saved'),
                      ),
                    ],
                    if (_uploadedDataUrls.isNotEmpty) ...[
                      const ListTile(
                        leading: Icon(Icons.check_circle, color: Colors.green),
                        title: Text('Successfully Saved'),
                        subtitle: Text('Documents saved to database'),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.assignment, size: 64, color: Colors.grey),
              const SizedBox(height: 16),
              const Text(
                'No requirements yet.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              // UPDATED: Added option for document requests with due dates
              Column(
                children: [
                  ElevatedButton.icon(
                    onPressed: _showRequestRequirementDialog,
                    icon: const Icon(Icons.request_quote),
                    label: const Text('Request a Requirement'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(250, 50),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _showRequestDocumentDialog,
                    icon: const Icon(Icons.schedule),
                    label: const Text('Request Documents with Due Date'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      minimumSize: const Size(250, 50),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequirementCard(Requirement req, RequirementsProvider reqProvider) {
    final isComplete = req.status == 'complete';
    final isSubmitted = req.status == 'submitted';
    final isStudentRequested = req.type == 'student_requested';
    final hasPendingUploads = _pendingUploads[req.id]?.isNotEmpty ?? false;
    final hasSuccessfulUploads = _uploadedDataUrls[req.id]?.isNotEmpty ?? false;

    // NEW: Check if this is a student-requested requirement with due date
    final hasStudentDueDate = req.studentRequestedDueDate != null;
    final isUrgent = req.priority == 'urgent';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min, // ADD THIS - prevents overflow
          children: [
            // Header with status and type - Responsive layout
            LayoutBuilder(
              builder: (context, constraints) {
                final isSmallScreen = constraints.maxWidth < 400;

                if (isSmallScreen) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min, // ADD THIS
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              req.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (isStudentRequested)
                            IconButton(
                              icon: Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () => _deleteRequirement(req.id, req.name),
                              tooltip: 'Delete Requirement',
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (isStudentRequested)
                        _buildStudentRequestedBadge(),
                      if (hasStudentDueDate)
                        _buildStudentDueDateIndicator(req),
                      if (isUrgent)
                        _buildUrgentBadge(),
                      const SizedBox(height: 8),
                      _buildStatusChip(req.status),
                      if (req.dueDate != null)
                        _buildDueDateIndicator(req),
                    ],
                  );
                } else {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start, // CHANGED from default
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min, // ADD THIS
                          children: [
                            Text(
                              req.name,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            if (isStudentRequested) ...[
                              const SizedBox(height: 4),
                              _buildStudentRequestedBadge(),
                            ],
                            if (hasStudentDueDate) ...[
                              const SizedBox(height: 4),
                              _buildStudentDueDateIndicator(req),
                            ],
                            if (isUrgent) ...[
                              const SizedBox(height: 4),
                              _buildUrgentBadge(),
                            ],
                            if (req.dueDate != null) ...[
                              const SizedBox(height: 4),
                              _buildDueDateIndicator(req),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusChip(req.status),
                      if (isStudentRequested) ...[
                        const SizedBox(width: 4),
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red, size: 20),
                          onPressed: () => _deleteRequirement(req.id, req.name),
                          tooltip: 'Delete Requirement',
                        ),
                      ],
                    ],
                  );
                }
              },
            ),
            const SizedBox(height: 12),

            // Upload Status Indicators
            if (hasPendingUploads || hasSuccessfulUploads) ...[
              Row(
                children: [
                  if (hasPendingUploads)
                    Row(
                      children: [
                        const Icon(Icons.pending, color: Colors.orange, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${_pendingUploads[req.id]?.length ?? 0} pending',
                          style: const TextStyle(color: Colors.orange, fontSize: 12),
                        ),
                      ],
                    ),
                  if (hasPendingUploads && hasSuccessfulUploads)
                    const SizedBox(width: 16),
                  if (hasSuccessfulUploads)
                    Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.green, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '${_uploadedDataUrls[req.id]?.length ?? 0} saved',
                          style: const TextStyle(color: Colors.green, fontSize: 12),
                        ),
                      ],
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _showPendingUploads(req.id),
                    child: const Text(
                      'View Status',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            // Attachments
            if (req.attachments.isNotEmpty) ...[
              const Text(
                'Uploaded Documents:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: req.attachments.asMap().entries.map((entry) =>
                    _buildAttachmentChip(entry.value, 'Document ${entry.key + 1}')
                ).toList(),
              ),
              const SizedBox(height: 12),
            ],

            // Comments - FIXED: Use Expanded for long comments
            if (req.comments.isNotEmpty) ...[
              const Text(
                'Admin Comments:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Container(
                constraints: BoxConstraints(
                  maxHeight: 100, // LIMIT height for long comments
                ),
                child: SingleChildScrollView( // ADD SCROLL for overflow
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: req.comments.map((c) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• $c'),
                    )).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // NEW: Student Note (if any)
            if (req.studentNote != null && req.studentNote!.isNotEmpty) ...[
              const Text(
                'Your Note:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.purple),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  req.studentNote!,
                  style: TextStyle(fontSize: 14, color: Colors.purple[800]),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Action Buttons - Responsive layout
            if (!isComplete) // CHANGED: Allow updates even when submitted
              LayoutBuilder(
                builder: (context, constraints) {
                  final isSmallScreen = constraints.maxWidth < 400;

                  if (isSmallScreen) {
                    return Column(
                      mainAxisSize: MainAxisSize.min, // ADD THIS
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _showUploadOptions(req.id),
                            icon: const Icon(Icons.upload_file),
                            label: Text(isSubmitted ? 'Update Documents' : 'Upload Document'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                        if (req.attachments.isNotEmpty || hasPendingUploads) ...[
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                if (isSubmitted) {
                                  await reqProvider.updateRequirement(req.id, req.attachments);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Requirement updated successfully!'),
                                        backgroundColor: Colors.blue,
                                      ),
                                    );
                                  }
                                } else {
                                  await reqProvider.submitRequirement(req.id, req.attachments);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Requirement submitted for review!'),
                                        backgroundColor: Colors.green,
                                      ),
                                    );
                                  }
                                }
                              },
                              icon: Icon(isSubmitted ? Icons.update : Icons.send),
                              label: Text(isSubmitted ? 'Update Submission' : 'Submit for Review'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isSubmitted ? Colors.blue : Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                        if (req.attachments.isEmpty && !hasPendingUploads)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Upload at least one document to submit for review',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    );
                  } else {
                    return Column(
                      mainAxisSize: MainAxisSize.min, // ADD THIS
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _showUploadOptions(req.id),
                                icon: const Icon(Icons.upload_file),
                                label: Text(isSubmitted ? 'Update Documents' : 'Upload Document'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ),
                            if (req.attachments.isNotEmpty || hasPendingUploads) ...[
                              const SizedBox(width: 8),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  if (isSubmitted) {
                                    await reqProvider.updateRequirement(req.id, req.attachments);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Requirement updated successfully!'),
                                          backgroundColor: Colors.blue,
                                        ),
                                      );
                                    }
                                  } else {
                                    await reqProvider.submitRequirement(req.id, req.attachments);
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Requirement submitted for review!'),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: Icon(isSubmitted ? Icons.update : Icons.send),
                                label: Text(isSubmitted ? 'Update' : 'Submit'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isSubmitted ? Colors.blue : Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (req.attachments.isEmpty && !hasPendingUploads)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Upload at least one document to submit for review',
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    );
                  }
                },
              ),

            if (isSubmitted && !isComplete)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Submitted for admin review. You can still update your documents.',
                        style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

            if (isComplete)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Requirement approved and completed!',
                        style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // NEW: Student due date indicator
  Widget _buildStudentDueDateIndicator(Requirement req) {
    if (req.studentRequestedDueDate == null) return SizedBox();

    final now = DateTime.now();
    final dueDate = req.studentRequestedDueDate!;
    final daysUntilDue = dueDate.difference(now).inDays;

    Color color;
    IconData icon;
    String text;

    if (daysUntilDue < 0) {
      color = Colors.red;
      icon = Icons.error;
      text = 'NEEDED PAST DUE!';
    } else if (daysUntilDue <= 3) {
      color = Colors.orange;
      icon = Icons.warning;
      text = 'Needed in $daysUntilDue days';
    } else {
      color = Colors.blue;
      icon = Icons.schedule;
      text = 'Needed in $daysUntilDue days';
    }

    return Container(
      margin: EdgeInsets.only(top: 4),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // NEW: Urgent badge
  Widget _buildUrgentBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'URGENT',
        style: TextStyle(
          fontSize: 10,
          color: Colors.red[800],
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // NEW: Due date indicator widget
  Widget _buildDueDateIndicator(Requirement req) {
    Color color;
    IconData icon;
    String text;

    if (req.isOverdue) {
      color = Colors.red;
      icon = Icons.error;
      text = 'OVERDUE!';
    } else if (req.isDueSoon) {
      color = Colors.orange;
      icon = Icons.warning;
      text = 'Due in ${req.daysLeft} days';
    } else {
      color = Colors.blue;
      icon = Icons.calendar_today;
      text = 'Due in ${req.daysLeft} days';
    }

    return Container(
      margin: EdgeInsets.only(top: 4),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentRequestedBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.purple[50],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'Student Requested',
        style: TextStyle(
          fontSize: 10,
          color: Colors.purple[800],
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String text;
    IconData icon;

    switch (status) {
      case 'complete':
        color = Colors.green;
        text = 'APPROVED';
        icon = Icons.verified;
      case 'submitted':
        color = Colors.blue;
        text = 'SUBMITTED';
        icon = Icons.pending;
      case 'pending':
      default:
        color = Colors.orange;
        text = 'PENDING';
        icon = Icons.pending_actions;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentChip(String dataUrl, String documentName) {
    return ActionChip(
      avatar: const Icon(Icons.attachment, size: 16),
      label: Text(documentName),
      backgroundColor: Colors.grey[100],
      onPressed: () => _viewAttachment(dataUrl, documentName),
    );
  }
}