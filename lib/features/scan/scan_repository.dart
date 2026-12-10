import '../../services/scan_service.dart';

class ScanRepository {
  final ScanService _scanService = ScanService();

  Future<ScanLookup> findByCode(String code) => _scanService.findByCode(code);
}
