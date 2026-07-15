class Product {
  final String id;
  final String sku;
  final String name;
  final String description;
  final double purchasePrice;
  final double salePrice;
  final int stock;

  const Product({
    required this.id,
    required this.sku,
    required this.name,
    required this.description,
    required this.purchasePrice,
    required this.salePrice,
    required this.stock,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      purchasePrice: (json['purchasePrice'] as num).toDouble(),
      salePrice: (json['salePrice'] as num).toDouble(),
      stock: (json['stock'] as num).toInt(),
    );
  }
}
