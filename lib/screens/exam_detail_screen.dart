import 'package:flutter/material.dart';
import '../models/job.dart';
import '../services/job_service.dart';
import 'webview_screen.dart';

class ExamDetailScreen extends StatefulWidget {
  final String jobId;

  const ExamDetailScreen({super.key, required this.jobId});

  @override
  State<ExamDetailScreen> createState() => _ExamDetailScreenState();
}

class _ExamDetailScreenState extends State<ExamDetailScreen>
    with SingleTickerProviderStateMixin {
  final JobService _jobService = JobService();
  Job? _job;
  bool _loading = true;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadJob();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadJob() async {
    setState(() => _loading = true);
    try {
      final job = await _jobService.getJobById(widget.jobId);
      setState(() {
        _job = job;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  void _handleFillForm() {
    if (_job == null) return;
    
    final formUrl = _job!.parsed?.applicationLink ?? _job!.link;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WebViewScreen(
          url: formUrl,
          title: _job!.parsed?.title ?? _job!.title,
        ),
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Not specified';
    try {
      final date = DateTime.parse(dateString);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      return '${date.day} ${months[date.month - 1]}, ${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  String _formatDateTime(String? dateString) {
    if (dateString == null) return 'Not specified';
    try {
      final date = DateTime.parse(dateString);
      final months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ];
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final ampm = date.hour >= 12 ? 'PM' : 'AM';
      return '${date.day} ${months[date.month - 1]}, ${date.year} $hour:$minute $ampm';
    } catch (e) {
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.blue.shade600,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_job == null) {
      return Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          backgroundColor: Colors.blue.shade600,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: const Center(
          child: Text('Job not found'),
        ),
      );
    }

    final jobTitle = _job!.parsed?.title ?? _job!.title;
    final jobOrg =
        _job!.organization ?? _job!.parsed?.organization ?? '';
    final deadline = _job!.deadline ?? _job!.parsed?.importantDates?.applicationEnd;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // Gradient Header
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.blue.shade600, Colors.blue.shade500],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'End Date: ${_formatDateTime(deadline)}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    jobTitle,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (jobOrg.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      jobOrg,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade100,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Tabs
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: Colors.black87,
              unselectedLabelColor: Colors.grey.shade400,
              indicatorColor: Colors.green.shade500,
              indicatorWeight: 2,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Eligibility'),
                Tab(text: 'Syllabus'),
              ],
            ),
          ),

          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildEligibilityTab(),
                _buildSyllabusTab(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: IconButton(
                  icon: Icon(Icons.share, size: 18, color: Colors.grey.shade600),
                  onPressed: () {},
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _handleFillForm,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Apply →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (_job!.parsed?.organization != null ||
              _job!.organization != null) ...[
            _buildInfoCard(
              'Organization',
              _job!.parsed?.organization ?? _job!.organization ?? '',
            ),
            const SizedBox(height: 12),
          ],
          if (_job!.parsed?.detailedDescription != null) ...[
            _buildInfoCard(
              'Description',
              _job!.parsed!.detailedDescription!,
            ),
            const SizedBox(height: 12),
          ],
          _buildDetailsCard(),
        ],
      ),
    );
  }

  Widget _buildEligibilityTab() {
    final eligibility = _job!.parsed?.eligibility;
    if (eligibility == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Eligibility details will be updated soon.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          if (eligibility.education != null) ...[
            _buildInfoCard('Education Qualification', eligibility.education!),
            const SizedBox(height: 12),
          ],
          if (eligibility.ageLimit != null) ...[
            _buildDetailItem(
              icon: Icons.calendar_today,
              iconColor: Colors.blue.shade600,
              title: 'Age Limit',
              content: _formatAgeLimit(eligibility.ageLimit!),
            ),
            const SizedBox(height: 12),
          ],
          if (eligibility.nationality != null) ...[
            _buildDetailItem(
              icon: Icons.public,
              iconColor: Colors.grey.shade600,
              title: 'Nationality',
              content: eligibility.nationality!,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSyllabusTab() {
    final syllabus = _job!.parsed?.syllabus;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: _buildInfoCard(
        'Syllabus',
        syllabus ??
            'Detailed syllabus for this exam will be added here soon. For now, please refer to the official notification PDF on the Overview tab.',
      ),
    );
  }

  Widget _buildInfoCard(String title, String content) {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade100),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  content,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsCard() {
    final parsed = _job!.parsed;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        children: [
          if (parsed?.importantDates?.applicationStart != null) ...[
            _buildDetailItem(
              icon: Icons.calendar_today,
              iconColor: Colors.grey.shade600,
              title: 'Application Start Date',
              content: _formatDate(parsed!.importantDates!.applicationStart),
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.importantDates?.applicationEnd != null) ...[
            _buildDetailItem(
              icon: Icons.access_time,
              iconColor: Colors.red.shade600,
              title: 'Last Date to Apply',
              content: _formatDate(parsed!.importantDates!.applicationEnd),
              isUrgent: true,
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.vacancies != null) ...[
            _buildDetailItem(
              icon: Icons.people,
              iconColor: Colors.purple.shade600,
              title: 'Total Vacancies',
              content: '${parsed!.vacancies!.toString().replaceAllMapped(
                    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
                    (Match m) => '${m[1]},',
                  )} posts',
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.applicationFee != null) ...[
            _buildFeeItem(parsed!.applicationFee!),
            const SizedBox(height: 12),
          ],
          if (parsed?.selectionProcess != null) ...[
            _buildDetailItem(
              icon: Icons.check_circle,
              iconColor: Colors.blue.shade600,
              title: 'Selection Process',
              content: parsed!.selectionProcess!,
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.applicationLink != null || _job!.link.isNotEmpty) ...[
            _buildLinkItem(
              'Application Link',
              parsed?.applicationLink ?? _job!.link,
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.officialNotificationPdf != null) ...[
            _buildLinkItem(
              'Official Notification PDF',
              parsed!.officialNotificationPdf!,
              isPdf: true,
            ),
            const SizedBox(height: 12),
          ],
          if (parsed?.additionalDetails?.documentsRequired != null &&
              parsed!.additionalDetails!.documentsRequired!.isNotEmpty) ...[
            const Divider(),
            const SizedBox(height: 12),
            _buildDocumentsItem(parsed.additionalDetails!.documentsRequired!),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String content,
    bool isUrgent = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                content,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isUrgent ? Colors.red.shade700 : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeeItem(ApplicationFee fee) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(Icons.currency_rupee, size: 18, color: Colors.green),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Form Fees',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (fee.female != null)
                    _buildFeeChip('Female', fee.female!, isHighlight: true),
                  if (fee.scSt != null)
                    _buildFeeChip('SC/ST', fee.scSt!),
                  if (fee.general != null)
                    _buildFeeChip('General', fee.general!),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeeChip(String label, int amount, {bool isHighlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isHighlight ? Colors.green.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label : ₹$amount',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w500,
          color: isHighlight ? Colors.green.shade700 : Colors.grey.shade700,
        ),
      ),
    );
  }

  Widget _buildLinkItem(String title, String url, {bool isPdf = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            isPdf ? Icons.description : Icons.link,
            size: 18,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => WebViewScreen(
                        url: url,
                        title: title,
                      ),
                    ),
                  );
                },
                child: Text(
                  url,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade600,
                    decoration: TextDecoration.underline,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentsItem(List<String> documents) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.description, size: 18, color: Colors.grey.shade700),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Documents Required',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 8),
              ...documents.asMap().entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${entry.key + 1}. ',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade700,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          entry.value,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  String _formatAgeLimit(AgeLimit ageLimit) {
    if (ageLimit.min != null && ageLimit.max != null) {
      return '${ageLimit.min} - ${ageLimit.max} years';
    } else if (ageLimit.min != null) {
      return 'Minimum: ${ageLimit.min} years';
    } else if (ageLimit.max != null) {
      return 'Maximum: ${ageLimit.max} years';
    }
    return 'As per official notification';
  }
}
