// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0
// Modified by MaxIT Chanthaburi (POS MaxIT), 2027: shop logo, address, phone and footer on the receipt;
// large takeaway queue number.

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../core/widgets/store_logo.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../tax_invoice/domain/entities/tax_invoice.dart';
import '../../../tax_invoice/domain/usecases/tax_invoice_usecases.dart';
import '../../domain/entities/payment.dart';
import '../controllers/receipt_controller.dart';
import '../widgets/refund_dialog.dart';
import '../widgets/tax_invoice_document_dialog.dart';
import '../widgets/tax_invoice_request_dialog.dart';
import '../../../../core/localization/order_display.dart';

/// ใบเสร็จ — จัดวางแบบสลิปจริงเพื่อให้พิมพ์ออกเครื่องพิมพ์ความร้อนได้เลย
class ReceiptPage extends GetView<ReceiptController> {
  const ReceiptPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('payment_receipt_title'.tr),
        actions: [
          Obx(
            () => IconButton(
              onPressed: controller.isPrinting.value
                  ? null
                  : controller.printReceipt,
              icon: controller.isPrinting.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.print_rounded),
              tooltip: 'payment_print_receipt_tooltip'.tr,
            ),
          ),
          IconButton(
            onPressed: () => Get.until((route) => route.isFirst),
            icon: const Icon(Icons.home_rounded),
            tooltip: 'payment_back_to_home_tooltip'.tr,
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const LoadingView();

        final error = controller.errorMessage.value;
        if (error != null) {
          return ErrorView(message: error, onRetry: controller.load);
        }

        final order = controller.order.value;
        final receipt = controller.receipt.value;
        if (order == null || receipt == null) {
          return EmptyView(message: 'payment_receipt_not_found'.tr);
        }

        return Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          StoreLogo(
                            dataUrl: receipt.storeLogo,
                            size: 64,
                            fallback: Icon(
                              Icons.restaurant_menu_rounded,
                              size: 30,
                              color: AppColors.brandInk,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            receipt.storeName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          for (final line in [
                            receipt.storeAddress,
                            receipt.storePhone,
                          ])
                            if (line != null && line.trim().isNotEmpty)
                              Text(
                                line.trim(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                          const SizedBox(height: 2),
                          Text(
                            'payment_receipt_subtitle'.tr,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _DashedDivider(),
                    // POS MaxIT: ร้านแบบยืนรอคิว ลูกค้าถือใบเสร็จไว้ดูเลขคิว จึงพิมพ์เลขคิวตัวใหญ่ไว้บนสุด
                    if (order.queueNumber != null) ...[
                      Center(
                        child: Text(
                          'order_queue_number_label'.trParams({
                            'number': '${order.queueNumber}',
                          }),
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      const _DashedDivider(),
                    ],
                    _KeyValue(
                      label: 'payment_receipt_order_code_label'.tr,
                      value: order.code,
                    ),
                    _KeyValue(
                      label: 'payment_receipt_date_label'.tr,
                      value: Formatters.dateTime(order.closedAt),
                    ),
                    _KeyValue(
                      label: 'payment_receipt_table_type_label'.tr,
                      value: order.displayTarget,
                    ),
                    if (order.waiterName != null)
                      _KeyValue(
                        label: 'payment_receipt_staff_label'.tr,
                        value: order.waiterName!,
                      ),
                    _KeyValue(
                      label: 'payment_receipt_guest_count_label'.tr,
                      value:
                          (order.guestCount == 1
                                  ? 'payment_guest_count_value_one'
                                  : 'payment_guest_count_value')
                              .trParams({'count': order.guestCount.toString()}),
                    ),
                    const _DashedDivider(),
                    for (final item in order.activeItems) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 26,
                              // บรรทัดชั่งน้ำหนักมีน้ำหนัก × ราคา/กก. อยู่ใต้ชื่อแล้ว "1x" จึงเป็นข้อมูลเกิน
                              child: Text(
                                item.isWeighed ? '' : '${item.quantity}x',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                  // ใบเสร็จร้านขายเนื้อต้องบอกน้ำหนักและราคาต่อกก. ให้ลูกค้าคูณ
                                  // ตรวจเองได้ (ดู docs/tickets/18-sell-by-weight.md)
                                  if (item.isWeighed)
                                    Text(
                                      '${Formatters.weight(item.weightGrams!)} × '
                                      '${Formatters.bahtPerKg(item.unitPrice + item.optionsPrice)}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  if (item.options.isNotEmpty)
                                    Text(
                                      item.optionsSummary,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              Formatters.money(item.lineTotal),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const _DashedDivider(),
                    _KeyValue(
                      label: 'payment_receipt_subtotal_label'.tr,
                      value: Formatters.money(order.subtotal),
                    ),
                    if (order.hasDiscount)
                      _KeyValue(
                        label: 'payment_discount_label'.tr,
                        value: '-${Formatters.money(order.discountAmount)}',
                      ),
                    if (order.hasPromotion)
                      _KeyValue(
                        label: 'promotion_summary_label'.trParams({
                          'name': order.promotionName ?? '',
                        }),
                        value:
                            '-${Formatters.money(order.promotionDiscountAmount)}',
                      ),
                    _KeyValue(
                      label: 'payment_service_charge_rate_label'.trParams({
                        'rate': (receipt.serviceChargeRate * 100)
                            .toStringAsFixed(0),
                      }),
                      value: Formatters.money(order.serviceCharge),
                    ),
                    _KeyValue(
                      label: 'payment_vat_rate_label'.trParams({
                        'rate': (receipt.vatRate * 100).toStringAsFixed(0),
                      }),
                      value: Formatters.money(order.vat),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Text(
                            'payment_grand_total_label'.tr,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            Formatters.baht(order.total),
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppColors.brandInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const _DashedDivider(),
                    for (final payment in receipt.payments)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(
                              payment.methodLabel,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const Spacer(),
                            Text(
                              Formatters.money(payment.tendered),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    // ปุ่มคืนเงินมีป้ายชัด ๆ ใต้แถวการชำระ — เดิมเป็นไอคอน 16px ไม่มีคำ คนไม่รู้ว่ากดได้
                    for (final payment in receipt.payments)
                      if (controller.canRefund &&
                          controller.refundableAmount(payment) > 0)
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            key: ValueKey('refund-${payment.id}'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.dangerInk,
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () =>
                                _showRefundDialog(context, controller, payment),
                            icon: const Icon(
                              Icons.assignment_return_outlined,
                              size: 18,
                            ),
                            label: Text(
                              receipt.payments.length > 1
                                  ? 'payment_refund_button_method'.trParams({
                                      'method': payment.methodLabel,
                                    })
                                  : 'payment_refund_dialog_title'.tr,
                            ),
                          ),
                        ),
                    if (receipt.changeTotal > 0)
                      _KeyValue(
                        label: 'payment_change_due_label'.tr,
                        value: Formatters.money(receipt.changeTotal),
                      ),
                    if (receipt.isRefunded) ...[
                      const _DashedDivider(),
                      Text(
                        'payment_refund_list_title'.tr,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.dangerInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final refund in receipt.refunds)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      refund.reason,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    if (refund.pointsReturned > 0)
                                      Text(
                                        'payment_refund_split_line'.trParams({
                                          'cash': Formatters.money(
                                            refund.cashAmount,
                                          ),
                                          'points': '${refund.pointsReturned}',
                                        }),
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Text(
                                '-${Formatters.money(refund.amount)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.dangerInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 4),
                      _KeyValue(
                        label: 'payment_net_total_after_refund_label'.tr,
                        value: Formatters.money(
                          order.total - receipt.refundedTotal,
                        ),
                      ),
                    ],
                    if (order.status == OrderStatus.paid) ...[
                      const _DashedDivider(),
                      _TaxInvoiceSection(controller: controller),
                    ],
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        (receipt.receiptFooter?.trim().isNotEmpty ?? false)
                            ? receipt.receiptFooter!.trim()
                            : 'payment_thank_you_message'.tr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Text(
                        'payment_powered_by'.tr,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Future<void> _showRefundDialog(
    BuildContext context,
    ReceiptController controller,
    Payment payment,
  ) async {
    final maxAmount = controller.refundableAmount(payment);
    final result = await RefundDialog.show(
      maxAmount: maxAmount,
      preview: controller.refundPreviewFor(payment),
    );
    if (result == null) return;
    await controller.submitRefund(
      paymentId: payment.id,
      amount: result.amount,
      reason: result.reason,
    );
  }
}

/// ส่วน "ขอใบกำกับภาษี" — โผล่เฉพาะออเดอร์ที่จ่ายครบแล้ว (ดู docs/tickets/07-tax-invoice.md)
class _TaxInvoiceSection extends StatelessWidget {
  const _TaxInvoiceSection({required this.controller});

  final ReceiptController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoadingTaxInvoice.value) {
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        );
      }

      final invoice = controller.taxInvoice.value;
      if (invoice == null) {
        return Obx(
          () => OutlinedButton.icon(
            onPressed: controller.isIssuingTaxInvoice.value
                ? null
                : () => _requestTaxInvoice(controller),
            icon: const Icon(Icons.receipt_long_outlined, size: 18),
            label: Text('tax_invoice_request_button'.tr),
          ),
        );
      }

      return InkWell(
        onTap: () => _viewTaxInvoice(controller, invoice),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: invoice.isVoid
                ? AppColors.danger.withValues(alpha: 0.08)
                : AppColors.primarySoft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 18,
                color: invoice.isVoid ? AppColors.danger : AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.runningNumber,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      invoice.isVoid
                          ? 'tax_invoice_voided_badge'.tr
                          : 'tax_invoice_tap_to_view_hint'.tr,
                      style: TextStyle(
                        fontSize: 11,
                        color: invoice.isVoid
                            ? AppColors.danger
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textDisabled,
              ),
            ],
          ),
        ),
      );
    });
  }

  Future<void> _requestTaxInvoice(ReceiptController controller) async {
    final result = await TaxInvoiceRequestDialog.show();
    if (result == null) return;
    await controller.requestTaxInvoice(
      IssueTaxInvoiceParams(
        orderId: controller.orderId,
        invoiceType: result.invoiceType,
        customerName: result.customerName,
        customerAddress: result.customerAddress,
        customerTaxId: result.customerTaxId,
      ),
    );
  }

  Future<void> _viewTaxInvoice(
    ReceiptController controller,
    TaxInvoice invoice,
  ) async {
    final voidReason = await TaxInvoiceDocumentDialog.show(
      invoice: invoice,
      canVoid: controller.canVoidTaxInvoice,
    );
    if (voidReason != null) {
      await controller.voidCurrentTaxInvoice(voidReason);
    }
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// เส้นประแบบใบเสร็จ
class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dashCount = (constraints.maxWidth / 8).floor();
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              dashCount,
              (_) => SizedBox(
                width: 4,
                height: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.border),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
