import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_booking_provider.dart';
import 'package:oceanic/features/Telemedicine/presentation/widgets/delivery_address_section.dart';

class AvailableDoctorsScreen extends ConsumerStatefulWidget {
  const AvailableDoctorsScreen({super.key});

  @override
  ConsumerState<AvailableDoctorsScreen> createState() =>
      _AvailableDoctorsScreenState();
}

class _AvailableDoctorsScreenState
    extends ConsumerState<AvailableDoctorsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemedicineBookingViewModelProvider).fetchDoctors();
    });
  }

  void _showBookingSheet(BuildContext context, DoctorModel doctor) {
    final vm = ref.read(telemedicineBookingViewModelProvider);
    vm.selectDoctor(doctor);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? theme.colorScheme.surface : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) => _BookingBottomSheet(doctor: doctor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(telemedicineBookingViewModelProvider);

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
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Consult a Doctor',
          style: TextStyle(
            fontSize: 18.sp,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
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
            onPressed: () =>
                ref.read(telemedicineBookingViewModelProvider).fetchDoctors(),
          ),
          SizedBox(width: 8.w),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            // Ambient Top Glow Circle
            Positioned(
              top: -80.h,
              right: -70.w,
              child: Container(
                width: 200.r,
                height: 200.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: isDark ? 0.12 : 0.05),
                ),
              ),
            ),

            // Ambient Bottom Glow Circle
            Positioned(
              bottom: 80.h,
              left: -90.w,
              child: Container(
                width: 190.r,
                height: 190.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.secondary.withValues(
                    alpha: isDark ? 0.08 : 0.04,
                  ),
                ),
              ),
            ),

            // Content
            Builder(
              builder: (context) {
                if (vm.isLoading) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: scheme.primary,
                      strokeWidth: 2.5.r,
                    ),
                  );
                }

                if (vm.errorMessage != null) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.r),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 46.r,
                            color: Colors.redAccent,
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            vm.errorMessage!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: scheme.onSurface,
                              fontSize: 13.5.sp,
                              height: 1.35,
                            ),
                          ),
                          SizedBox(height: 18.h),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: scheme.primary,
                              foregroundColor: scheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 18.w,
                                vertical: 10.h,
                              ),
                            ),
                            onPressed: () => ref
                                .read(telemedicineBookingViewModelProvider)
                                .fetchDoctors(),
                            icon: Icon(Icons.refresh_rounded, size: 18.r),
                            label: Text(
                              'Retry',
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (vm.doctors.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.r),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.person_off_outlined,
                            size: 48.r,
                            color: scheme.onSurface.withValues(alpha: 0.4),
                          ),
                          SizedBox(height: 14.h),
                          Text(
                            'No doctors are currently available.',
                            style: TextStyle(
                              color: scheme.onSurface.withValues(alpha: 0.7),
                              fontSize: 14.sp,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 16.h),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: scheme.primary,
                              foregroundColor: scheme.onPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            onPressed: () => ref
                                .read(telemedicineBookingViewModelProvider)
                                .fetchDoctors(),
                            icon: Icon(Icons.refresh_rounded, size: 18.r),
                            label: const Text('Refresh'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 30.h),
                  itemCount: vm.doctors.length,
                  separatorBuilder: (_, __) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final doctor = vm.doctors[index];
                    return _DoctorListItemCard(
                      doctor: doctor,
                      scheme: scheme,
                      isDark: isDark,
                      onTap: () => _showBookingSheet(context, doctor),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DOCTOR LIST ITEM CARD
// ============================================================
class _DoctorListItemCard extends StatelessWidget {
  final DoctorModel doctor;
  final ColorScheme scheme;
  final bool isDark;
  final VoidCallback onTap;

  const _DoctorListItemCard({
    required this.doctor,
    required this.scheme,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(
              color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.05),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.08 : 0.03),
                blurRadius: 14.r,
                offset: Offset(0, 4.h),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 48.r,
                height: 48.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary.withValues(alpha: 0.12),
                ),
                child: Icon(
                  Icons.medical_services_rounded,
                  color: scheme.primary,
                  size: 24.r,
                ),
              ),
              SizedBox(width: 14.w),

              // Doctor Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                        color: scheme.onSurface,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      'General Physician',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: scheme.onSurface.withValues(alpha: 0.55),
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Row(
                      children: [
                        Container(
                          width: 8.r,
                          height: 8.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: doctor.isOnline ? Colors.green : Colors.grey,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Text(
                          doctor.isOnline ? 'Available Online' : 'Offline',
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: doctor.isOnline ? Colors.green : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Action Arrow Icon
              Container(
                width: 32.r,
                height: 32.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.onSurface.withValues(alpha: 0.04),
                ),
                child: Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13.r,
                  color: scheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BOOKING BOTTOM SHEET (THEME-ADAPTIVE & RESPONSIVE)
// ============================================================
class _BookingBottomSheet extends ConsumerWidget {
  final DoctorModel doctor;

  const _BookingBottomSheet({required this.doctor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final vm = ref.watch(telemedicineBookingViewModelProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (_, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20.w,
            14.h,
            20.w,
            14.h + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40.w,
                  height: 4.5.h,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
              ),
              SizedBox(height: 16.h),

              // Title
              Text(
                'Schedule Consultation',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                'Consult with ${doctor.fullName}',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              SizedBox(height: 18.h),

              // Consultation Mode Toggle
              Text(
                'Consultation Mode',
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  _buildModeChip(
                    label: 'Audio Call',
                    icon: Icons.call_rounded,
                    isSelected: vm.consultationType == 'AUDIO',
                    onTap: () => vm.setConsultationType('AUDIO'),
                    scheme: scheme,
                  ),
                  SizedBox(width: 10.w),
                  _buildModeChip(
                    label: 'Chat',
                    icon: Icons.chat_rounded,
                    isSelected: vm.consultationType == 'CHAT',
                    onTap: () => vm.setConsultationType('CHAT'),
                    scheme: scheme,
                  ),
                ],
              ),
              SizedBox(height: 20.h),

              // Calendar Days Strip
              Text(
                'Select Date',
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 8.h),
              SizedBox(
                height: 68.h,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: 14,
                  itemBuilder: (ctx, i) {
                    final day = DateTime.now().add(Duration(days: i));
                    final isSelected =
                        day.day == vm.selectedDate.day &&
                        day.month == vm.selectedDate.month;

                    return GestureDetector(
                      onTap: () => vm.fetchSlotsForDate(day),
                      child: Container(
                        width: 52.w,
                        margin: EdgeInsets.only(right: 8.w),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurface.withValues(
                                  alpha: isDark ? 0.08 : 0.04,
                                ),
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isSelected
                                ? scheme.primary
                                : scheme.onSurface.withValues(
                                    alpha: isDark ? 0.08 : 0.04,
                                  ),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              [
                                'Sun',
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                                'Sat',
                              ][day.weekday % 7],
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.w500,
                                color: isSelected
                                    ? scheme.onPrimary.withValues(alpha: 0.8)
                                    : scheme.onSurface.withValues(alpha: 0.55),
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              day.day.toString(),
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? scheme.onPrimary
                                    : scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SizedBox(height: 20.h),

              // 24/7 15-minute slots
              Text(
                'Available 15-minute slots',
                style: TextStyle(
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              SizedBox(height: 8.h),

              if (vm.isLoadingSlots)
                Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 20.h),
                    child: CircularProgressIndicator(
                      color: scheme.primary,
                      strokeWidth: 2.r,
                    ),
                  ),
                )
              else if (vm.slots.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.h),
                  child: Center(
                    child: Text(
                      'No slots available on this date.',
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: scheme.onSurface.withValues(alpha: 0.50),
                      ),
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: vm.slots.map((slot) {
                    final isSelected = vm.selectedSlot?.startAt == slot.startAt;
                    return InkWell(
                      onTap: () => vm.selectSlot(slot),
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurface.withValues(
                                  alpha: isDark ? 0.08 : 0.05,
                                ),
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: isSelected
                                ? scheme.primary
                                : Colors.transparent,
                          ),
                        ),
                        child: Text(
                          slot.lagosTime,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? scheme.onPrimary
                                : scheme.onSurface,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),

              SizedBox(height: 22.h),
              const DeliveryAddressSection(),
              SizedBox(height: 14.h),

              // Confirm Booking Button
              SizedBox(
                width: double.infinity,
                height: 46.h,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: scheme.primary,
                    foregroundColor: scheme.onPrimary,
                    disabledBackgroundColor: scheme.primary.withValues(
                      alpha: 0.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  icon: Icon(Icons.check_circle_outline_rounded, size: 18.r),
                  label: vm.isLoading
                      ? SizedBox(
                          width: 20.r,
                          height: 20.r,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.r,
                            color: scheme.onPrimary,
                          ),
                        )
                      : Text(
                          vm.selectedSlot == null
                              ? 'Select a time slot'
                              : vm.address == null
                              ? 'Enter your delivery address'
                              : 'Confirm Booking for ${vm.selectedSlot?.lagosTime ?? ""}',
                          style: TextStyle(
                            fontSize: 13.5.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                  onPressed:
                      vm.selectedSlot == null ||
                          vm.address == null ||
                          vm.isLoading
                      ? null
                      : () async {
                          final appointment = await vm.confirmBooking();

                          if (appointment == null) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.redAccent,
                                  content: Text(
                                    vm.errorMessage ??
                                        "Failed to book appointment. Please try another slot.",
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          if (context.mounted) {
                            CallNotificationService.notifyDoctorNewBooking(
                              doctor.id,
                            );
                            ref
                                .read(telemedicineBookingViewModelProvider)
                                .fetchAppointments(isDoctor: false);

                            Navigator.pop(context); // Close bottom sheet
                            _showBookingSuccessDialog(
                              context,
                              appointment,
                              doctor,
                              scheme,
                              isDark,
                            );
                          }
                        },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildModeChip({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ColorScheme scheme,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            color: isSelected
                ? scheme.primary.withValues(alpha: 0.12)
                : scheme.onSurface.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(
              color: isSelected ? scheme.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17.r,
                color: isSelected
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.6),
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BOOKING SUCCESS DIALOG
  // ============================================================
  void _showBookingSuccessDialog(
    BuildContext context,
    AppointmentModel appointment,
    DoctorModel doctor,
    ColorScheme scheme,
    bool isDark,
  ) {
    final date = appointment.appointmentDate.toLocal();
    final dateStr = "${date.day}/${date.month}/${date.year}";
    final timeStr =
        "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22.r),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60.r,
              height: 60.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF25D366).withValues(alpha: 0.15),
              ),
              child: Icon(
                Icons.check_rounded,
                color: const Color(0xFF25D366),
                size: 36.r,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              "Request sent",
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 17.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6.h),
            Text(
              "${doctor.fullName} will approve your ${appointment.isChat ? 'chat' : 'audio call'}. We'll tell you when it's approved.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface.withValues(alpha: 0.6),
                fontSize: 12.sp,
                height: 1.35,
              ),
            ),
            SizedBox(height: 16.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: isDark ? 0.08 : 0.04),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildSummaryItem("Date", dateStr, scheme),
                  _buildSummaryItem("Time", timeStr, scheme),
                  _buildSummaryItem(
                    "Mode",
                    appointment.typeLabel,
                    scheme,
                    highlight: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            Text(
              "Have a lab result? Open this consultation and tap Lab results and documents to add it.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.tertiary,
                fontSize: 11.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Return back to Home Dashboard
              },
              child: Text(
                "Return to Dashboard",
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(
    String label,
    String value,
    ColorScheme scheme, {
    bool highlight = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: scheme.onSurface.withValues(alpha: 0.5),
            fontSize: 10.5.sp,
          ),
        ),
        SizedBox(height: 2.h),
        Text(
          value,
          style: TextStyle(
            color: highlight ? scheme.primary : scheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 12.sp,
          ),
        ),
      ],
    );
  }
}
