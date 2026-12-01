import '../../../core/network/api_client.dart';
import 'product_model.dart';

class ProductService {
  final ApiClient _apiClient;

  ProductService(this._apiClient);

  /// Fetch active products from Laravel customer catalogue API.
  Future<ProductCatalogResponse> fetchProducts({
    int page = 1,
    int perPage = 12,
  }) async {
    final response = await _apiClient.dio.get(
      '/products',
      queryParameters: {
        'page': page,
        'per_page': perPage,
      },
    );

    final responseData = response.data;

    if (responseData is! Map) {
      throw Exception('Invalid product API response.');
    }

    final json = Map<String, dynamic>.from(responseData);

    if (json['status'] != true) {
      throw Exception(
        json['message']?.toString() ?? 'Unable to fetch products.',
      );
    }

    final data = json['data'];

    if (data is! Map) {
      throw Exception('Product data is missing.');
    }

    final dataJson = Map<String, dynamic>.from(data);

    final itemsJson = dataJson['items'] as List? ?? [];

    final products = itemsJson
        .whereType<Map>()
        .map(
          (item) => ProductModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();

    final paginationJson = dataJson['pagination'];

    final pagination = paginationJson is Map
        ? ProductPaginationModel.fromJson(
            Map<String, dynamic>.from(paginationJson),
          )
        : const ProductPaginationModel(
            currentPage: 1,
            lastPage: 1,
            perPage: 12,
            total: 0,
            hasMorePages: false,
          );

    return ProductCatalogResponse(
      items: products,
      pagination: pagination,
    );
  }
}
