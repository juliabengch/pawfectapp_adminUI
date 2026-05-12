import 'package:supabase_flutter/supabase_flutter.dart';

class AdminRemoteDataSource {
  const AdminRemoteDataSource(this._client);

  final SupabaseClient _client;

  // ── Dashboard ───────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getDashboard() async {
    final users = await getUsers();
    final sellerRequests = await getSellerRequests();
    final riderRequests = await getRiderRequests();

    final orders = await _client
        .from('orders')
        .select('id, total_amount, status');
    final orderRows = (orders as List).whereType<Map<String, dynamic>>().toList();
    final revenue = orderRows.fold<double>(0, (sum, row) {
      return sum + ((row['total_amount'] as num?)?.toDouble() ?? 0);
    });
    final pendingOrders = orderRows.where((r) => r['status'] == 'pending').length;

    return <String, dynamic>{
      'users': <String, dynamic>{'total': users.length},
      'orders': <String, dynamic>{
        'total': orderRows.length,
        'revenue': revenue,
        'pending': pendingOrders,
      },
      'pending': <String, dynamic>{
        'seller_requests': sellerRequests.where((r) => r['status'] == 'pending').length,
        'rider_requests': riderRequests.where((r) => r['status'] == 'pending').length,
      },
    };
  }

  // ── Users ───────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getUsers({
    String? role,
    String? status,
  }) async {
    // Select created_at so we can order by it safely (UUID ids can't be ordered)
    var query = _client
        .from('profiles')
        .select('id, email, role, status, created_at');
    if (role != null && role.isNotEmpty) query = query.eq('role', role);
    if (status != null && status.isNotEmpty) query = query.eq('status', status);
    final response = await query.order('created_at', ascending: false);
    return (response as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> updateUserStatus({
    required dynamic userId,
    required String status,
    String? reason,
  }) async {
    await _client.from('profiles').update(<String, dynamic>{
      'status': status,
      if (reason != null && reason.isNotEmpty) 'status_reason': reason,
    }).eq('id', userId.toString());
  }

  // ── Seller Requests ─────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getSellerRequests() async {
    final response = await _client
        .from('seller_requests')
        .select('id, business_name, applicant_name, status, created_at')
        .order('created_at', ascending: false);
    return (response as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> approveSellerRequest(dynamic requestId, {String? notes}) async {
    await _client.from('seller_requests').update(<String, dynamic>{
      'status': 'approved',
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    }).eq('id', requestId.toString());
  }

  Future<void> rejectSellerRequest(dynamic requestId, {required String notes}) async {
    await _client.from('seller_requests').update(<String, dynamic>{
      'status': 'rejected',
      'notes': notes,
    }).eq('id', requestId.toString());
  }

  // ── Rider Requests ──────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getRiderRequests() async {
    final response = await _client
        .from('rider_requests')
        .select('id, applicant_name, vehicle_type, status, created_at')
        .order('created_at', ascending: false);
    return (response as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> approveRiderRequest(dynamic requestId, {String? notes}) async {
    await _client.from('rider_requests').update(<String, dynamic>{
      'status': 'approved',
      if (notes != null && notes.isNotEmpty) 'notes': notes,
    }).eq('id', requestId.toString());
  }

  Future<void> rejectRiderRequest(dynamic requestId, {required String notes}) async {
    await _client.from('rider_requests').update(<String, dynamic>{
      'status': 'rejected',
      'notes': notes,
    }).eq('id', requestId.toString());
  }

  // ── Orders ──────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getOrders({String? status}) async {
    var query = _client.from('orders').select(
      'id, total_amount, status, payment_method, created_at, user_id, seller_id',
    );
    if (status != null && status.isNotEmpty) query = query.eq('status', status);
    final response = await query.order('created_at', ascending: false);
    return (response as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> updateOrderStatus({
    required dynamic orderId,
    required String status,
  }) async {
    await _client.from('orders').update(<String, dynamic>{
      'status': status,
    }).eq('id', orderId.toString());
  }

  // ── Products ─────────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getProducts({String? status}) async {
    var query = _client.from('products').select(
      'id, name, price, stock_quantity, status, created_at, seller_id, category_id',
    );
    if (status != null && status.isNotEmpty) query = query.eq('status', status);
    final response = await query.order('created_at', ascending: false);
    return (response as List).whereType<Map<String, dynamic>>().toList();
  }

  Future<void> updateProductStatus({
    required dynamic productId,
    required String status,
  }) async {
    await _client.from('products').update(<String, dynamic>{
      'status': status,
    }).eq('id', productId.toString());
  }

  // ── Analytics ────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getAnalytics() async {
    final orders = await _client
        .from('orders')
        .select('id, total_amount, status, created_at');
    final orderRows = (orders as List).whereType<Map<String, dynamic>>().toList();

    final revenue = orderRows.fold<double>(
      0, (sum, r) => sum + ((r['total_amount'] as num?)?.toDouble() ?? 0));
    final avgOrder = orderRows.isEmpty ? 0.0 : revenue / orderRows.length;

    final products = await _client
        .from('products')
        .select('id, name, status')
        .order('created_at', ascending: false)
        .limit(5);
    final topProducts = (products as List).whereType<Map<String, dynamic>>().toList();

    return <String, dynamic>{
      'total_orders': orderRows.length,
      'total_revenue': revenue,
      'avg_order_value': avgOrder,
      'top_products': topProducts,
    };
  }

  // ── Settings ─────────────────────────────────────────────────────────────────

  Future<Map<String, String>> getSettings() async {
    final response = await _client
        .from('app_settings')
        .select('setting_key, setting_value')
        .order('setting_key');
    final settings = <String, String>{};
    for (final row in (response as List).whereType<Map<String, dynamic>>()) {
      settings[row['setting_key']?.toString() ?? ''] =
          row['setting_value']?.toString() ?? '';
    }
    return settings;
  }

  Future<void> updateSettings(Map<String, String> settings) async {
    for (final entry in settings.entries) {
      await _client.from('app_settings').upsert(<String, dynamic>{
        'setting_key': entry.key,
        'setting_value': entry.value,
      });
    }
  }
}
