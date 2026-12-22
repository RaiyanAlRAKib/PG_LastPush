import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'announcement_service.dart';
import 'app_theme.dart';
import 'assignment_service.dart';
import 'course_service.dart';
import 'date_utils.dart';
import 'live_class_service.dart';
import 'models/announcement.dart';
import 'models/assignment.dart';
import 'models/assignment_submission.dart';
import 'models/course.dart';
import 'models/course_material.dart';
import 'models/course_rating.dart';
import 'models/course_video.dart';
import 'models/live_class.dart';
import 'models/teacher_profile.dart';
import 'profile_service.dart';
import 'rating_service.dart';
import 'submission_service.dart';
import 'submit_assignment_page.dart';
import 'video_player_page.dart';
import 'widgets/instructor_card.dart';
import 'widgets/rating_stars.dart';
import 'widgets/status_chip.dart';

/// Students can join a class this long before it starts...
const _joinEarly = Duration(minutes: 10);
/// ...and until this long after it starts (no end time is stored for a class).
const _classWindow = Duration(hours: 3);

enum _LiveState { upcoming, joinable, ended }

_LiveState _stateOf(LiveClass liveClass) {
  final now = DateTime.now();
  if (now.isBefore(liveClass.scheduledAt.subtract(_joinEarly))) {
    return _LiveState.upcoming;
  }
  if (now.isBefore(liveClass.scheduledAt.add(_classWindow))) {
    return _LiveState.joinable;
  }
  return _LiveState.ended;
}

/// Everything a student can do inside a course they own.
class StudentCoursePage extends StatefulWidget {
  final Course course;
  const StudentCoursePage({super.key, required this.course});

  @override
  State<StudentCoursePage> createState() => _StudentCoursePageState();
}

class _StudentCoursePageState extends State<StudentCoursePage> {
  final _courseService = CourseService();
  final _assignmentService = AssignmentService();
  final _liveClassService = LiveClassService();
  final _submissionService = SubmissionService();
  final _ratingService = RatingService();
  final _profileService = ProfileService();
  final _announcementService = AnnouncementService();

  List<CourseVideo> _videos = [];
  List<CourseMaterial> _materials = [];
  List<Assignment> _assignments = [];
  List<LiveClass> _liveClasses = [];
  Map<String, AssignmentSubmission> _submissions = {};
  List<CourseRating> _ratings = [];
  List<Announcement> _announcements = [];
  TeacherProfile? _teacher;

  final _reviewController = TextEditingController();
  int _myStars = 0;
  bool _hasMyRating = false;
  bool _isSubmittingReview = false;

  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    try {
      final results = await Future.wait([
        _courseService.fetchVideos(widget.course.id),
        _courseService.fetchMaterials(widget.course.id),
        _assignmentService.fetchAssignments(widget.course.id),
        _liveClassService.fetchLiveClasses(widget.course.id),
        _ratingService.fetchRatings(widget.course.id),
        _announcementService.fetchAnnouncements(widget.course.id),
      ]);
      final assignments = results[2] as List<Assignment>;
      final submissions = await _submissionService
          .fetchMySubmissions(assignments.map((a) => a.id).toList());
      final myRating = await _ratingService.fetchMyRating(widget.course.id);

      // The instructor card is a nice extra: never fail the whole page for it.
      TeacherProfile? teacher;
      try {
        teacher = await _profileService.fetchTeacherProfile(widget.course.teacherId);
      } catch (_) {
        teacher = _teacher;
      }

      if (!mounted) return;
      setState(() {
        _videos = results[0] as List<CourseVideo>;
        _materials = results[1] as List<CourseMaterial>;
        _assignments = assignments;
        _liveClasses = results[3] as List<LiveClass>;
        _ratings = results[4] as List<CourseRating>;
        _announcements = results[5] as List<Announcement>;
        _submissions = submissions;
        _teacher = teacher;
        _hasMyRating = myRating != null;
        _myStars = myRating?.rating ?? 0;
        _reviewController.text = myRating?.review ?? '';
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load this course. Check your internet connection.';
      });
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openExternal(String url, String failMessage) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _showMessage(failMessage);
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) _showMessage(failMessage);
  }

  Future<void> _openAssignment(Assignment assignment) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SubmitAssignmentPage(
          assignment: assignment,
          existing: _submissions[assignment.id],
        ),
      ),
    );
    if (changed == true) _loadAll();
  }

  // ---------- Ratings & Reviews ----------

  Future<void> _submitReview() async {
    if (_myStars == 0) {
      _showMessage('Tap a star to rate this course first.');
      return;
    }
    setState(() => _isSubmittingReview = true);
    try {
      await _ratingService.submitRating(
        courseId: widget.course.id,
        rating: _myStars,
        review: _reviewController.text.trim().isEmpty
            ? null
            : _reviewController.text.trim(),
      );
      if (!mounted) return;
      _showMessage(_hasMyRating ? 'Review updated.' : 'Thanks for your review!');
      await _loadAll();
    } catch (e) {
      _showMessage('Could not save your review. Try again.');
    } finally {
      if (mounted) setState(() => _isSubmittingReview = false);
    }
  }

  Future<void> _deleteReview() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove your review?'),
        content: const Text('This will delete your rating and review for this course.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _ratingService.deleteMyRating(widget.course.id);
      if (!mounted) return;
      setState(() {
        _myStars = 0;
        _hasMyRating = false;
        _reviewController.clear();
      });
      _showMessage('Review removed.');
      _loadAll();
    } catch (e) {
      _showMessage('Could not remove your review.');
    }
  }

  double get _averageRating {
    if (_ratings.isEmpty) return 0;
    final sum = _ratings.fold<int>(0, (total, r) => total + r.rating);
    return sum / _ratings.length;
  }

  Widget _reviewsTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _hasMyRating ? 'Your review' : 'Rate this course',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  RatingInput(
                    rating: _myStars,
                    onChanged: (value) => setState(() => _myStars = value),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _reviewController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Share a short review (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isSubmittingReview ? null : _submitReview,
                          child: _isSubmittingReview
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : Text(_hasMyRating ? 'Update review' : 'Submit review'),
                        ),
                      ),
                      if (_hasMyRating) ...[
                        const SizedBox(width: 10),
                        IconButton(
                          onPressed: _deleteReview,
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                'All reviews',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              const SizedBox(width: 10),
              if (_ratings.isNotEmpty) ...[
                RatingStars(rating: _averageRating, size: 15),
                const SizedBox(width: 6),
                Text(
                  '${_averageRating.toStringAsFixed(1)} (${_ratings.length})',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (_ratings.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text('No reviews yet. Be the first!', style: TextStyle(color: AppColors.textMuted)),
            )
          else
            ..._ratings.map((r) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.studentName,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                            RatingStars(rating: r.rating.toDouble(), size: 15),
                          ],
                        ),
                        if (r.review != null && r.review!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(r.review!, style: TextStyle(color: AppColors.textMuted)),
                        ],
                      ],
                    ),
                  ),
                )),
        ],
      ),
    );
  }

  // ---------- Course info ----------

  String _count(int n, String one, String many) => '$n ${n == 1 ? one : many}';

  Widget _infoTab() {
    final course = widget.course;
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (course.thumbnailUrl != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                course.thumbnailUrl!,
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 180,
                  color: AppColors.border,
                  child: const Icon(Icons.image_outlined, size: 40),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            course.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          if (_ratings.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                RatingStars(rating: _averageRating, size: 16),
                const SizedBox(width: 6),
                Text(
                  '${_averageRating.toStringAsFixed(1)} (${_ratings.length})',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'About this course',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            course.description,
            style: TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 20),
          const Text(
            'This course includes',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          _InfoRow(
            icon: Icons.play_circle_outline,
            text: _count(_videos.length, 'recorded video', 'recorded videos'),
          ),
          _InfoRow(
            icon: Icons.picture_as_pdf_outlined,
            text: _count(_materials.length, 'PDF material', 'PDF materials'),
          ),
          _InfoRow(
            icon: Icons.videocam_outlined,
            text: _count(_liveClasses.length, 'live class', 'live classes'),
          ),
          _InfoRow(
            icon: Icons.assignment_outlined,
            text: _count(_assignments.length, 'assignment', 'assignments'),
          ),
          if (_teacher != null) ...[
            const SizedBox(height: 20),
            const Text(
              'Your instructor',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            InstructorCard(teacher: _teacher!),
          ],
        ],
      ),
    );
  }

  // ---------- Tabs ----------
  Widget _tabList({required List<Widget> children, required String emptyText, required IconData emptyIcon}) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: children.isEmpty
            ? [
                const SizedBox(height: 80),
                Icon(emptyIcon, size: 52, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Center(
                  child: Text(emptyText, style: TextStyle(color: AppColors.textMuted)),
                ),
              ]
            : children,
      ),
    );
  }

  Widget _announcementsTab() {
    return _tabList(
      emptyText: 'No announcements yet',
      emptyIcon: Icons.campaign_outlined,
      children: _announcements
          .map((announcement) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.campaign_outlined, color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              formatDateTime(announcement.createdAt),
                              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(announcement.message, style: const TextStyle(height: 1.4)),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _videosTab() {
    return _tabList(
      emptyText: 'No videos yet',
      emptyIcon: Icons.play_circle_outline,
      children: _videos
          .map((video) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.play_circle_outline, color: AppColors.primary),
                  title: Text(video.title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          VideoPlayerPage(videoUrl: video.videoUrl, title: video.title),
                    ),
                  ),
                ),
              ))
          .toList(),
    );
  }

  Widget _materialsTab() {
    return _tabList(
      emptyText: 'No PDF materials yet',
      emptyIcon: Icons.picture_as_pdf_outlined,
      children: _materials
          .map((material) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
                  title: Text(material.title),
                  subtitle: const Text('Tap to open or download'),
                  trailing: const Icon(Icons.download_outlined),
                  onTap: () => _openExternal(material.fileUrl, 'Could not open this file.'),
                ),
              ))
          .toList(),
    );
  }

  Widget _liveTab() {
    final sorted = [..._liveClasses]..sort((a, b) {
        final aEnded = _stateOf(a) == _LiveState.ended;
        final bEnded = _stateOf(b) == _LiveState.ended;
        if (aEnded != bEnded) return aEnded ? 1 : -1;
        return aEnded
            ? b.scheduledAt.compareTo(a.scheduledAt)
            : a.scheduledAt.compareTo(b.scheduledAt);
      });
    return _tabList(
      emptyText: 'No live classes scheduled',
      emptyIcon: Icons.videocam_outlined,
      children: sorted.map(_liveCard).toList(),
    );
  }

  Widget _liveCard(LiveClass liveClass) {
    final state = _stateOf(liveClass);
    final isLiveNow =
        state == _LiveState.joinable && !DateTime.now().isBefore(liveClass.scheduledAt);
    final String chipLabel;
    final Color chipColor;
    switch (state) {
      case _LiveState.upcoming:
        chipLabel = 'Upcoming';
        chipColor = AppColors.primary;
      case _LiveState.joinable:
        chipLabel = isLiveNow ? 'Live now' : 'Starting soon';
        chipColor = Colors.red;
      case _LiveState.ended:
        chipLabel = 'Ended';
        chipColor = AppColors.textMuted;
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.videocam_outlined, color: chipColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    liveClass.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
                StatusChip(label: chipLabel, color: chipColor),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Text(
                formatDateTime(liveClass.scheduledAt),
                style: TextStyle(color: AppColors.textMuted),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: state == _LiveState.joinable
                    ? () => _openExternal(liveClass.meetLink, 'Could not open the Meet link.')
                    : null,
                icon: const Icon(Icons.login),
                label: Text(switch (state) {
                  _LiveState.joinable => 'Join Class',
                  _LiveState.upcoming => 'Opens 10 minutes before start',
                  _LiveState.ended => 'Class ended',
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _assignmentsTab() {
    return _tabList(
      emptyText: 'No assignments yet',
      emptyIcon: Icons.assignment_outlined,
      children: _assignments.map(_assignmentCard).toList(),
    );
  }

  Widget _assignmentCard(Assignment assignment) {
    final submission = _submissions[assignment.id];
    final String label;
    final Color color;
    if (submission != null) {
      label = 'Submitted';
      color = Colors.green.shade700;
    } else if (assignment.isOverdue) {
      label = 'Missed';
      color = Colors.red;
    } else {
      label = 'Pending';
      color = Colors.orange.shade800;
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          Icons.assignment_outlined,
          color: assignment.isOverdue && submission == null
              ? AppColors.textMuted
              : AppColors.primary,
        ),
        title: Text(assignment.title),
        subtitle: Text(
          assignment.isOverdue
              ? 'Closed ${formatDateTime(assignment.dueAt)}'
              : 'Due ${formatDateTime(assignment.dueAt)}',
        ),
        trailing: StatusChip(label: label, color: color),
        onTap: () => _openAssignment(assignment),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.course.title),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Announcements'),
              Tab(text: 'Videos'),
              Tab(text: 'PDFs'),
              Tab(text: 'Live Classes'),
              Tab(text: 'Assignments'),
              Tab(text: 'Reviews'),
              Tab(text: 'Course Info'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: () {
                              setState(() => _isLoading = true);
                              _loadAll();
                            },
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    ),
                  )
                : TabBarView(
                    children: [
                      _announcementsTab(),
                      _videosTab(),
                      _materialsTab(),
                      _liveTab(),
                      _assignmentsTab(),
                      _reviewsTab(),
                      _infoTab(),
                    ],
                  ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}