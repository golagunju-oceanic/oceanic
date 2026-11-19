import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:oceanic/features/Telemedicine/data/datasource/call_notification_service.dart';
import 'package:oceanic/features/Telemedicine/data/models/telemedicine_model.dart';
import 'package:oceanic/features/Telemedicine/presentation/provider/telemedicine_booking_provider.dart';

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

  void _showBookingSheet(DoctorModel doctor) {
    final vm = ref.read(telemedicineBookingViewModelProvider);
    vm.selectDoctor(doctor);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _BookingBottomSheet(doctor: doctor),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = ref.watch(telemedicineBookingViewModelProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Consult a Doctor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(telemedicineBookingViewModelProvider).fetchDoctors(),
          ),
        ],
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      vm.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed: () => ref
                          .read(telemedicineBookingViewModelProvider)
                          .fetchDoctors(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : vm.doctors.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.person_off_outlined,
                    size: 50,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No doctors are currently available.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => ref
                        .read(telemedicineBookingViewModelProvider)
                        .fetchDoctors(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Refresh'),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: vm.doctors.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final doctor = vm.doctors[index];
                return Card(
                  elevation: 2,
                  color: const Color(0xFF1E1E38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => _showBookingSheet(doctor),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 26,
                            backgroundColor: Colors.blueAccent.withValues(
                              alpha: 0.2,
                            ),
                            child: const Icon(
                              Icons.person,
                              color: Colors.blueAccent,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  doctor.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${doctor.specialty ?? 'General Practitioner'} • ${doctor.isOnline ? 'Online' : 'Offline'}",
                                  style: TextStyle(
                                    color: Colors.grey[400],
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: doctor.isOnline
                                  ? Colors.green
                                  : Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _BookingBottomSheet extends ConsumerWidget {
  final DoctorModel doctor;

  const _BookingBottomSheet({required this.doctor});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.watch(telemedicineBookingViewModelProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (_, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 45,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Schedule Consultation with ${doctor.fullName}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 18),

              // Mode: Video or Audio Call
              const Text(
                'Consultation Mode',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Video Call'),
                    avatar: const Icon(Icons.videocam, size: 18),
                    selected: vm.consultationType == 'VIDEO',
                    onSelected: (_) => vm.setConsultationType('VIDEO'),
                  ),
                  const SizedBox(width: 10),
                  ChoiceChip(
                    label: const Text('Audio Call'),
                    avatar: const Icon(Icons.call, size: 18),
                    selected: vm.consultationType == 'AUDIO',
                    onSelected: (_) => vm.setConsultationType('AUDIO'),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Calendar Days Strip
              const Text(
                'Select Date',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 72,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 14,
                  itemBuilder: (ctx, i) {
                    final day = DateTime.now().add(Duration(days: i));
                    final isSelected =
                        day.day == vm.selectedDate.day &&
                        day.month == vm.selectedDate.month;

                    return GestureDetector(
                      onTap: () => vm.fetchSlotsForDate(day),
                      child: Container(
                        width: 58,
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.blueAccent
                              : Colors.grey[100],
                          borderRadius: BorderRadius.circular(14),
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
                                fontSize: 12,
                                color: isSelected
                                    ? Colors.white70
                                    : Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              day.day.toString(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? Colors.white
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              // 24/7 30-min Slots
              const Text(
                'Available 30-Min Slots',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),

              if (vm.isLoadingSlots)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.0),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (vm.slots.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No slots available for this date.',
                      style: TextStyle(color: Colors.black54),
                    ),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: vm.slots.map((slot) {
                    final isSelected = vm.selectedSlot?.startAt == slot.startAt;
                    return ActionChip(
                      label: Text(slot.lagosTime),
                      backgroundColor: isSelected
                          ? Colors.blueAccent
                          : Colors.grey[200],
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                      onPressed: () => vm.selectSlot(slot),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 30),

              // Book Slot Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(
                    Icons.check_circle_outline,
                    color: Colors.white,
                  ),
                  label: vm.isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Text(
                          vm.selectedSlot == null
                              ? 'Select a time slot'
                              : 'Confirm Booking for ${vm.selectedSlot!.lagosTime}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                  onPressed: vm.selectedSlot == null || vm.isLoading
                      ? null
                      : () async {
                          // 1. Save schedule in database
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

  void _showBookingSuccessDialog(
    BuildContext context,
    AppointmentModel appointment,
    DoctorModel doctor,
  ) {
    final date = appointment.appointmentDate.toLocal();
    final dateStr = "${date.day}/${date.month}/${date.year}";
    final timeStr =
        "${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E38),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 35,
              backgroundColor: Color(0xFF25D366),
              child: Icon(Icons.check, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 18),
            const Text(
              "Appointment Confirmed!",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "Your ${appointment.type.toLowerCase()} consultation with ${doctor.fullName} is scheduled.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[400], fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF121224),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text(
                        "Date",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dateStr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const Text(
                        "Time",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timeStr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    children: [
                      const Text(
                        "Mode",
                        style: TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appointment.type,
                        style: const TextStyle(
                          color: Colors.blueAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              "An alert banner will appear on your dashboard 5 minutes before the session starts.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFFFD279), fontSize: 11),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Return back to Home Dashboard
              },
              child: const Text(
                "Return to Dashboard",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
