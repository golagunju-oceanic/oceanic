import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_booking_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/appointment_details_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/screens/chat_screen.dart';
import 'package:oceanic/features/Telemedicine/presentation/view/available_details_screen.dart';

class TelemedicineHubScreen extends ConsumerStatefulWidget {
  const TelemedicineHubScreen({super.key});

  @override
  ConsumerState<TelemedicineHubScreen> createState() =>
      _TelemedicineHubScreenState();
}

class _TelemedicineHubScreenState extends ConsumerState<TelemedicineHubScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemedicineBookingViewModelProvider)
          .fetchAppointments(isDoctor: false);
    });
  }

  void _openChat(AppointmentModel appointment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(appointment: appointment, isDoctor: false),
      ),
    );
  }

  void _viewAppointmentDetails(AppointmentModel appointment) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AppointmentDetailsScreen(appointment: appointment),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bookingVm = ref.watch(telemedicineBookingViewModelProvider);
    final allAppointments = bookingVm.appointments;

    final now = DateTime.now();
    // Expiration cutoff: 15 minutes past scheduled start time
    final elapsedCutoff = now.subtract(const Duration(minutes: 15));

    // =========================================================================
    // 1. FILTER: DEDUPLICATE DOCTOR CHATS (NO REPEATING DOCTORS)
    // =========================================================================
    final Map<String, AppointmentModel> uniqueDoctorsMap = {};
    for (final apt in allAppointments) {
      final key = apt.doctorId.isNotEmpty
          ? apt.doctorId
          : (apt.doctor?.id ?? apt.doctor?.fullName ?? apt.id);
      if (!uniqueDoctorsMap.containsKey(key)) {
        uniqueDoctorsMap[key] = apt;
      }
    }
    final uniqueDoctorChats = uniqueDoctorsMap.values.toList();

    // =========================================================================
    // 2. FILTER: ACTIVE & UPCOMING APPOINTMENTS (Within 15 mins of start)
    // =========================================================================
    final scheduledAppointments = allAppointments.where((apt) {
      final isNotCancelled = !apt.isCancelled && !apt.isCompleted;
      final isNotElapsed = apt.appointmentDate.toLocal().isAfter(elapsedCutoff);
      return isNotCancelled && isNotElapsed;
    }).toList();

    // =========================================================================
    // 3. FILTER: PAST CONSULTATION HISTORY (>15 mins elapsed or completed)
    // =========================================================================
    final pastAppointments = allAppointments.where((apt) {
      final isElapsed = apt.appointmentDate.toLocal().isBefore(elapsedCutoff);
      return apt.isCompleted || apt.isCancelled || isElapsed;
    }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20.r,
            color: scheme.onSurface,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Telemedicine',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
            color: scheme.onSurface,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh_rounded,
              size: 22.r,
              color: scheme.onSurface,
            ),
            onPressed: () => ref
                .read(telemedicineBookingViewModelProvider)
                .fetchAppointments(isDoctor: false),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await ref
                .read(telemedicineBookingViewModelProvider)
                .fetchAppointments(isDoctor: false);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(18.w, 10.h, 18.w, 30.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // =============================================================
                // 1. ACTION CARD: BOOK NEW CONSULTATION
                // =============================================================
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(18.r),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22.r),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.primary,
                        Color.lerp(scheme.primary, scheme.secondary, 0.35)!,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: scheme.primary.withValues(
                          alpha: isDark ? 0.2 : 0.25,
                        ),
                        blurRadius: 18.r,
                        offset: Offset(0, 6.h),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.medical_services_outlined,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Text(
                            "Consult Online",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        "Book a 15-minute audio call or chat with a doctor.",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.sp,
                          height: 1.35,
                        ),
                      ),
                      SizedBox(height: 16.h),
                      SizedBox(
                        width: double.infinity,
                        height: 44.h,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: scheme.primary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            size: 18.r,
                          ),
                          label: Text(
                            "Book New Consultation",
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AvailableDoctorsScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 24.h),

                // =============================================================
                // 2. MESSAGES WITH DOCTORS (NO DUPLICATES & NO ACCIDENTAL CALL)
                // =============================================================
                Text(
                  "Messages with Doctors",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "Your past messages. You can write only during a booked chat or a call.",
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                SizedBox(height: 12.h),

                if (bookingVm.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (uniqueDoctorChats.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(20.r),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: scheme.onSurface.withValues(
                          alpha: isDark ? 0.08 : 0.05,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 34.r,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            "No doctor messages yet.",
                            style: TextStyle(
                              color: scheme.onSurface.withValues(alpha: 0.6),
                              fontSize: 12.5.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  // Deduplicated List of Doctors
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: uniqueDoctorChats.length,
                    separatorBuilder: (_, __) => SizedBox(height: 10.h),
                    itemBuilder: (ctx, i) {
                      final apt = uniqueDoctorChats[i];
                      final docName =
                          apt.doctor?.fullName ?? 'Specialist Doctor';
                      final specialty =
                          apt.doctor?.specialty ?? 'General Physician';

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
                                backgroundColor: scheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                                child: Icon(
                                  Icons.medical_services_rounded,
                                  color: scheme.primary,
                                ),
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
                                    border: Border.all(
                                      color: scheme.surface,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          title: Text(
                            docName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14.5.sp,
                              color: scheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            "$specialty • Tap to read",
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: scheme.onSurface.withValues(alpha: 0.55),
                            ),
                          ),
                          // ✅ ONLY Chat icon (No call button from hub messages)
                          trailing: Container(
                            padding: EdgeInsets.all(8.r),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF00A884,
                              ).withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.chat_rounded,
                              color: Color(0xFF00A884),
                              size: 18,
                            ),
                          ),
                          onTap: () => _openChat(apt),
                        ),
                      );
                    },
                  ),

                SizedBox(height: 26.h),

                // =============================================================
                // 3. SCHEDULED CONSULTATIONS (Filter: not elapsed past 15 min)
                // =============================================================
                Text(
                  "Scheduled Consultations",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "Active consultations and upcoming sessions for today.",
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                SizedBox(height: 12.h),

                if (scheduledAppointments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18.r),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: scheme.onSurface.withValues(
                          alpha: isDark ? 0.08 : 0.05,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "No active or upcoming consultations scheduled.",
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.6),
                          fontSize: 12.5.sp,
                        ),
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: scheduledAppointments.length,
                    separatorBuilder: (_, __) => SizedBox(height: 10.h),
                    itemBuilder: (ctx, i) {
                      final apt = scheduledAppointments[i];
                      final timeStr =
                          "${apt.appointmentDate.toLocal().hour.toString().padLeft(2, '0')}:${apt.appointmentDate.toLocal().minute.toString().padLeft(2, '0')}";
                      final dateStr =
                          "${apt.appointmentDate.toLocal().day}/${apt.appointmentDate.toLocal().month}/${apt.appointmentDate.toLocal().year}";

                      return InkWell(
                        onTap: () => _viewAppointmentDetails(apt),
                        borderRadius: BorderRadius.circular(16.r),
                        child: Container(
                          padding: EdgeInsets.all(14.r),
                          decoration: BoxDecoration(
                            color: scheme.surface,
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(
                              color: scheme.onSurface.withValues(
                                alpha: isDark ? 0.08 : 0.05,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 20.r,
                                backgroundColor: scheme.primary.withValues(
                                  alpha: 0.12,
                                ),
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
                              SizedBox(width: 12.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      apt.doctor?.fullName ?? "Doctor",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14.sp,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      "${apt.typeLabel}, $dateStr at $timeStr",
                                      style: TextStyle(
                                        color: scheme.onSurface.withValues(
                                          alpha: 0.55,
                                        ),
                                        fontSize: 11.sp,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8.r),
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
                        ),
                      );
                    },
                  ),

                SizedBox(height: 28.h),

                // =============================================================
                // 4. CONSULTATION HISTORY (Past & Elapsed Sessions)
                // =============================================================
                Text(
                  "Consultation History",
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  "Records of past and completed medical consultations.",
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                SizedBox(height: 12.h),

                if (pastAppointments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(18.r),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: scheme.onSurface.withValues(
                          alpha: isDark ? 0.08 : 0.05,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "No past consultation history.",
                        style: TextStyle(
                          color: scheme.onSurface.withValues(alpha: 0.5),
                          fontSize: 12.5.sp,
                        ),
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: pastAppointments.length,
                    separatorBuilder: (_, __) => SizedBox(height: 8.h),
                    itemBuilder: (ctx, i) {
                      final apt = pastAppointments[i];
                      final timeStr =
                          "${apt.appointmentDate.toLocal().hour.toString().padLeft(2, '0')}:${apt.appointmentDate.toLocal().minute.toString().padLeft(2, '0')}";
                      final dateStr =
                          "${apt.appointmentDate.toLocal().day}/${apt.appointmentDate.toLocal().month}/${apt.appointmentDate.toLocal().year}";

                      final isCancelled = apt.isCancelled;
                      final isCompleted = apt.isCompleted;

                      // Opens the prescriptions and lab results too.
                      return InkWell(
                        onTap: () => _viewAppointmentDetails(apt),
                        borderRadius: BorderRadius.circular(14.r),
                        child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surface.withValues(
                            alpha: isDark ? 0.6 : 0.9,
                          ),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: scheme.onSurface.withValues(
                              alpha: isDark ? 0.05 : 0.04,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isCompleted
                                  ? Icons.check_circle_outline_rounded
                                  : isCancelled
                                  ? Icons.cancel_outlined
                                  : Icons.history_rounded,
                              size: 20.r,
                              color: isCompleted
                                  ? Colors.green
                                  : isCancelled
                                  ? Colors.redAccent
                                  : Colors.grey,
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    apt.doctor?.fullName ??
                                        "Doctor Consultation",
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5.sp,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    "$dateStr • $timeStr",
                                    style: TextStyle(
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.5,
                                      ),
                                      fontSize: 11.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              onPressed: () => _openChat(apt),
                              child: Text(
                                "Messages",
                                style: TextStyle(
                                  fontSize: 11.5.sp,
                                  color: const Color(0xFF00A884),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
