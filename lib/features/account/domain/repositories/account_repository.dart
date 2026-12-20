import 'package:wallet_unsaac/features/account/domain/entities/service_account.dart';

/// Contrato del servicio autenticado.
abstract interface class AccountRepository {
  Future<ServiceAccount> fetchAccount();
}
