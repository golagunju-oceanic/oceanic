import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/chat_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/connected_call_screen.dart';
import 'package:oceanic/features/doctor/presentation/providers/doctor_providers.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(doctorViewModelProvider).loadDashboard();
    });
  }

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
  void _openChat(AppointmentModel appointment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(appointment: appointment, isDoctor: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(doctorViewModelProvider);

    final pages = [
      _DoctorHomeTab(onCallPatient: _callPatient, onOpenChat: _openChat),
      _DoctorConsultationsTab(
        onCallPatient: _callPatient,
        onOpenChat: _openChat,
      ),
      const _DoctorPatientsTab(),
      const _DoctorProfileTab(),
    ];

    return Scaffold(
      key: _scaffoldKey,
      drawer: _DoctorDrawer(scaffoldKey: _scaffoldKey),
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Background Subtle Glow Circles
            Positioned(
              top: -90.h,
              right: -80.w,
              child: Container(
                width: 220.r,
                height: 220.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(
                    alpha: isDark ? 0.10 : 0.045,
                  ),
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
                    alpha: isDark ? 0.07 : 0.035,
                  ),
                ),
              ),
            ),

            // Tab Content
            vm.isLoading
                ? const Center(child: CircularProgressIndicator())
                : pages[vm.currentTabIndex],
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: vm.currentTabIndex,
        onTap: (index) => vm.setTabIndex(index),
        backgroundColor: scheme.surface,
        selectedItemColor: scheme.primary,
        unselectedItemColor: scheme.onSurface.withValues(alpha: 0.5),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.calendar_month_outlined),
            activeIcon: Icon(Icons.calendar_month),
            label: 'Schedule',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            activeIcon: Icon(Icons.people_alt),
            label: 'Patients',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 0: DOCTOR HOME TAB (MATCHING HOMESCREEN DESIGN)
// ============================================================================
class _DoctorHomeTab extends ConsumerWidget {
  final Function(AppointmentModel) onCallPatient;
  final Function(AppointmentModel) onOpenChat;

  const _DoctorHomeTab({required this.onCallPatient, required this.onOpenChat});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(doctorViewModelProvider);
    final stats = vm.stats;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 100.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Doctor Header with Status Switch
          Row(
            children: [
              Container(
                width: 46.r,
                height: 46.r,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      scheme.primary,
                      Color.lerp(scheme.primary, scheme.secondary, 0.4)!,
                    ],
                  ),
                ),
                child: const Icon(
                  Icons.medical_services_outlined,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              SizedBox(width: 12.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Dr. ${vm.profile?.fullName ?? 'Doctor'}",
                    style: TextStyle(
                      fontSize: 17.sp,
                      fontWeight: FontWeight.bold,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    vm.profile?.specialty ?? "Consultant",
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: scheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    vm.isOnline ? "ONLINE" : "OFFLINE",
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: vm.isOnline ? Colors.green : Colors.grey,
                    ),
                  ),
                  Switch(
                    value: vm.isOnline,
                    activeColor: Colors.green,
                    onChanged: (v) => vm.toggleTelemedicineStatus(v),
                  ),
                ],
              ),
            ],
          ),

          SizedBox(height: 20.h),

          // Doctor Hero Card
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24.r),
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  Color.lerp(scheme.primary, scheme.secondary, 0.3)!,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: isDark ? 0.2 : 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Doctor Console",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6.h),
                Text(
                  "Manage your consultation queue and attend to patients in real-time.",
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    _buildHeroStat(
                      "Today",
                      stats?.todayAppointments.toString() ?? "0",
                    ),
                    _buildHeroStat(
                      "Upcoming",
                      stats?.upcomingAppointments.toString() ?? "0",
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

          SizedBox(height: 20.h),

          // Quick Actions Row
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 14.h),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(20.r),
              border: Border.all(
                color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.03),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickAction(
                  Icons.calendar_month,
                  "Schedule",
                  scheme.primary,
                  () => vm.setTabIndex(1),
                  context,
                ),
                _buildQuickAction(
                  Icons.people,
                  "Patients",
                  scheme.secondary,
                  () => vm.setTabIndex(2),
                  context,
                ),
                _buildQuickAction(
                  Icons.person,
                  "Profile",
                  scheme.tertiary,
                  () => vm.setTabIndex(3),
                  context,
                ),
              ],
            ),
          ),

          SizedBox(height: 25.h),

          // Today's Queue Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Today's Consultations",
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.bold,
                  color: scheme.onSurface,
                ),
              ),
              TextButton(
                onPressed: () => vm.setTabIndex(1),
                child: const Text("View All"),
              ),
            ],
          ),
          SizedBox(height: 10.h),

          if (vm.todayAppointments.isEmpty)
            Container(
              padding: EdgeInsets.all(24.r),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(16.r),
              ),
              child: Center(
                child: Text(
                  "No consultations remaining today.",
                  style: TextStyle(
                    color: scheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: vm.todayAppointments.length,
              separatorBuilder: (_, __) => SizedBox(height: 10.h),
              itemBuilder: (ctx, i) {
                final apt = vm.todayAppointments[i];
                return _ModernAppointmentCard(
                  appointment: apt,
                  onCall: () => onCallPatient(apt),
                  onChat: () => onOpenChat(apt),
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
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 11.sp),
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
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
        child: Column(
          children: [
            Container(
              width: 44.r,
              height: 44.r,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Icon(icon, color: color, size: 22.r),
            ),
            SizedBox(height: 6.h),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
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
// TAB 1: CONSULTATIONS / QUEUE TAB (ADAPTIVE LIGHT/DARK)
// ============================================================================
class _DoctorConsultationsTab extends StatefulWidget {
  final Function(AppointmentModel) onCallPatient;
  final Function(AppointmentModel) onOpenChat;

  const _DoctorConsultationsTab({
    required this.onCallPatient,
    required this.onOpenChat,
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
        ),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: list.length,
      separatorBuilder: (_, __) => SizedBox(height: 12.h),
      itemBuilder: (ctx, i) {
        final apt = list[i];
        return _ModernAppointmentCard(
          appointment: apt,
          onCall: () => widget.onCallPatient(apt),
          onChat: () => widget.onOpenChat(apt),
        );
      },
    );
  }
}

// ============================================================================
// TAB 2: PATIENTS TAB
// ============================================================================
class _DoctorPatientsTab extends ConsumerWidget {
  const _DoctorPatientsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);

    if (vm.patients.isEmpty) {
      return const Center(child: Text("No patients assigned yet."));
    }

    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: vm.patients.length,
      separatorBuilder: (_, __) => SizedBox(height: 10.h),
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
              ),
            ),
            subtitle: Text(
              "Member ID: ${p.memberId} • Gender: ${p.gender ?? 'N/A'}",
              style: TextStyle(
                fontSize: 12.sp,
                color: scheme.onSurface.withValues(alpha: 0.55),
              ),
            ),
            trailing: Icon(
              Icons.arrow_forward_ios,
              size: 14.r,
              color: Colors.grey,
            ),
          ),
        );
      },
    );
  }
}

// ============================================================================
// TAB 3: DOCTOR PROFILE TAB
// ============================================================================
class _DoctorProfileTab extends ConsumerWidget {
  const _DoctorProfileTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vm = ref.watch(doctorViewModelProvider);
    final profile = vm.profile;

    return SingleChildScrollView(
      padding: EdgeInsets.all(20.r),
      child: Column(
        children: [
          CircleAvatar(
            radius: 46.r,
            backgroundColor: scheme.primary.withValues(alpha: 0.12),
            child: Icon(
              Icons.medical_services,
              size: 45.r,
              color: scheme.primary,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            profile?.fullName ?? "Doctor",
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: scheme.onSurface,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            profile?.specialty ?? "General Physician",
            style: TextStyle(
              fontSize: 13.sp,
              color: scheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          SizedBox(height: 24.h),
          Card(
            color: scheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text("Doctor ID"),
                  trailing: Text(profile?.doctorId ?? ""),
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
        ],
      ),
    );
  }
}

// ============================================================================
// DOCTOR DRAWER (MATCHING CUSTOM DRAWER OF HOMESCREEN)
// ============================================================================
class _DoctorDrawer extends ConsumerWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const _DoctorDrawer({required this.scaffoldKey});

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
                size: 32,
              ),
            ),
            accountName: Text(
              vm.profile?.fullName ?? "Doctor",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            accountEmail: Text(
              "${vm.profile?.specialty ?? 'Cardiology'} • ${vm.profile?.doctorId ?? 'DOC-0002'}",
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
            leading: Icon(Icons.people_outline, color: scheme.onSurface),
            title: Text(
              "My Patients",
              style: TextStyle(color: scheme.onSurface),
            ),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(2);
            },
          ),
          ListTile(
            leading: Icon(Icons.person_outline, color: scheme.onSurface),
            title: Text("Profile", style: TextStyle(color: scheme.onSurface)),
            onTap: () {
              Navigator.pop(context);
              vm.setTabIndex(3);
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              "Log Out",
              style: TextStyle(color: Colors.redAccent),
            ),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ADAPTIVE APPOINTMENT CARD (WITH CHAT & CALL ACTIONS)
// ============================================================================
class _ModernAppointmentCard extends StatelessWidget {
  final AppointmentModel appointment;
  final VoidCallback onCall;
  final VoidCallback onChat;

  const _ModernAppointmentCard({
    required this.appointment,
    required this.onCall,
    required this.onChat,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final apt = appointment;
    final timeStr =
        "${apt.appointmentDate.hour.toString().padLeft(2, '0')}:${apt.appointmentDate.minute.toString().padLeft(2, '0')}";
    final dateStr =
        "${apt.appointmentDate.day}/${apt.appointmentDate.month}/${apt.appointmentDate.year}";

    return Card(
      color: scheme.surface,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
      child: Padding(
        padding: EdgeInsets.all(14.r),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22.r,
                  backgroundColor: scheme.primary.withValues(alpha: 0.12),
                  child: Icon(
                    apt.isVideo ? Icons.videocam : Icons.call,
                    color: scheme.primary,
                    size: 20.r,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        apt.patient?.fullName ?? "Patient Enrollee",
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 15.sp,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        "$dateStr • $timeStr (${apt.durationMinutes} mins)",
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    apt.status,
                    style: TextStyle(
                      fontSize: 10.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ),
              ],
            ),
            if (!apt.isCompleted && !apt.isCancelled) ...[
              const Divider(height: 18),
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
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline, size: 15),
                      label: const Text("Chat", maxLines: 1),
                      onPressed: onChat,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                      ),
                      icon: Icon(
                        apt.isVideo ? Icons.videocam : Icons.call,
                        color: Colors.white,
                        size: 16,
                      ),
                      label: const Text(
                        "Call Patient",
                        maxLines: 1,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      onPressed: onCall,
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
