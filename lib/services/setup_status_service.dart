import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../models/setup_status_model.dart';
import 'api_service.dart';

class SetupStatusService {
  SetupStatusService._();
  static final SetupStatusService instance = SetupStatusService._();

  Future<SetupStatusModel> publicStatus() async {
    final response = await ApiService.instance.get(ApiEndpoints.setupPublic);
    return SetupStatusModel.fromMap(_requireMap(response));
  }

  Future<SetupStatusModel> adminStatus() async {
    final response = await ApiService.instance.get(
      ApiEndpoints.setupAdmin,
      authorized: true,
    );
    return SetupStatusModel.fromMap(_requireMap(response));
  }

  Map<String, dynamic> _requireMap(dynamic response) {
    final map = JsonReaders.asMap(response);
    if (map == null) {
      throw const NetworkException(
        'The server returned an unexpected setup status.',
        code: 'bad_payload',
      );
    }
    return map;
  }
}
