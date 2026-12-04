import 'package:fpdart/fpdart.dart';
import 'package:injectable/injectable.dart';
import 'package:danilore_one_app/core/errors/failure.dart';
import 'package:danilore_one_app/features/users/domain/repositories/users_repository.dart';

@injectable
class CreateUserUseCase {
  final UsersRepository repository;

  CreateUserUseCase(this.repository);

  Future<Either<Failure, void>> call({
    required String email,
    required String password,
    required String role,
    List<String>? roles,
    required String fullName,
    String? phone,
    required String documentType,
    String? documentNumber,
    String? warehouseId,
  }) async {
    return await repository.createUser(
      email: email,
      password: password,
      role: role,
      roles: roles,
      fullName: fullName,
      phone: phone,
      documentType: documentType,
      documentNumber: documentNumber,
      warehouseId: warehouseId,
    );
  }
}
