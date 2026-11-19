import '../../data/models/agora_token_response.dart';
import '../../data/models/prescription_model.dart';

abstract class TelemedicineRepository {
  Future<AgoraTokenResponse> getAgoraToken(String appointmentId);
  Future<PrescriptionModel> savePrescription({
    required String appointmentId,
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  });
  Future<PrescriptionModel> getPrescription(String appointmentId);
}