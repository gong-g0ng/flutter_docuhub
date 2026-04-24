import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/requirements_provider.dart';
import '../services/firestore_service.dart';
import '../models/user.dart' as app_model;
import '../models/requirement.dart';
import '../screens/login_screen.dart';
import 'chat_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirestoreService _firestore = FirestoreService();
  String? _selectedUserId;
  List<app_model.User> _allUsers = [];
  List<app_model.User> _filteredUsers = [];
  bool _initialLoadComplete = false;
  int _currentIndex = 0;
  String _searchQuery = '';
  bool _showStudentList = false;
  

  List<Map<String, dynamic>> _studentRequests = [];
  int _pendingRequestsCount = 0;

  // Add predefined documents list
  final List<String> _predefinedDocuments = [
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
  ];

  @override
  void initState() {
    super.initState();
    _loadStudentRequests();
  }

  void _openChat(Requirement req, app_model.User student) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ChatScreen(
        requirementId: req.id,
        requirementName: req.name,
        studentId: student.id,
        studentName: student.name,
      ),
    ),
  );
}

void _updateFilteredUsers() {
  setState(() {
    if (_searchQuery.isEmpty) {
      _filteredUsers = List.from(_allUsers);
    } else {
      _filteredUsers = _allUsers.where((user) =>
          user.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          user.email.toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
  });
}
  void _loadStudentRequests() async {
    try {
      final users = await _firestore.getAllUsers().first;
      final studentUsers = users.where((u) => u.role == 'user').toList();
      _allUsers = studentUsers;
      _filteredUsers = List.from(studentUsers);

      List<Map<String, dynamic>> allRequests = [];

      for (final user in studentUsers) {
        final requirements = await _firestore.getRequirements(user.id).first;
        final studentRequests = requirements.where((req) => req.type == 'student_requested').toList();

        for (final req in studentRequests) {
          allRequests.add({
            'user': user,
            'requirement': req,
            'userId': user.id,
          });
        }
      }

      setState(() {
        _studentRequests = allRequests;
        _pendingRequestsCount = allRequests.where((req) => req['requirement'].status == 'pending').length;
      });
    } catch (e) {
      print('Error loading student requests: $e');
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _loadRequirementsForUser(String userId, RequirementsProvider reqProvider) {
    reqProvider.loadRequirements(userId);
  }

  void _viewAttachments(List<String> attachments, String requirementName) {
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
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.attachment, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Documents - $requirementName',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: attachments.isEmpty
                    ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_open, size: 48, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('No documents uploaded yet'),
                    ],
                  ),
                )
                    : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: attachments.length,
                  itemBuilder: (ctx, index) {
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: const Icon(Icons.photo, color: Colors.blue),
                        title: Text('Document ${index + 1}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.visibility),
                          onPressed: () => _viewSingleAttachment(attachments[index], 'Document ${index + 1}'),
                        ),
                        onTap: () => _viewSingleAttachment(attachments[index], 'Document ${index + 1}'),
                      ),
                    );
                  },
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

  void _viewSingleAttachment(String dataUrl, String documentName) {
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
                    // ElevatedButton.icon(
                    //   onPressed: () {
                    //     ScaffoldMessenger.of(context).showSnackBar(
                    //       const SnackBar(
                    //         content: Text('Download feature coming soon!'),
                    //       ),
                    //     );
                    //   },
                    //   icon: const Icon(Icons.download),
                    //   label: const Text('Download'),
                    // ),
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

  Widget _buildThumbnailPreview(String dataUrl) {
    try {
      if (dataUrl.isEmpty || !dataUrl.contains('base64,')) {
        return Container(
          color: Colors.grey[200],
          child: const Icon(Icons.photo, color: Colors.grey),
        );
      }

      final base64String = dataUrl.split(',').last;
      final imageBytes = base64Decode(base64String);

      return Image.memory(
        imageBytes,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: Colors.grey[200],
            child: const Icon(Icons.photo, color: Colors.grey),
          );
        },
      );
    } catch (e) {
      return Container(
        color: Colors.grey[200],
        child: const Icon(Icons.photo, color: Colors.grey),
      );
    }
  }

  void _approveStudentRequest(String userId, String requirementId, String studentName, String requirementName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Approve Request',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Approve "$requirementName" request from $studentName?'),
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
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    onPressed: () async {
                      Navigator.pop(context);
                      try {
                        await _firestore.updateRequirementStatus(userId, requirementId, 'complete');

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Request from $studentName approved!'),
                            backgroundColor: Colors.green,
                          ),
                        );

                        setState(() {
                          _studentRequests.removeWhere((request) =>
                          request['userId'] == userId &&
                              request['requirement'].id == requirementId
                          );
                          _pendingRequestsCount = _studentRequests.where((req) => req['requirement'].status == 'pending').length;
                        });

                      } catch (e) {
                        print('Error approving request: $e');
                        if (e.toString().contains('not-found') || e.toString().contains('No document')) {
                          setState(() {
                            _studentRequests.removeWhere((request) =>
                            request['userId'] == userId &&
                                request['requirement'].id == requirementId
                            );
                            _pendingRequestsCount = _studentRequests.where((req) => req['requirement'].status == 'pending').length;
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Requirement was already deleted. Removed from list.'),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error approving request: $e'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    child: const Text('Approve', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final reqProvider = Provider.of<RequirementsProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: Colors.blue[700],
        elevation: 0,
        foregroundColor: Colors.white,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications),
                onPressed: () {
                  setState(() {
                    _currentIndex = 1;
                  });
                },
                tooltip: 'View Student Requests',
              ),
              if (_pendingRequestsCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      _pendingRequestsCount > 9 ? '9+' : _pendingRequestsCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              try {
                final auth = Provider.of<AuthProvider>(context, listen: false);
                await auth.signOut();
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => LoginScreen()),
                      (route) => false,
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Logout failed: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 12.0 : 16.0),
          child: _currentIndex == 0
              ? _buildStudentManagementView(auth, reqProvider, isSmallScreen)
              : _buildStudentRequestsView(auth, reqProvider, isSmallScreen),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
            if (index == 1) {
              _loadStudentRequests();
            }
          });
        },
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.people),
            label: 'Students',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              children: [
                const Icon(Icons.request_quote),
                if (_pendingRequestsCount > 0)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 12,
                        minHeight: 12,
                      ),
                      child: Text(
                        _pendingRequestsCount > 9 ? '9+' : _pendingRequestsCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            label: 'Requests',
          ),
        ],
      ),
    );
  }

 Widget _buildStudentManagementView(
    AuthProvider auth,
    RequirementsProvider reqProvider,
    bool isSmallScreen) {
  return StreamBuilder<List<app_model.User>>(
    stream: _firestore.getAllUsers(),
    builder: (ctx, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting && _allUsers.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      
      if (snapshot.hasData) {
        final allUsers = snapshot.data!.where((u) => u.role == 'user').toList();
        
        if (_allUsers != allUsers) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                _allUsers = allUsers;
                _updateFilteredUsers();
              });
            }
          });
        }
        
        return SingleChildScrollView( // Wrap with SingleChildScrollView to handle keyboard
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom, // Adjust for keyboard
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStudentSelection(isSmallScreen, reqProvider),
                SizedBox(height: isSmallScreen ? 16 : 20),
                _buildRequirementsHeader(isSmallScreen, reqProvider),
                SizedBox(height: isSmallScreen ? 12 : 16),
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.45, // Limit height
                  child: reqProvider.requirements.isEmpty
                      ? _buildEmptyState()
                      : _buildRequirementsList(reqProvider, isSmallScreen),
                ),
              ],
            ),
          ),
        );
      }
      
      return const Center(child: Text('No students available.'));
    },
  );
}

Widget _buildStudentSelection(bool isSmallScreen, RequirementsProvider reqProvider) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Select Student:',
        style: TextStyle(
          fontSize: isSmallScreen ? 14 : 16,
          fontWeight: FontWeight.bold,
        ),
      ),
      
      const SizedBox(height: 8),
      
      // Search Bar
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        child: TextField(
          decoration: InputDecoration(
            hintText: 'Search by name or email...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _searchQuery = '';
                        _updateFilteredUsers();
                      });
                    },
                  )
                : null,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            isDense: true,
          ),
          onChanged: (value) {
            setState(() {
              _searchQuery = value;
              _updateFilteredUsers();
            });
          },
        ),
      ),
      
      // Student Count and Selection Row
      Row(
        children: [
          // Student Count Chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.blue[50],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${_filteredUsers.length} student${_filteredUsers.length != 1 ? 's' : ''}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const Spacer(),
          // Expand/Collapse button - only show if there are students
          if (_filteredUsers.isNotEmpty)
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _showStudentList = !_showStudentList;
                });
              },
              icon: Icon(
                _showStudentList ? Icons.expand_less : Icons.expand_more,
                size: 18,
              ),
              label: Text(
                _showStudentList ? 'Hide List' : 'Show List',
                style: const TextStyle(fontSize: 12),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 32),
              ),
            ),
        ],
      ),
      
      const SizedBox(height: 8),
      
      // Collapsible Student List
      if (_showStudentList && _filteredUsers.isNotEmpty)
        Container(
          height: 180,
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey[300]!),
            borderRadius: BorderRadius.circular(8),
          ),
          child: ListView.separated(
            itemCount: _filteredUsers.length,
            separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[300]),
            itemBuilder: (ctx, index) {
              final user = _filteredUsers[index];
              final isSelected = _selectedUserId == user.id;
              
              return Container(
                color: isSelected ? Colors.blue.withOpacity(0.1) : null,
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: isSelected ? Colors.blue : Colors.grey[300],
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  title: Text(
                    user.name,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isSelected ? Colors.blue : Colors.grey[600],
                    ),
                  ),
                  onTap: () {
                    setState(() {
                      _selectedUserId = user.id;
                      _showStudentList = false;
                    });
                    _loadRequirementsForUser(user.id, reqProvider);
                    FocusManager.instance.primaryFocus?.unfocus();
                  },
                ),
              );
            },
          ),
        ),
      
      // Selected Student Indicator - Fixed to avoid "No element" error
      if (_selectedUserId != null && _filteredUsers.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Selected: ${_getSelectedStudentName()}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      
      // Show message when no students match search
      if (_filteredUsers.isEmpty && _searchQuery.isNotEmpty)
        Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Row(
            children: [
              const Icon(Icons.search_off, color: Colors.orange, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'No students found matching "$_searchQuery"',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange[700],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

String _getSelectedStudentName() {
  if (_selectedUserId == null) {
    return 'None';
  }
  
  // Try to find the selected user in filtered list
  for (var user in _filteredUsers) {
    if (user.id == _selectedUserId) {
      return user.name;
    }
  }
  
  // If not found in filtered, try from all users
  for (var user in _allUsers) {
    if (user.id == _selectedUserId) {
      return user.name;
    }
  }
  
  return 'Unknown';
}

// Make sure your _updateFilteredUsers method looks like this:


  Widget _buildStudentRequestsView(AuthProvider auth, RequirementsProvider reqProvider, bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Student Requests',
          style: TextStyle(
            fontSize: isSmallScreen ? 18 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Pending requests from students: $_pendingRequestsCount',
          style: TextStyle(
            fontSize: isSmallScreen ? 14 : 16,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _studentRequests.isEmpty
              ? _buildNoRequestsState()
              : _buildRequestsList(reqProvider, isSmallScreen),
        ),
      ],
    );
  }

  Widget _buildNoRequestsState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
            SizedBox(height: 16),
            Text(
              'No pending requests',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            SizedBox(height: 8),
            Text(
              'All student requests have been processed',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsList(RequirementsProvider reqProvider, bool isSmallScreen) {
    return ListView.builder(
      itemCount: _studentRequests.length,
      itemBuilder: (ctx, index) {
        final request = _studentRequests[index];
        final user = request['user'] as app_model.User;
        final requirement = request['requirement'] as Requirement;
        final userId = request['userId'] as String;

        return Card(
          margin: const EdgeInsets.symmetric(vertical: 8),
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.person, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            user.email,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildStatusChip(requirement.status, isSmallScreen),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  requirement.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),

                // Student Requested Due Date and Priority Information
                if (requirement.studentRequestedDueDate != null) ...[
                  _buildStudentRequestedInfo(requirement),
                  const SizedBox(height: 8),
                ],

                if (requirement.requirementType != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.purple[50],
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Type: ${_getRequestTypeDisplay(requirement.requirementType!)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.purple[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                Text(
                  'Requested: ${_formatDate(requirement.createdAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),

                // Student Note (if any)
                if (requirement.studentNote != null && requirement.studentNote!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.purple[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Student Note:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.purple,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          requirement.studentNote!,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],

                if (requirement.attachments.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.attachment, size: 16, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text(
                        '${requirement.attachments.length} document(s) uploaded',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _viewAttachments(requirement.attachments, requirement.name),
                        child: const Text(
                          'View Documents',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: requirement.attachments.length,
                      itemBuilder: (context, attachmentIndex) {
                        return GestureDetector(
                          onTap: () => _viewSingleAttachment(
                              requirement.attachments[attachmentIndex],
                              'Document ${attachmentIndex + 1}'
                          ),
                          child: Container(
                            width: 80,
                            height: 80,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey[300]!),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: _buildThumbnailPreview(requirement.attachments[attachmentIndex]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (requirement.comments.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Comments:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  ...requirement.comments.map((comment) => Padding(
                    padding: const EdgeInsets.only(left: 8, top: 2),
                    child: Text(
                      '• $comment',
                      style: const TextStyle(fontSize: 14),
                    ),
                  )).toList(),
                ],
                const SizedBox(height: 12),
                if (requirement.status != 'complete')
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _approveStudentRequest(
                              userId,
                              requirement.id,
                              user.name,
                              requirement.name
                          ),
                          icon: const Icon(Icons.check_circle),
                          label: const Text('Approve Request'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _showAddCommentDialog(context, reqProvider, requirement.id),
                          icon: const Icon(Icons.comment),
                          label: const Text('Add Comment'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (requirement.status == 'complete')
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
                        Text(
                          'Request approved and completed',
                          style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Build student requested information section
  Widget _buildStudentRequestedInfo(Requirement requirement) {
    final now = DateTime.now();
    final dueDate = requirement.studentRequestedDueDate!;
    final daysUntilDue = dueDate.difference(now).inDays;

    Color dueDateColor;
    IconData dueDateIcon;
    String dueDateText;

    if (daysUntilDue < 0) {
      dueDateColor = Colors.red;
      dueDateIcon = Icons.error;
      dueDateText = 'NEEDED PAST DUE!';
    } else if (daysUntilDue <= 3) {
      dueDateColor = Colors.orange;
      dueDateIcon = Icons.warning;
      dueDateText = 'Needed in $daysUntilDue days';
    } else {
      dueDateColor = Colors.blue;
      dueDateIcon = Icons.schedule;
      dueDateText = 'Needed in $daysUntilDue days';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (requirement.priority != null && requirement.priority != 'normal')
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: requirement.priority == 'urgent' ? Colors.red[50] : Colors.green[50],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  requirement.priority == 'urgent' ? Icons.arrow_upward : Icons.arrow_downward,
                  size: 12,
                  color: requirement.priority == 'urgent' ? Colors.red : Colors.green,
                ),
                const SizedBox(width: 4),
                Text(
                  requirement.priority == 'urgent' ? 'URGENT REQUEST' : 'LOW PRIORITY',
                  style: TextStyle(
                    fontSize: 10,
                    color: requirement.priority == 'urgent' ? Colors.red : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: dueDateColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: dueDateColor.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(dueDateIcon, size: 14, color: dueDateColor),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Student Needs By: ${_formatDate(dueDate)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: dueDateColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    dueDateText,
                    style: TextStyle(
                      fontSize: 10,
                      color: dueDateColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getRequestTypeDisplay(String type) {
    switch (type) {
      case 'transfer':
        return 'Transfer Documents';
      case 'scholarship':
        return 'Scholarship Requirements';
      case 'graduation':
        return 'Graduation Requirements';
      case 'other':
        return 'Other Documents';
      default:
        return type;
    }
  }

  Widget _buildRequirementsHeader(bool isSmallScreen, RequirementsProvider reqProvider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Student Requirements',
          style: TextStyle(
            fontSize: isSmallScreen ? 16 : 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: isSmallScreen ? 8 : 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: Icon(
              Icons.add_circle_outline,
              size: isSmallScreen ? 16 : 20,
            ),
            label: Text(
              'Add Requirement',
              style: TextStyle(fontSize: isSmallScreen ? 14 : 16),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[600],
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 12 : 16,
                horizontal: 16,
              ),
            ),
            onPressed: _selectedUserId == null
                ? null
                : () => _showAddRequirementDialog(context, reqProvider, _selectedUserId!),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No requirements yet.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            Text(
              'Add a requirement to get started.',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequirementsList(RequirementsProvider reqProvider, bool isSmallScreen) {
    return Card(
      elevation: 2,
      child: ListView.separated(
        itemCount: reqProvider.requirements.length,
        separatorBuilder: (context, index) => Divider(height: 1, color: Colors.grey[300]),
        itemBuilder: (ctx, i) {
          final req = reqProvider.requirements[i];
          return _buildRequirementItem(req, reqProvider, isSmallScreen);
        },
      ),
    );
  }

  Widget _buildRequirementItem(Requirement req, RequirementsProvider reqProvider, bool isSmallScreen) {
  final isStudentRequested = req.type == 'student_requested';
  
  // Get the student user for this requirement - FIXED VERSION
  app_model.User? student;
  if (_allUsers.isNotEmpty) {
    student = _allUsers.firstWhere(
      (u) => u.id == req.userId,
      orElse: () => _allUsers[0],
    );
  }
  
  // If no student found, return empty widget
  if (student == null) {
    return const SizedBox.shrink();
  }

  return Padding(
    padding: EdgeInsets.all(isSmallScreen ? 8.0 : 12.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRequirementHeader(req, isSmallScreen, isStudentRequested),
        SizedBox(height: isSmallScreen ? 4 : 6),
        _buildDateInfo(req, isSmallScreen),

        if (isStudentRequested && req.studentRequestedDueDate != null) ...[
          const SizedBox(height: 8),
          _buildStudentRequestedInfo(req),
        ],

        if (req.attachments.isNotEmpty) ...[
          SizedBox(height: isSmallScreen ? 6 : 8),
          Row(
            children: [
              Icon(Icons.attachment, size: isSmallScreen ? 16 : 18, color: Colors.blue),
              SizedBox(width: 4),
              Text(
                '${req.attachments.length} document(s) uploaded',
                style: TextStyle(
                  fontSize: isSmallScreen ? 12 : 14,
                  color: Colors.blue,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _viewAttachments(req.attachments, req.name),
                child: Text(
                  'View Documents',
                  style: TextStyle(fontSize: isSmallScreen ? 12 : 14),
                ),
              ),
            ],
          ),
        ],
        if (req.comments.isNotEmpty) ...[
          SizedBox(height: isSmallScreen ? 6 : 8),
          _buildCommentsSection(req, isSmallScreen),
        ],

        if (isStudentRequested && req.studentNote != null && req.studentNote!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.purple[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Student Note:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  req.studentNote!,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],

        SizedBox(height: isSmallScreen ? 8 : 12),
        _buildActionButtons(req, reqProvider, isSmallScreen, student),
      ],
    ),
  );
}

  Widget _buildRequirementHeader(Requirement req, bool isSmallScreen, bool isStudentRequested) {
    if (isSmallScreen) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  req.name,
                  style: TextStyle(
                    fontSize: isSmallScreen ? 14 : 16,
                    fontWeight: FontWeight.w500,
                    decoration: req.status == 'complete' ? TextDecoration.lineThrough : TextDecoration.none,
                    color: req.status == 'complete' ? Colors.grey : Colors.black,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Row(
            children: [
              if (isStudentRequested)
                Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.purple[50],
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'STUDENT REQUEST',
                    style: TextStyle(
                      fontSize: 8,
                      color: Colors.purple[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              _buildStatusChip(req.status, isSmallScreen),
            ],
          ),
        ],
      );
    } else {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  req.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    decoration: req.status == 'complete' ? TextDecoration.lineThrough : TextDecoration.none,
                    color: req.status == 'complete' ? Colors.grey : Colors.black,
                  ),
                ),
                if (isStudentRequested)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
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
                  ),
              ],
            ),
          ),
          SizedBox(width: 8),
          _buildStatusChip(req.status, isSmallScreen),
        ],
      );
    }
  }

  Widget _buildDateInfo(Requirement req, bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Created: ${_formatDate(req.createdAt)}',
          style: TextStyle(
            fontSize: isSmallScreen ? 11 : 12,
            color: Colors.grey[600],
          ),
        ),
        if (req.updatedAt != req.createdAt)
          Text(
            'Updated: ${_formatDate(req.updatedAt)}',
            style: TextStyle(
              fontSize: isSmallScreen ? 11 : 12,
              color: Colors.grey[600],
            ),
          ),
      ],
    );
  }

  Widget _buildCommentsSection(Requirement req, bool isSmallScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Comments:',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: isSmallScreen ? 13 : 14,
          ),
        ),
        ...req.comments.map((comment) => Padding(
          padding: EdgeInsets.only(left: 8, top: 4),
          child: Text(
            '• $comment',
            style: TextStyle(fontSize: isSmallScreen ? 13 : 14),
          ),
        )).toList(),
      ],
    );
  }

  Widget _buildActionButtons(Requirement req, RequirementsProvider reqProvider, bool isSmallScreen, app_model.User student) {
  if (isSmallScreen) {
    return _buildSmallScreenActions(req, reqProvider, student);
  } else {
    return _buildLargeScreenActions(req, reqProvider, student);
  }
}
  Widget _buildSmallScreenActions(Requirement req, RequirementsProvider reqProvider, app_model.User student) {
  return Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // CHAT BUTTON - ADD THIS
          _buildActionButton(
            icon: Icons.chat,
            color: Colors.teal,
            tooltip: 'Chat with Student',
            onPressed: () => _openChat(req, student),
            isSmallScreen: true,
          ),
          _buildActionButton(
            icon: Icons.comment,
            color: Colors.blue,
            tooltip: 'Add Comment',
            onPressed: () => _showAddCommentDialog(context, reqProvider, req.id),
            isSmallScreen: true,
          ),
          if (req.attachments.isNotEmpty)
            _buildActionButton(
              icon: Icons.attachment,
              color: Colors.purple,
              tooltip: 'View Documents',
              onPressed: () => _viewAttachments(req.attachments, req.name),
              isSmallScreen: true,
            ),
          _buildActionButton(
            icon: Icons.edit,
            color: Colors.orange,
            tooltip: 'Edit Requirement',
            onPressed: () => _showEditRequirementDialog(context, reqProvider, req.id, req.name),
            isSmallScreen: true,
          ),
        ],
      ),
      SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          if (req.status != 'complete')
            _buildActionButton(
              icon: Icons.check_circle,
              color: Colors.green,
              tooltip: 'Mark as Complete',
              onPressed: () => _markAsComplete(context, reqProvider, req.id, req.name),
              isSmallScreen: true,
            ),
          if (req.status == 'complete')
            _buildActionButton(
              icon: Icons.pending,
              color: Colors.orange,
              tooltip: 'Mark as Pending',
              onPressed: () => _markAsPending(context, reqProvider, req.id, req.name),
              isSmallScreen: true,
            ),
          _buildActionButton(
            icon: Icons.delete,
            color: Colors.red,
            tooltip: 'Delete Requirement',
            onPressed: () => _showDeleteConfirmationDialog(context, reqProvider, req.id, req.name),
            isSmallScreen: true,
          ),
        ],
      ),
    ],
  );
}

  Widget _buildLargeScreenActions(Requirement req, RequirementsProvider reqProvider, app_model.User student) {
  return Wrap(
    spacing: 8,
    runSpacing: 8,
    alignment: WrapAlignment.end,
    children: [
      // CHAT BUTTON - ADD THIS
      _buildActionButton(
        icon: Icons.chat,
        color: Colors.teal,
        tooltip: 'Chat with Student',
        onPressed: () => _openChat(req, student),
        isSmallScreen: false,
      ),
      _buildActionButton(
        icon: Icons.comment,
        color: Colors.blue,
        tooltip: 'Add Comment',
        onPressed: () => _showAddCommentDialog(context, reqProvider, req.id),
        isSmallScreen: false,
      ),
      if (req.attachments.isNotEmpty)
        _buildActionButton(
          icon: Icons.attachment,
          color: Colors.purple,
          tooltip: 'View Documents',
          onPressed: () => _viewAttachments(req.attachments, req.name),
          isSmallScreen: false,
        ),
      _buildActionButton(
        icon: Icons.edit,
        color: Colors.orange,
        tooltip: 'Edit Requirement',
        onPressed: () => _showEditRequirementDialog(context, reqProvider, req.id, req.name),
        isSmallScreen: false,
      ),
      if (req.status != 'complete')
        _buildActionButton(
          icon: Icons.check_circle,
          color: Colors.green,
          tooltip: 'Mark as Complete',
          onPressed: () => _markAsComplete(context, reqProvider, req.id, req.name),
          isSmallScreen: false,
        ),
      if (req.status == 'complete')
        _buildActionButton(
          icon: Icons.pending,
          color: Colors.orange,
          tooltip: 'Mark as Pending',
          onPressed: () => _markAsPending(context, reqProvider, req.id, req.name),
          isSmallScreen: false,
        ),
      _buildActionButton(
        icon: Icons.delete,
        color: Colors.red,
        tooltip: 'Delete Requirement',
        onPressed: () => _showDeleteConfirmationDialog(context, reqProvider, req.id, req.name),
        isSmallScreen: false,
      ),
    ],
  );
}

  Widget _buildStatusChip(String status, bool isSmallScreen) {
    Color chipColor;
    String displayStatus;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'complete':
        chipColor = Colors.green;
        displayStatus = 'APPROVED';
        icon = Icons.verified;
        break;
      case 'submitted':
        chipColor = Colors.blue;
        displayStatus = 'SUBMITTED';
        icon = Icons.pending;
        break;
      case 'pending':
      default:
        chipColor = Colors.orange;
        displayStatus = 'PENDING';
        icon = Icons.pending_actions;
    }

    return Chip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: isSmallScreen ? 12 : 14, color: Colors.white),
          SizedBox(width: 4),
          Text(
            displayStatus,
            style: TextStyle(
              fontSize: isSmallScreen ? 10 : 12,
              color: Colors.white,
            ),
          ),
        ],
      ),
      backgroundColor: chipColor,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: isSmallScreen ? VisualDensity.compact : VisualDensity.standard,
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback onPressed,
    required bool isSmallScreen,
  }) {
    return IconButton(
      icon: Icon(icon, size: isSmallScreen ? 18 : 20),
      color: color,
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: color.withOpacity(0.1),
        padding: EdgeInsets.all(isSmallScreen ? 4 : 6),
      ),
    );
  }

  // UPDATED: Multi-select document picker with scrollable sections and due date
  void _showAddRequirementDialog(
      BuildContext context,
      RequirementsProvider reqProvider,
      String userId,
      ) {
    final TextEditingController customController = TextEditingController();
    final Set<String> selectedDocuments = <String>{};
    DateTime? selectedDueDate;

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
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.add_circle, color: Colors.blue),
                        const SizedBox(width: 8),
                        const Text(
                          'Add Requirement',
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
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Or enter custom requirement:',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: customController,
                            decoration: const InputDecoration(
                              labelText: 'Custom Requirement',
                              border: OutlineInputBorder(),
                              hintText: 'Enter a custom requirement name...',
                            ),
                            maxLines: 2,
                            onChanged: (value) {
                              if (value.isNotEmpty) {
                                setState(() {
                                  selectedDocuments.clear();
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Set Due Date (Optional):',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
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
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: Colors.grey),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today,
                                            size: 20,
                                            color: Colors.grey[600]),
                                        const SizedBox(width: 8),
                                        Text(
                                          selectedDueDate == null
                                              ? 'Select due date'
                                              : 'Due: ${_formatDate(selectedDueDate!)}',
                                          style: TextStyle(
                                            color: selectedDueDate == null
                                                ? Colors.grey
                                                : Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              if (selectedDueDate != null) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.clear, color: Colors.red),
                                  onPressed: () {
                                    setState(() {
                                      selectedDueDate = null;
                                    });
                                  },
                                  tooltip: 'Clear due date',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 20),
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
                          Container(
                            height: 200,
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey[300]!),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Scrollbar(
                              child: ListView.builder(
                                shrinkWrap: true,
                                itemCount: _predefinedDocuments.length,
                                itemBuilder: (context, index) {
                                  final document = _predefinedDocuments[index];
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
                                            customController.clear();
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
                      ),
                    ),
                  ),
                  if (selectedDocuments.isNotEmpty) ...[
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Text(
                                'Selected documents:',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                              const SizedBox(width: 8),
                              Chip(
                                label: Text(
                                  '${selectedDocuments.length} selected',
                                  style: const TextStyle(fontSize: 10),
                                ),
                                backgroundColor: Colors.blue[100],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 60,
                            child: Scrollbar(
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: selectedDocuments.length,
                                itemBuilder: (context, index) {
                                  final doc = selectedDocuments.elementAt(index);
                                  return Container(
                                    margin: const EdgeInsets.only(right: 8),
                                    child: Chip(
                                      label: Text(
                                        doc.length > 25 ? '${doc.substring(0, 25)}...' : doc,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                      backgroundColor: Colors.blue[50],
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
                          ),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ],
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

                            if (selectedDocuments.isNotEmpty) {
                              reqProvider.createMultipleRequirements(
                                userId,
                                selectedDocuments.toList(),
                                dueDate: selectedDueDate,
                              );
                            } else {
                              reqProvider.createRequirement(
                                userId,
                                customController.text.trim(),
                                dueDate: selectedDueDate,
                              );
                            }

                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: selectedDocuments.isNotEmpty
                                    ? Text('${selectedDocuments.length} requirements added successfully!')
                                    : const Text('Requirement added successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          },
                          child: const Text('Add Requirement(s)'),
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

  void _showEditRequirementDialog(
      BuildContext context,
      RequirementsProvider reqProvider,
      String reqId,
      String oldName,
      ) {
    final controller = TextEditingController(text: oldName);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.edit, color: Colors.orange),
                      SizedBox(width: 8),
                      Text(
                        'Edit Requirement',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Requirement Name',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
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
                        onPressed: () {
                          if (controller.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a requirement name'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          reqProvider.updateRequirementName(reqId, controller.text.trim());
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Requirement updated successfully!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                        child: const Text('Save Changes'),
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

  void _showAddCommentDialog(
      BuildContext context,
      RequirementsProvider reqProvider,
      String reqId,
      ) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.comment, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Add Comment',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'Your comment',
                      border: OutlineInputBorder(),
                      hintText: 'Enter your comment here...',
                    ),
                    maxLines: 3,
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
                        onPressed: () {
                          if (controller.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a comment'),
                                backgroundColor: Colors.red,
                              ),
                            );
                            return;
                          }
                          reqProvider.addComment(reqId, controller.text.trim());
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Comment added successfully!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                        child: const Text('Add Comment'),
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

  void _markAsComplete(BuildContext context, RequirementsProvider reqProvider, String reqId, String reqName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green),
                  SizedBox(width: 8),
                  Text(
                    'Mark as Complete',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Mark "$reqName" as complete?'),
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
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    onPressed: () {
                      reqProvider.markComplete(reqId);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('"$reqName" marked as complete!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
                    child: const Text('Mark Complete', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _markAsPending(BuildContext context, RequirementsProvider reqProvider, String reqId, String reqName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Row(
                children: [
                  Icon(Icons.pending, color: Colors.orange),
                  SizedBox(width: 8),
                  Text(
                    'Mark as Pending',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Mark "$reqName" as pending?'),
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
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                    onPressed: () {
                      reqProvider.markPending(reqId);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('"$reqName" marked as pending!'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    },
                    child: const Text('Mark Pending', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeleteConfirmationDialog(BuildContext context, RequirementsProvider reqProvider, String reqId, String reqName) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding: EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.85,
            maxHeight: MediaQuery.of(context).size.height * 0.4,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red, size: 24),
                      SizedBox(width: 8),
                      Flexible(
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
                      '"$reqName"',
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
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
                          onPressed: () {
                            reqProvider.deleteRequirement(reqId);
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('"$reqName" deleted successfully!'),
                                backgroundColor: Colors.red,
                              ),
                            );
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
}