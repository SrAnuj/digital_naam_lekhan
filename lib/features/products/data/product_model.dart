class ProductVariantModel {
  final int id;
  final String name;
  final String code;
  final String variantType;
  final int pricePaise;
  final int? compareAtPricePaise;
  final String currency;
  final int? stockQuantity;
  final bool trackInventory;

  // Product configuration received from Laravel.
  final Map<String, dynamic> metadata;

  const ProductVariantModel({
    required this.id,
    required this.name,
    required this.code,
    required this.variantType,
    required this.pricePaise,
    this.compareAtPricePaise,
    required this.currency,
    this.stockQuantity,
    required this.trackInventory,
    this.metadata = const <String, dynamic>{},
  });

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) {
    return ProductVariantModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      variantType: json['variant_type']?.toString() ?? '',
      pricePaise: _toInt(json['price_paise']),
      compareAtPricePaise: json['compare_at_price_paise'] == null
          ? null
          : _toInt(json['compare_at_price_paise']),
      currency: json['currency']?.toString() ?? 'INR',
      stockQuantity: json['stock_quantity'] == null
          ? null
          : _toInt(json['stock_quantity']),
      trackInventory: _toBool(json['track_inventory']),
      metadata: _toMap(json['metadata']),
    );
  }

  double get priceRupees => pricePaise / 100;

  double? get compareAtPriceRupees {
    if (compareAtPricePaise == null) return null;
    return compareAtPricePaise! / 100;
  }

  bool get isDigital => variantType == 'digital';

  bool get isPhysical => variantType == 'physical';

  bool get isOutOfStock {
    return trackInventory && stockQuantity != null && stockQuantity! <= 0;
  }

  // Convenient access to common metadata fields.
  String? get format => metadata['format']?.toString();

  String? get deliveryType => metadata['delivery_type']?.toString();
}

class ProductModel {
  final int id;
  final String name;
  final String slug;
  final String? shortDescription;
  final String? description;
  final String? imageUrl;
  final String? previewImageUrl;
  final bool isFeatured;
  final List<ProductVariantModel> variants;

  const ProductModel({
    required this.id,
    required this.name,
    required this.slug,
    this.shortDescription,
    this.description,
    this.imageUrl,
    this.previewImageUrl,
    required this.isFeatured,
    required this.variants,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final variantsJson = json['variants'] as List? ?? [];

    return ProductModel(
      id: _toInt(json['id']),
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      shortDescription: json['short_description']?.toString(),
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      previewImageUrl: json['preview_image_url']?.toString(),
      isFeatured: _toBool(json['is_featured']),
      variants: variantsJson
          .whereType<Map>()
          .map(
            (variant) => ProductVariantModel.fromJson(
              Map<String, dynamic>.from(variant),
            ),
          )
          .toList(),
    );
  }

  ProductVariantModel? get digitalVariant {
    for (final variant in variants) {
      if (variant.isDigital) return variant;
    }
    return null;
  }

  ProductVariantModel? get physicalVariant {
    for (final variant in variants) {
      if (variant.isPhysical) return variant;
    }
    return null;
  }
}

class ProductPaginationModel {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;
  final bool hasMorePages;

  const ProductPaginationModel({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
    required this.hasMorePages,
  });

  factory ProductPaginationModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return ProductPaginationModel(
      currentPage: _toInt(json['current_page']),
      lastPage: _toInt(json['last_page']),
      perPage: _toInt(json['per_page']),
      total: _toInt(json['total']),
      hasMorePages: _toBool(json['has_more_pages']),
    );
  }
}

class ProductCatalogResponse {
  final List<ProductModel> items;
  final ProductPaginationModel pagination;

  const ProductCatalogResponse({
    required this.items,
    required this.pagination,
  });
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

bool _toBool(dynamic value) {
  return value == true || value == 1 || value == '1';
}

Map<String, dynamic> _toMap(dynamic value) {
  if (value is Map<String, dynamic>) {
    return value;
  }

  if (value is Map) {
    return Map<String, dynamic>.from(value);
  }

  return <String, dynamic>{};
}
