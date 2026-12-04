import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/features/inventory/domain/entities/warehouse_entity.dart';
import 'package:danilore_one_app/features/inventory/domain/repositories/warehouses_repository.dart';

@injectable
class GetActiveWarehousesExitsUseCase {
  final WarehousesRepository repository;

  GetActiveWarehousesExitsUseCase(this.repository);

  Future<List<WarehouseEntity>> call() {
    return repository.getActiveWarehouses();
  }
}
