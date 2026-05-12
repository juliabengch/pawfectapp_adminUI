import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pawfect_finds_mobile/src/core/supabase/supabase_client_provider.dart';
import 'package:pawfect_finds_mobile/src/core/ui/app_toast.dart';
import 'package:pawfect_finds_mobile/src/features/admin/data/datasources/admin_remote_data_source.dart';

final adminRemoteDataSourceProvider = Provider<AdminRemoteDataSource>((ref) {
  return AdminRemoteDataSource(ref.watch(supabaseClientProvider));
});

// Standalone providers for screens that need their own data stream
final adminOrdersProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.watch(adminRemoteDataSourceProvider).getOrders();
});

final adminProductsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  return ref.watch(adminRemoteDataSourceProvider).getProducts();
});

final adminAnalyticsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) {
  return ref.watch(adminRemoteDataSourceProvider).getAnalytics();
});

final adminDashboardControllerProvider =
    StateNotifierProvider<AdminDashboardController, AdminDashboardState>((ref) {
  return AdminDashboardController(ref.watch(adminRemoteDataSourceProvider));
});

class AdminDashboardState {
  const AdminDashboardState({
    required this.isLoading,
    required this.isActing,
    required this.dashboard,
    required this.users,
    required this.sellerRequests,
    required this.riderRequests,
    required this.settings,
    required this.errorMessage,
  });

  final bool isLoading;
  final bool isActing;
  final Map<String, dynamic> dashboard;
  final List<Map<String, dynamic>> users;
  final List<Map<String, dynamic>> sellerRequests;
  final List<Map<String, dynamic>> riderRequests;
  final Map<String, String> settings;
  final String? errorMessage;

  static const initial = AdminDashboardState(
    isLoading: false,
    isActing: false,
    dashboard: <String, dynamic>{},
    users: <Map<String, dynamic>>[],
    sellerRequests: <Map<String, dynamic>>[],
    riderRequests: <Map<String, dynamic>>[],
    settings: <String, String>{},
    errorMessage: null,
  );

  AdminDashboardState copyWith({
    bool? isLoading,
    bool? isActing,
    Map<String, dynamic>? dashboard,
    List<Map<String, dynamic>>? users,
    List<Map<String, dynamic>>? sellerRequests,
    List<Map<String, dynamic>>? riderRequests,
    Map<String, String>? settings,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AdminDashboardState(
      isLoading: isLoading ?? this.isLoading,
      isActing: isActing ?? this.isActing,
      dashboard: dashboard ?? this.dashboard,
      users: users ?? this.users,
      sellerRequests: sellerRequests ?? this.sellerRequests,
      riderRequests: riderRequests ?? this.riderRequests,
      settings: settings ?? this.settings,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AdminDashboardController extends StateNotifier<AdminDashboardState> {
  AdminDashboardController(this._remote) : super(AdminDashboardState.initial);

  final AdminRemoteDataSource _remote;

  Future<void> loadInitial() async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final results = await Future.wait([
        _remote.getDashboard(),
        _remote.getUsers(),
        _remote.getSellerRequests(),
        _remote.getRiderRequests(),
        _remote.getSettings(),
      ]);
      state = state.copyWith(
        isLoading: false,
        dashboard: results[0] as Map<String, dynamic>,
        users: results[1] as List<Map<String, dynamic>>,
        sellerRequests: results[2] as List<Map<String, dynamic>>,
        riderRequests: results[3] as List<Map<String, dynamic>>,
        settings: results[4] as Map<String, String>,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load: $e',
      );
    }
  }

  Future<void> updateUserStatus({
    required dynamic userId,
    required String status,
  }) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.updateUserStatus(userId: userId, status: status);
      // Optimistically update local list
      final updated = state.users.map((u) {
        if (u['id']?.toString() == userId.toString()) {
          return <String, dynamic>{...u, 'status': status};
        }
        return u;
      }).toList();
      state = state.copyWith(isActing: false, users: updated, clearError: true);
      AppToast.success('User status updated');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to update user: $e');
      AppToast.error('Failed to update user status');
    }
  }

  Future<void> approveSellerRequest(dynamic requestId) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.approveSellerRequest(requestId);
      final updated = state.sellerRequests.map((r) {
        if (r['id']?.toString() == requestId.toString()) {
          return <String, dynamic>{...r, 'status': 'approved'};
        }
        return r;
      }).toList();
      state = state.copyWith(isActing: false, sellerRequests: updated, clearError: true);
      AppToast.success('Seller request approved');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to approve: $e');
      AppToast.error('Failed to approve seller request');
    }
  }

  Future<void> rejectSellerRequest({
    required dynamic requestId,
    required String notes,
  }) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.rejectSellerRequest(requestId, notes: notes);
      final updated = state.sellerRequests.map((r) {
        if (r['id']?.toString() == requestId.toString()) {
          return <String, dynamic>{...r, 'status': 'rejected'};
        }
        return r;
      }).toList();
      state = state.copyWith(isActing: false, sellerRequests: updated, clearError: true);
      AppToast.info('Seller request rejected');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to reject: $e');
      AppToast.error('Failed to reject seller request');
    }
  }

  Future<void> approveRiderRequest(dynamic requestId) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.approveRiderRequest(requestId);
      final updated = state.riderRequests.map((r) {
        if (r['id']?.toString() == requestId.toString()) {
          return <String, dynamic>{...r, 'status': 'approved'};
        }
        return r;
      }).toList();
      state = state.copyWith(isActing: false, riderRequests: updated, clearError: true);
      AppToast.success('Rider request approved');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to approve: $e');
      AppToast.error('Failed to approve rider request');
    }
  }

  Future<void> rejectRiderRequest({
    required dynamic requestId,
    required String notes,
  }) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.rejectRiderRequest(requestId, notes: notes);
      final updated = state.riderRequests.map((r) {
        if (r['id']?.toString() == requestId.toString()) {
          return <String, dynamic>{...r, 'status': 'rejected'};
        }
        return r;
      }).toList();
      state = state.copyWith(isActing: false, riderRequests: updated, clearError: true);
      AppToast.info('Rider request rejected');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to reject: $e');
      AppToast.error('Failed to reject rider request');
    }
  }

  Future<void> updateOrderStatus({
    required dynamic orderId,
    required String status,
  }) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.updateOrderStatus(orderId: orderId, status: status);
      state = state.copyWith(isActing: false, clearError: true);
      AppToast.success('Order status updated');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to update order: $e');
      AppToast.error('Failed to update order status');
    }
  }

  Future<void> updateSettings(Map<String, String> settings) async {
    if (state.isActing) return;
    state = state.copyWith(isActing: true, clearError: true);
    try {
      await _remote.updateSettings(settings);
      final fresh = await _remote.getSettings();
      state = state.copyWith(isActing: false, settings: fresh, clearError: true);
      AppToast.success('Settings updated');
    } catch (e) {
      state = state.copyWith(isActing: false, errorMessage: 'Failed to update settings: $e');
      AppToast.error('Failed to update settings');
    }
  }
}
