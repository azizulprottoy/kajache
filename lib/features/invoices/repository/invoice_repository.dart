import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/network_info.dart';
import '../models/invoice_model.dart';

class InvoiceRepository {
  final Dio _dio;
  final NetworkInfo _networkInfo;

  InvoiceRepository({Dio? dio, NetworkInfo? networkInfo})
      : _dio = dio ?? ApiClient.instance,
        _networkInfo = networkInfo ?? NetworkInfo();

  Future<void> _ensureConnected() async {
    if (!await _networkInfo.isConnected) {
      throw Exception('No internet connection');
    }
  }

  /// Signed-in user's own invoices, newest first.
  Future<InvoicePage> getMyInvoices({
    int page = 1,
    int limit = 20,
    String? paymentType,
    String? status,
  }) async {
    await _ensureConnected();

    final response = await _dio.get(
      ApiEndpoints.myInvoices,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (paymentType != null && paymentType.isNotEmpty)
          'paymentType': paymentType,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    final body = response.data;
    final json = body is Map ? Map<String, dynamic>.from(body) : <String, dynamic>{};
    final list = json['data'] is List ? json['data'] as List : const [];
    final invoices = list
        .whereType<Map>()
        .map((e) => InvoiceModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final pagination = json['pagination'] is Map
        ? Map<String, dynamic>.from(json['pagination'])
        : <String, dynamic>{};

    final currentPage =
        InvoiceModel.parseNum(pagination['page']).toInt();
    final pages = InvoiceModel.parseNum(pagination['pages']).toInt();
    final total = InvoiceModel.parseNum(pagination['total']).toInt();

    return InvoicePage(
      invoices: invoices,
      page: currentPage > 0 ? currentPage : page,
      // Without pagination info, assume more pages while a full page arrives.
      pages: pagination.isEmpty
          ? (invoices.length >= limit ? page + 1 : page)
          : pages,
      total: total,
    );
  }

  Future<InvoiceModel> getInvoice(String id) async {
    await _ensureConnected();
    final response = await _dio.get(ApiEndpoints.invoiceById(id));
    return _parseSingle(response.data);
  }

  Future<InvoiceModel> getInvoiceByPayment(String paymentId) async {
    await _ensureConnected();
    final response = await _dio.get(ApiEndpoints.invoiceByPayment(paymentId));
    return _parseSingle(response.data);
  }

  /// The invoice as a PDF file (same file the web's "Download PDF" saves).
  Future<Uint8List> downloadInvoicePdf(String id) async {
    await _ensureConnected();
    final response = await _dio.get<List<int>>(
      ApiEndpoints.invoicePdf(id),
      queryParameters: {'download': '1'},
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null || data.isEmpty) throw Exception('Empty invoice file');
    return Uint8List.fromList(data);
  }

  /// Printable HTML version of the invoice (web: print / preview).
  Future<String> getInvoiceHtml(String id) async {
    await _ensureConnected();
    final response = await _dio.get<String>(
      ApiEndpoints.invoiceHtml(id),
      options: Options(responseType: ResponseType.plain),
    );
    return response.data ?? '';
  }

  InvoiceModel _parseSingle(dynamic body) {
    if (body is Map && body['data'] is Map) {
      return InvoiceModel.fromJson(Map<String, dynamic>.from(body['data']));
    }
    throw Exception('Invalid invoice response');
  }
}
