import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'announcement_service.dart';
import 'app_theme.dart';
import 'assignment_service.dart';
import 'assignment_submissions_page.dart';
import 'course_service.dart';
import 'create_assignment_page.dart';
import 'date_utils.dart';
import 'enrolled_students_page.dart';
import 'live_class_service.dart';
import 'models/announcement.dart';
import 'models/assignment.dart';
import 'models/course.dart';
import 'models/course_rating.dart';
import 'models/course_video.dart';
import 'models/course_material.dart';
import 'models/live_class.dart';
import 'rating_service.dart';
import 'schedule_live_class_page.dart';
import 'video_player_page.dart';
import 'widgets/rating_stars.dart';

class CourseDetailPage extends StatefulWidget {
  final Course course;
  const CourseDetailPage({super.key, required this.course});

  @override
  State<CourseDetailPage> createState() => _CourseDetailPageState();
}

class _CourseDetailPageState extends State<CourseDetailPage> {
  final _courseService = CourseService();
  final _assignmentService = AssignmentService();
  final _liveClassService = LiveClassService();
  final _ratingService = RatingService();
  final _announcementService = AnnouncementService();

  List<CourseVideo> _videos = [];
  List<CourseMaterial> _materials = [];
  List<Assignment> _assignments = [];
  List<LiveClass> _liveClasses = [];
  List<CourseRating> _ratings = [];
  List<Announcement> _announcements = [];

  bool _isLoadingContent = true;
  bool _isUploadingVideo = false;
  bool _isUploadingMaterial = false;
  bool _isPostingAnnouncement = false;

  @override
  void initState() {
    super.initState();
    _loadContent();
    _loadRatings();
  }

  Future<void> _loadContent() async {
    setState(() => _isLoadingContent = true);
    try {
      final results = await Future.wait([
        _courseService.fetchVideos(widget.course.id),
        _courseService.fetchMaterials(widget.course.id),
        _assignmentService.fetchAssignments(widget.course.id),
        _liveClassService.fetchLiveClasses(widget.course.id),
        _announcementService.fetchAnnouncements(widget.course.id),
      ]);
      if (!mounted) return;
      setState(() {
        _videos = results[0] as List<CourseVideo>;
        _materials = results[1] as List<CourseMaterial>;
        _assignments = results[2] as List<Assignment>;
        _liveClasses = results[3] as List<LiveClass>;
        _announcements = results[4] as List<Announcement>;
        _isLoadingContent = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingContent = false);
      _showMessage('Failed to load course content.');
    }
  }

  Future<void> _loadRatings() async {
    try {
      final ratings = await _ratingService.fetchRatings(widget.course.id);
      if (!mounted) return;
      setState(() => _ratings = ratings);
    } catch (e) {
      // Non-critical — the rest of the page still works if this fails.
    }
  }

  double get _averageRating {
    if (_ratings.isEmpty) return 0;
    final sum = _ratings.fold<int>(0, (total, r) => total + r.rating);
    return sum / _ratings.length;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _confirmDelete(String itemName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this item?'),
        content: Text('This will permanently remove "$itemName". This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<String?> _promptTitle(String defaultTitle) async {
    final controller = TextEditingController(text: defaultTitle);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Name this file'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _addVideo() async {
    final files = await FilePicker.pickFiles(type: FileType.video);
    if (files.isEmpty) return;
    final file = files.first;
    final bytes = await file.readAsBytes();
    final defaultTitle = file.name.split('.').first;
    final title = await _promptTitle(defaultTitle);
    if (title == null || title.isEmpty) return;
    setState(() => _isUploadingVideo = true);
    try {
      await _courseService.addVideo(
        courseId: widget.course.id,
        title: title,
        videoBytes: bytes,
        fileName: file.name,
      );
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to upload video. Try again.');
    } finally {
      if (mounted) setState(() => _isUploadingVideo = false);
    }
  }

  Future<void> _deleteVideo(CourseVideo video) async {
    final confirmed = await _confirmDelete(video.title);
    if (!confirmed) return;
    try {
      await _courseService.deleteVideo(video.id);
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to delete video.');
    }
  }

  Future<void> _addMaterial() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (files.isEmpty) return;
    final file = files.first;
    final bytes = await file.readAsBytes();
    final defaultTitle = file.name.split('.').first;
    final title = await _promptTitle(defaultTitle);
    if (title == null || title.isEmpty) return;
    setState(() => _isUploadingMaterial = true);
    try {
      await _courseService.addMaterial(
        courseId: widget.course.id,
        title: title,
        fileBytes: bytes,
        fileName: file.name,
      );
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to upload PDF. Try again.');
    } finally {
      if (mounted) setState(() => _isUploadingMaterial = false);
    }
  }

  Future<void> _deleteMaterial(CourseMaterial material) async {
    final confirmed = await _confirmDelete(material.title);
    if (!confirmed) return;
    try {
      await _courseService.deleteMaterial(material.id);
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to delete material.');
    }
  }

  // ---------- Announcements ----------
  Future<String?> _promptAnnouncement() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New announcement'),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 5,
            maxLength: 1000,
            decoration: const InputDecoration(
              hintText: 'e.g. Tonight\'s class is cancelled. We will meet on Friday at 8 PM.',
              alignLabelWithHint: true,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  Future<void> _postAnnouncement() async {
    final message = await _promptAnnouncement();
    if (message == null || message.isEmpty) return;
    setState(() => _isPostingAnnouncement = true);
    try {
      await _announcementService.post(courseId: widget.course.id, message: message);
      await _loadContent();
      _showMessage('Posted. Students will get a notification shortly.');
    } catch (e) {
      _showMessage('Failed to post the announcement. Try again.');
    } finally {
      if (mounted) setState(() => _isPostingAnnouncement = false);
    }
  }

  Future<void> _deleteAnnouncement(Announcement announcement) async {
    final confirmed = await _confirmDelete('this announcement');
    if (!confirmed) return;
    try {
      await _announcementService.delete(announcement.id);
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to delete the announcement.');
    }
  }

  // ---------- Assignments ----------
  Future<void> _addAssignment() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CreateAssignmentPage(courseId: widget.course.id)),
    );
    if (created == true) await _loadContent();
  }

  Future<void> _deleteAssignment(Assignment assignment) async {
    final confirmed = await _confirmDelete(assignment.title);
    if (!confirmed) return;
    try {
      await _assignmentService.deleteAssignment(assignment.id);
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to delete assignment.');
    }
  }

  void _openSubmissions(Assignment assignment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AssignmentSubmissionsPage(assignment: assignment),
      ),
    );
  }

  // ---------- Live classes ----------
  Future<void> _scheduleLiveClass() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ScheduleLiveClassPage(courseId: widget.course.id)),
    );
    if (created == true) await _loadContent();
  }

  Future<void> _deleteLiveClass(LiveClass liveClass) async {
    final confirmed = await _confirmDelete(liveClass.title);
    if (!confirmed) return;
    try {
      await _liveClassService.deleteLiveClass(liveClass.id);
      await _loadContent();
    } catch (e) {
      _showMessage('Failed to delete live class.');
    }
  }

  Future<void> _openMeetLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      _showMessage('This link is not valid.');
      return;
    }
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage('Could not open the Meet link.');
    }
  }

  void _openVideo(CourseVideo video) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerPage(videoUrl: video.videoUrl, title: video.title),
      ),
    );
  }

  Future<void> _openMaterial(String url) async {
    final uri = Uri.parse(url);
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showMessage('Could not open this file.');
    }
  }

  Widget _sectionHeader({
    required String title,
    required String addLabel,
    required VoidCallback onAdd,
    bool isBusy = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        isBusy
            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text(addLabel),
              ),
      ],
    );
  }

  Widget _emptyText(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(text, style: TextStyle(color: AppColors.textMuted)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    return Scaffold(
      appBar: AppBar(title: Text(course.title)),
      body: _isLoadingContent
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (course.thumbnailUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(course.thumbnailUrl!, height: 160, width: double.infinity, fit: BoxFit.cover),
                  ),
                const SizedBox(height: 16),
                Text(course.description, style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 6),
                Text(
                  '৳${course.price.toStringAsFixed(0)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary, fontSize: 16),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => EnrolledStudentsPage(course: course),
                      ),
                    ),
                    icon: const Icon(Icons.groups_outlined),
                    label: const Text('View enrolled students'),
                  ),
                ),
                const SizedBox(height: 28),
                // ----- Announcements -----
                _sectionHeader(
                  title: 'Announcements',
                  addLabel: 'Post',
                  onAdd: _postAnnouncement,
                  isBusy: _isPostingAnnouncement,
                ),
                if (_announcements.isEmpty)
                  _emptyText('No announcements yet. Post one if a class is cancelled or rescheduled.')
                else
                  ..._announcements.map((announcement) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.campaign_outlined, color: AppColors.primary),
                          title: Text(announcement.message),
                          subtitle: Text(formatDateTime(announcement.createdAt)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteAnnouncement(announcement),
                          ),
                        ),
                      )),
                const SizedBox(height: 24),
                // ----- Ratings & Reviews -----
                Row(
                  children: [
                    const Text(
                      'Ratings & Reviews',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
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
                const SizedBox(height: 8),
                if (_ratings.isEmpty)
                  _emptyText('No reviews yet')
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
                const SizedBox(height: 24),
                // ----- Live classes -----
                _sectionHeader(
                  title: 'Live Classes',
                  addLabel: 'Schedule',
                  onAdd: _scheduleLiveClass,
                ),
                if (_liveClasses.isEmpty)
                  _emptyText('No live classes scheduled')
                else
                  ..._liveClasses.map((liveClass) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            Icons.videocam_outlined,
                            color: liveClass.isPast ? AppColors.textMuted : AppColors.primary,
                          ),
                          title: Text(liveClass.title),
                          subtitle: Text(
                            liveClass.isPast
                                ? '${formatDateTime(liveClass.scheduledAt)} (ended)'
                                : formatDateTime(liveClass.scheduledAt),
                          ),
                          onTap: () => _openMeetLink(liveClass.meetLink),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteLiveClass(liveClass),
                          ),
                        ),
                      )),
                const SizedBox(height: 24),
                // ----- Assignments -----
                _sectionHeader(
                  title: 'Assignments',
                  addLabel: 'Add Assignment',
                  onAdd: _addAssignment,
                ),
                if (_assignments.isEmpty)
                  _emptyText('No assignments yet')
                else
                  ..._assignments.map((assignment) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            Icons.assignment_outlined,
                            color: assignment.isOverdue ? AppColors.textMuted : AppColors.primary,
                          ),
                          title: Text(assignment.title),
                          subtitle: Text(
                            '${assignment.isOverdue ? 'Closed' : 'Due'} '
                            '${formatDateTime(assignment.dueAt)}\n'
                            'Tap to view student submissions',
                          ),
                          isThreeLine: true,
                          onTap: () => _openSubmissions(assignment),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteAssignment(assignment),
                          ),
                        ),
                      )),
                const SizedBox(height: 24),
                // ----- Videos -----
                _sectionHeader(
                  title: 'Videos',
                  addLabel: 'Add Video',
                  onAdd: _addVideo,
                  isBusy: _isUploadingVideo,
                ),
                if (_videos.isEmpty)
                  _emptyText('No videos yet')
                else
                  ..._videos.map((video) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.play_circle_outline, color: AppColors.primary),
                          title: Text(video.title),
                          onTap: () => _openVideo(video),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteVideo(video),
                          ),
                        ),
                      )),
                const SizedBox(height: 24),
                // ----- PDF materials -----
                _sectionHeader(
                  title: 'PDF Materials',
                  addLabel: 'Add PDF',
                  onAdd: _addMaterial,
                  isBusy: _isUploadingMaterial,
                ),
                if (_materials.isEmpty)
                  _emptyText('No materials yet')
                else
                  ..._materials.map((material) => Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
                          title: Text(material.title),
                          onTap: () => _openMaterial(material.fileUrl),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            onPressed: () => _deleteMaterial(material),
                          ),
                        ),
                      )),
              ],
            ),
    );
  }
}