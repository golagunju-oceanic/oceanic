import 'package:oceanic/core/theme/appearance_sheet.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_config.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_booking_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/telemedicine_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/telemedicine_push.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/consultation_alert_banner.dart';
import 'package:oceanic/features/auth/data/models/user_models.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:oceanic/features/doctor/presentation/screens/doctor_appointments_screen.dart';
import 'package:oceanic/features/health_provider/presentation/views/health_provider.dart';
import 'package:oceanic/features/medical-request/presentation/view/medication_view.dart';
import 'package:oceanic/features/policy/presentation/view/policy_details.dart';
import 'package:oceanic/features/wellness/presentation/screens/wellness_screen.dart';
import 'package:oceanic/main.dart';
import 'package:oceanic/features/authorization/presentation/view/authorization_screen.dart';
import 'package:oceanic/presentation/features/home/view/health_record.dart';
import 'package:oceanic/presentation/widgets/drawer.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ScrollController _scrollController = ScrollController();
  late final PageController _pageController;

  Timer? _bannerTimer;
  int _currentBanner = 0;

  final List<Map<String, String>> _banners = [
    {
      'title': 'Sustaining Your Peace',
      'subtitle': 'Comprehensive health coverage tailored to fit your life.',
      'image': 'assets/images/banner1.jpg',
    },
    {
      'title': 'Personalized Care Always',
      'subtitle': 'High-quality healthcare with empathy, trust, and integrity.',
      'image': 'assets/images/banner2.jpg',
    },
    {
      'title': 'Your Health Matters',
      'subtitle': 'Access quality medical services wherever you are.',
      'image': 'assets/images/banner3.jpg',
    },
  ];

  // ============================================================
  // FIXED WELLNESS ACCESS (Matches "CERULEAN (FAMILY OF 6)" & "Cerulean")
  // ============================================================

  // 1. Checks if the plan name contains CERULEAN or ADMIRAL
  bool _canAccessWellness(UserModel? user) {
    if (user == null || user.plan == null) return false;
    final name = user.plan!.name.toUpperCase();
    final baseName = (user.plan!.basePlanName ?? '').toUpperCase();
    return name.contains('CERULEAN') ||
        name.contains('ADMIRAL') ||
        baseName.contains('CERULEAN') ||
        baseName.contains('ADMIRAL');
  }

  // 2. Resolves the full URL
  String? _resolveProfilePictureUrl(UserModel? user) {
    return user?.fullProfilePictureUrl;
  }
  // ============================================================
  // RESOLVE REMOTE IMAGE URL (Handles relative path & full URL)
  // ============================================================

  @override
  void initState() {
    super.initState();

    _pageController = PageController(viewportFraction: 0.92);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initTelemedicineSocket();
      TelemedicinePush.instance.homeReady();
      askForAppearanceOnce(context);

      final user = ref.read(authProvider).user;
      final isDoctor = user?.role.toUpperCase() == 'DOCTOR';

      if (!isDoctor) {
        _startBannerTimer();
        ref
            .read(telemedicineBookingViewModelProvider)
            .fetchAppointments(isDoctor: false);
      }
    });
  }

  Future<void> _onRefresh() async {
    final user = ref.read(authProvider).user;
    final isDoctor = user?.role.toUpperCase() == 'DOCTOR';

    if (!isDoctor) {
      // Refreshes dashboard data from backend & updates Hive
      await ref.read(dashboardViewModelProvider.notifier).refreshDashboard();

      // Also refreshes telemedicine appointments on pull-to-refresh
      await ref
          .read(telemedicineBookingViewModelProvider)
          .fetchAppointments(isDoctor: false);
    }
  }

void _initTelemedicineSocket() {
  final auth = ref.read(authProvider);
  final user = auth.user;
  final token = auth.token;

  if (user == null || token == null || token.isEmpty) {
    debugPrint('⏳ Telemedicine: waiting for login');
    return;
  }

  CallNotificationService.initSocket(
    baseUrl: telemedicineServerUrl,
    token: token,
    role: user.role.toUpperCase() == 'DOCTOR' ? 'doctor' : 'member',
    navigatorKey: navigatorKey,
  );
}

  void _startBannerTimer() {
    _bannerTimer?.cancel();

    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pageController.hasClients) return;

      final nextPage = (_currentBanner + 1) % _banners.length;

      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _navigateTo(Widget destination) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => destination));
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _pageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((s) => s.user?.id), (previous, next) {
      if (next != null && next != previous) _initTelemedicineSocket();
    });
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isDoctor = user?.role.toUpperCase() == 'DOCTOR';

    // Doctor redirection
    if (isDoctor) {
      return const DoctorAppointmentsScreen();
    }

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bookingVm = ref.watch(telemedicineBookingViewModelProvider);

    // Any authenticated user reaching this screen is an enrollee
    final showWellness = _canAccessWellness(user);

    final visibleMenuItems = <Map<String, dynamic>>[
      {
        'icon': Icons.shield_outlined,
        'title': 'Policy Details',
        'subtitle': 'View your health benefits',
        'route': const PolicyDetailsScreen(),
      },
      {
        'icon': Icons.assignment_turned_in_outlined,
        'title': 'Authorizations',
        'subtitle': 'Track treatment approvals',
        'route': const AuthorizationScreen(),
      },
      {
        'icon': Icons.folder_shared_outlined,
        'title': 'Health Records',
        'subtitle': 'Medical history & reports',
        'route': const HealthRecord(),
      },
      {
        'icon': Icons.video_camera_front_outlined,
        'title': 'Telemedicine',
        'subtitle': 'Consult a doctor online',
        'route': const TelemedicineHubScreen(),
      },
      {
        'icon': Icons.medication_liquid_outlined,
        'title': 'Medication',
        'subtitle': 'Request prescribed drugs',
        'route': const MedicalRequest(),
      },
      {
        'icon': Icons.local_hospital_outlined,
        'title': 'Find a Provider',
        'subtitle': 'Locate healthcare providers',
        'route': const HealthProvider(),
      },
      if (showWellness)
        {
          'icon': Icons.spa_outlined,
          'title': 'Wellness',
          'subtitle': 'Gym, swimming & spa benefits',
          'route': const WellnessScreen(),
        },
    ];

    final rawName = user?.lastName ?? '';
    final displayName = rawName.trim().isEmpty ? 'Member' : rawName.trim();
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : 'M';
    final photoUrl = _resolveProfilePictureUrl(user);

    return Scaffold(
      key: _scaffoldKey,
      drawer: const CustomDrawer(),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Background subtle glow circles
            Positioned(
              top: -90.h,
              right: -80.w,
              child: Container(
                width: 220.r,
                height: 220.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: isDark ? 0.12 : 0.05),
                ),
              ),
            ),
            Positioned(
              top: 220.h,
              left: -100.w,
              child: Container(
                width: 200.r,
                height: 200.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.secondary.withValues(
                    alpha: isDark ? 0.08 : 0.04,
                  ),
                ),
              ),
            ),

            RefreshIndicator(
              onRefresh: _onRefresh,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 110.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Header with Network Image Avatar
                              _buildHeader(
                                scheme: scheme,
                                isDark: isDark,
                                displayName: displayName,
                                initial: initial,
                                photoUrl: photoUrl,
                              ),

                              SizedBox(height: 16.h),

                              // 2. 5-Minute Consultation Alert Banner
                              if (bookingVm.appointments.isNotEmpty) ...[
                                for (final apt in bookingVm.appointments)
                                  ConsultationAlertBanner(
                                    appointment: apt,
                                    isDoctor: false,
                                  ),
                              ],

                              // 3. Hero Card
                              _buildHeroCard(scheme: scheme, isDark: isDark),

                              SizedBox(height: 16.h),

                              // 4. Quick Access Bar
                              _buildQuickAccess(scheme: scheme, isDark: isDark),

                              SizedBox(height: 26.h),

                              // 5. Health Highlights
                              _buildSectionTitle(
                                title: 'Health Highlights',
                                subtitle:
                                    'Updates and useful health information',
                                scheme: scheme,
                              ),

                              SizedBox(height: 12.h),

                              _buildBannerSlider(
                                scheme: scheme,
                                isDark: isDark,
                              ),

                              SizedBox(height: 26.h),

                              // 6. Services Grid (Displays Wellness Card)
                              _buildSectionTitle(
                                title: 'Services',
                                subtitle: 'Everything you need, in one place',
                                scheme: scheme,
                              ),

                              SizedBox(height: 12.h),

                              _buildServicesGrid(
                                scheme: scheme,
                                isDark: isDark,
                                menuItems: visibleMenuItems,
                              ),
                            ],
                          ),
                        ),
                      ),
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

  Widget _buildHeader({
    required ColorScheme scheme,
    required bool isDark,
    required String displayName,
    required String initial,
    required String? photoUrl,
  }) {
    return Row(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            borderRadius: BorderRadius.circular(50.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44.r,
                    height: 44.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          scheme.primary,
                          Color.lerp(scheme.primary, scheme.secondary, 0.40)!,
                        ],
                      ),
                    ),
                    // ✅ FIXED: Loads remote photo from server, falls back to Initial
                    child: photoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(50.r),
                            child: Image.network(
                              photoUrl,
                              width: 44.r,
                              height: 44.r,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                  initial,
                                  style: TextStyle(
                                    color: scheme.onPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16.sp,
                                  ),
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              initial,
                              style: TextStyle(
                                color: scheme.onPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 16.sp,
                              ),
                            ),
                          ),
                  ),
                  SizedBox(width: 10.w),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hello,',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w500,
                          color: scheme.onSurface.withValues(alpha: 0.55),
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Row(
                        children: [
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: 140.w),
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          SizedBox(width: 3.w),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18.r,
                            color: scheme.onSurface.withValues(alpha: 0.45),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        _buildHeaderButton(
          icon: Icons.search_rounded,
          scheme: scheme,
          isDark: isDark,
          onTap: () {},
        ),
        SizedBox(width: 8.w),
        _buildHeaderButton(
          icon: Icons.menu_rounded,
          scheme: scheme,
          isDark: isDark,
          onTap: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ],
    );
  }

  Widget _buildHeaderButton({
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15.r),
        child: Container(
          width: 42.r,
          height: 42.r,
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(
              color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.035),
                blurRadius: 10.r,
                offset: Offset(0, 3.h),
              ),
            ],
          ),
          child: Icon(icon, size: 20.r, color: scheme.onSurface),
        ),
      ),
    );
  }

  Widget _buildHeroCard({required ColorScheme scheme, required bool isDark}) {
    final secondGradientColor = Color.lerp(
      scheme.primary,
      scheme.secondary,
      isDark ? 0.22 : 0.28,
    )!;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, secondGradientColor],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: isDark ? 0.18 : 0.24),
            blurRadius: 24.r,
            offset: Offset(0, 8.h),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -50.r,
            right: -35.r,
            child: Container(
              width: 150.r,
              height: 150.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            right: 20.w,
            bottom: -24.h,
            child: Icon(
              Icons.health_and_safety_rounded,
              size: 110.r,
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(19.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 10.w,
                        vertical: 6.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(50.r),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.10),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            size: 13.r,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5.w),
                          Text(
                            'Oceanic Health',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      width: 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        Icons.health_and_safety_outlined,
                        size: 19.r,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18.h),
                Text(
                  'Your health,\none place.',
                  style: TextStyle(
                    fontSize: 23.sp,
                    height: 1.12,
                    letterSpacing: -0.4,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 7.h),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 240.w),
                  child: Text(
                    'Access your plan, medical records, providers and virtual care whenever you need them.',
                    style: TextStyle(
                      fontSize: 11.8.sp,
                      height: 1.4,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                SizedBox(height: 18.h),
                SizedBox(
                  height: 40.h,
                  child: ElevatedButton(
                    onPressed: () => _navigateTo(const PolicyDetailsScreen()),
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: Colors.white,
                      foregroundColor: scheme.primary,
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View my policy',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(Icons.arrow_forward_rounded, size: 16.r),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccess({
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 13.h),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.035),
            blurRadius: 16.r,
            offset: Offset(0, 5.h),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildQuickAction(
              icon: Icons.video_camera_front_outlined,
              label: 'Telemedicine',
              color: scheme.primary,
              onTap: () => _navigateTo(const TelemedicineHubScreen()),
            ),
          ),
          _buildVerticalDivider(scheme),
          Expanded(
            child: _buildQuickAction(
              icon: Icons.local_hospital_outlined,
              label: 'Provider',
              color: scheme.secondary,
              onTap: () => _navigateTo(const HealthProvider()),
            ),
          ),
          _buildVerticalDivider(scheme),
          Expanded(
            child: _buildQuickAction(
              icon: Icons.folder_shared_outlined,
              label: 'Records',
              color: scheme.tertiary,
              onTap: () => _navigateTo(const HealthRecord()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 2.h),
          child: Column(
            children: [
              Container(
                width: 40.r,
                height: 40.r,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(icon, size: 20.r, color: color),
              ),
              SizedBox(height: 7.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerticalDivider(ColorScheme scheme) {
    return Container(
      height: 48.h,
      width: 1.w,
      margin: EdgeInsets.symmetric(horizontal: 2.w),
      color: scheme.onSurface.withValues(alpha: 0.07),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    required ColorScheme scheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17.sp,
            height: 1.15,
            letterSpacing: -0.2,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 11.5.sp,
            height: 1.35,
            fontWeight: FontWeight.w400,
            color: scheme.onSurface.withValues(alpha: 0.52),
          ),
        ),
      ],
    );
  }

  Widget _buildBannerSlider({
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Column(
      children: [
        SizedBox(
          height: 150.h,
          child: PageView.builder(
            controller: _pageController,
            itemCount: _banners.length,
            onPageChanged: (index) => setState(() => _currentBanner = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: EdgeInsets.only(right: 8.w),
                child: _buildBannerCard(
                  banner: _banners[index],
                  isDark: isDark,
                ),
              );
            },
          ),
        ),
        SizedBox(height: 9.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_banners.length, (index) {
            final selected = _currentBanner == index;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              margin: EdgeInsets.symmetric(horizontal: 2.5.w),
              width: selected ? 18.w : 5.5.r,
              height: 5.5.r,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20.r),
                color: selected
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.15),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildBannerCard({
    required Map<String, String> banner,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.13 : 0.07),
            blurRadius: 16.r,
            offset: Offset(0, 6.h),
          ),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(banner['image']!, fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  Colors.black.withValues(alpha: 0.80),
                  Colors.black.withValues(alpha: 0.30),
                  Colors.transparent,
                ],
                stops: const [0, 0.60, 1],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(15.r),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  banner['title']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.sp,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4.h),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 240.w),
                  child: Text(
                    banner['subtitle']!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.sp,
                      height: 1.35,
                      fontWeight: FontWeight.w400,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesGrid({
    required ColorScheme scheme,
    required bool isDark,
    required List<Map<String, dynamic>> menuItems,
  }) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: menuItems.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.w,
        mainAxisSpacing: 12.h,
        childAspectRatio: 1.04,
      ),
      itemBuilder: (context, index) {
        return _buildServiceCard(
          item: menuItems[index],
          index: index,
          scheme: scheme,
          isDark: isDark,
        );
      },
    );
  }

  Widget _buildServiceCard({
    required Map<String, dynamic> item,
    required int index,
    required ColorScheme scheme,
    required bool isDark,
  }) {
    final color = _serviceColor(index, scheme);
    final destination = item['route'] as Widget;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20.r),
        onTap: () => _navigateTo(destination),
        child: Ink(
          padding: EdgeInsets.all(13.r),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.035),
                blurRadius: 14.r,
                offset: Offset(0, 5.h),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 42.r,
                    height: 42.r,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(13.r),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      size: 20.r,
                      color: color,
                    ),
                  ),
                  Container(
                    width: 27.r,
                    height: 27.r,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.045),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 15.r,
                      color: scheme.onSurface.withValues(alpha: 0.40),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                item['title'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5.sp,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.1,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                item['subtitle'] as String,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  height: 1.3,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurface.withValues(alpha: 0.52),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _serviceColor(int index, ColorScheme scheme) {
    switch (index % 6) {
      case 0:
        return scheme.primary;
      case 1:
        return scheme.secondary;
      case 2:
        return scheme.tertiary;
      case 3:
        return Color.lerp(scheme.primary, scheme.secondary, 0.50)!;
      case 4:
        return Color.lerp(scheme.secondary, scheme.tertiary, 0.35)!;
      case 5:
      default:
        return Color.lerp(scheme.primary, scheme.tertiary, 0.30)!;
    }
  }
}
