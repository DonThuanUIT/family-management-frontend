import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../models/settlement_models.dart';

import '../../../../core/l10n/app_translator.dart';

abstract class SettlementRemoteDataSource {
  Future<SettlementModel> submitReceipts(
    SubmitReceiptsRequestDto request, {
    List<Uint8List>? files,
    List<String>? fileNames,
  });

  Future<SettlementModel> reconcileSettlement(
    ReconcileSettlementRequestDto request,
  );

  Future<SettlementModel> rejectSettlement(RejectSettlementRequestDto request);

  Future<SettlementModel> confirmSettlementBalance(
    ConfirmSettlementBalanceRequestDto request,
  );

  Future<SettlementModel> getSettlementById(String id);

  Future<SettlementModel?> getSettlementByAdvance(String advanceVoucherId);

  Future<Uint8List> downloadReceipt(String settlementId, String fileName);
}

class SettlementRemoteDataSourceImpl implements SettlementRemoteDataSource {
  final Dio _dio;

  SettlementRemoteDataSourceImpl(this._dio);

  @override
  Future<Uint8List> downloadReceipt(
    String settlementId,
    String fileName,
  ) async {
    final response = await _dio.get<Uint8List>(
      'settlements/${Uri.encodeComponent(settlementId)}/receipts/'
      '${Uri.encodeComponent(fileName)}',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data!;
  }

  @override
  Future<SettlementModel> submitReceipts(
    SubmitReceiptsRequestDto request, {
    List<Uint8List>? files,
    List<String>? fileNames,
  }) async {
    Response response;

    if (files != null && files.isNotEmpty) {
      final formData = FormData();
      formData.fields.add(
        MapEntry('advanceVoucherId', request.advanceVoucherId),
      );
      formData.fields.add(
        MapEntry('actualExpenseAmount', request.actualExpenseAmount.toString()),
      );
      if (request.expenseNotes != null && request.expenseNotes!.isNotEmpty) {
        formData.fields.add(MapEntry('expenseNotes', request.expenseNotes!));
      }
      if (request.invoiceAttachmentUrl != null &&
          request.invoiceAttachmentUrl!.isNotEmpty) {
        formData.fields.add(
          MapEntry('invoiceAttachmentUrl', request.invoiceAttachmentUrl!),
        );
      }

      for (int i = 0; i < files.length; i++) {
        final bytes = files[i];
        final name = (fileNames != null && i < fileNames.length)
            ? fileNames[i]
            : 'receipt_$i.jpg';
        formData.files.add(
          MapEntry('files', MultipartFile.fromBytes(bytes, filename: name)),
        );
      }

      response = await _dio.post(
        'settlements/submit-receipts',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
    } else {
      response = await _dio.post(
        'settlements/submit-receipts',
        data: request.toJson(),
      );
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return SettlementModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SettlementModel.fromJson(data);
    }
    throw Exception(appTr('Dữ liệu phản hồi nộp quyết toán không hợp lệ'));
  }

  @override
  Future<SettlementModel> reconcileSettlement(
    ReconcileSettlementRequestDto request,
  ) async {
    final response = await _dio.post(
      'settlements/reconcile',
      data: request.toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return SettlementModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SettlementModel.fromJson(data);
    }
    throw Exception(appTr('Dữ liệu phản hồi đối soát quyết toán không hợp lệ'));
  }

  @override
  Future<SettlementModel> rejectSettlement(
    RejectSettlementRequestDto request,
  ) async {
    final response = await _dio.post(
      'settlements/reject',
      data: request.toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return SettlementModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SettlementModel.fromJson(data);
    }
    throw Exception(appTr('Dữ liệu phản hồi từ chối chứng từ không hợp lệ'));
  }

  @override
  Future<SettlementModel> confirmSettlementBalance(
    ConfirmSettlementBalanceRequestDto request,
  ) async {
    final response = await _dio.post(
      'settlements/confirm-balance',
      data: request.toJson(),
    );

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return SettlementModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SettlementModel.fromJson(data);
    }
    throw Exception(appTr('Dữ liệu phản hồi xác nhận chênh lệch không hợp lệ'));
  }

  @override
  Future<SettlementModel> getSettlementById(String id) async {
    final response = await _dio.get('settlements/$id');

    final data = response.data;
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return SettlementModel.fromJson(data['data'] as Map<String, dynamic>);
      }
      return SettlementModel.fromJson(data);
    }
    throw Exception(appTr('Không tìm thấy thông tin phiếu quyết toán $id'));
  }

  @override
  Future<SettlementModel?> getSettlementByAdvance(
    String advanceVoucherId,
  ) async {
    final String encodedId = Uri.encodeComponent(advanceVoucherId);
    final Response<dynamic> response;
    try {
      response = await _dio.get('settlements/by-advance/$encodedId');
    } on DioException catch (error) {
      final body = error.response?.data;
      final errorCode = body is Map<String, dynamic>
          ? (body['code'] ?? body['errorCode'])
          : null;
      if (error.response?.statusCode == 404 &&
          body is Map<String, dynamic> &&
          body['success'] == false &&
          errorCode == 'SETTLEMENT_NOT_FOUND') {
        return null;
      }
      rethrow;
    }

    final body = response.data;
    if (body is Map<String, dynamic> && body['success'] != false) {
      final data = body.containsKey('data') ? body['data'] : body;
      if (data is Map<String, dynamic> &&
          data['advanceVoucherId'] == advanceVoucherId &&
          data['settlementVoucherId'] is String &&
          (data['settlementVoucherId'] as String).isNotEmpty) {
        return SettlementModel.fromJson(data);
      }
    }
    throw FormatException(appTr('Dữ liệu hồ sơ quyết toán không hợp lệ'));
  }
}

final settlementRemoteDataSourceProvider = Provider<SettlementRemoteDataSource>(
  (ref) {
    final dio = ref.watch(dioClientProvider);
    return SettlementRemoteDataSourceImpl(dio);
  },
);
