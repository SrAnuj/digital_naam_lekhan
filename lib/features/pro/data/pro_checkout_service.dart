import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

class ProCheckoutService {
  ProCheckoutService(ApiClient apiClient) : _dio = apiClient.dio;

  final Dio _dio;

  /// Step 1: Fetch available PRO subscription plans.
  Future<Map<String, dynamic>> getPlans() async {
    final response = await _dio.get('pro/plans');
    return _asMap(response.data);
  }

  /// Step 2: Fetch current user's PRO subscription status.
  Future<Map<String, dynamic>> getStatus() async {
    final response = await _dio.get('pro/status');
    return _asMap(response.data);
  }

  Future<Map<String, dynamic>> getHistory({int page = 1}) async {
    final response = await _dio.get(
      'pro/history',
      queryParameters: {'page': page},
    );

    return _asMap(response.data);
  }

  /// Step 3: Create a PRO subscription and Razorpay order.
  Future<Map<String, dynamic>> createOrder({
    required int planId,
  }) async {
    final response = await _dio.post(
      'pro/payment/order',
      data: {
        'plan_id': planId,
      },
    );

    return _asMap(response.data);
  }

  /// Step 4: Verify Razorpay payment with Laravel.
  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await _dio.post(
      'pro/payment/verify',
      data: {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
    );

    return _asMap(response.data);
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw Exception(
      'Invalid API response received from PRO server.',
    );
  }
}
