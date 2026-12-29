import 'package:oceanic/features/Telemedicine/data/datasource/telemedicine_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/policy/presentation/provider/policy_provider.dart';
import 'package:oceanic/presentation/widgets/drawer.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _showCardFront = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshProfileData();
    });
  }

  Future<void> _refreshProfileData() async {
    try {
      // Re-fetch the latest /auth/me user data
      await ref.read(authProvider.notifier).initialize();
    } catch (_) {}
  }

  /// Converts relative media paths into valid, loadable network URLs
  String? _resolveAbsolutePhotoUrl(String? photo) {
    if (photo == null || photo.trim().isEmpty) return null;

    final path = photo.trim();
    if (path.startsWith('https://') || path.startsWith('http://')) {
      return path;
    }

    final cleanPath = path
        .replaceFirst(RegExp(r'^/+'), '')
        .replaceFirst(RegExp(r'^media/', caseSensitive: false), '');

    return '$mediaBaseUrl/$cleanPath';
  }

  /// Formats Nigerian phone numbers to standard international +234 format
  String _formatPhoneNumber(String? phone) {
    if (phone == null || phone.trim().isEmpty) {
      return 'Phone number not available';
    }

    final clean = phone.trim().replaceAll(RegExp(r'[\s-]'), '');

    if (clean.startsWith('+234')) {
      return clean;
    } else if (clean.startsWith('234')) {
      return '+$clean';
    } else if (clean.startsWith('0')) {
      // Strips leading 0 and adds +234
      return '+234 ${clean.substring(1)}';
    } else {
      return '+234 $clean';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final authState = ref.watch(authProvider);
    final policyState = ref.watch(policyProvider);

    final user = authState.user;
    final card = policyState.card;
    final policy = policyState.policy;
    final dependants = policyState.dependants;

    // 1. Full Name Resolution
    final firstName = user?.firstName?.trim() ?? '';
    final lastName = user?.lastName?.trim() ?? '';
    final fullName = '$firstName $lastName'.trim().isNotEmpty
        ? '$firstName $lastName'.trim()
        : 'Valued Member';

    // 2. Email Resolution
    final email = user?.email?.trim().isNotEmpty == true
        ? user!.email!
        : 'Email not available';

    // 3. Member ID Resolution
    final memberId = user?.memberId?.trim().isNotEmpty == true
        ? user!.memberId!
        : (card?.memberId ?? policy?.memberId ?? '--');

    // 4. Plan Name Resolution
    String cleanPlanName(String? rawPlan) {
      if (rawPlan == null || rawPlan.trim().isEmpty) {
        return 'PLAN NOT AVAILABLE';
      }
      // Strips "(FAMILY OF 6)", "(INDIVIDUAL)", etc.
      return rawPlan.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
    }

    final rawPlan =
        user?.plan?.basePlanName ??
        user?.plan?.name ??
        user?.planName ??
        // card?.plan ??
        'PLAN NOT AVAILABLE';

    final plan = cleanPlanName(rawPlan);

    // 5. Phone Number Resolution with +234 Formatting
    final phoneNumber = _formatPhoneNumber(user?.phoneNumber);

    // 6. Photo Resolution
    final rawPhoto = (user?.profilePicture?.trim().isNotEmpty == true)
        ? user!.profilePicture
        : card?.photo;

    final profilePhotoUrl = _resolveAbsolutePhotoUrl(rawPhoto);

    debugPrint('📸 [ProfileScreen] Raw Photo: $rawPhoto');
    debugPrint('📸 [ProfileScreen] Resolved URL: $profilePhotoUrl');
    debugPrint('🔗 [ProfileScreen] verifyUrl: ${user?.verifyUrl}');

    return Scaffold(
      key: _scaffoldKey,
      drawer: const CustomDrawer(),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Ambient Top Glow Circle
            Positioned(
              top: -90.h,
              right: -80.w,
              child: Container(
                width: 220.r,
                height: 220.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: isDark ? 0.10 : 0.04),
                ),
              ),
            ),

            // Ambient Bottom Glow Circle
            Positioned(
              top: 420.h,
              left: -110.w,
              child: Container(
                width: 210.r,
                height: 210.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.secondary.withValues(
                    alpha: isDark ? 0.07 : 0.03,
                  ),
                ),
              ),
            ),

            // Content
            Column(
              children: [
                _buildTopBar(scheme: scheme, isDark: isDark),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refreshProfileData,
                    color: scheme.primary,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 100.h),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Profile Hero Card
                              _buildProfileHero(
                                scheme: scheme,
                                isDark: isDark,
                                fullName: fullName,
                                email: email,
                                memberId: memberId,
                                plan: plan,
                                dependantCount: dependants.length,
                                photo: profilePhotoUrl,
                              ),

                              SizedBox(height: 28.h),

                              // Digital Card Section Header
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildSectionHeader(
                                      title: 'Digital Member Card',
                                      subtitle: 'Your Oceanic membership card',
                                      scheme: scheme,
                                    ),
                                  ),
                                  SizedBox(width: 12.w),
                                  _buildCardToggle(
                                    scheme: scheme,
                                    isDark: isDark,
                                  ),
                                ],
                              ),

                              SizedBox(height: 14.h),

                              // Digital Member Card (Flip between Front & Back)
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 280),
                                switchInCurve: Curves.easeOut,
                                switchOutCurve: Curves.easeIn,
                                transitionBuilder: (child, animation) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.985,
                                        end: 1.0,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: _showCardFront
                                    ? _buildCardFront(
                                        fullName: fullName,
                                        memberId: memberId,
                                        plan: plan,
                                        photo: profilePhotoUrl,
                                        verifyUrl: user?.verifyUrl,
                                      )
                                    : _buildCardBack(),
                              ),

                              SizedBox(height: 28.h),

                              // Account Information Section
                              _buildSectionHeader(
                                title: 'Account Information',
                                subtitle: 'Your membership details at a glance',
                                scheme: scheme,
                              ),

                              SizedBox(height: 14.h),

                              _buildAccountInfoCard(
                                scheme: scheme,
                                isDark: isDark,
                                fullName: fullName,
                                email: email,
                                phoneNumber: phoneNumber,
                                memberId: memberId,
                                plan: plan,
                                dependantCount: dependants.length,
                              ),

                              SizedBox(height: 28.h),

                              // Help & Support Section
                              _buildSectionHeader(
                                title: 'Help & Support',
                                subtitle:
                                    'We are available when you need assistance',
                                scheme: scheme,
                              ),

                              SizedBox(height: 14.h),

                              _buildSupportCard(scheme: scheme, isDark: isDark),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TOP BAR
  // ============================================================

  Widget _buildTopBar({required ColorScheme scheme, required bool isDark}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 8.h),
      child: Row(
        children: [
          if (Navigator.of(context).canPop()) ...[
            _buildTopButton(
              icon: Icons.arrow_back_ios_new_rounded,
              scheme: scheme,
              isDark: isDark,
              onTap: () => Navigator.of(context).pop(),
            ),
            SizedBox(width: 14.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profile',
                  style: TextStyle(
                    fontSize: 20.sp,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  'Account & membership',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface.withValues(alpha: 0.50),
                  ),
                ),
              ],
            ),
          ),
          _buildTopButton(
            icon: Icons.menu_rounded,
            scheme: scheme,
            isDark: isDark,
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopButton({
    required IconData icon,
    required ColorScheme scheme,
    required bool isDark,
    VoidCallback? onTap,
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
              color: scheme.onSurface.withValues(alpha: isDark ? 0.09 : 0.055),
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

  // ============================================================
  // PROFILE HERO
  // ============================================================

  Widget _buildProfileHero({
    required ColorScheme scheme,
    required bool isDark,
    required String fullName,
    required String email,
    required String memberId,
    required String plan,
    required int dependantCount,
    required String? photo,
  }) {
    final gradientEnd = Color.lerp(scheme.primary, scheme.secondary, 0.27)!;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26.r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, gradientEnd],
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.primary.withValues(alpha: isDark ? 0.16 : 0.22),
            blurRadius: 26.r,
            offset: Offset(0, 8.h),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -55.r,
            right: -40.r,
            child: Container(
              width: 170.r,
              height: 170.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            right: 16.w,
            bottom: -35.h,
            child: Icon(
              Icons.person_rounded,
              size: 130.r,
              color: Colors.white.withValues(alpha: 0.055),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(19.r),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProfilePhoto(photo: photo, fullName: fullName),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MEMBER PROFILE',
                            style: TextStyle(
                              fontSize: 9.sp,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.68),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            fullName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 18.sp,
                              height: 1.15,
                              letterSpacing: -0.3,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              color: Colors.white.withValues(alpha: 0.76),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        Icons.verified_user_outlined,
                        size: 18.r,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20.h),
                Container(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.13),
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    Expanded(
                      child: _buildHeroStat(
                        label: 'Member ID',
                        value: memberId,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: _buildHeroStat(label: 'Plan', value: plan),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                _buildHeroStat(
                  label: 'Beneficiaries',
                  value:
                      '$dependantCount ${dependantCount == 1 ? 'beneficiary' : 'beneficiaries'}',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilePhoto({
    required String? photo,
    required String fullName,
  }) {
    final initial = fullName.trim().isNotEmpty
        ? fullName.trim()[0].toUpperCase()
        : 'M';

    return Container(
      width: 62.r,
      height: 62.r,
      padding: EdgeInsets.all(2.r),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.8),
          width: 1.5.r,
        ),
      ),
      child: ClipOval(
        child: photo != null && photo.isNotEmpty
            ? Image.network(
                photo,
                fit: BoxFit.cover,
                width: 60.r,
                height: 60.r,
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('Photo failed: $error');
                  return _buildProfileInitial(initial);
                },
              )
            : _buildProfileInitial(initial),
      ),
    );
  }

  Widget _buildProfileInitial(String initial) {
    return Container(
      alignment: Alignment.center,
      color: Colors.white.withValues(alpha: 0.14),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: 21.sp,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildHeroStat({required String label, required String value}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.sp,
              color: Colors.white.withValues(alpha: 0.62),
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION HEADER
  // ============================================================

  Widget _buildSectionHeader({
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
            fontWeight: FontWeight.w800,
            letterSpacing: -0.25,
            color: scheme.onSurface,
          ),
        ),
        SizedBox(height: 3.h),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 11.5.sp,
            height: 1.35,
            color: scheme.onSurface.withValues(alpha: 0.50),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // CARD TOGGLE
  // ============================================================

  Widget _buildCardToggle({required ColorScheme scheme, required bool isDark}) {
    return Container(
      padding: EdgeInsets.all(2.5.r),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(13.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildCardSideButton(
            title: 'Front',
            isSelected: _showCardFront,
            scheme: scheme,
            onTap: () => setState(() => _showCardFront = true),
          ),
          _buildCardSideButton(
            title: 'Back',
            isSelected: !_showCardFront,
            scheme: scheme,
            onTap: () => setState(() => _showCardFront = false),
          ),
        ],
      ),
    );
  }

  Widget _buildCardSideButton({
    required String title,
    required bool isSelected,
    required ColorScheme scheme,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          decoration: BoxDecoration(
            color: isSelected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 10.sp,
              fontWeight: FontWeight.w700,
              color: isSelected
                  ? scheme.onPrimary
                  : scheme.onSurface.withValues(alpha: 0.55),
            ),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DIGITAL CARD FRONT
  // ============================================================

  Widget _buildCardFront({
    required String fullName,
    required String memberId,
    required String plan,
    required String? photo,
    String? verifyUrl,
    String validity = '--',
  }) {
    const navy = Color(0xFF1B2A5B);
    const pillBlue = Color(0xFF1F78BF);
    const cyanBar = Color(0xFF23A8DA);

    return Container(
      key: const ValueKey('front'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18.r),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF9FBFD), Color(0xFFF3F7FB)],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20.r,
            offset: Offset(0, 7.h),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 13.h, 14.w, 12.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header: Logo + Company Name + MEMBER CARD Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 34.r,
                      height: 34.r,
                      padding: EdgeInsets.all(2.r),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: navy.withValues(alpha: 0.25),
                          width: 0.8,
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            Icons.health_and_safety_rounded,
                            size: 20.r,
                            color: navy,
                          );
                        },
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'OCEANIC HEALTH',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.2,
                              color: navy,
                            ),
                          ),
                          Text(
                            'MANAGEMENT LIMITED',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5.sp,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.3,
                              color: navy,
                            ),
                          ),
                          Text(
                            'Health Maintenance Organization - HM0038',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 6.4.sp,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF2D3748),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 11.w,
                        vertical: 7.h,
                      ),
                      decoration: BoxDecoration(
                        color: pillBlue,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Text(
                        'MEMBER CARD',
                        style: TextStyle(
                          fontSize: 9.8.sp,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 13.h),

                // Body: Portrait on left + Details & QR on right
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Beveled silver portrait frame
                    Container(
                      width: 92.w,
                      height: 108.h,
                      padding: EdgeInsets.all(2.5.r),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12.r),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFE3E6EC),
                            Color(0xFF9EA4B0),
                            Color(0xFFDFE3EA),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 6.r,
                            offset: Offset(0, 2.h),
                          ),
                        ],
                      ),
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F3F8),
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        child: photo != null && photo.isNotEmpty
                            ? Image.network(
                                photo,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  debugPrint('Card photo failed: $error');
                                  return Icon(
                                    Icons.person_outline_rounded,
                                    size: 42.r,
                                    color: Colors.grey.shade400,
                                  );
                                },
                              )
                            : Icon(
                                Icons.person_outline_rounded,
                                size: 42.r,
                                color: Colors.grey.shade400,
                              ),
                      ),
                    ),

                    SizedBox(width: 12.w),

                    // Member details + bottom-right QR code
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NAME:',
                            style: TextStyle(
                              fontSize: 9.sp,
                              height: 1.1,
                              fontWeight: FontWeight.w800,
                              color: navy,
                            ),
                          ),
                          SizedBox(height: 1.h),
                          Text(
                            fullName.trim().isEmpty
                                ? 'VALUED MEMBER'
                                : fullName.trim().toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.2,
                              color: navy,
                            ),
                          ),
                          SizedBox(height: 7.h),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildCardDetailLine(
                                      label: 'ID NO:',
                                      value: memberId,
                                      color: navy,
                                    ),
                                    SizedBox(height: 4.5.h),
                                    _buildCardDetailLine(
                                      label: 'PLAN:',
                                      value: plan.toUpperCase(),
                                      color: navy,
                                    ),
                                    SizedBox(height: 4.5.h),
                                    _buildCardDetailLine(
                                      label: 'VALIDITY:',
                                      value: validity,
                                      color: navy,
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Container(
                                width: 54.r,
                                height: 54.r,
                                padding: EdgeInsets.all(4.r),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(5.r),
                                  border: Border.all(
                                    color: const Color(0xFFD5DCE6),
                                    width: 0.9,
                                  ),
                                ),
                                child:
                                    (verifyUrl != null &&
                                        verifyUrl.trim().isNotEmpty)
                                    ? QrImageView(
                                        data: verifyUrl.trim(),
                                        version: QrVersions.auto,
                                        padding: EdgeInsets.zero,
                                        backgroundColor: Colors.white,
                                      )
                                    : Icon(
                                        Icons.qr_code_2_rounded,
                                        size: 32.r,
                                        color: Colors.grey.shade400,
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bottom Cyan + Gold Stripes
          Container(height: 14.h, color: cyanBar),
          Container(
            height: 4.5.h,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFFA0781B),
                  Color(0xFFF2D06B),
                  Color(0xFFB38620),
                ],
              ),
            ),
          ),
          Container(height: 5.h, color: Colors.white),
        ],
      ),
    );
  }

  Widget _buildCardDetailLine({
    required String label,
    required String value,
    required Color color,
  }) {
    final displayValue = value.trim().isEmpty ? '--' : value.trim();
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label ',
            style: TextStyle(
              fontSize: 9.8.sp,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          TextSpan(
            text: displayValue,
            style: TextStyle(
              fontSize: 9.8.sp,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  // ============================================================
  // DIGITAL CARD BACK
  // ============================================================

  Widget _buildCardBack() {
    const navy = Color(0xFF1B2A5B);
    const bodyText = Color(0xFF2B2F3A);
    const goldTop = Color(0xFFFFB300);
    const cyanStripe = Color(0xFF00AEF0);

    return Container(
      key: const ValueKey('back'),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAFC),
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 20.r,
            offset: Offset(0, 7.h),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle wave watermark across the back of the card
          Positioned.fill(
            child: CustomPaint(painter: _CardWaveWatermarkPainter()),
          ),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top Amber/Gold + Cyan Stripes
              Container(height: 16.h, color: goldTop),
              Container(height: 3.5.h, color: Colors.white),
              Container(height: 11.h, color: cyanStripe),

              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 14.h),
                child: Column(
                  children: [
                    Text.rich(
                      TextSpan(
                        style: TextStyle(
                          fontSize: 10.2.sp,
                          height: 1.38,
                          color: bodyText,
                          fontWeight: FontWeight.w500,
                        ),
                        children: const [
                          TextSpan(
                            text: 'The bearer of this card has subscribed to ',
                          ),
                          TextSpan(
                            text:
                                'Oceanic Health Management Limited healthcare plan.',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: navy,
                            ),
                          ),
                          TextSpan(
                            text:
                                ' It entitles the bearer to receive medical care from the chosen primary healthcare provider and emergency care at any Oceanic Health registered provider.',
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: 12.h),

                    Text(
                      'If found, please return to:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.8.sp,
                        fontWeight: FontWeight.w800,
                        color: navy,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '266, Murtala Muhammed Way, Alagomeji, Yaba,\nLagos State.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.6.sp,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: bodyText,
                      ),
                    ),

                    SizedBox(height: 12.h),

                    Text(
                      'For emergencies and complaint:',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.8.sp,
                        fontWeight: FontWeight.w800,
                        color: navy,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Call: 02013300300\nE-mail: hmo@oceanichealthng.com\nWeb: oceanichealth.com',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.6.sp,
                        height: 1.38,
                        fontWeight: FontWeight.w500,
                        color: bodyText,
                      ),
                    ),

                    SizedBox(height: 16.h),

                    // Dual Authorized Signatures
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildSignatureBlock(variant: 0, labelColor: navy),
                        _buildSignatureBlock(variant: 1, labelColor: navy),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSignatureBlock({
    required int variant,
    required Color labelColor,
  }) {
    return SizedBox(
      width: 112.w,
      child: Column(
        children: [
          SizedBox(
            height: 24.h,
            width: 96.w,
            child: CustomPaint(painter: _SignaturePainter(variant: variant)),
          ),
          Container(height: 1.2, color: const Color(0xFF222533)),
          SizedBox(height: 3.h),
          Text(
            'Authorized Signature',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 8.5.sp,
              fontWeight: FontWeight.w800,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ACCOUNT INFORMATION CARD
  // ============================================================

  Widget _buildAccountInfoCard({
    required ColorScheme scheme,
    required bool isDark,
    required String fullName,
    required String email,
    required String phoneNumber,
    required String memberId,
    required String plan,
    required int dependantCount,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.07 : 0.03),
            blurRadius: 14.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildAccountRow(
            icon: Icons.person_outline_rounded,
            label: 'Full name',
            value: fullName,
            scheme: scheme,
          ),
          _divider(scheme),
          _buildAccountRow(
            icon: Icons.email_outlined,
            label: 'Email',
            value: email,
            scheme: scheme,
          ),
          _divider(scheme),
          _buildAccountRow(
            icon: Icons.phone_outlined,
            label: 'Phone number',
            value: phoneNumber,
            scheme: scheme,
          ),
          _divider(scheme),
          _buildAccountRow(
            icon: Icons.badge_outlined,
            label: 'Member ID',
            value: memberId,
            scheme: scheme,
          ),
          _divider(scheme),
          _buildAccountRow(
            icon: Icons.health_and_safety_outlined,
            label: 'Plan',
            value: plan,
            scheme: scheme,
          ),
          _divider(scheme),
          _buildAccountRow(
            icon: Icons.people_outline_rounded,
            label: 'Beneficiaries',
            value: dependantCount.toString(),
            scheme: scheme,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountRow({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme scheme,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Row(
        children: [
          Container(
            width: 36.r,
            height: 36.r,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(11.r),
            ),
            child: Icon(icon, size: 17.r, color: scheme.primary),
          ),
          SizedBox(width: 11.w),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11.2.sp,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface.withValues(alpha: 0.52),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 11.5.sp,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(ColorScheme scheme) {
    return Divider(height: 1, color: scheme.onSurface.withValues(alpha: 0.055));
  }

  // ============================================================
  // SUPPORT CARD
  // ============================================================

  Widget _buildSupportCard({
    required ColorScheme scheme,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.07 : 0.03),
            blurRadius: 14.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44.r,
                height: 44.r,
                decoration: BoxDecoration(
                  color: scheme.secondary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13.r),
                ),
                child: Icon(
                  Icons.headset_mic_outlined,
                  size: 21.r,
                  color: scheme.secondary,
                ),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Customer Care',
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      'Emergency care, authorizations & enquiries',
                      style: TextStyle(
                        fontSize: 10.2.sp,
                        color: scheme.onSurface.withValues(alpha: 0.50),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(13.r),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.055),
              borderRadius: BorderRadius.circular(15.r),
            ),
            child: Column(
              children: [
                _buildSupportRow(
                  icon: Icons.call_outlined,
                  label: '24/7 Call Center',
                  value: '02013300300',
                  scheme: scheme,
                ),
                SizedBox(height: 10.h),
                _buildSupportRow(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: 'hmo@oceanichealthng.com',
                  scheme: scheme,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportRow({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme scheme,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16.r, color: scheme.primary),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 9.2.sp,
                  color: scheme.onSurface.withValues(alpha: 0.48),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: 10.8.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// CARD CUSTOM PAINTERS (WATERMARK & SIGNATURES)
// ============================================================

class _CardWaveWatermarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9EB4C8).withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (var i = -2; i < 10; i++) {
      final yBase = size.height * (i / 8.0);
      final path = Path()..moveTo(0, yBase);
      path.cubicTo(
        size.width * 0.25,
        yBase - 24,
        size.width * 0.50,
        yBase + 26,
        size.width * 0.78,
        yBase - 14,
      );
      path.quadraticBezierTo(
        size.width * 0.92,
        yBase - 26,
        size.width,
        yBase + 8,
      );
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter({required this.variant});
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1F2430)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    if (variant == 0) {
      path.moveTo(size.width * 0.12, size.height * 0.85);
      path.cubicTo(
        size.width * 0.20,
        size.height * 0.15,
        size.width * 0.36,
        size.height * 0.15,
        size.width * 0.28,
        size.height * 0.82,
      );
      path.cubicTo(
        size.width * 0.34,
        size.height * 0.35,
        size.width * 0.44,
        size.height * 0.75,
        size.width * 0.52,
        size.height * 0.58,
      );
      path.quadraticBezierTo(
        size.width * 0.68,
        size.height * 0.68,
        size.width * 0.88,
        size.height * 0.62,
      );
    } else {
      path.moveTo(size.width * 0.15, size.height * 0.80);
      path.cubicTo(
        size.width * 0.28,
        size.height * 0.10,
        size.width * 0.45,
        size.height * 0.25,
        size.width * 0.34,
        size.height * 0.82,
      );
      path.cubicTo(
        size.width * 0.46,
        size.height * 0.55,
        size.width * 0.58,
        size.height * 0.35,
        size.width * 0.72,
        size.height * 0.48,
      );
      path.quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.18,
        size.width * 0.88,
        size.height * 0.42,
      );
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) =>
      oldDelegate.variant != variant;
}
