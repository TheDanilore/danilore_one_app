import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/core/services/logger_service.dart';
import 'package:fpdart/fpdart.dart';
import 'package:danilore_one_app/core/usecases/usecase.dart';
import 'package:danilore_one_app/features/app_config/domain/entities/business_info_entity.dart';
import 'package:danilore_one_app/features/app_config/domain/repositories/app_config_repository.dart';

@lazySingleton
class SaveBusinessInfoUseCase
    extends UseCase<BusinessInfoEntity, BusinessInfoEntity> {
  final AppConfigRepository repository;

  SaveBusinessInfoUseCase(this.repository);

  @override
  Future<Either<Failure, BusinessInfoEntity>> call(
    BusinessInfoEntity params,
  ) async {
    try {
      final savedInfo = await repository.saveBusinessInfo(params);
      await repository.cacheBusinessInfo(savedInfo);
      return right(savedInfo);
    } catch (e, st) {
      LoggerService.e(
        'Error al ejecutar SaveBusinessInfoUseCase',
        tag: 'SaveBusinessInfoUseCase',
        error: e,
        stackTrace: st,
      );
      return left(Failure.from(e));
    }
  }
}
