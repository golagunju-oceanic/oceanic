import '../../data/models/agora_token_response.dart';
import '../../data/models/prescription_model.dart';
import '../repository/telemedicine_repository.dart';

class TelemedicineUseCase {
  final TelemedicineRepository _repository;

  TelemedicineUseCase(this._repository);

  Future<AgoraTokenResponse> getAgoraToken(String appointmentId) {
    return _repository.getAgoraToken(appointmentId);
  }

  Future<PrescriptionModel> submitPrescription({
    required String appointmentId,
    required String diagnosis,
    String? clinicalNotes,
    required List<PrescriptionItemModel> items,
  }) {
    return _repository.savePrescription(
      appointmentId: appointmentId,
      diagnosis: diagnosis,
      clinicalNotes: clinicalNotes,
      items: items,
    );
  }

  Future<PrescriptionModel> getPrescription(String appointmentId) {
    return _repository.getPrescription(appointmentId);
  }
}
