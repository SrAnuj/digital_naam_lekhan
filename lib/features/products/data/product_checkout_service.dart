import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';

class ProductCheckoutService {
  ProductCheckoutService(ApiClient apiClient) : _dio = apiClient.dio;

  final Dio _dio;

  /// Step 1: Create a product order in Laravel.
  Future<Map<String, dynamic>> createOrder({
    required int productVariantId,
    required int sankalpId,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    Map<String, dynamic>? shippingAddress,
    int quantity = 1,
  }) async {
    final payload = <String, dynamic>{
      'product_variant_id': productVariantId,
      'quantity': quantity,
      'sankalp_id': sankalpId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      if (customerEmail != null && customerEmail.trim().isNotEmpty)
        'customer_email': customerEmail.trim(),
      if (shippingAddress != null) 'shipping_address': shippingAddress,
    };

    final response = await _dio.post(
      'orders',
      data: payload,
    );

    return _asMap(response.data);
  }

  /// Step 2: Create a Razorpay order for the local Laravel order.
  Future<Map<String, dynamic>> createRazorpayOrder({
    required int localOrderId,
  }) async {
    final response = await _dio.post(
      'orders/$localOrderId/payment',
    );

    return _asMap(response.data);
  }

  /// Step 3: Verify Razorpay payment on Laravel.
  Future<Map<String, dynamic>> verifyPayment({
    required int localOrderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await _dio.post(
      'payments/verify',
      data: {
        'order_id': localOrderId,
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

    throw Exception('Invalid API response received from server.');
  }
}
