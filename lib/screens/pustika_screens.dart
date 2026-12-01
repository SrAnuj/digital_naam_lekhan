import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:gal/gal.dart';

import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'sankalp_setup_screens.dart' show MiniPage;
import '../core/services/digital_pustika_pdf_service.dart';
import '../core/services/app_services.dart';
import '../features/products/data/product_model.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:dio/dio.dart';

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
                  '🙏  Congratulations  🙏',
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

// ───────────────────────── 19. DIGITAL PUSTIKA PREVIEW ─────────────────────────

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

  static const _labels = [
    'Front Cover',
    'First Page',
    'Writing Page',
    'Completion',
  ];

  Future<void> _openPdfPreview() async {
    if (_isGeneratingPdf) return;

    final deity = AppState.deity;

    if (deity == null || AppState.target <= 0) {
      showDemoSnack(
        context,
        'Please select a Naam and target first.',
      );
      return;
    }

    setState(() => _isGeneratingPdf = true);

    try {
      await DigitalPustikaPdfService.previewPdf(
        deityName: deity.hi,
        recipient: AppState.forWhom == 'Myself'
            ? 'मेरे लिए'
            : '${AppState.forWhom} के लिए',
        target: AppState.target,
        userName: AppState.name,
      );
    } catch (e) {
      if (mounted) {
        showDemoSnack(context, 'PDF generation failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  Widget _big(Deity d) {
    switch (_sel) {
      case 0:
        return PustikaCover(
          deity: d,
          name: AppState.name,
          count: AppState.target,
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
                      AppState.forWhom == 'Myself'
                          ? 'मेरे लिए'
                          : '${AppState.forWhom} के लिए',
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
                      'प्रेम सहित — ${AppState.name}',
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
            totalNaam: AppState.target,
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
                      '${fmt(AppState.target)} ${d.hi} Naam',
                      style: AppText.hindi(
                        16,
                        c: AppColors.ink,
                      ),
                    ),
                    Text(
                      'Completed by ${AppState.name}',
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

  @override
  Widget build(BuildContext context) {
    final d = AppState.deity;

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
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/example-page',
                  ),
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
              child: d == null ? _deityNotSelected() : _big(d),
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

// ───────────────────────── 20. PAYMENT / PRODUCT SELECTION ─────────────────────────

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
      _loadProducts();
    });
  }

  String _price(ProductVariantModel variant) {
    return '₹${variant.priceRupees.toStringAsFixed(0)}';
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
                    style: AppText.body(
                      11.5,
                      c: AppColors.muted,
                    ),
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
                  style: AppText.display(
                    20,
                    c: AppColors.maroon,
                  ),
                ),
                if (comparePrice.isNotEmpty)
                  Text(
                    comparePrice,
                    style: AppText.body(
                      11,
                      c: AppColors.muted,
                    ).copyWith(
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
        style: AppText.body(
          13,
          c: AppColors.ink,
        ),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: AppText.body(
            12,
            c: AppColors.muted,
          ),
          hintStyle: AppText.body(
            12,
            c: AppColors.muted,
          ),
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
            style: AppText.display(
              19,
              c: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Enter the details for your order.',
            style: AppText.body(
              12,
              c: AppColors.muted,
            ),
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
            const SizedBox(height: 12),
            Divider(color: AppColors.line),
            const SizedBox(height: 12),
            Text(
              'Shipping Address',
              style: AppText.display(
                19,
                c: AppColors.maroon,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Required for delivery of your printed Pustika.',
              style: AppText.body(
                12,
                c: AppColors.muted,
              ),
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
          style: AppText.display(
            17,
            c: AppColors.maroon,
          ),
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
                    Icon(
                      method.$1,
                      color: AppColors.maroon,
                      size: 18,
                    ),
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
                style: AppText.body(
                  11,
                  c: AppColors.muted,
                ),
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
                style: AppText.display(
                  18,
                  c: AppColors.maroon,
                ),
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
                          ? 'Naam Lekhan'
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
          style: AppText.display(
            19,
            c: AppColors.maroon,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Select digital or printed Pustika.',
          style: AppText.body(
            12,
            c: AppColors.muted,
          ),
        ),
        const SizedBox(height: 12),
        if (digital != null)
          _variantCard(
            variant: digital,
            selected: selected?.id == digital.id,
            onTap: () {
              setState(() {
                _selectedVariant = digital;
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
              });
            },
          ),
        if (digital == null && physical == null)
          Text(
            'No active product variants available.',
            style: AppText.body(
              12,
              c: AppColors.muted,
            ),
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
                  style: AppText.display(
                    22,
                    c: AppColors.maroon,
                  ),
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

  Future<void> _startCheckout(
    AsyncSnapshot<ProductCatalogResponse> snapshot,
  ) async {
    if (_isProcessing) return;

    if (!snapshot.hasData || _selectedVariant == null) {
      _showMessage('Please select an available Pustika.');
      return;
    }

    // Validate form safely.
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

    setState(() {
      _selectedVariant = latestVariant;
      _isProcessing = true;
    });

    try {
      // Step 1: Create local order in Laravel.
      debugPrint('CHECKOUT STEP 1: Creating local order...');

      final orderResponse = await AppServices.checkout.createOrder(
        productVariantId: latestVariant.id,
        sankalpId: sankalpId,
        customerName: _customerNameController.text.trim(),
        customerPhone: _customerPhoneController.text.trim(),
        customerEmail: _customerEmailController.text.trim(),
        shippingAddress: _buildShippingAddress(),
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

      // Step 2: Create Razorpay order on Laravel.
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

      // Step 3: Open Razorpay Checkout.
      debugPrint('CHECKOUT STEP 3: Opening Razorpay Checkout...');
      debugPrint('RAZORPAY ORDER ID: $razorpayOrderId');

      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'name': 'NaamVriddhi',
        'description': latestVariant.isDigital
            ? 'Digital Naam Lekhan Pustika'
            : 'Printed Naam Lekhan Pustika',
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

      // Processing remains true until Razorpay callback.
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

    // Step 1: Validate callback details and pending order.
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
      // Step 2: Verify payment with Laravel backend.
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

      // Step 3: Read the actual Laravel response structure.
      // Laravel returns data.order_status and data.payment_status.
      final data = _asMap(verifyResponse['data']);

      final orderStatus = _readString(
        data['order_status'],
      ).toLowerCase();

      final paymentStatus = _readString(
        data['payment_status'],
      ).toLowerCase();

      // Step 4: Confirm both order and payment status.
      final orderConfirmed = orderStatus == 'paid';
      final paymentConfirmed = paymentStatus == 'captured';

      if (!orderConfirmed || !paymentConfirmed) {
        throw Exception(
          'Server has not confirmed the payment as captured yet. '
          'Order status: ${orderStatus.isEmpty ? 'unknown' : orderStatus}, '
          'Payment status: ${paymentStatus.isEmpty ? 'unknown' : paymentStatus}.',
        );
      }

      if (!mounted) return;

      setState(() {
        _isProcessing = false;
      });

      // Step 5: Show success only after server verification.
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
                    style: AppText.display(
                      19,
                      c: AppColors.maroon,
                    ),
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
                  style: AppText.body(
                    11,
                    c: AppColors.muted,
                  ),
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

    final message = response.message?.trim();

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
                Icons.cancel_rounded,
                color: Colors.red,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Payment Not Completed',
                  style: AppText.display(
                    19,
                    c: AppColors.maroon,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your payment could not be completed. No successful payment confirmation was received.',
                style: AppText.body(13),
              ),
              if (message != null && message.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Payment Details:',
                  style: AppText.body(
                    12,
                    w: FontWeight.w700,
                    c: AppColors.maroon,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: AppText.body(
                    12,
                    c: AppColors.muted,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Text(
                'If money was deducted from your account, please do not retry immediately. Contact support with your order details.',
                style: AppText.body(
                  12,
                  c: AppColors.muted,
                ),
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
                  style: AppText.display(
                    19,
                    c: AppColors.maroon,
                  ),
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
                style: AppText.body(
                  12,
                  c: AppColors.muted,
                ),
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
                    style: AppText.body(
                      11,
                      c: AppColors.muted,
                    ),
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

// ───────────────────────── 21. PURCHASES / DOWNLOADS ─────────────────────────

class PurchasesScreen extends StatelessWidget {
  const PurchasesScreen({super.key});

  Widget _item(
    BuildContext context,
    String title,
    String sub,
    String date,
    int miniStyle,
  ) {
    return DevCard(
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 56,
                height: 72,
                child: MiniPage(style: miniStyle),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.body(14, w: FontWeight.w600),
                    ),
                    Text(sub, style: AppText.body(12.5)),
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
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'View',
                  onTap: () => Navigator.pushNamed(context, '/digital-pustika'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Download',
                  onTap: () =>
                      showDemoSnack(context, 'Download started (demo)'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = AppState.deity;

    return DevScaffold(
      title: 'My Digital Products',
      body: Column(
        children: [
          const SizedBox(height: 6),
          _item(
            context,
            '${d?.en ?? 'Naam'} Naam Pustika',
            '${fmt(AppState.target)} Naam',
            '10 Oct 2026',
            1,
          ),
          _item(
            context,
            'Completion Certificate',
            '${fmt(AppState.target)} Naam',
            '10 Oct 2026',
            0,
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── 22. SHARE CARD ─────────────────────────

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
              'Digital Naam Lekhan',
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
          I have completed my Naam Lekhan Sankalp! 🙏

          Start your own Naam Lekhan journey with NaamVriddhi.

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
        album: 'Digital Naam Lekhan',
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
              style: AppText.body(
                12,
                c: AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ───────────────────────── 25. EXAMPLE WRITING PAGE ─────────────────────────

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
              style: AppText.hindi(16, c: AppColors.maroon),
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
  const ExampleWritingPageScreen({super.key});

  @override
  State<ExampleWritingPageScreen> createState() =>
      _ExampleWritingPageScreenState();
}

class _ExampleWritingPageScreenState extends State<ExampleWritingPageScreen> {
  int _page = 1;

  int get _totalPages {
    final target = AppState.target;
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
    final d = AppState.deity;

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
                    totalNaam: AppState.target,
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
