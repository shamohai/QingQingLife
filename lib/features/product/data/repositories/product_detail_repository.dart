import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/providers.dart';
import '../datasources/product_datasource.dart';
import '../../domain/repositories/product_detail_content_repository.dart';

export '../datasources/product_datasource.dart';

class ProductDetailRepository extends ProductDataSource implements ProductDetailContentRepository {
  ProductDetailRepository({required super.apiClient});
}

final productDetailRepositoryProvider = Provider<ProductDetailContentRepository>((ref) {
  return ProductDetailRepository(apiClient: ref.read(apiClientProvider));
});
