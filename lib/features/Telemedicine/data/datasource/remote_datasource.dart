// import 'package:dio/dio.dart';
// import '../../../../core/network/api_client.dart';
// import '../../../../core/network/network_exception.dart';
// import '../models/agora_token_response.dart';
// import '../models/appointment_model.dart';
// import '../models/chat_message_model.dart';

// class TelemedicineRemoteDataSource {
//   final ApiClient apiClient;

//   TelemedicineRemoteDataSource(this.apiClient);

//   /// Called when joining an existing channel (e.g. Doctor accepting a call)
//   Future<AgoraTokenResponse> generateToken(GenerateTokenRequest request) async {
//     try {
//       final response = await apiClient.post(
//         '/telemedicine/token',
//         body: request.toJson(),
//       );
//       return AgoraTokenResponse.fromJson(response.data);
//     } on DioException catch (e) {
//       throw NetworkException.fromDio(e);
//     }
//   }

//   /// Called by the Enrollee/Patient to ring the doctor and create the channel
//   Future<AgoraTokenResponse> initiateCall(InitiateCallRequest request) async {
//     try {
//       final response = await apiClient.post(
//         '/telemedicine/call/initiate',
//         body: request.toJson(),
//       );
//       return AgoraTokenResponse.fromJson(response.data);
//     } on DioException catch (e) {
//       throw NetworkException.fromDio(e);
//     }
//   }
// }