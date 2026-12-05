import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/session_store.dart';
import '../../features/auth/data/token_storage.dart';
import '../../features/pages/data/page_repository.dart';
import '../../features/products/data/product_checkout_service.dart';
import '../../features/products/data/product_service.dart';
import '../../features/pro/data/pro_checkout_service.dart';
import '../network/api_client.dart';
import 'fcm_service.dart';

class AppServices {
  AppServices._();

  static late final TokenStorage tokens;
  static late final ApiClient api;
  static late final AuthRepository auth;
  static late final SessionStore session;
  static late final FcmService fcm;
  static late final PageRepository pages;
  static late final ProductService products;
  static late final ProductCheckoutService checkout;
  static late final ProCheckoutService pro;

  static Future<void> init() async {
    tokens = TokenStorage();
    api = ApiClient(tokens);

    fcm = FcmService(api);

    auth = AuthRepository(
      apiClient: api,
      tokenStorage: tokens,
      fcmService: fcm,
    );

    pages = PageRepository(api);
    products = ProductService(api);
    checkout = ProductCheckoutService(api);

    // PRO subscription API service
    pro = ProCheckoutService(api);

    session = await SessionStore.load();
  }
}
