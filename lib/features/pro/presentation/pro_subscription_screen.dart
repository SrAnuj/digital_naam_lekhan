import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../../core/services/app_services.dart';

class ProSubscriptionScreen extends StatefulWidget {
  const ProSubscriptionScreen({super.key});

  @override
  State<ProSubscriptionScreen> createState() => _ProSubscriptionScreenState();
}

class _ProSubscriptionScreenState extends State<ProSubscriptionScreen> {
  static const Color _maroon = Color(0xFF7B1113);
  static const Color _cream = Color(0xFFFFF8EA);
  static const Color _gold = Color(0xFFC49A45);
  static const Color _ink = Color(0xFF352B27);
  static const Color _muted = Color(0xFF85766D);

  late final Razorpay _razorpay;

  // Subscription data.
  List<Map<String, dynamic>> _plans = [];
  Map<String, dynamic>? _subscription;

  bool _hasProAccess = false;
  bool _isLoading = true;
  bool _isProcessing = false;

  String? _errorMessage;

  // Payment history.
  List<Map<String, dynamic>> _history = [];

  int _historyPage = 1;
  int _historyLastPage = 1;

  bool _isHistoryLoading = false;
  bool _isLoadingMoreHistory = false;

  String? _historyError;

  // Current Razorpay checkout.
  String? _pendingRazorpayOrderId;
  int? _pendingPlanId;

  @override
  void initState() {
    super.initState();

    _razorpay = Razorpay();

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_SUCCESS,
      _handlePaymentSuccess,
    );

    _razorpay.on(
      Razorpay.EVENT_PAYMENT_ERROR,
      _handlePaymentError,
    );

    _razorpay.on(
      Razorpay.EVENT_EXTERNAL_WALLET,
      _handleExternalWallet,
    );

    _loadData();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  // --------------------------------------------------
  // RESPONSE HELPERS
  // --------------------------------------------------

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  String _string(dynamic value) {
    return value?.toString() ?? '';
  }

  int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _rupees(dynamic paise) {
    final amount = _int(paise) / 100;
    return '\u20B9${amount.toStringAsFixed(0)}';
  }

  String _formatDate(dynamic value) {
    final raw = _string(value);

    if (raw.isEmpty) return 'Not available';

    final date = DateTime.tryParse(raw);

    if (date == null) return raw;

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // --------------------------------------------------
  // LOAD SUBSCRIPTION DATA
  // --------------------------------------------------

  Future<void> _loadData() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        AppServices.pro.getPlans(),
        AppServices.pro.getStatus(),
      ]);

      final plansResponse = results[0];
      final statusResponse = results[1];

      if (plansResponse['success'] != true) {
        throw Exception(
          plansResponse['message'] ?? 'Unable to load PRO plans.',
        );
      }

      if (statusResponse['success'] != true) {
        throw Exception(
          statusResponse['message'] ?? 'Unable to load PRO status.',
        );
      }

      final rawPlans = plansResponse['data'];

      final plans = rawPlans is List
          ? rawPlans
              .map((item) => _asMap(item))
              .where((item) => item.isNotEmpty)
              .toList()
          : <Map<String, dynamic>>[];

      final statusData = _asMap(statusResponse['data']);

      if (!mounted) return;

      setState(() {
        _plans = plans;
        _hasProAccess = statusData['has_pro_access'] == true;

        _subscription = statusData['subscription'] == null
            ? null
            : _asMap(statusData['subscription']);

        _isLoading = false;
      });

      // History loads independently.
      await _loadHistory(reset: true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  // --------------------------------------------------
  // LOAD PAYMENT HISTORY
  // --------------------------------------------------

  Future<void> _loadHistory({bool reset = false}) async {
    if (_isHistoryLoading || _isLoadingMoreHistory) {
      return;
    }

    final requestedPage = reset ? 1 : _historyPage + 1;

    if (!reset && requestedPage > _historyLastPage) {
      return;
    }

    if (!mounted) return;

    setState(() {
      if (reset) {
        _isHistoryLoading = true;
        _historyError = null;
        _history = [];
        _historyPage = 1;
        _historyLastPage = 1;
      } else {
        _isLoadingMoreHistory = true;
        _historyError = null;
      }
    });

    try {
      final response = await AppServices.pro.getHistory(
        page: requestedPage,
      );

      if (response['success'] != true) {
        throw Exception(
          response['message'] ?? 'Unable to load payment history.',
        );
      }

      final rawData = response['data'];
      final meta = _asMap(response['meta']);

      final records = rawData is List
          ? rawData
              .map((item) => _asMap(item))
              .where((item) => item.isNotEmpty)
              .toList()
          : <Map<String, dynamic>>[];

      if (!mounted) return;

      setState(() {
        if (reset) {
          _history = records;
        } else {
          _history.addAll(records);
        }

        _historyPage = _int(meta['current_page']) > 0
            ? _int(meta['current_page'])
            : requestedPage;

        _historyLastPage = _int(meta['last_page']) > 0
            ? _int(meta['last_page'])
            : _historyPage;

        _historyError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _historyError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isHistoryLoading = false;
          _isLoadingMoreHistory = false;
        });
      }
    }
  }

  Future<void> _loadMoreHistory() async {
    await _loadHistory();
  }

  // --------------------------------------------------
  // RAZORPAY CHECKOUT
  // --------------------------------------------------

  Future<void> _purchasePlan(
    Map<String, dynamic> plan,
  ) async {
    if (_isProcessing) return;

    final planId = _int(plan['id']);

    if (planId <= 0) {
      _showMessage('Invalid subscription plan.');
      return;
    }

    setState(() {
      _isProcessing = true;
      _pendingPlanId = planId;
      _pendingRazorpayOrderId = null;
    });

    try {
      // Step 1: Create order through Laravel.
      final orderResponse = await AppServices.pro.createOrder(
        planId: planId,
      );

      if (orderResponse['success'] != true) {
        throw Exception(
          orderResponse['message'] ?? 'Unable to create PRO payment order.',
        );
      }

      final orderData = _asMap(orderResponse['data']);

      final keyId = _string(orderData['razorpay_key_id']);
      final orderId = _string(orderData['razorpay_order_id']);
      final amount = _int(orderData['amount']);
      final currency = _string(orderData['currency']);

      if (keyId.isEmpty || orderId.isEmpty || amount <= 0 || currency.isEmpty) {
        throw Exception(
          'Invalid Razorpay order details received from server.',
        );
      }

      _pendingRazorpayOrderId = orderId;

      if (!mounted) return;

      // Step 2: Open Razorpay Checkout.
      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'name': 'NaamVriddhi',
        'description': _string(plan['name']),
        'order_id': orderId,
        'theme': {
          'color': '#7B1113',
        },
        'notes': {
          'plan_id': planId.toString(),
          'purpose': 'pro_subscription',
        },
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _pendingPlanId = null;
        _pendingRazorpayOrderId = null;
      });

      _showMessage(
        'Unable to start PRO checkout: $e',
      );
    }
  }

  // --------------------------------------------------
  // RAZORPAY SUCCESS CALLBACK
  // --------------------------------------------------

  Future<void> _handlePaymentSuccess(
    PaymentSuccessResponse response,
  ) async {
    final paymentId = response.paymentId ?? '';
    final orderId = response.orderId ?? '';
    final signature = response.signature ?? '';

    if (_pendingPlanId == null ||
        _pendingRazorpayOrderId == null ||
        paymentId.isEmpty ||
        orderId.isEmpty ||
        signature.isEmpty ||
        orderId != _pendingRazorpayOrderId) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      _showMessage(
        'Payment details could not be matched with your order. '
        'Please refresh your subscription status before trying again.',
      );

      return;
    }

    if (mounted) {
      setState(() {
        _isProcessing = true;
      });
    }

    try {
      // Step 3: Verify payment with Laravel.
      final verifyResponse = await AppServices.pro.verifyPayment(
        razorpayOrderId: orderId,
        razorpayPaymentId: paymentId,
        razorpaySignature: signature,
      );

      if (verifyResponse['success'] != true) {
        throw Exception(
          verifyResponse['message'] ?? 'Payment verification failed.',
        );
      }

      final data = _asMap(verifyResponse['data']);

      final paymentVerified = data['payment_verified'] == true;

      final hasProAccess = data['has_pro_access'] == true;

      // Never unlock PRO using the Razorpay callback alone.
      if (!paymentVerified || !hasProAccess) {
        throw Exception(
          'Payment verification is not yet confirmed by the server. '
          'Please refresh your subscription status. '
          'Do not make another payment until the status is checked.',
        );
      }

      // Refresh plans, subscription and history.
      await _loadData();

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _pendingPlanId = null;
        _pendingRazorpayOrderId = null;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: const Row(
              children: [
                Icon(
                  Icons.verified_rounded,
                  color: Colors.green,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text('PRO Activated!'),
                ),
              ],
            ),
            content: const Text(
              'Your payment has been verified successfully. '
              'Your PRO subscription is now active.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: const Text(
                  'Continue',
                  style: TextStyle(
                    color: _maroon,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isProcessing = false;
        _pendingPlanId = null;
        _pendingRazorpayOrderId = null;
      });

      // Recheck server status.
      await _loadData();

      if (!mounted) return;

      _showMessage(
        'Payment callback received, but verification is pending. '
        'Please do not pay again. Refresh your status or contact support. '
        'Details: $e',
      );
    }
  }

  // --------------------------------------------------
  // RAZORPAY FAILURE CALLBACK
  // --------------------------------------------------

  void _handlePaymentError(
    PaymentFailureResponse response,
  ) {
    if (!mounted) return;

    setState(() {
      _isProcessing = false;
      _pendingPlanId = null;
      _pendingRazorpayOrderId = null;
    });

    final message = response.message?.trim();

    _showMessage(
      message == null || message.isEmpty
          ? 'Payment was cancelled or could not be completed.'
          : 'Payment not completed: $message',
    );

    _loadData();
  }

  // --------------------------------------------------
  // EXTERNAL WALLET CALLBACK
  // --------------------------------------------------

  void _handleExternalWallet(
    ExternalWalletResponse response,
  ) {
    if (!mounted) return;

    setState(() {
      _isProcessing = false;
      _pendingPlanId = null;
      _pendingRazorpayOrderId = null;
    });

    final wallet = response.walletName?.trim();

    _showMessage(
      'External wallet selected: '
      '${wallet == null || wallet.isEmpty ? 'Wallet' : wallet}.',
    );

    _loadData();
  }

  // --------------------------------------------------
  // HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF6E1014),
            Color(0xFF941F20),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.workspace_premium_rounded,
                color: _gold,
                size: 32,
              ),
              const SizedBox(width: 10),
              const Text(
                'NaamVriddhi PRO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Unlock premium features and take your Vridhi Naam Jap journey further.',
            style: TextStyle(
              color: Colors.white,
              height: 1.5,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          const Wrap(
            spacing: 16,
            runSpacing: 10,
            children: [
              _ProBenefit(text: 'Premium access'),
              _ProBenefit(text: 'Family Sankalp eligibility'),
              _ProBenefit(text: 'More possibilities'),
            ],
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SUBSCRIPTION STATUS
  // --------------------------------------------------

  Widget _buildSubscriptionStatus() {
    final subscription = _subscription ?? {};

    final planName = _string(subscription['plan_name']);
    final endsAt = _formatDate(subscription['ends_at']);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color:
              _hasProAccess ? const Color(0xFF6B9C65) : const Color(0xFFE7DCC9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                _hasProAccess
                    ? Icons.verified_rounded
                    : Icons.info_outline_rounded,
                color: _hasProAccess ? Colors.green : _muted,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  _hasProAccess
                      ? 'Your PRO Subscription'
                      : 'Current Subscription',
                  style: const TextStyle(
                    color: _maroon,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              if (_hasProAccess)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7F3E4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'ACTIVE',
                    style: TextStyle(
                      color: Color(0xFF34713B),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 13),
          if (_hasProAccess) ...[
            Text(
              planName.isEmpty ? 'PRO Subscription' : planName,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Valid until: $endsAt',
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
              ),
            ),
          ] else
            const Text(
              'You do not currently have an active PRO subscription.',
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PLAN CARD
  // --------------------------------------------------

  Widget _buildPlanCard(Map<String, dynamic> plan) {
    final name = _string(plan['name']);
    final interval = _string(plan['billing_interval']);
    final duration = _int(plan['duration_months']);
    final price = _rupees(plan['price_paise']);

    final isYearly = interval.toLowerCase() == 'yearly';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isYearly ? _gold : const Color(0xFFE7DCC9),
          width: isYearly ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: _maroon,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
              ),
              if (isYearly)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1D3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'YEARLY PLAN',
                    style: TextStyle(
                      color: _maroon,
                      fontWeight: FontWeight.w800,
                      fontSize: 9,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                price,
                style: const TextStyle(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 27,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  '/ ${isYearly ? 'year' : 'month'}',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            duration == 12
                ? '12 months subscription'
                : '$duration month subscription',
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : () => _purchasePlan(plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: _maroon,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey.shade400,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: _isProcessing && _pendingPlanId == _int(plan['id'])
                  ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _hasProAccess ? 'Renew / Extend PRO' : 'Get PRO',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PAYMENT HISTORY STATUS HELPERS
  // --------------------------------------------------

  Color _historyStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'captured':
        return const Color(0xFF34713B);
      case 'failed':
        return Colors.red.shade700;
      case 'authorized':
        return const Color(0xFF986A16);
      case 'created':
        return const Color(0xFF776A5A);
      default:
        return _muted;
    }
  }

  String _historyStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'captured':
        return 'SUCCESSFUL';
      case 'failed':
        return 'FAILED';
      case 'authorized':
        return 'AUTHORIZED';
      case 'created':
        return 'PENDING';
      default:
        return status.isEmpty ? 'UNKNOWN' : status.toUpperCase();
    }
  }

  // --------------------------------------------------
  // PAYMENT HISTORY CARD
  // --------------------------------------------------

  Widget _buildHistoryCard(
    Map<String, dynamic> payment,
  ) {
    final status = _string(payment['status']);
    final statusColor = _historyStatusColor(status);

    final planName = _string(payment['plan_name']);
    final amount = _rupees(payment['amount_paise']);

    final paymentId = _string(payment['razorpay_payment_id']);
    final orderId = _string(payment['razorpay_order_id']);

    final paymentMethod = _string(payment['payment_method']);

    final dateValue =
        payment['captured_at'] ?? payment['failed_at'] ?? payment['created_at'];

    final paymentDate = _formatDate(dateValue);

    final failureReason = _string(payment['failure_description']);

    return Container(
      margin: const EdgeInsets.only(bottom: 11),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFE7DCC9),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  planName.isEmpty ? 'PRO Subscription' : planName,
                  style: const TextStyle(
                    color: _maroon,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _historyStatusLabel(status),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Amount',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                ),
              ),
              Text(
                amount,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          _historyInfoRow('Date', paymentDate),
          if (paymentId.isNotEmpty) _historyInfoRow('Payment ID', paymentId),
          if (paymentId.isEmpty && orderId.isNotEmpty)
            _historyInfoRow('Order ID', orderId),
          if (paymentMethod.isNotEmpty)
            _historyInfoRow(
              'Method',
              paymentMethod.toUpperCase(),
            ),
          if (failureReason.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEEEE),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                failureReason,
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _historyInfoRow(
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 11,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: _ink,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // PAYMENT HISTORY SECTION
  // --------------------------------------------------

  Widget _buildPaymentHistory() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Payment History',
          style: TextStyle(
            color: _maroon,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Your PRO subscription payment records.',
          style: TextStyle(
            color: _muted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        if (_isHistoryLoading && _history.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: CircularProgressIndicator(
                color: _maroon,
              ),
            ),
          )
        else if (_historyError != null && _history.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: _muted,
                  size: 30,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Unable to load payment history.',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                  ),
                ),
                TextButton(
                  onPressed: () => _loadHistory(reset: true),
                  child: const Text('Retry'),
                ),
              ],
            ),
          )
        else if (_history.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: const Color(0xFFE7DCC9),
              ),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.receipt_long_rounded,
                  color: _gold,
                  size: 34,
                ),
                SizedBox(height: 9),
                Text(
                  'No payment history yet.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          )
        else ...[
          ..._history.map(_buildHistoryCard),
          if (_historyError != null)
            TextButton(
              onPressed: _loadMoreHistory,
              child: const Text('Retry loading more'),
            ),
          if (_historyPage < _historyLastPage)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _isLoadingMoreHistory ? null : _loadMoreHistory,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _maroon,
                  side: const BorderSide(
                    color: _maroon,
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoadingMoreHistory
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _maroon,
                        ),
                      )
                    : const Text(
                        'Load More',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
        ],
      ],
    );
  }

  // --------------------------------------------------
  // MAIN BODY
  // --------------------------------------------------

  Widget _buildBody() {
    return RefreshIndicator(
      color: _maroon,
      onRefresh: _loadData,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(17),
        children: [
          _buildHeader(),
          const SizedBox(height: 17),
          _buildSubscriptionStatus(),
          const SizedBox(height: 23),
          const Text(
            'Choose Your PRO Plan',
            style: TextStyle(
              color: _maroon,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Select a plan to unlock PRO membership.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 15),
          if (_plans.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 25),
              child: Text(
                'No subscription plans are currently available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _muted,
                ),
              ),
            ),
          ..._plans.map(_buildPlanCard),
          const SizedBox(height: 22),
          _buildPaymentHistory(),
          const SizedBox(height: 18),
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 16,
                color: _muted,
              ),
              SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Payments are processed securely through Razorpay. '
                  'Your PRO access is activated only after server verification.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // SCREEN BUILD
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        title: const Text(
          'PRO Membership',
          style: TextStyle(
            color: _maroon,
            fontWeight: FontWeight.w800,
          ),
        ),
        backgroundColor: _cream,
        foregroundColor: _maroon,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: _isLoading || _isProcessing ? null : _loadData,
            icon: const Icon(
              Icons.refresh_rounded,
            ),
            tooltip: 'Refresh subscription',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: _maroon,
              ),
            )
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          color: _muted,
                          size: 42,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Unable to load PRO membership.',
                          style: TextStyle(
                            color: _maroon,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: _loadData,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _maroon,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildBody(),
    );
  }
}

// --------------------------------------------------
// PRO BENEFIT ITEM
// --------------------------------------------------

class _ProBenefit extends StatelessWidget {
  const _ProBenefit({
    required this.text,
  });

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 15,
          color: Color(0xFFE6C77A),
        ),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
