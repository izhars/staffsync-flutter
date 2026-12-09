import 'network_service.dart';

class ResignationService {
  final NetworkService _network = NetworkService();
  static const String _base = '/resignations';

  Future<Map<String, dynamic>> getMyResignation() async {
    return await _network.get('$_base/me');
  }

  Future<Map<String, dynamic>> submitResignation({
    required String resignationDate,
    required String proposedLastWorkingDate,
    required String reason,
    String remarks = '',
    String? documentPath,
  }) async {
    if (documentPath != null && documentPath.isNotEmpty) {
      return await _network.uploadFile(
        _base,
        documentPath,
        {
          'resignationDate': resignationDate,
          'proposedLastWorkingDate': proposedLastWorkingDate,
          'reason': reason,
          'remarks': remarks,
        },
        'documents',
      );
    }

    return await _network.post(_base, {
      'resignationDate': resignationDate,
      'proposedLastWorkingDate': proposedLastWorkingDate,
      'reason': reason,
      'remarks': remarks,
    });
  }

  Future<Map<String, dynamic>> withdrawResignation(String id, {String remarks = ''}) async {
    return await _network.put('$_base/$id/withdraw', {'remarks': remarks});
  }
}
