import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'course_overview_page.dart';
import 'models/course.dart';
import 'student_course_page.dart';
import 'student_course_service.dart';
import 'widgets/course_tile.dart';

class ExploreCoursesTab extends StatefulWidget {
  /// Bumped whenever the student's enrollments change (e.g. after a purchase).
  final ValueNotifier<int> changeSignal;
  const ExploreCoursesTab({super.key, required this.changeSignal});

  @override
  State<ExploreCoursesTab> createState() => _ExploreCoursesTabState();
}

class _ExploreCoursesTabState extends State<ExploreCoursesTab> {
  final _service = StudentCourseService();
  final _searchController = TextEditingController();

  List<Course> _courses = [];
  Set<String> _enrolledIds = {};
  bool _isLoading = true;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
    widget.changeSignal.addListener(_load);
  }

  @override
  void dispose() {
    widget.changeSignal.removeListener(_load);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _service.fetchAllCourses(),
        _service.fetchEnrolledCourseIds(),
      ]);
      if (!mounted) return;
      setState(() {
        _courses = results[0] as List<Course>;
        _enrolledIds = results[1] as Set<String>;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Could not load courses. Check your internet connection.';
      });
    }
  }

  Future<void> _openCourse(Course course) async {
    final enrolled = _enrolledIds.contains(course.id);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => enrolled
            ? StudentCoursePage(course: course)
            : CourseOverviewPage(
                course: course,
                onEnrolled: () => widget.changeSignal.value++,
              ),
      ),
    );
    _load();
  }

  List<Course> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _courses;
    return _courses
        .where((c) =>
            c.title.toLowerCase().contains(q) ||
            c.description.toLowerCase().contains(q))
        .toList();
  }

  String _countText(int shown) {
    final q = _query.trim();
    if (q.isEmpty) {
      return '$shown course${shown == 1 ? '' : 's'} to explore';
    }
    return '$shown result${shown == 1 ? '' : 's'} for "$q"';
  }

  Widget _header(double hPad, bool large) {
    final showCount = !_isLoading && _error == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, large ? 28 : 18, hPad, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Find your next course',
            style: TextStyle(
              fontSize: large ? 30 : 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            showCount ? _countText(_filtered.length) : 'Learn live or at your own pace.',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search by title or topic',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stateMessage(IconData icon, String title, String subtitle, {VoidCallback? onRetry}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final courses = _filtered;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final contentWidth = width > 1100 ? 1100.0 : width;
        final hPad = contentWidth >= 600 ? 24.0 : 16.0;
        final useGrid = contentWidth >= 600;

        final slivers = <Widget>[
          SliverToBoxAdapter(child: _header(hPad, useGrid)),
        ];

        if (_isLoading) {
          slivers.add(const SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.only(top: 80),
              child: Center(child: CircularProgressIndicator()),
            ),
          ));
        } else if (_error != null) {
          slivers.add(SliverToBoxAdapter(
            child: _stateMessage(
              Icons.wifi_off_outlined,
              'No connection',
              _error!,
              onRetry: _load,
            ),
          ));
        } else if (courses.isEmpty) {
          slivers.add(SliverToBoxAdapter(
            child: _query.isEmpty
                ? _stateMessage(
                    Icons.menu_book_outlined,
                    'No courses yet',
                    'New courses will show up here as teachers publish them.',
                  )
                : _stateMessage(
                    Icons.search_off_outlined,
                    'No matches',
                    'Nothing matched "$_query". Try a different word.',
                  ),
          ));
        } else {
          Widget tile(int index) {
            final course = courses[index];
            return CourseTile(
              course: course,
              isEnrolled: _enrolledIds.contains(course.id),
              compact: !useGrid,
              onTap: () => _openCourse(course),
            );
          }

          slivers.add(SliverPadding(
            padding: EdgeInsets.fromLTRB(hPad, 0, hPad, 28),
            sliver: useGrid
                ? SliverGrid(
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 360,
                      mainAxisExtent: 300,
                      mainAxisSpacing: 18,
                      crossAxisSpacing: 18,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => tile(index),
                      childCount: courses.length,
                    ),
                  )
                : SliverList.separated(
                    itemCount: courses.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => tile(index),
                  ),
          ));
        }

        return RefreshIndicator(
          onRefresh: _load,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: slivers,
              ),
            ),
          ),
        );
      },
    );
  }
}