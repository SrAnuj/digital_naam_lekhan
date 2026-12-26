import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:dio/dio.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'sankalp_setup_screens.dart' show MiniPage;
import '../core/services/digital_pustika_pdf_service.dart';
import '../core/services/app_services.dart';
import '../features/products/data/product_model.dart';

// ───────────────────────── 18. COMPLETION SCREEN ─────────────────────────

class CompletionScreen extends StatelessWidget {
  const CompletionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = AppState.deity;

    return DevScaffold(
      showBack: true,
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Get My Digital Pustika',
            leading: Icons.card_giftcard_rounded,
            onTap: () => Navigator.pushNamed(context, '/digital-pustika'),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Share',
            leading: Icons.share_rounded,
            onTap: () => Navigator.pushNamed(context, '/share'),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 10),
          Icon(
            Icons.celebration_rounded,
            size: 40,
            color: AppColors.saffron,
          ),
          const SizedBox(height: 6),
          Text('Sankalp Completed', style: AppText.display(26)),
          const SizedBox(height: 18),
          Text(
            d == null ? 'नाम लेखन' : 'श्री ${d.hi}',
            style: AppText.hindi(44),
          ),
          const SizedBox(height: 4),
          Text(fmt(AppState.target), style: AppText.display(56)),
          Text(
            'Naam Written',
            style: AppText.display(18, c: AppColors.maroonDark),
          ),
          const SizedBox(height: 8),
          Text(
            '10 October 2026',
            style: AppText.body(12.5, c: AppColors.muted),
          ),
          const SizedBox(height: 22),
          DevCard(
            color: AppColors.creamDark.o(0.5),
            child: Column(
              children: [
                Text(
                  '🙏 Congratulations 🙏',
                  style: AppText.display(18, c: AppColors.maroon),
                ),
                const SizedBox(height: 6),
                Text(
                  'Would you like to create a Naam Pustika for someone you love?',
                  textAlign: TextAlign.center,
                  style: AppText.body(12.5, c: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────── 19. DIGITAL PUSTIKA PREVIEW ───────────────────────

class DigitalPustikaPreviewScreen extends StatefulWidget {
  const DigitalPustikaPreviewScreen({super.key});

  @override
  State<DigitalPustikaPreviewScreen> createState() =>
      _DigitalPustikaPreviewScreenState();
}

class _DigitalPustikaPreviewScreenState
    extends State<DigitalPustikaPreviewScreen> {
  int _sel = 0;
  bool _isGeneratingPdf = false;
  bool _isLoadingPurchase = false;

  String? _purchaseError;

  Deity? _purchaseDeity;
  int? _purchaseTarget;

  String? _purchaseRecipient;
  String? _purchaseUserName;

  static const _labels = [
    'Front Cover',
    'First Page',
    'Writing Page',
    'Completion',
  ];

  @override
  void initState() {
    super.initState();

    // Purchase History se open hone par order ka data API se load hoga.
    if (AppState.verifiedDigitalPustikaOrderId != null) {
      _loadPurchasedPustika();
    }
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return {};
  }

  int _readInt(dynamic value) {
    if (value is int) return value;

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _readString(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  String _firstNonEmpty(List<dynamic> values, {String fallback = ''}) {
    for (final value in values) {
      final text = _readString(value);

      if (text.isNotEmpty && text.toLowerCase() != 'null') {
        return text;
      }
    }

    return fallback;
  }

  Deity _createDeityFromApi(Map<String, dynamic> naam) {
    final hindiName = _firstNonEmpty(
      [
        naam['name_hindi'],
        naam['name'],
      ],
      fallback: 'नाम लेखन',
    );

    final englishName = _firstNonEmpty(
      [
        naam['name'],
        naam['name_hindi'],
      ],
      fallback: 'Naam',
    );

    return Deity(
      _readString(naam['id']),
      hindiName,
      englishName,
      '🙏',
      AppColors.maroon,
      AppColors.gold,
    );
  }

  void _applyPurchasedData(Map<String, dynamic> data) {
    final sankalp = _asMap(data['sankalp']);

    if (sankalp.isEmpty) {
      throw Exception(
        'Purchased order ke saath Sankalp details nahi mili.',
      );
    }

    final naam = _asMap(sankalp['naam']);

    if (naam.isEmpty) {
      throw Exception(
        'Sankalp ka Naam details server se nahi mila.',
      );
    }

    final target = _readInt(sankalp['target_count']);

    if (target <= 0) {
      throw Exception('Purchased Pustika ka target invalid hai.');
    }

    final items = data['items'];

    Map<String, dynamic> selectedItem = {};

    if (items is List) {
      for (final rawItem in items) {
        final item = _asMap(rawItem);

        if (item.isEmpty) continue;

        selectedItem = item;

        if (item['variant_type']?.toString() == 'digital') {
          break;
        }
      }
    }

    final metadata = _asMap(selectedItem['metadata']);
    final customization = _asMap(metadata['customization']);

    final forWhom = _readString(sankalp['for_whom']).toLowerCase();
    final recipientName = _firstNonEmpty(
      [
        sankalp['recipient_name'],
      ],
      fallback: AppState.name,
    );

    final recipient = forWhom == 'myself' || forWhom.isEmpty
        ? 'मेरे लिए'
        : '$recipientName के लिए';

    final senderName = _firstNonEmpty(
      [
        customization['sender_name'],
        AppState.name,
        recipientName,
      ],
      fallback: 'NaamVriddhi',
    );

    final deity = _createDeityFromApi(naam);

    if (!mounted) return;

    setState(() {
      _purchaseDeity = deity;
      _purchaseTarget = target;
      _purchaseRecipient = recipient;
      _purchaseUserName = senderName;
      _purchaseError = null;
    });
  }

  Future<void> _loadPurchasedPustika() async {
    final orderId = AppState.verifiedDigitalPustikaOrderId;

    if (orderId == null || orderId <= 0) {
      return;
    }

    if (mounted) {
      setState(() {
        _isLoadingPurchase = true;
        _purchaseError = null;
      });
    }

    try {
      final response = await AppServices.checkout.checkAccess(
        localOrderId: orderId,
      );

      final canPreview = response['can_preview'] == true ||
          _asMap(response['data'])['can_preview'] == true;

      if (!canPreview) {
        throw Exception(
          response['message']?.toString() ??
              'Is order ke liye Pustika preview available nahi hai.',
        );
      }

      final data = _asMap(response['data']);

      _applyPurchasedData(data);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _purchaseError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPurchase = false;
        });
      }
    }
  }

  Deity? get _currentDeity {
    return _purchaseDeity ?? AppState.deity;
  }

  int get _currentTarget {
    return _purchaseTarget ?? AppState.target;
  }

  String get _currentRecipient {
    return _purchaseRecipient ??
        (AppState.forWhom == 'Myself'
            ? 'मेरे लिए'
            : '${AppState.forWhom} के लिए');
  }

  String get _currentUserName {
    return _purchaseUserName ?? AppState.name;
  }

  Future<void> _openPdfPreview() async {
    if (_isGeneratingPdf) return;

    final orderId = AppState.verifiedDigitalPustikaOrderId;

    if (orderId == null || orderId <= 0) {
      showDemoSnack(
        context,
        'Please purchase the Full Digital Pustika first.',
      );
      return;
    }

    if (_isLoadingPurchase) {
      showDemoSnack(
        context,
        'Please wait. Pustika details are loading.',
      );
      return;
    }

    if (_purchaseDeity == null || _currentTarget <= 0) {
      showDemoSnack(
        context,
        'Pustika details load nahi hui. Please retry.',
      );
      return;
    }

    setState(() => _isGeneratingPdf = true);

    try {
      // PDF generate karne se pehle server se permission dobara verify.
      final accessResponse = await AppServices.checkout.checkAccess(
        localOrderId: orderId,
      );

      final canPreview = accessResponse['can_preview'] == true ||
          _asMap(accessResponse['data'])['can_preview'] == true;

      if (!canPreview) {
        throw Exception(
          accessResponse['message']?.toString() ??
              'Purchased Pustika preview is not available.',
        );
      }

      final data = _asMap(accessResponse['data']);

      // Latest server response ka Sankalp data use karein.
      _applyPurchasedData(data);

      final deity = _purchaseDeity;

      if (deity == null || _currentTarget <= 0) {
        throw Exception('Pustika details are incomplete.');
      }

      await DigitalPustikaPdfService.previewPdf(
        deityName: deity.hi,
        recipient: _currentRecipient,
        target: _currentTarget,
        userName: _currentUserName,
      );
    } catch (e) {
      if (mounted) {
        showDemoSnack(
          context,
          'Unable to open Pustika PDF. $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  Widget _big(Deity d) {
    final target = _currentTarget;
    final userName = _currentUserName;
    final recipient = _currentRecipient;

    switch (_sel) {
      case 0:
        return PustikaCover(
          deity: d,
          name: userName,
          count: target,
          title: '${d.hi} नाम लेखन पुस्तिका',
        );

      case 1:
        return AspectRatio(
          aspectRatio: 0.72,
          child: OrnateFrame(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'सप्रेम भेंट',
                      style: AppText.hindi(22),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      recipient,
                      style: AppText.hindi(18, c: AppColors.ink),
                    ),
                    const SizedBox(height: 14),
                    Icon(
                      Icons.spa_rounded,
                      color: AppColors.saffron,
                      size: 40,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'प्रेम सहित — $userName',
                      textAlign: TextAlign.center,
                      style: AppText.hindi(
                        15,
                        c: AppColors.maroon,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

      case 2:
        return AspectRatio(
          aspectRatio: 0.72,
          child: ExampleWritingPageBody(
            deity: d,
            page: 1,
            totalNaam: target,
          ),
        );

      default:
        return AspectRatio(
          aspectRatio: 0.72,
          child: OrnateFrame(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      color: AppColors.gold,
                      size: 48,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Completion Certificate',
                      textAlign: TextAlign.center,
                      style: AppText.display(18),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${fmt(target)} ${d.hi} Naam',
                      style: AppText.hindi(
                        16,
                        c: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Completed by $userName',
                      style: AppText.body(
                        12,
                        c: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    }
  }

  Widget _purchaseLoadingView() {
    return AspectRatio(
      aspectRatio: 0.72,
      child: OrnateFrame(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 14),
              Text(
                'Loading your Pustika...',
                style: AppText.body(
                  13,
                  c: AppColors.maroon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _purchaseErrorView() {
    return AspectRatio(
      aspectRatio: 0.72,
      child: OrnateFrame(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.cloud_off_rounded,
                  size: 42,
                  color: AppColors.maroon,
                ),
                const SizedBox(height: 12),
                Text(
                  'Unable to Load Pustika',
                  textAlign: TextAlign.center,
                  style: AppText.display(
                    17,
                    c: AppColors.maroon,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _purchaseError ?? 'Please try again.',
                  textAlign: TextAlign.center,
                  style: AppText.body(
                    11.5,
                    c: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'Retry',
                  leading: Icons.refresh_rounded,
                  onTap: _loadPurchasedPustika,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _currentDeity;
    final hasPurchaseOrder = AppState.verifiedDigitalPustikaOrderId != null;

    final isPurchaseLoading =
        hasPurchaseOrder && (_isLoadingPurchase || _purchaseError != null);

    return DevScaffold(
      title: 'Digital Pustika Preview',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: _isGeneratingPdf
                ? 'Preparing PDF...'
                : 'Preview / Download PDF',
            leading: Icons.picture_as_pdf_rounded,
            onTap: _openPdfPreview,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Free Preview',
                  onTap: () {
                    if (_isLoadingPurchase) {
                      showDemoSnack(
                        context,
                        'Please wait. Pustika details are loading.',
                      );
                      return;
                    }

                    if (hasPurchaseOrder && _purchaseError != null) {
                      showDemoSnack(
                        context,
                        'Pustika details load nahi hui. Please retry.',
                      );
                      return;
                    }

                    final deity = _currentDeity;
                    final target = _currentTarget;

                    if (deity == null || target <= 0) {
                      showDemoSnack(
                        context,
                        'Pustika details load nahi hui. Please retry.',
                      );
                      return;
                    }

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExampleWritingPageScreen(
                          deity: deity,
                          totalNaam: target,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Buy Full Pustika',
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/payment',
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 6),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 250),
              child: isPurchaseLoading
                  ? (_isLoadingPurchase
                      ? _purchaseLoadingView()
                      : _purchaseErrorView())
                  : d == null
                      ? _deityNotSelected()
                      : _big(d),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _labels[_sel],
            style: AppText.body(
              12.5,
              c: AppColors.muted,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (var i = 0; i < 4; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _sel = i),
                    child: Container(
                      height: 78,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color:
                              _sel == i ? AppColors.maroon : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: MiniPage(
                        style: i == 0 ? 2 : (i == 2 ? 1 : 0),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────── 20. PAYMENT / PRODUCT SELECTION ─────────────────────
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late Future<ProductCatalogResponse> _productsFuture;

  final _formKey = GlobalKey<FormState>();

  final _customerNameController = TextEditingController();
  final _customerPhoneController = TextEditingController();
  final _customerEmailController = TextEditingController();

  final _recipientNameController = TextEditingController();
  final _addressLine1Controller = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _landmarkController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _countryController = TextEditingController(text: 'India');
  final _deliveryNotesController = TextEditingController();

  final _senderNameController = TextEditingController();
  final _dedicationController = TextEditingController();

  final Map<String, String> _selectedCustomization = {};

  late final Razorpay _razorpay;

  ProductVariantModel? _selectedVariant;

  bool _isProcessing = false;

  int? _pendingLocalOrderId;
  String? _pendingRazorpayOrderId;
  String? _pendingOrderNumber;

  static const _methods = [
    (Icons.account_balance_wallet_rounded, 'UPI'),
    (Icons.credit_card_rounded, 'Cards'),
    (Icons.account_balance_rounded, 'Net Banking'),
    (Icons.wallet_rounded, 'Wallets'),
  ];

  static const Map<String, String> _customizationLabels = {
    'language': 'Book Language',
    'book_size': 'Book Size',
    'edition': 'Edition',
    'cover_design': 'Cover Design',
  };

  @override
  void initState() {
    super.initState();

    _loadProducts();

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
  }

  @override
  void dispose() {
    _razorpay.clear();

    _customerNameController.dispose();
    _customerPhoneController.dispose();
    _customerEmailController.dispose();

    _recipientNameController.dispose();
    _addressLine1Controller.dispose();
    _addressLine2Controller.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _deliveryNotesController.dispose();

    _senderNameController.dispose();
    _dedicationController.dispose();

    super.dispose();
  }

  void _loadProducts() {
    _productsFuture = AppServices.products.fetchProducts(
      page: 1,
      perPage: 12,
    );
  }

  void _retryLoading() {
    setState(() {
      _selectedVariant = null;
      _selectedCustomization.clear();
      _loadProducts();
    });
  }

  int _estimatedCustomizationPricePaise(ProductVariantModel variant) {
    if (_selectedVariant?.id != variant.id) {
      return 0;
    }

    final rawOptions = variant.metadata['customization_options'];

    if (rawOptions is! Map) return 0;

    var total = 0;

    for (final entry in _selectedCustomization.entries) {
      final fieldOptions = rawOptions[entry.key];

      if (fieldOptions is! List) continue;

      for (final rawOption in fieldOptions) {
        if (rawOption is! Map) continue;

        final option = Map<String, dynamic>.from(rawOption);

        if (option['value']?.toString() == entry.value) {
          final delta = int.tryParse(
                option['price_delta_paise']?.toString() ?? '0',
              ) ??
              0;

          if (delta > 0) {
            total += delta;
          }

          break;
        }
      }
    }

    return total;
  }

  String _price(ProductVariantModel variant) {
    final estimatedPaise =
        variant.pricePaise + _estimatedCustomizationPricePaise(variant);

    return '₹${(estimatedPaise / 100).toStringAsFixed(0)}';
  }

  String _comparePrice(ProductVariantModel variant) {
    final price = variant.compareAtPriceRupees;

    if (price == null || price <= variant.priceRupees) {
      return '';
    }

    return '₹${price.toStringAsFixed(0)}';
  }

  bool _isAvailable(ProductVariantModel variant) {
    if (variant.isPhysical && variant.trackInventory) {
      return (variant.stockQuantity ?? 0) > 0;
    }

    return true;
  }

  ProductVariantModel? _findLatestVariant(
    ProductCatalogResponse result,
    int variantId,
  ) {
    for (final product in result.items) {
      for (final variant in product.variants) {
        if (variant.id == variantId) {
          return variant;
        }
      }
    }

    return null;
  }

  List<Map<String, dynamic>> _customizationOptions(String field) {
    final rawOptions = _selectedVariant?.metadata['customization_options'];

    if (rawOptions is! Map) {
      return [];
    }

    final options = rawOptions[field];

    if (options is! List) {
      return [];
    }

    return options
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .where((item) => (item['value']?.toString() ?? '').isNotEmpty)
        .toList();
  }

  bool _isCustomizationRequired(String field) {
    final requiredFields =
        _selectedVariant?.metadata['required_customization_fields'];

    if (requiredFields is! List) {
      return false;
    }

    return requiredFields.map((item) => item.toString()).contains(field);
  }

  Widget _buildCustomizationDropdown({
    required String field,
    required String label,
  }) {
    final options = _customizationOptions(field);

    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final required = _isCustomizationRequired(field);
    final currentValue = _selectedCustomization[field];

    final validValue = options.any(
      (option) => option['value']?.toString() == currentValue,
    )
        ? currentValue
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        key: ValueKey('pustika_${field}_${_selectedVariant?.id}'),
        initialValue: validValue,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          filled: true,
          fillColor: AppColors.creamLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(
              color: AppColors.maroon,
              width: 1.5,
            ),
          ),
        ),
        items: options.map((option) {
          final value = option['value'].toString();
          final optionLabel = option['label']?.toString() ?? value;

          final extraPaise = int.tryParse(
                option['price_delta_paise']?.toString() ?? '0',
              ) ??
              0;

          final priceLabel = extraPaise > 0
              ? ' (+₹${(extraPaise / 100).toStringAsFixed(0)})'
              : '';

          return DropdownMenuItem<String>(
            value: value,
            child: Text(
              '$optionLabel$priceLabel',
              style: AppText.body(13),
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: _isProcessing
            ? null
            : (value) {
                setState(() {
                  if (value == null) {
                    _selectedCustomization.remove(field);
                  } else {
                    _selectedCustomization[field] = value;
                  }
                });
              },
        validator: (value) {
          if (required && (value == null || value.isEmpty)) {
            return 'Please select $label.';
          }

          return null;
        },
      ),
    );
  }

  Widget _buildPersonalizationFields() {
    final hasOptions = _customizationLabels.keys.any(
      (field) => _customizationOptions(field).isNotEmpty,
    );

    final requiredFields =
        _selectedVariant?.metadata['required_customization_fields'];

    final hasMissingConfiguration = requiredFields is List &&
        requiredFields.any(
          (field) => _customizationOptions(field.toString()).isEmpty,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Divider(color: AppColors.line),
        const SizedBox(height: 12),
        Text(
          'Personalize Your Pustika',
          style: AppText.display(19, c: AppColors.maroon),
        ),
        const SizedBox(height: 5),
        Text(
          'Customize your book before placing the order.',
          style: AppText.body(12, c: AppColors.muted),
        ),
        const SizedBox(height: 13),
        for (final entry in _customizationLabels.entries)
          _buildCustomizationDropdown(
            field: entry.key,
            label: entry.value,
          ),
        if (!hasOptions)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Additional book options will appear here once configured.',
              style: AppText.body(11, c: AppColors.muted),
            ),
          ),
        if (hasMissingConfiguration)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Some required book options are not configured. Please contact support before ordering.',
              style: AppText.body(12, c: Colors.red),
            ),
          ),
        _inputField(
          label: 'From Name (Optional)',
          controller: _senderNameController,
          validator: (_) => null,
        ),
        _inputField(
          label: 'Dedication Message (Optional)',
          controller: _dedicationController,
          maxLines: 3,
          validator: (_) => null,
        ),
      ],
    );
  }

  Widget _variantCard({
    required ProductVariantModel variant,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final isDigital = variant.isDigital;
    final available = _isAvailable(variant);
    final comparePrice = _comparePrice(variant);

    return GestureDetector(
      onTap: available && !_isProcessing ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: selected ? AppColors.creamDark.o(0.55) : AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.maroon : AppColors.line,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.creamDark,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                isDigital
                    ? Icons.picture_as_pdf_rounded
                    : Icons.menu_book_rounded,
                color: AppColors.maroon,
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    variant.name,
                    style: AppText.body(
                      14,
                      w: FontWeight.w700,
                      c: AppColors.maroonDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDigital
                        ? 'Digital PDF download'
                        : 'Printed copy delivered to your address',
                    style: AppText.body(11.5, c: AppColors.muted),
                  ),
                  if (!isDigital) ...[
                    const SizedBox(height: 4),
                    Text(
                      variant.trackInventory
                          ? 'Stock available: ${variant.stockQuantity ?? 0}'
                          : 'Stock availability not tracked',
                      style: AppText.body(
                        10.5,
                        c: available ? AppColors.success : Colors.red,
                      ),
                    ),
                  ],
                  if (!available) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Currently unavailable',
                      style: AppText.body(
                        11,
                        c: Colors.red,
                        w: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _price(variant),
                  style: AppText.display(20, c: AppColors.maroon),
                ),
                if (comparePrice.isNotEmpty)
                  Text(
                    comparePrice,
                    style: AppText.body(11, c: AppColors.muted).copyWith(
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                const SizedBox(height: 5),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? AppColors.maroon : AppColors.muted,
                  size: 21,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputField({
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        validator: validator,
        style: AppText.body(13, c: AppColors.ink),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: AppText.body(12, c: AppColors.muted),
          hintStyle: AppText.body(12, c: AppColors.muted),
          filled: true,
          fillColor: AppColors.creamLight,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: BorderSide(
              color: AppColors.maroon,
              width: 1.5,
            ),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: const BorderSide(color: Colors.red),
          ),
        ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }

  Widget _buildCustomerForm() {
    final isPhysical = _selectedVariant?.isPhysical ?? false;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 22),
          Text(
            'Customer Details',
            style: AppText.display(19, c: AppColors.maroon),
          ),
          const SizedBox(height: 5),
          Text(
            'Enter the details for your order.',
            style: AppText.body(12, c: AppColors.muted),
          ),
          const SizedBox(height: 13),
          _inputField(
            label: 'Customer Name *',
            controller: _customerNameController,
            validator: _requiredValidator,
          ),
          _inputField(
            label: 'Mobile Number *',
            controller: _customerPhoneController,
            keyboardType: TextInputType.phone,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Mobile number is required.';
              }

              if (value.trim().length < 10) {
                return 'Please enter a valid mobile number.';
              }

              return null;
            },
          ),
          _inputField(
            label: 'Email Address (Optional)',
            controller: _customerEmailController,
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return null;
              }

              if (!value.contains('@') || !value.contains('.')) {
                return 'Please enter a valid email address.';
              }

              return null;
            },
          ),
          if (isPhysical) ...[
            _buildPersonalizationFields(),
            const SizedBox(height: 12),
            Divider(color: AppColors.line),
            const SizedBox(height: 12),
            Text(
              'Shipping Address',
              style: AppText.display(19, c: AppColors.maroon),
            ),
            const SizedBox(height: 5),
            Text(
              'Required for delivery of your printed Pustika.',
              style: AppText.body(12, c: AppColors.muted),
            ),
            const SizedBox(height: 13),
            _inputField(
              label: 'Recipient Name',
              controller: _recipientNameController,
              validator: _requiredValidator,
            ),
            _inputField(
              label: 'Address Line 1 *',
              controller: _addressLine1Controller,
              validator: _requiredValidator,
            ),
            _inputField(
              label: 'Address Line 2 (Optional)',
              controller: _addressLine2Controller,
              validator: (_) => null,
            ),
            _inputField(
              label: 'Landmark (Optional)',
              controller: _landmarkController,
              validator: (_) => null,
            ),
            _inputField(
              label: 'City *',
              controller: _cityController,
              validator: _requiredValidator,
            ),
            _inputField(
              label: 'State *',
              controller: _stateController,
              validator: _requiredValidator,
            ),
            _inputField(
              label: 'PIN Code *',
              controller: _postalCodeController,
              keyboardType: TextInputType.number,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'PIN code is required.';
                }

                if (value.trim().length < 5) {
                  return 'Please enter a valid PIN code.';
                }

                return null;
              },
            ),
            _inputField(
              label: 'Country *',
              controller: _countryController,
              validator: _requiredValidator,
            ),
            _inputField(
              label: 'Delivery Instructions (Optional)',
              controller: _deliveryNotesController,
              maxLines: 3,
              validator: (_) => null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPaymentMethods() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          'Available Payment Methods',
          style: AppText.display(17, c: AppColors.maroon),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final method in _methods)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.creamDark.o(0.45),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.line),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(method.$1, color: AppColors.maroon, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      method.$2,
                      style: AppText.body(
                        11.5,
                        w: FontWeight.w600,
                        c: AppColors.maroonDark,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Icon(
              Icons.verified_user_rounded,
              size: 16,
              color: AppColors.success,
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                'Secure payment powered by Razorpay. Choose your payment method during checkout.',
                style: AppText.body(11, c: AppColors.muted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProductContent(ProductCatalogResponse result) {
    if (result.items.isEmpty) {
      return DevCard(
        child: Column(
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 40,
              color: AppColors.muted,
            ),
            const SizedBox(height: 10),
            Text(
              'No products available right now.',
              style: AppText.body(13),
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Refresh',
              onTap: _retryLoading,
            ),
          ],
        ),
      );
    }

    final product = result.items.first;
    final digital = product.digitalVariant;
    final physical = product.physicalVariant;
    final selected = _selectedVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DevCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: AppText.display(18, c: AppColors.maroon),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    color: AppColors.gold,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${fmt(AppState.target)} Naam',
                      style: AppText.body(13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.person_rounded,
                    color: AppColors.gold,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppState.forWhom == 'Myself'
                          ? 'Personalized for ${AppState.name}'
                          : 'Gift for ${AppState.forWhom}',
                      style: AppText.body(13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.temple_hindu_rounded,
                    color: AppColors.gold,
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      AppState.deity == null
                          ? 'Vridhi Naam Jap'
                          : 'श्री ${AppState.deity!.hi}',
                      style: AppText.body(13),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Choose Your Pustika',
          style: AppText.display(19, c: AppColors.maroon),
        ),
        const SizedBox(height: 5),
        Text(
          'Select digital or printed Pustika.',
          style: AppText.body(12, c: AppColors.muted),
        ),
        const SizedBox(height: 12),
        if (digital != null)
          _variantCard(
            variant: digital,
            selected: selected?.id == digital.id,
            onTap: () {
              setState(() {
                _selectedVariant = digital;
                _selectedCustomization.clear();
              });
            },
          ),
        if (physical != null)
          _variantCard(
            variant: physical,
            selected: selected?.id == physical.id,
            onTap: () {
              setState(() {
                _selectedVariant = physical;
                _selectedCustomization.clear();
              });
            },
          ),
        if (digital == null && physical == null)
          Text(
            'No active product variants available.',
            style: AppText.body(12, c: AppColors.muted),
          ),
        if (selected != null) ...[
          const SizedBox(height: 8),
          DevCard(
            color: AppColors.creamDark.o(0.45),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Selected: ${selected.name}',
                    style: AppText.body(
                      13,
                      w: FontWeight.w600,
                      c: AppColors.maroon,
                    ),
                  ),
                ),
                Text(
                  _price(selected),
                  style: AppText.display(22, c: AppColors.maroon),
                ),
              ],
            ),
          ),
          _buildCustomerForm(),
          _buildPaymentMethods(),
        ],
      ],
    );
  }

  Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    throw Exception('Invalid response received from server.');
  }

  int _readInt(dynamic value) {
    if (value is int) return value;

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _readString(dynamic value) {
    return value?.toString() ?? '';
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

  Map<String, dynamic>? _buildShippingAddress() {
    if (!(_selectedVariant?.isPhysical ?? false)) {
      return null;
    }

    final customerName = _customerNameController.text.trim();
    final customerPhone = _customerPhoneController.text.trim();
    final recipientName = _recipientNameController.text.trim();

    return {
      'recipient_name': recipientName.isEmpty ? customerName : recipientName,
      'phone': customerPhone,
      'address_line_1': _addressLine1Controller.text.trim(),
      'address_line_2': _addressLine2Controller.text.trim(),
      'landmark': _landmarkController.text.trim(),
      'city': _cityController.text.trim(),
      'state': _stateController.text.trim(),
      'postal_code': _postalCodeController.text.trim(),
      'country': _countryController.text.trim(),
      'delivery_notes': _deliveryNotesController.text.trim(),
    };
  }

  Map<String, dynamic>? _buildCustomizationPayload(
    ProductVariantModel variant,
  ) {
    if (!variant.isPhysical) {
      return null;
    }

    return {
      ..._selectedCustomization,
      'sender_name': _senderNameController.text.trim(),
      'dedication': _dedicationController.text.trim(),
    };
  }

  Future<void> _startCheckout(
    AsyncSnapshot<ProductCatalogResponse> snapshot,
  ) async {
    if (_isProcessing) return;

    if (!snapshot.hasData || _selectedVariant == null) {
      _showMessage('Please select an available Pustika.');
      return;
    }

    final formState = _formKey.currentState;

    if (formState == null) {
      _showMessage(
        'Customer details form is not ready. Please refresh and try again.',
      );
      debugPrint('CHECKOUT ERROR: FormState is null.');
      return;
    }

    if (!formState.validate()) {
      _showMessage('Please complete all required details.');
      return;
    }

    final sankalpId = AppState.createdSankalpId;

    if (sankalpId == null || sankalpId <= 0) {
      _showMessage(
        'Active Sankalp not found. Please complete your Sankalp setup first.',
      );
      return;
    }

    final latestVariant = _findLatestVariant(
      snapshot.data!,
      _selectedVariant!.id,
    );

    if (latestVariant == null || !_isAvailable(latestVariant)) {
      _showMessage(
        'This product is currently unavailable. Please refresh the catalogue.',
      );
      _retryLoading();
      return;
    }

    if (AppState.target <= 0 || AppState.deity == null) {
      _showMessage(
        'Naam and target details are missing. Please check your Sankalp.',
      );
      return;
    }

    final requiredFields =
        latestVariant.metadata['required_customization_fields'];

    if (latestVariant.isPhysical && requiredFields is List) {
      for (final field in requiredFields) {
        final fieldName = field.toString();
        final options = _customizationOptions(fieldName);

        if (options.isEmpty) {
          _showMessage(
            'The $fieldName options are not configured yet. Please try again later.',
          );
          return;
        }

        if (!_selectedCustomization.containsKey(fieldName)) {
          _showMessage(
            'Please select ${_customizationLabels[fieldName] ?? fieldName}.',
          );
          return;
        }
      }
    }

    setState(() {
      _selectedVariant = latestVariant;
      _isProcessing = true;
    });

    try {
      debugPrint('CHECKOUT STEP 1: Creating local order...');

      final orderResponse = await AppServices.checkout.createOrder(
        productVariantId: latestVariant.id,
        sankalpId: sankalpId,
        customerName: _customerNameController.text.trim(),
        customerPhone: _customerPhoneController.text.trim(),
        customerEmail: _customerEmailController.text.trim(),
        shippingAddress: _buildShippingAddress(),
        customization: _buildCustomizationPayload(latestVariant),
      );

      if (orderResponse['status'] != true) {
        throw Exception(
          orderResponse['message']?.toString() ??
              'Unable to create your order.',
        );
      }

      final orderData = _asMap(orderResponse['data']);
      final order = _asMap(orderData['order']);

      final localOrderId = _readInt(order['id']);

      if (localOrderId <= 0) {
        throw Exception('Invalid order ID received from server.');
      }

      _pendingLocalOrderId = localOrderId;
      _pendingOrderNumber = _readString(order['order_number']);

      debugPrint('LOCAL ORDER CREATED: $localOrderId');
      debugPrint('ORDER NUMBER: $_pendingOrderNumber');

      debugPrint('CHECKOUT STEP 2: Creating Razorpay order...');

      final paymentResponse = await AppServices.checkout.createRazorpayOrder(
        localOrderId: localOrderId,
      );

      if (paymentResponse['status'] != true) {
        throw Exception(
          paymentResponse['message']?.toString() ??
              'Unable to initialize Razorpay payment.',
        );
      }

      final paymentData = _asMap(paymentResponse['data']);
      final razorpayData = _asMap(paymentData['razorpay']);

      final keyId = _readString(razorpayData['key_id']);
      final razorpayOrderId = _readString(
        razorpayData['razorpay_order_id'],
      );
      final amount = _readInt(razorpayData['amount']);
      final currency = _readString(razorpayData['currency']);

      if (keyId.isEmpty ||
          razorpayOrderId.isEmpty ||
          amount <= 0 ||
          currency.isEmpty) {
        throw Exception(
          'Invalid Razorpay order details received from server.',
        );
      }

      _pendingRazorpayOrderId = razorpayOrderId;

      debugPrint('CHECKOUT STEP 3: Opening Razorpay Checkout...');
      debugPrint('RAZORPAY ORDER ID: $razorpayOrderId');

      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'name': 'NaamVriddhi',
        'description': latestVariant.isDigital
            ? 'Vridhi Naam Jap Pustika'
            : 'Printed Vridhi Naam Jap Pustika',
        'order_id': razorpayOrderId,
        'prefill': {
          'contact': _customerPhoneController.text.trim(),
          'email': _customerEmailController.text.trim(),
        },
        'notes': {
          'local_order_id': localOrderId.toString(),
          'order_number': _pendingOrderNumber ?? '',
        },
        'theme': {
          'color': '#7B1113',
        },
      });
    } on DioException catch (e) {
      debugPrint('========== CHECKOUT API ERROR ==========');
      debugPrint('METHOD: ${e.requestOptions.method}');
      debugPrint('URL: ${e.requestOptions.uri}');
      debugPrint('STATUS: ${e.response?.statusCode}');
      debugPrint('RESPONSE: ${e.response?.data}');
      debugPrint('ERROR: ${e.message}');
      debugPrint('========================================');

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      _showMessage(
        'Checkout failed: HTTP ${e.response?.statusCode ?? 'Network Error'}. '
        'Please check the console for details.',
      );
    } catch (e, stackTrace) {
      debugPrint('========== CHECKOUT ERROR ==========');
      debugPrint('ERROR: $e');
      debugPrint('STACK TRACE: $stackTrace');
      debugPrint('====================================');

      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      _showMessage('Checkout could not be started: $e');
    }
  }

  Future<void> _handlePaymentSuccess(
    PaymentSuccessResponse response,
  ) async {
    final paymentId = response.paymentId ?? '';
    final razorpayOrderId = response.orderId ?? '';
    final signature = response.signature ?? '';

    if (_pendingLocalOrderId == null ||
        _pendingRazorpayOrderId == null ||
        paymentId.isEmpty ||
        razorpayOrderId.isEmpty ||
        signature.isEmpty ||
        razorpayOrderId != _pendingRazorpayOrderId) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      _showMessage(
        'Payment callback details are incomplete or do not match your order. '
        'Please contact support with your order number.',
      );
      return;
    }

    if (mounted) {
      setState(() {
        _isProcessing = true;
      });
    }

    try {
      final verifyResponse = await AppServices.checkout.verifyPayment(
        localOrderId: _pendingLocalOrderId!,
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: paymentId,
        razorpaySignature: signature,
      );

      if (verifyResponse['status'] != true) {
        throw Exception(
          verifyResponse['message']?.toString() ??
              'Payment verification was not successful.',
        );
      }

      final data = _asMap(verifyResponse['data']);

      final orderStatus = _readString(data['order_status']).toLowerCase();

      final paymentStatus = _readString(data['payment_status']).toLowerCase();

      final orderConfirmed = orderStatus == 'paid';
      final paymentConfirmed = paymentStatus == 'captured';

      if (!orderConfirmed || !paymentConfirmed) {
        throw Exception(
          'Server has not confirmed the payment as captured yet. '
          'Order status: ${orderStatus.isEmpty ? 'unknown' : orderStatus}, '
          'Payment status: ${paymentStatus.isEmpty ? 'unknown' : paymentStatus}.',
        );
      }

      AppState.verifiedDigitalPustikaOrderId = _pendingLocalOrderId;

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Payment Verified',
                    style: AppText.display(19, c: AppColors.maroon),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Pustika order has been successfully paid.',
                  style: AppText.body(13),
                ),
                const SizedBox(height: 10),
                Text(
                  'Order: ${_pendingOrderNumber ?? _pendingLocalOrderId}',
                  style: AppText.body(
                    12,
                    c: AppColors.muted,
                    w: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Payment ID: $paymentId',
                  style: AppText.body(11, c: AppColors.muted),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
                child: Text(
                  'Done',
                  style: AppText.body(
                    13,
                    w: FontWeight.w700,
                    c: AppColors.maroon,
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }

      _showMessage(
        'Payment callback received, but server verification is pending. '
        'Please do not pay again. '
        'Order: ${_pendingOrderNumber ?? _pendingLocalOrderId}. '
        'Details: $e',
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }

    final rawMessage = response.message?.trim() ?? '';

    final hasUsefulMessage = rawMessage.isNotEmpty &&
        rawMessage.toLowerCase() != 'undefined' &&
        rawMessage.toLowerCase() != 'null';

    final displayMessage = hasUsefulMessage
        ? rawMessage
        : 'You cancelled the payment or the selected payment method was not completed.';

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Row(
            children: [
              const Icon(Icons.cancel_rounded, color: Colors.red),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Payment Not Completed',
                  style: AppText.display(19, c: AppColors.maroon),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your payment was not completed.',
                style: AppText.body(13),
              ),
              const SizedBox(height: 10),
              Text(
                displayMessage,
                style: AppText.body(12, c: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Text(
                'If money was deducted from your account, please check your bank or wallet transaction status before trying again.',
                style: AppText.body(12, c: AppColors.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Done',
                style: AppText.body(
                  13,
                  w: FontWeight.w700,
                  c: AppColors.maroon,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    if (mounted) {
      setState(() {
        _isProcessing = false;
      });
    }

    final walletName = response.walletName?.trim();

    final displayWalletName = walletName == null || walletName.isEmpty
        ? 'External Wallet'
        : walletName;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          title: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: Colors.orange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'External Wallet Selected',
                  style: AppText.display(19, c: AppColors.maroon),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$displayWalletName has been selected for your payment.',
                style: AppText.body(13),
              ),
              const SizedBox(height: 10),
              Text(
                'Please follow the instructions provided by the wallet to complete your transaction.',
                style: AppText.body(13),
              ),
              const SizedBox(height: 12),
              Text(
                'Your order will be confirmed only after successful payment verification by our server.',
                style: AppText.body(12, c: AppColors.muted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: Text(
                'Done',
                style: AppText.body(
                  13,
                  w: FontWeight.w700,
                  c: AppColors.maroon,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return DevScaffold(
      title: 'Buy Naam Pustika',
      bottom: FutureBuilder<ProductCatalogResponse>(
        future: _productsFuture,
        builder: (context, snapshot) {
          final variant = _selectedVariant;

          return PrimaryButton(
            label: _isProcessing
                ? 'Processing...'
                : variant == null
                    ? 'Select a Pustika'
                    : 'Pay ${_price(variant)}',
            leading: _isProcessing
                ? Icons.hourglass_top_rounded
                : Icons.lock_rounded,
            onTap: _isProcessing ? () {} : () => _startCheckout(snapshot),
          );
        },
      ),
      body: FutureBuilder<ProductCatalogResponse>(
        future: _productsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(35),
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (snapshot.hasError) {
            return DevCard(
              child: Column(
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: Colors.red,
                    size: 40,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Unable to load products.',
                    style: AppText.display(17),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    snapshot.error.toString(),
                    textAlign: TextAlign.center,
                    style: AppText.body(11, c: AppColors.muted),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Try Again',
                    leading: Icons.refresh_rounded,
                    onTap: _retryLoading,
                  ),
                ],
              ),
            );
          }

          if (!snapshot.hasData) {
            return const SizedBox.shrink();
          }

          return _buildProductContent(snapshot.data!);
        },
      ),
    );
  }
}

// ─────────────────────── 21. PURCHASE HISTORY ───────────────────────
class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});

  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _orders = [];

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final response = await AppServices.checkout.getOrders();

      final data = response['data'];
      final rawOrders = data is Map ? data['data'] : null;

      if (rawOrders is! List) {
        throw Exception('Invalid purchase history response.');
      }

      final orders = rawOrders
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _orders = orders;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = 'Purchase history load nahi ho saki.';
        _isLoading = false;
      });
    }
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Date unavailable';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Date unavailable';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  String _formatAmount(dynamic value) {
    final amount = (value as num?)?.toDouble() ?? 0;
    return '₹${amount.toStringAsFixed(2).replaceAll('.00', '')}';
  }

  bool _isPaid(Map<String, dynamic> order) {
    final payment = order['payment'];

    return order['status'] == 'paid' &&
        payment is Map &&
        payment['status'] == 'captured';
  }

  bool _hasDigitalProduct(Map<String, dynamic> order) {
    final items = order['items'];

    if (items is! List) return false;

    return items.any(
      (item) => item is Map && item['variant_type']?.toString() == 'digital',
    );
  }

  bool _hasPustikaProduct(Map<String, dynamic> order) {
    final items = order['items'];

    if (items is! List) return false;

    return items.any((item) {
      if (item is! Map) return false;

      final type = item['variant_type']?.toString().toLowerCase();

      return type == 'digital' || type == 'physical';
    });
  }

  String _productTitle(Map<String, dynamic> order) {
    final items = order['items'];

    if (items is List && items.isNotEmpty && items.first is Map) {
      final item = items.first as Map;

      return item['variant_name']?.toString() ??
          item['product_name']?.toString() ??
          'Naam Pustika';
    }

    return 'Naam Pustika';
  }

  String _statusLabel(Map<String, dynamic> order) {
    final status = order['status']?.toString() ?? 'unknown';

    switch (status) {
      case 'paid':
        return 'Paid';
      case 'pending_payment':
        return 'Payment Pending';
      case 'cancelled':
        return 'Cancelled';
      case 'failed':
        return 'Failed';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  Color _statusColor(Map<String, dynamic> order) {
    if (_isPaid(order)) {
      return Colors.green;
    }

    if (order['status'] == 'pending_payment') {
      return Colors.orange;
    }

    return AppColors.muted;
  }

  void _openDigitalPustika(
    BuildContext context,
    Map<String, dynamic> order,
  ) {
    // UI par paid order check. Actual preview permission server verify karega.
    if (!_isPaid(order) || !_hasPustikaProduct(order)) {
      showDemoSnack(
        context,
        'Paid Pustika order required.',
      );
      return;
    }

    final orderId = order['id'];

    if (orderId is! num) {
      showDemoSnack(context, 'Invalid purchase order.');
      return;
    }

    AppState.verifiedDigitalPustikaOrderId = orderId.toInt();

    Navigator.pushNamed(context, '/digital-pustika');
  }

  Widget _orderCard(
    BuildContext context,
    Map<String, dynamic> order,
    int index,
  ) {
    final digital = _hasDigitalProduct(order);
    final hasPustika = _hasPustikaProduct(order);
    final paid = _isPaid(order);

    final orderNumber = order['order_number']?.toString() ?? '';
    final amount = _formatAmount(order['total_rupees']);
    final date = _formatDate(order['created_at']);

    final itemCount =
        order['items'] is List ? (order['items'] as List).length : 0;

    return DevCard(
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 56,
                height: 72,
                child: MiniPage(style: digital ? 1 : 0),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _productTitle(order),
                      style: AppText.body(14, w: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      digital ? 'Digital Product' : 'Physical Product',
                      style: AppText.body(12.5),
                    ),
                    Text(
                      'Order: $orderNumber',
                      style: AppText.body(10.5, c: AppColors.muted),
                    ),
                    Text(
                      'Purchased: $date',
                      style: AppText.body(11, c: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                amount,
                style: AppText.body(16, w: FontWeight.w700),
              ),
              Text(
                _statusLabel(order),
                style: AppText.body(
                  12,
                  w: FontWeight.w600,
                  c: _statusColor(order),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$itemCount item(s)',
            style: AppText.body(11, c: AppColors.muted),
          ),
          const SizedBox(height: 12),
          if (hasPustika && paid)
            SizedBox(
              width: double.infinity,
              child: PrimaryButton(
                label: 'View Digital Pustika',
                onTap: () => _openDigitalPustika(context, order),
              ),
            )
          else if (hasPustika && !paid)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Payment complete hone ke baad access available hoga.',
                style: AppText.body(12),
                textAlign: TextAlign.center,
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Physical order successfully paid.',
                style: AppText.body(12),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 100),
        Icon(
          Icons.receipt_long_outlined,
          size: 55,
          color: AppColors.muted,
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'No purchases yet',
            style: AppText.body(16, w: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Your purchased products will appear here.',
            style: AppText.body(12, c: AppColors.muted),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return DevScaffold(
      title: 'My Digital Products',
      scroll: false,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      PrimaryButton(
                        label: 'Retry',
                        onTap: _loadOrders,
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadOrders,
                  child: _orders.isEmpty
                      ? _emptyState()
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(
                            top: 10,
                            bottom: 24,
                          ),
                          itemCount: _orders.length,
                          itemBuilder: (context, index) {
                            return _orderCard(
                              context,
                              _orders[index],
                              index,
                            );
                          },
                        ),
                ),
    );
  }
}

// ─────────────────────────── 22. SHARE CARD ───────────────────────────

class ShareCardScreen extends StatefulWidget {
  const ShareCardScreen({super.key});

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();

  bool _isBusy = false;

  Widget _buildCard(Deity? d) {
    return OrnateFrame(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 26,
          horizontal: 16,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF6DE),
              Color(0xFFF4D890),
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              d == null ? 'नाम लेखन' : 'श्री ${d.hi}',
              style: AppText.hindi(32),
            ),
            const SizedBox(height: 6),
            Text(
              fmt(AppState.target),
              style: AppText.display(54),
            ),
            Text(
              '${d?.en.toUpperCase() ?? 'NAAM'} NAAM\nCOMPLETED',
              textAlign: TextAlign.center,
              style: AppText.cinzel(19),
            ),
            const SizedBox(height: 14),
            Text(
              AppState.name,
              style: AppText.display(18, c: AppColors.ink),
            ),
            Text(
              'Vridhi Naam Jap',
              style: AppText.body(11, c: AppColors.muted),
            ),
            const SizedBox(height: 10),
            Icon(
              Icons.spa_rounded,
              color: AppColors.saffron,
              size: 36,
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> _captureCard() async {
    final bytes = await _screenshotController.capture(
      pixelRatio: 3,
    );

    if (bytes == null) {
      throw Exception('Card image generate nahi ho payi.');
    }

    return bytes;
  }

  Future<void> _shareCard(String platform) async {
    if (_isBusy) return;

    setState(() => _isBusy = true);

    try {
      final bytes = await _captureCard();

      final imageFile = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: 'naam_completion_card.png',
      );

      await SharePlus.instance.share(
        ShareParams(
          title: 'My Naam Completion Card',
          text: '''
I have completed my Vridhi Naam Jap Sankalp! 🙏

Start your own Vridhi Naam Jap journey with NaamVriddhi.

📲 Download NaamVriddhi App:
https://play.google.com/store/apps/details?id=YOUR_PACKAGE_NAME
''',
          files: [imageFile],
        ),
      );
    } catch (e) {
      if (mounted) {
        showDemoSnack(
          context,
          'Sharing failed: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _downloadCard() async {
    if (_isBusy) return;

    setState(() => _isBusy = true);

    try {
      final bytes = await _captureCard();

      await Gal.putImageBytes(
        bytes,
        name: 'naam_completion_card',
        album: 'Vridhi Naam Jap',
      );

      if (mounted) {
        showDemoSnack(
          context,
          'Share Card Gallery mein save ho gaya.',
        );
      }
    } catch (e) {
      if (mounted) {
        showDemoSnack(
          context,
          'Download failed: $e',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Widget _circle(
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: _isBusy ? null : onTap,
        child: Opacity(
          opacity: _isBusy ? 0.5 : 1,
          child: Column(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: AppText.body(
                  11.5,
                  w: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = AppState.deity;

    return DevScaffold(
      title: 'Share Card',
      body: Column(
        children: [
          const SizedBox(height: 6),
          Screenshot(
            controller: _screenshotController,
            child: _buildCard(d),
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              _circle(
                Icons.chat_rounded,
                const Color(0xFF25D366),
                'WhatsApp',
                () => _shareCard('WhatsApp'),
              ),
              _circle(
                Icons.camera_alt_rounded,
                const Color(0xFFC13584),
                'Instagram',
                () => _shareCard('Instagram'),
              ),
              _circle(
                Icons.download_rounded,
                AppColors.maroon,
                'Download',
                _downloadCard,
              ),
            ],
          ),
          if (_isBusy) ...[
            const SizedBox(height: 20),
            const CircularProgressIndicator(),
            const SizedBox(height: 8),
            Text(
              'Please wait...',
              style: AppText.body(12, c: AppColors.muted),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────── 25. EXAMPLE WRITING PAGE ───────────────────────

class ExampleWritingPageBody extends StatelessWidget {
  final Deity deity;
  final int page;
  final int? totalNaam;

  const ExampleWritingPageBody({
    super.key,
    required this.deity,
    required this.page,
    this.totalNaam,
  });

  static const int _naamPerPage = 36;

  @override
  Widget build(BuildContext context) {
    final target = totalNaam ?? AppState.target;
    final safeTarget = target > 0 ? target : 0;
    final totalPages = safeTarget == 0 ? 1 : (safeTarget / _naamPerPage).ceil();

    final startIndex = (page - 1) * _naamPerPage;
    final remaining = safeTarget - startIndex;
    final naamOnPage = remaining <= 0 ? 0 : remaining.clamp(0, _naamPerPage);

    return OrnateFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
        child: Column(
          children: [
            Text(
              'श्री ${deity.hi}',
              style: AppText.hindi(
                16,
                c: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: GridView.builder(
                physics: const ClampingScrollPhysics(),
                shrinkWrap: false,
                itemCount: naamOnPage,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  childAspectRatio: 1.5,
                ),
                itemBuilder: (context, index) {
                  return Center(
                    child: FittedBox(
                      child: Text(
                        deity.hi,
                        style: AppText.hindi(
                          14,
                          c: AppColors.ink,
                          w: FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Text(
              'Page $page / $totalPages',
              style: AppText.body(9.5, c: AppColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class ExampleWritingPageScreen extends StatefulWidget {
  final Deity? deity;
  final int? totalNaam;

  const ExampleWritingPageScreen({
    super.key,
    this.deity,
    this.totalNaam,
  });

  @override
  State<ExampleWritingPageScreen> createState() =>
      _ExampleWritingPageScreenState();
}

class _ExampleWritingPageScreenState extends State<ExampleWritingPageScreen> {
  int _page = 1;

  int get _effectiveTarget => widget.totalNaam ?? AppState.target;

  Deity? get _effectiveDeity => widget.deity ?? AppState.deity;

  int get _totalPages {
    final target = _effectiveTarget;
    if (target <= 0) return 1;

    return (target + 35) ~/ 36;
  }

  void _previousPage() {
    if (_page <= 1) return;

    setState(() {
      _page--;
    });
  }

  void _nextPage() {
    if (_page >= _totalPages) return;

    setState(() {
      _page++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final d = _effectiveDeity;

    return DevScaffold(
      title: 'Example Writing Page',
      scroll: false,
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
      body: d == null
          ? _deityNotSelected()
          : Column(
              children: [
                Expanded(
                  child: ExampleWritingPageBody(
                    deity: d,
                    page: _page,
                    totalNaam: _effectiveTarget,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: 'Previous',
                        onTap: _previousPage,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '$_page / $_totalPages',
                      style: AppText.body(
                        13,
                        c: AppColors.maroon,
                        w: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Next',
                        trailing: Icons.arrow_forward_rounded,
                        onTap: _nextPage,
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

// ───────────────────────── SHARED EMPTY STATE ─────────────────────────

Widget _deityNotSelected() {
  return AspectRatio(
    aspectRatio: 0.72,
    child: OrnateFrame(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.menu_book_rounded,
                size: 42,
                color: AppColors.maroon,
              ),
              const SizedBox(height: 12),
              Text(
                'Naam not selected',
                textAlign: TextAlign.center,
                style: AppText.display(
                  18,
                  c: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Please select a Naam before viewing your Pustika.',
                textAlign: TextAlign.center,
                style: AppText.body(
                  12.5,
                  c: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
