import 'package:flutter/foundation.dart';

import '../../models/product.dart';
import '../../services/scan_service.dart';
import 'scan_repository.dart';

class ScanProvider extends ChangeNotifier {
  ScanProvider({Future<ScanLookup> Function(String)? lookup})
    : _lookup = lookup ?? ScanRepository().findByCode;

  final Future<ScanLookup> Function(String) _lookup;
  int _request = 0;
  bool isLoading = false;
  bool hasScanned = false;
  bool failed = false;
  bool catalogAvailable = true;
  String? referenceName;
  Uri? referenceUrl;
  String lastCode = '';
  List<Product> results = [];

  Future<void> scanCode(String code) async {
    final cleanCode = ScanService.normalizeCode(code);
    if (cleanCode.isEmpty || hasScanned) return;

    final request = ++_request;
    hasScanned = true;
    isLoading = true;
    lastCode = cleanCode;
    notifyListeners();

    try {
      final reply = await _lookup(cleanCode);
      if (request != _request) return;
      results = reply.products;
      referenceName = reply.referenceName;
      referenceUrl = reply.referenceUrl;
      catalogAvailable = reply.catalogAvailable;
    } catch (_) {
      if (request == _request) failed = true;
    } finally {
      if (request == _request) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  void resetScanner() {
    _request++;
    hasScanned = false;
    isLoading = false;
    failed = false;
    catalogAvailable = true;
    referenceName = null;
    referenceUrl = null;
    lastCode = '';
    results = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _request++;
    super.dispose();
  }
}
