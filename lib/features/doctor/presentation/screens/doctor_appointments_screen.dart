import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/chat_message_model.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/chat_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/connected_call_screen.dart';
import 'package:oceanic/features/auth/presentations/provider/auth_provider.dart';
import 'package:oceanic/features/auth/presentations/screen/auth_screen.dart';
import 'package:oceanic/features/auth/presentations/state/auth_state.dart';
import 'package:oceanic/features/doctor/data/model/doctor_model.dart';
import 'package:oceanic/features/doctor/presentation/providers/doctor_providers.dart';
import 'package:oceanic/features/doctor/presentation/screens/temporary_password_screen.dart';
import 'package:oceanic/features/doctor/presentation/viewmodel/doctor_viewmodel.dart';
import 'package:oceanic/presentation/widgets/change_password_sheet.dart';

class DoctorAppointmentsScreen extends ConsumerStatefulWidget {
  const DoctorAppointmentsScreen({super.key});

  @override
  ConsumerState<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState
    extends ConsumerState<DoctorAppointmentsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();

    // 1. Load initial dashboard data on launch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _mustChangePassword(ref.read(authProvider))) return;
      ref.read(doctorViewModelProvider).loadDashboard();
    });

    // 2. Real-Time Listener: Auto-refresh when an enrollee books
    CallNotificationService.onAppointmentBooked.listen((_) {
      ref.read(doctorViewModelProvider).loadDashboard();
    });

    // 3. Real-Time Listener: Increment unread badge when a patient sends a message
    CallNotificationService.onNewChatMessage.listen((data) {
      final msg = ChatMessageModel.fromJson(data);
      if (msg.senderType == 'ENROLLEE') {
        ref.read(doctorViewModelProvider).incrementUnreadCount();
      }
    });
  }

  static bool _mustChangePassword(AuthState auth) =>
      auth.user?.mustChangePassword ?? false;

  // --- Actions ---

  void _callPatient(AppointmentModel appointment) {
    final callVm = ref.read(telemedicineViewModelProvider);
    callVm.startCallRing(appointment.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConnectedCallScreen(
          viewModel: callVm,
          isVideo: appointment.isVideo,
          isDoctor: true,
        ),
      ),
    );
  }

  void _openChat({
    AppointmentModel? appointment,
    String? enrolleeId,
    String? peerName,
  }) {
    final doctor = ref.read(doctorViewModelProvider).profile;
    ref.read(doctorViewModelProvider).clearUnreadCount();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          appointment: appointment,
          doctorId: doctor?.id ?? appointment?.doctorId,
          enrolleeId: enrolleeId ??
              appointment?.patient?.memberId ??
              appointment?.patientId,
          peerName: peerName ?? appointment?.patient?.fullName ?? 'Patient',
          appointmentId: appointment?.id,
          isDoctor: true,
        ),
      ),
    );
  }

  void _approveAppointment(AppointmentModel appointment) {
    // 1. Emit real-time approval over Socket.IO (updates DB and notifies patient instantly)
    CallNotificationService.socket?.emit("approve_appointment", {
      'appointmentId': appointment.id,
    });

    // 2. Refresh local dashboard
    ref.read(doctorViewModelProvider).loadDashboard();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green,
        content: Text(
          "Consultation with ${appointment.patient?.fullName ?? 'Patient'} approved!",
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: Colors.redAccent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.logout_rounded,
                color: Colors.redAccent,
                size: 20.r,
              ),
            ),
            SizedBox(width: 10.w),
            Text(
              'Sign Out',
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to log out of your Doctor Portal?',
          style: TextStyle(
            fontSize: 13.sp,
            color: scheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(fontSize: 13.sp, color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            onPressed: () async {
              Navigator.pop(ctx);
              CallNotificationService.disconnect();

              try {
                await (ref.read(authProvider.notifier) as dynamic).logout();
              } catch (_) {}

              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                  (route) => false,
                );
              }
            },
            child: Text(
              'Log Out',
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _tabTitle(int index) {
    switch (index) {
      case 0:
        return 'Doctor Portal';
      case 1:
        return 'Schedule';
      case 2:
        return 'Messages';
      case 3:
        return 'Patients';
      case 4:
        return 'My Profile';
      default:
        return 'Doctor Portal';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(doctorViewModelProvider);

    // Every way into the doctor's side comes through this screen.
    ref.listen(authProvider.select(_mustChangePassword), (wasNeeded, isNeeded) {
      if (wasNeeded == true && !isNeeded) {
        ref.read(doctorViewModelProvider).loadDashboard();
      }
    });
    if (ref.watch(authProvider.select(_mustChangePassword))) {
      return TemporaryPasswordScreen(onLogout: () => _confirmLogout(context));
    }

    // 5 Dedicated Tabs
    final pages = [
      _DoctorHomeTab(
        onCallPatient: _callPatient,
        onOpenChat: (apt) => _openChat(appointment: apt),
        onApprove: _approveAppointment,
      ),
      _DoctorConsultationsTab(
        onCallPatient: _callPatient,
        onOpenChat: (apt) => _openChat(appointment: apt),
        onApprove: _approveAppointment,
      ),
      _DoctorMessagesTab(
        onOpenChat: (p, apt) => _openChat(
          appointment: apt,
          enrolleeId: p?.memberId,
          peerName: p?.fullName,
        ),
      ),
      _DoctorPatientsTab(
        onOpenChat: (p) => _openChat(
          enrolleeId: p?.memberId,
          peerName: p?.fullName,
        ),
      ),
      _DoctorProfileTab(onLogout: () => _confirmLogout(context)),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _DoctorDrawer(
        scaffoldKey: _scaffoldKey,
        onLogout: () => _confirmLogout(context),
      ),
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
                  color: scheme.primary.withValues(alpha: isDark ? 0.12 : 0.05),
                ),
              ),
            ),

            // Ambient Bottom Glow Circle
            Positioned(
              top: 220.h,
              left: -100.w,
              child: Container(
                width: 200.r,
                height: 200.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.secondary.withValues(alpha: isDark ? 0.08 : 0.04),
                ),
              ),
            ),

            // Main Layout with Floating AppBar
            Column(
              children: [
                _buildFloatingAppBar(
                  context: context,
                  scheme: scheme,
                  isDark: isDark,
                  vm: vm,
                ),
                Expanded(
                  child: vm.isLoading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: scheme.primary,
                            strokeWidth: 2.5.r,
                          ),
                        )
                      : pages[vm.currentTabIndex],
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.20 : 0.05),
              blurRadius: 16.r,
              offset: Offset(0, -3.h),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: vm.currentTabIndex,
          onTap: (index) => vm.setTabIndex(index),
          backgroundColor: scheme.surface,
          selectedItemColor: scheme.primary,
          unselectedItemColor: scheme.onSurface.withValues(alpha: 0.45),
          selectedFontSize: 11.sp,
          unselectedFontSize: 10.sp,
          type: BottomNavigationBarType.fixed,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined),
              activeIcon: Icon(Icons.dashboard_rounded),
              label: 'Home',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month_outlined),
              activeIcon: Icon(Icons.calendar_month_rounded),
              label: 'Schedule',
            ),

            // Messages Tab with Real-Time Unread Badge
            BottomNavigationBarItem(
              icon: Badge(
                isLabelVisible: vm.unreadMessageCount > 0,
                label: Text(
                  '${vm.unreadMessageCount}',
                  style: TextStyle(fontSize: 9.sp, fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.redAccent,
                child: const Icon(Icons.chat_bubble_outline_rounded),
              ),
              activeIcon: Badge(
                isLabelVisible: vm.unreadMessageCount > 0,
                label: Text(
                  '${vm.unreadMessageCount}',
                  style: TextStyle(fontSize: 9.sp, fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.redAccent,
                child: const Icon(Icons.chat_bubble_rounded),
              ),
              label: 'Messages',
            ),

            const BottomNavigationBarItem(
              icon: Icon(Icons.people_alt_outlined),
              activeIcon: Icon(Icons.people_alt_rounded),
              label: 'Patients',
            ),
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded),
              activeIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingAppBar({
    required BuildContext context,
    required ColorScheme scheme,
    required bool isDark,
    required DoctorViewModel vm,
  }) {
    return Container(
      margin: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 8.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: isDark ? 0.90 : 0.95),
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(
          color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.05),
            blurRadius: 14.r,
            offset: Offset(0, 4.h),
          ),
        ],
      ),
      child: Row(
        children: [
          // Drawer Trigger
          InkWell(
            onTap: () => _scaffoldKey.currentState?.openDrawer(),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(Icons.menu_rounded, color: scheme.primary, size: 20.r),
            ),
          ),
          SizedBox(width: 10.w),

          // Title & Specialty
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _tabTitle(vm.currentTabIndex),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    color: scheme.onSurface,
                  ),
                ),
                Text(
                  vm.profile?.specialty ?? 'Oceanic Specialist',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    color: scheme.onSurface.withValues(alpha: 0.52),
                  ),
                ),
              ],
            ),
          ),

          // Online / Offline Status Toggle
          InkWell(
            onTap: () => vm.toggleTelemedicineStatus(!vm.isOnline),
            borderRadius: BorderRadius.circular(20.r),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 5.h),
              decoration: BoxDecoration(
                color: vm.isOnline
                    ? Colors.green.withValues(alpha: 0.14)
                    : scheme.onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: vm.isOnline ? Colors.green : Colors.transparent,
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7.r,
                    height: 7.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: vm.isOnline ? Colors.green : Colors.grey,
                      boxShadow: vm.isOnline
                          ? [
                              BoxShadow(
                                color: Colors.green.withValues(alpha: 0.6),
                                blurRadius: 6.r,
                                spreadRadius: 1.r,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    vm.isOnline ? "ONLINE" : "OFFLINE",
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                      color: vm.isOnline
                          ? Colors.green
                          : scheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SizedBox(width: 4.w),

          // Refresh Button
          IconButton(
            padding: EdgeInsets.zero,
            constraints: BoxConstraints(minWidth: 32.r, minHeight: 32.r),
            icon: Icon(
              Icons.refresh_rounded,
              size: 20.r,
              color: scheme.onSurface.withValues(alpha: 0.65),
            ),
            onPressed: () => vm.loadDashboard(),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 0: DOCTOR HOME TAB (UPCOMING QUEUE IS PLACED ABOVE TODAY'S QUEUE)
// ============================================================================
class _DoctorHomeTab extends ConsumerWidget {
  final Function(AppointmentModel) onCallPatient;
  final Function(AppointmentModel) onOpenChat;
  final Function(AppointmentModel) onApprove;

  const _DoctorHomeTab({
    required this.onCallPatient,
    required this.onOpenChat,
    required this.onApprove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(doctorViewModelProvider);
    final stats = vm.stats;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 100.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Doctor Hero Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(18.r),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22.r),
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, scheme.secondary, 0.35)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: isDark ? 0.2 : 0.25),
                  blurRadius: 18.r,
                  offset: Offset(0, 6.h),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Dr. ${vm.profile?.fullName ?? 'Doctor'}",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "Manage consultations, approve bookings, and attend to patients.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11.5.sp,
                    height: 1.35,
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    _buildHeroStat(
                      "Upcoming",
                      stats?.upcomingAppointments.toString() ?? "0",
                    ),
                    _buildHeroStat(
                      "Today",
                      stats?.todayAppointments.toString() ?? "0",
                    ),
                    _buildHeroStat(
                      "Completed",
                      stats?.completedAppointments.toString() ?? "0",
                    ),
                  ],
                ),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          // Quick Actions Row
          Container(
            padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.03),
                  blurRadius: 12.r,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickAction(
                  Icons.calendar_month_outlined,
                  "Schedule",
                  scheme.primary,
                  () => vm.setTabIndex(1),
                  context,
                ),
                _buildQuickAction(
                  Icons.chat_bubble_outline_rounded,
                  "Messages",
                  const Color(0xFF00A884),
                  () => vm.setTabIndex(2),
                  context,
                ),
                _buildQuickAction(
                  Icons.people_outline,
                  "Patients",
                  scheme.secondary,
                  () => vm.setTabIndex(3),
                  context,
                ),
                _buildQuickAction(
                  Icons.person_outline,
                  "Profile",
                  scheme.tertiary,
                  () => vm.setTabIndex(4),
                  context,
                ),
              ],
            ),
          ),

          SizedBox(height: 22.h),

          // ===================================================================
          // 1. UPCOMING CONSULTATIONS (ABOVE TODAY)
          // ===================================================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Upcoming Consultations",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              TextButton(
                onPressed: () => vm.setTabIndex(1),
                child: Text(
                  "View Schedule",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),

          if (vm.upcomingAppointments.isEmpty)
            Container(
              padding: EdgeInsets.all(22.r),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
                ),
              ),
              child: Center(
                child: Text(
                  "No upcoming consultations booked yet.",
                  style: TextStyle(
                    color: scheme.onSurface.withValues(alpha: 0.6),
                    fontSize: 13.sp,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: vm.upcomingAppointments.length,
              separatorBuilder: (_, _) => SizedBox(height: 10.h),
              itemBuilder: (ctx, i) {
                final apt = vm.upcomingAppointments[i];
                return _ModernAppointmentCard(
                  appointment: apt,
                  onCall: () => onCallPatient(apt),
                  onChat: () => onOpenChat(apt),
                  onApprove: () => onApprove(apt),
                );
              },
            ),

          SizedBox(height: 22.h),

          // ===================================================================
          // 2. TODAY'S CONSULTATIONS
          // ===================================================================
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Consultations",
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              TextButton(
                onPressed: () => vm.setTabIndex(1),
                child: Text(
                  "View All",
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),

          if (vm.todayAppointments.isEmpty)
            Container(
              padding: EdgeInsets.all(22.r),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16.r),
                border: Border.all(
                  color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
                ),
              ),
              child: Center(
                child: Text(
                  "No consultations scheduled for today.",
                  style: TextStyle(
                    color: scheme.onSurface.withValues(alpha: 0.6),
                    fontSize: 13.sp,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: vm.todayAppointments.length,
              separatorBuilder: (_, _) => SizedBox(height: 10.h),
              itemBuilder: (ctx, i) {
                final apt = vm.todayAppointments[i];
                return _ModernAppointmentCard(
                  appointment: apt,
                  onCall: () => onCallPatient(apt),
                  onChat: () => onOpenChat(apt),
                  onApprove: () => onApprove(apt),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHeroStat(String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 17.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 10.5.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAction(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
    BuildContext context,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
        child: Column(
          children: [
            Container(
              width: 40.r,
              height: 40.r,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(icon, color: color, size: 20.r),
            ),
            SizedBox(height: 6.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// TAB 1: CONSULTATIONS QUEUE TAB
// ============================================================================
class _DoctorConsultationsTab extends StatefulWidget {
  final Function(AppointmentModel) onCallPatient;
  final Function(AppointmentModel) onOpenChat;
  final Function(AppointmentModel) onApprove;

  const _DoctorConsultationsTab({
    // super.key,
    required this.onCallPatient,
    required this.onOpenChat,
    required this.onApprove,
  });

  @override
  State<_DoctorConsultationsTab> createState() =>
      _DoctorConsultationsTabState();
}

class _DoctorConsultationsTabState extends State<_DoctorConsultationsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Consumer(
      builder: (context, ref, _) {
        final vm = ref.watch(doctorViewModelProvider);

        return Column(
          children: [
            Container(
              color: scheme.surface,
              child: TabBar(
                controller: _tabController,
                indicatorColor: scheme.primary,
                labelColor: scheme.primary,
                unselectedLabelColor: scheme.onSurface.withValues(alpha: 0.5),
                labelStyle: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                ),
                tabs: [
                  Tab(text: "Today (${vm.todayAppointments.length})"),
                  Tab(text: "Upcoming (${vm.upcomingAppointments.length})"),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildList(vm.todayAppointments, isToday: true),
                  _buildList(vm.upcomingAppointments, isToday: false),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildList(List<AppointmentModel> list, {required bool isToday}) {
    if (list.isEmpty) {
      return Center(
        child: Text(
          isToday ? "No consultations today." : "No upcoming consultations.",
          style: TextStyle(fontSize: 13.sp, color: Colors.grey),
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: list.length,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (ctx, i) {
        final apt = list[i];
        return _ModernAppointmentCard(
          appointment: apt,
          onCall: () => widget.onCallPatient(apt),
          onChat: () => widget.onOpenChat(apt),
          onApprove: () => widget.onApprove(apt), // ✅ FIXED: Uses callback cleanly
        );
      },
    );
  }
}

// ============================================================================
// TAB 2: DIRECT MESSAGES TAB (MESSAGES MODULE)
// ============================================================================
class _DoctorMessagesTab extends ConsumerWidget {
  final Function(DoctorPatientModel?, AppointmentModel?) onOpenChat;

  const _DoctorMessagesTab({
    // super.key, 
    required this.onOpenChat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);

    final patients = vm.patients;

    if (patients.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 48.r,
              color: scheme.onSurface.withValues(alpha: 0.35),
            ),
            SizedBox(height: 12.h),
            Text(
              "No active patient conversations.",
              style: TextStyle(
                color: scheme.onSurface.withValues(alpha: 0.6),
                fontSize: 13.5.sp,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: patients.length,
      separatorBuilder: (_, _) => SizedBox(height: 10.h),
      itemBuilder: (ctx, i) {
        final p = patients[i];

        final matchApt = vm.todayAppointments.firstWhere(
          (apt) => apt.patient?.memberId == p.memberId || apt.patientId == p.id,
          orElse: () => vm.upcomingAppointments.firstWhere(
            (apt) =>
                apt.patient?.memberId == p.memberId || apt.patientId == p.id,
            orElse: () => AppointmentModel(
              id: '',
              doctorId: vm.profile?.id ?? '',
              patientId: p.id,
              appointmentDate: DateTime.now(),
              durationMinutes: 15,
              type: 'CHAT',
              status: 'CONFIRMED',
            ),
          ),
        );

        return Card(
          color: scheme.surface,
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14.w,
              vertical: 8.h,
            ),
            leading: Stack(
              children: [
                CircleAvatar(
                  radius: 24.r,
                  backgroundColor: scheme.primary.withValues(alpha: 0.12),
                  child: Icon(Icons.person, color: scheme.primary),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10.r,
                    height: 10.r,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF00A884),
                      border: Border.all(color: scheme.surface, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            title: Text(
              p.fullName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14.5.sp,
                color: scheme.onSurface,
              ),
            ),
            subtitle: Text(
              "ID: ${p.memberId} • Tap to read",
              style: TextStyle(
                fontSize: 11.5.sp,
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
            trailing: Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: const Color(0xFF00A884).withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.chat_rounded,
                color: Color(0xFF00A884),
                size: 18,
              ),
            ),
            onTap: () =>
                onOpenChat(p, matchApt.id.isNotEmpty ? matchApt : null),
          ),
        );
      },
    );
  }
}

// ============================================================================
// TAB 3: PATIENTS DIRECTORY TAB
// ============================================================================
class _DoctorPatientsTab extends ConsumerWidget {
  final Function(DoctorPatientModel?) onOpenChat;

  const _DoctorPatientsTab({
    // super.key,
   required this.onOpenChat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);

    if (vm.patients.isEmpty) {
      return Center(
        child: Text(
          "No patients assigned yet.",
          style: TextStyle(fontSize: 13.sp, color: Colors.grey),
        ),
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: vm.patients.length,
      separatorBuilder: (_, _) => SizedBox(height: 10.h),
      itemBuilder: (ctx, i) {
        final p = vm.patients[i];
        return Card(
          color: scheme.surface,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: ListTile(
            contentPadding: EdgeInsets.all(12.r),
            leading: CircleAvatar(
              radius: 24.r,
              backgroundColor: scheme.primary.withValues(alpha: 0.1),
              child: Icon(Icons.person, color: scheme.primary),
            ),
            title: Text(
              p.fullName,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
                fontSize: 14.sp,
              ),
            ),
            subtitle: Text(
              "Member ID: ${p.memberId} • Gender: ${p.gender ?? 'N/A'}",
              style: TextStyle(
                fontSize: 11.5.sp,
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
            trailing: IconButton(
              icon: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: Color(0xFF00A884),
              ),
              onPressed: () => onOpenChat(p),
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// TAB 4: DOCTOR PROFILE TAB
// ============================================================================
class _DoctorProfileTab extends ConsumerWidget {
  final VoidCallback onLogout;

  const _DoctorProfileTab({
    // super.key, 
    required this.onLogout});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);
    final profile = vm.profile;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 100.h),
      child: Column(
        children: [
          CircleAvatar(
            radius: 44.r,
            backgroundColor: scheme.primary.withValues(alpha: 0.12),
            child: Icon(
              Icons.medical_services_rounded,
              size: 42.r,
              color: scheme.primary,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            profile?.fullName ?? "Doctor",
            style: TextStyle(
              fontSize: 19.sp,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            profile?.specialty ?? "General Physician",
            style: TextStyle(
              fontSize: 12.5.sp,
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          SizedBox(height: 20.h),

          // Credentials Card
          Card(
            color: scheme.surface,
            elevation: 1.5,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text("Doctor ID"),
                  trailing: Text(profile?.doctorId ?? "DOC-0002"),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text("Email"),
                  trailing: Text(profile?.email ?? ""),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.green,
                  ),
                  title: const Text("Status"),
                  trailing: Text(
                    profile?.telemedicineStatus ?? "ONLINE",
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(height: 16.h),

          // Dedicated Sign Out Card
          Card(
            color: scheme.surface,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: ListTile(
              leading: Container(
                padding: EdgeInsets.all(8.r),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent,
                  size: 20,
                ),
              ),
              title: const Text(
                "Sign Out",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: const Text(
                "Log out of this doctor account on this device",
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: Colors.redAccent,
              ),
              onTap: onLogout,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// DOCTOR DRAWER
// ============================================================================
class _DoctorDrawer extends ConsumerWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;
  final VoidCallback onLogout;

  const _DoctorDrawer({
    // super.key,
    required this.scaffoldKey,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);

    return Drawer(
      backgroundColor: theme.scaffoldBackgroundColor,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, scheme.secondary, 0.4)!,
                ],
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white24,
              child: const Icon(
                Icons.medical_services,
                color: Colors.white,
                size: 30,
              ),
            ),
            accountName: Text(
              vm.profile?.fullName ?? "Doctor",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text(
              [
                vm.profile?.specialty,
                vm.profile?.doctorId,
              ].whereType<String>().join(' • '),
            ),
          ),
          ListTile(
            leading: Icon(Icons.dashboard_outlined, color: scheme.onSurface),
            title: Text("Dashboard", style: TextStyle(color: scheme.onSurface)),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(0);
            },
          ),
          ListTile(
            leading: Icon(
              Icons.calendar_month_outlined,
              color: scheme.onSurface,
            ),
            title: Text(
              "Consultations",
              style: TextStyle(color: scheme.onSurface),
            ),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(1);
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Color(0xFF00A884),
            ),
            title: Text("Messages", style: TextStyle(color: scheme.onSurface)),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(2);
            },
          ),
          ListTile(
            leading: Icon(Icons.people_outline, color: scheme.onSurface),
            title: Text(
              "My Patients",
              style: TextStyle(color: scheme.onSurface),
            ),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(3);
            },
          ),
          ListTile(
            leading: Icon(Icons.person_outline, color: scheme.onSurface),
            title: Text("Profile", style: TextStyle(color: scheme.onSurface)),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(4);
            },
          ),
          ListTile(
            leading: Icon(Icons.lock_outline, color: scheme.onSurface),
            title: Text(
              "Change password",
              style: TextStyle(color: scheme.onSurface),
            ),
            onTap: () {
              final navigator = Navigator.of(context);
              navigator.pop();
              showChangePasswordSheet(navigator.context);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              "Log Out",
              style: TextStyle(color: Colors.redAccent),
            ),
            onTap: () {
              Navigator.pop(context);
              onLogout();
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ADAPTIVE APPOINTMENT CARD
// ============================================================================
class _ModernAppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final VoidCallback onCall;
  final VoidCallback onChat;
  final VoidCallback onApprove;

  const _ModernAppointmentCard({
    // super.key,
    required this.appointment,
    required this.onCall,
    required this.onChat,
    required this.onApprove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final apt = appointment;
    final timeStr =
        "${apt.appointmentDate.toLocal().hour.toString().padLeft(2, '0')}:${apt.appointmentDate.toLocal().minute.toString().padLeft(2, '0')}";
    final dateStr =
        "${apt.appointmentDate.toLocal().day}/${apt.appointmentDate.toLocal().month}/${apt.appointmentDate.toLocal().year}";

    final isPending = apt.status.toUpperCase() == 'PENDING';

    return Card(
      color: scheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      child: Padding(
        padding: EdgeInsets.all(13.r),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20.r,
                  backgroundColor: scheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    apt.isChat
                        ? Icons.chat_rounded
                        : apt.isVideo
                        ? Icons.videocam
                        : Icons.call,
                    color: scheme.primary,
                    size: 18.r,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        apt.patient?.fullName ?? "Patient Enrollee",
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        "${apt.typeLabel} • $dateStr • $timeStr",
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: isPending
                        ? Colors.orange.withValues(alpha: 0.15)
                        : Colors.green.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Text(
                    isPending ? "AWAITING APPROVAL" : apt.status,
                    style: TextStyle(
                      fontSize: 9.5.sp,
                      fontWeight: FontWeight.bold,
                      color: isPending ? Colors.orange : Colors.green,
                    ),
                  ),
                ),
              ],
            ),
            if (!apt.isCompleted && !apt.isCancelled) ...[
              const Divider(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF00A884),
                        side: const BorderSide(color: Color(0xFF00A884)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 7.h),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline, size: 14),
                      label: Text(
                        "Messages",
                        style: TextStyle(fontSize: 11.5.sp),
                      ),
                      onPressed: onChat,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: isPending
                        ? ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blueAccent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 7.h),
                            ),
                            icon: const Icon(
                              Icons.check_circle_outline,
                              color: Colors.white,
                              size: 16,
                            ),
                            label: Text(
                              "Approve",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5.sp,
                              ),
                            ),
                            onPressed: onApprove,
                          )
                        : ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 7.h),
                            ),
                            icon: Icon(
                              apt.isChat
                                  ? Icons.chat_rounded
                                  : apt.isVideo
                                  ? Icons.videocam
                                  : Icons.call,
                              color: Colors.white,
                              size: 15.r,
                            ),
                            label: Text(
                              apt.isChat ? "Start chat" : "Call",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5.sp,
                              ),
                            ),
                            onPressed: apt.isChat ? onChat : onCall,
                          ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
