import 'network_service.dart';

class ManagerApprovalService {
  final NetworkService _network = NetworkService();

  Future<List<Map<String, dynamic>>> getPendingLeaves() async {
    final res = await _network.get('/leaves/pending/all');
    final list = (res['leaves'] ?? res['data'] ?? []) as List<dynamic>;
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> reviewLeave(
    String id, {
    required bool approve,
    String remarks = '',
  }) async {
    final endpoint = approve ? '/leaves/$id/approve' : '/leaves/$id/reject';
    await _network.put(endpoint, {
      if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
      if (!approve && remarks.trim().isNotEmpty)
        'rejectionReason': remarks.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingRegularizations() async {
    final res = await _network.get(
      '/attendance/regularization/all',
      query: {'status': 'pending'},
    );
    final list =
        (res['regularizations'] ?? res['data'] ?? []) as List<dynamic>;
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> reviewRegularization(
    String id, {
    required bool approve,
    String reviewRemarks = '',
  }) async {
    await _network.put('/attendance/regularization/$id/status', {
      'status': approve ? 'approved' : 'rejected',
      if (reviewRemarks.trim().isNotEmpty)
        'reviewRemarks': reviewRemarks.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingComboOffs() async {
    final res = await _network.get(
      '/combooff',
      query: {'status': 'pending'},
    );
    final list = (res['comboOffs'] ?? res['data'] ?? []) as List<dynamic>;
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> reviewComboOff(
    String id, {
    required bool approve,
    String remarks = '',
  }) async {
    await _network.put('/combooff/$id/review', {
      'action': approve ? 'approve' : 'reject',
      if (remarks.trim().isNotEmpty) 'remarks': remarks.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingExpenses() async {
    final res = await _network.get('/expenses/hr/pending');
    final list = (res['expenses'] ?? res['data'] ?? []) as List<dynamic>;
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> reviewExpense(
    String id, {
    required bool approve,
    String comments = '',
  }) async {
    await _network.put('/expenses/$id/hr-approve', {
      'status': approve ? 'approved' : 'rejected',
      if (comments.trim().isNotEmpty) 'comments': comments.trim(),
    });
  }

  Future<List<Map<String, dynamic>>> getPendingResignations() async {
    final res = await _network.get(
      '/resignations',
      query: {'status': 'Pending Approval'},
    );
    final list = (res['data'] ?? res['resignations'] ?? []) as List<dynamic>;
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> reviewResignation(
    String id, {
    required bool approve,
    String remarks = '',
  }) async {
    await _network.patch('/resignations/$id/decision', {
      'action': approve ? 'approve' : 'reject',
      if (remarks.trim().isNotEmpty) 'hrRemarks': remarks.trim(),
      if (!approve && remarks.trim().isNotEmpty)
        'rejectionReason': remarks.trim(),
    });
  }

  Future<Map<String, dynamic>> getTodayTeamAttendance() async {
    final res = await _network.get('/attendance/today-all');
    if (res is Map) {
      return Map<String, dynamic>.from(res);
    }
    return {};
  }
}
