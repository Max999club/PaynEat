// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: store address/phone/logo/footer on receipts.

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../order/data/models/order_model.dart';
import '../../domain/entities/payment.dart';
import '../models/payment_model.dart';

abstract class PaymentRemoteDataSource {
  Future<({PaymentResult result, OrderModel order})> pay({
    required int orderId,
    required String method,
    double? amount,
    List<int>? itemIds,
    double? received,
    String? reference,
    int? pointsToRedeem,
  });
  Future<PaymentSummaryModel> getSummary(int orderId);
  Future<SplitPreviewModel> getSplitPreview(int orderId, List<int> itemIds);
  Future<({Receipt receipt, OrderModel order})> getReceipt(int orderId);
  Future<PromptPayQrModel> getPromptPayQr(double? amount);
  Future<RefundPreviewModel> previewRefund(int paymentId, double amount);
  Future<RefundModel> refund({
    required int paymentId,
    required double amount,
    required String reason,
  });
}

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  const PaymentRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  @override
  Future<({PaymentResult result, OrderModel order})> pay({
    required int orderId,
    required String method,
    double? amount,
    List<int>? itemIds,
    double? received,
    String? reference,
    int? pointsToRedeem,
  }) async {
    final response = await _client.post(
      ApiEndpoints.payments,
      body: {
        'orderId': orderId,
        'method': method,
        'amount': ?amount,
        if (itemIds != null && itemIds.isNotEmpty) 'itemIds': itemIds,
        'received': ?received,
        if (reference != null && reference.isNotEmpty) 'reference': reference,
        if (pointsToRedeem != null && pointsToRedeem > 0)
          'pointsToRedeem': pointsToRedeem,
      },
    );

    final data = response.asMap;
    return (
      result: PaymentResult(
        payment: PaymentModel.fromJson(data['payment'] as Map<String, dynamic>),
        isFullyPaid: data['isFullyPaid'] as bool? ?? false,
        remaining: (data['remaining'] as num?)?.toDouble() ?? 0,
      ),
      order: OrderModel.fromJson(data['order'] as Map<String, dynamic>),
    );
  }

  @override
  Future<PaymentSummaryModel> getSummary(int orderId) async {
    final response = await _client.get(ApiEndpoints.paymentSummary(orderId));
    return PaymentSummaryModel.fromJson(response.asMap);
  }

  @override
  Future<SplitPreviewModel> getSplitPreview(
    int orderId,
    List<int> itemIds,
  ) async {
    final response = await _client.post(
      ApiEndpoints.splitPreview(orderId),
      body: {'itemIds': itemIds},
    );
    return SplitPreviewModel.fromJson(response.asMap);
  }

  @override
  Future<({Receipt receipt, OrderModel order})> getReceipt(int orderId) async {
    final response = await _client.get(ApiEndpoints.receipt(orderId));
    final data = response.asMap;
    final store = data['store'] as Map<String, dynamic>? ?? const {};

    return (
      receipt: Receipt(
        storeName: store['name'] as String? ?? '',
        storeAddress: store['address'] as String?,
        storePhone: store['phone'] as String?,
        storeLogo: store['logo'] as String?,
        receiptFooter: store['footer'] as String?,
        currency: store['currency'] as String? ?? 'THB',
        vatRate: (store['vatRate'] as num?)?.toDouble() ?? 0,
        serviceChargeRate:
            (store['serviceChargeRate'] as num?)?.toDouble() ?? 0,
        paidAt: data['paidAt'] as String?,
        changeTotal: (data['changeTotal'] as num?)?.toDouble() ?? 0,
        payments: (data['payments'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(PaymentModel.fromJson)
            .toList(growable: false),
        refunds: (data['refunds'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(RefundModel.fromJson)
            .toList(growable: false),
        refundedTotal: (data['refundedTotal'] as num?)?.toDouble() ?? 0,
      ),
      order: OrderModel.fromJson(data['order'] as Map<String, dynamic>),
    );
  }

  @override
  Future<PromptPayQrModel> getPromptPayQr(double? amount) async {
    final response = await _client.get(
      ApiEndpoints.promptPayQr,
      query: {'amount': amount},
    );
    return PromptPayQrModel.fromJson(response.asMap);
  }

  @override
  Future<RefundPreviewModel> previewRefund(int paymentId, double amount) async {
    final response = await _client.get(
      ApiEndpoints.refundPreview(paymentId),
      query: {'amount': amount.toStringAsFixed(2)},
    );
    return RefundPreviewModel.fromJson(response.asMap);
  }

  @override
  Future<RefundModel> refund({
    required int paymentId,
    required double amount,
    required String reason,
  }) async {
    final response = await _client.post(
      ApiEndpoints.refundPayment(paymentId),
      body: {'amount': amount, 'reason': reason},
    );
    return RefundModel.fromJson(response.asMap);
  }
}
