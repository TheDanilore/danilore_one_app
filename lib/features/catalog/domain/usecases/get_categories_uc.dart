import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/catalog/domain/entities/category_entity.dart';
import 'package:danilore_one_app/features/catalog/domain/repositories/categories_repository.dart';

@lazySingleton
class GetCategoriesUC {
  final CategoriesRepository repository;

  GetCategoriesUC(this.repository);

  Future<Either<Failure, List<CategoryEntity>>> call({
    bool activeOnly = false,
    bool forceRefresh = false,
    bool includeProductCount = true,
  }) async {
    return await repository.getCategories(
      activeOnly: activeOnly,
      forceRefresh: forceRefresh,
      includeProductCount: includeProductCount,
    );
  }

  List<CategoryEntity>? getCached({bool activeOnly = false}) =>
      repository.getCachedCategories(activeOnly: activeOnly);
}
