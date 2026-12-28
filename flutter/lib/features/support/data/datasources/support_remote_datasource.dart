import 'package:filmcase/core/api/api_client.dart';
import 'package:filmcase/core/models/filmcase_models.dart';
import 'package:injectable/injectable.dart';

/// ارتباط با API پشتیبانی و درخواست عنوان.
@lazySingleton
class SupportRemoteDataSource {
  SupportRemoteDataSource(this._api);

  final ApiClient _api;

  Future<RawApiResponse> fetchTickets() => _api.getRaw('/support/tickets');

  Future<RawApiResponse> fetchTicket(int id) => _api.getRaw('/support/tickets/$id');

  Future<RawApiResponse> createTicket(Map<String, dynamic> body) => _api.postRaw('/support/tickets', body: body);

  Future<RawApiResponse> sendMessage(int id, String message) =>
      _api.postRaw('/support/tickets/$id/messages', body: {'message': message});

  Future<RawApiResponse> createTitleRequest(Map<String, dynamic> body) => _api.postRaw('/requests', body: body);
}
