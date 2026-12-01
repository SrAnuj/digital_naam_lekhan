import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';
import 'core/services/app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    debugPrint('================================');
    debugPrint('FIREBASE INITIALIZATION');
    debugPrint('================================');

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    debugPrint('Firebase initialized successfully.');

    await AppServices.init();

    debugPrint('================================');
    debugPrint('PRODUCT API TEST STARTED');
    debugPrint('================================');

    final result = await AppServices.products.fetchProducts(
      page: 1,
      perPage: 12,
    );

    debugPrint('Total Products: ${result.pagination.total}');
    debugPrint('Current Page: ${result.pagination.currentPage}');

    for (final product in result.items) {
      debugPrint('--------------------------------');
      debugPrint('Product ID: ${product.id}');
      debugPrint('Product Name: ${product.name}');
      debugPrint('Product Slug: ${product.slug}');

      for (final variant in product.variants) {
        debugPrint('  Variant: ${variant.name}');
        debugPrint('  Type: ${variant.variantType}');
        debugPrint('  Code: ${variant.code}');
        debugPrint('  Price: ₹${variant.priceRupees}');
        debugPrint('  Stock: ${variant.stockQuantity}');
      }
    }

    debugPrint('================================');
    debugPrint('PRODUCT API TEST SUCCESS');
    debugPrint('================================');
  } catch (error, stackTrace) {
    debugPrint('================================');
    debugPrint('PRODUCT API TEST FAILED');
    debugPrint('$error');
    debugPrint('$stackTrace');
    debugPrint('================================');
  }
}
