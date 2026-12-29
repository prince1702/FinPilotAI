import '../entities/category_entity.dart';
import '../entities/enums.dart';

abstract interface class CategoryRepository {
  Stream<List<CategoryEntity>> watchCategories({TransactionEntryType? type});
  Future<List<CategoryEntity>> getCategories({TransactionEntryType? type});
}
