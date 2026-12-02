import 'package:dio/dio.dart';
import 'package:njangi/datasource/api_service.dart';

class CycleLoanManagementController {
  static String _base(String cycleId) => 'cycles/$cycleId/gestion-prets';

  static Future<Map<String, dynamic>> overview(String cycleId) =>
      _getData('${_base(cycleId)}/overview');

  static Future<Map<String, dynamic>> report(String cycleId) =>
      _getData('${_base(cycleId)}/rapport');

  static Future<Map<String, dynamic>> loanDetail(
    String cycleId,
    String loanId,
  ) => _getData('${_base(cycleId)}/prets/$loanId');

  static Future<Map<String, dynamic>> requests(
    String cycleId, {
    required int page,
    required String status,
    int perPage = 10,
  }) => _getPage(
    '${_base(cycleId)}/demandes',
    page: page,
    status: status,
    perPage: perPage,
  );

  static Future<Map<String, dynamic>> repayments(
    String cycleId, {
    required int page,
    required String status,
    int perPage = 10,
  }) => _getPage(
    '${_base(cycleId)}/remboursements',
    page: page,
    status: status,
    perPage: perPage,
  );

  static Future<Map<String, dynamic>> loans(
    String cycleId, {
    required int page,
    required String status,
    int perPage = 10,
  }) => _getPage(
    '${_base(cycleId)}/prets',
    page: page,
    status: status,
    perPage: perPage,
  );

  static Future<void> decideRequest(
    String requestId, {
    required String status,
  }) async {
    await _run(
      () => ApiService.dio.put(
        'demande-prets/$requestId',
        data: {'statut': status},
      ),
    );
  }

  static Future<void> decideRepayment(
    String cycleId,
    String operationId, {
    required String decision,
    String? rejectionReason,
  }) async {
    await _run(
      () => ApiService.dio.post(
        'cycles/$cycleId/operations/$operationId/decision',
        data: {
          'decision': decision,
          if (rejectionReason != null) 'motif_rejet': rejectionReason,
        },
      ),
    );
  }

  static Future<void> disburse(
    String cycleId,
    String requestId, {
    required int amount,
    required int durationMonths,
  }) async {
    await _run(
      () => ApiService.dio.post(
        'cycles/$cycleId/demande-prets/$requestId/decaisser',
        data: {
          'montant_decaisse': amount,
          'duree_remboursement_mois': durationMonths,
        },
      ),
    );
  }

  static Future<void> remind(String cycleId, String loanId) async {
    await _run(
      () => ApiService.dio.post('${_base(cycleId)}/prets/$loanId/rappel'),
    );
  }

  static Future<Map<String, dynamic>> _getData(String endpoint) async {
    final response = await _run(() => ApiService.dio.get(endpoint));
    final body = response.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw StateError('Réponse invalide du serveur.');
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  static Future<Map<String, dynamic>> _getPage(
    String endpoint, {
    required int page,
    required String status,
    required int perPage,
  }) async {
    final response = await _run(
      () => ApiService.dio.get(
        endpoint,
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (status != 'TOUS') 'statut': status,
        },
      ),
    );
    final body = response.data;
    if (body is! Map || body['success'] != true || body['data'] is! Map) {
      throw StateError('Réponse invalide du serveur.');
    }
    return Map<String, dynamic>.from(body['data'] as Map);
  }

  static Future<Response<dynamic>> _run(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (error) {
      ApiService.logServerError(error);
      final responseBody = error.response?.data;
      final message =
          responseBody is Map && responseBody['message'] is String
              ? responseBody['message'] as String
              : ApiService.localizedErrorMessage(error);
      throw StateError(message);
    } catch (error) {
      ApiService.logUnexpectedError('CycleLoanManagementController', error);
      rethrow;
    }
  }
}
