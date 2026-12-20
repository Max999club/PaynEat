// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_dialogs.dart';
import '../../../../core/widgets/quantity_stepper.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../customer/presentation/widgets/customer_picker_dialog.dart';
import '../controllers/cart_controller.dart';
import 'weight_entry_dialog.dart';

/// แผงตะกร้า — ใช้ทั้งเป็นคอลัมน์ขวาบนแท็บเล็ต/เว็บ และเป็น bottom sheet บนมือถือ
class CartPanel extends GetView<CartController> {
  const CartPanel({super.key, this.showHeader = true});

  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (showHeader) const _CartHeader(),
        const Divider(height: 1),
        Expanded(
          child: Obx(() {
            if (controller.isEmpty) {
              return EmptyView(
                message: 'order_cart_empty_message'.tr,
                icon: Icons.shopping_basket_outlined,
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              itemCount: controller.lines.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) => _CartLineTile(index: index),
            );
          }),
        ),
        const _CartFooter(),
      ],
    );
  }
}

class _CartHeader extends GetView<CartController> {
  const _CartHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_rounded,
                size: 18,
                color: AppColors.brandInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  controller.isAddingToExistingOrder
                      ? 'order_cart_title_add'.tr
                      : controller.tableName != null
                      ? 'order_table_prefix'.trParams({
                          'table': controller.tableName!,
                        })
                      : 'order_cart_title_new'.tr,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Obx(
                () => controller.isEmpty
                    ? const SizedBox.shrink()
                    : TextButton(
                        onPressed: () async {
                          final ok = await AppDialogs.confirm(
                            title: 'order_clear_cart_title'.tr,
                            message: 'order_discard_cart_message'.trParams({
                              'count': '${controller.totalQuantity}',
                            }),
                            confirmLabel: 'order_clear_button'.tr,
                            destructive: true,
                          );
                          if (ok) controller.clear();
                        },
                        child: Text('order_clear_button'.tr),
                      ),
              ),
            ],
          ),
          if (!controller.isAddingToExistingOrder) ...[
            const SizedBox(height: 8),
            Obx(
              () => Row(
                children: [
                  if (controller.tableId == null) ...[
                    _TypeToggle(
                      label: OrderType.label(OrderType.takeaway),
                      selected:
                          controller.orderType.value == OrderType.takeaway,
                      onTap: () => controller.setOrderType(OrderType.takeaway),
                    ),
                    const SizedBox(width: 8),
                    _TypeToggle(
                      label: OrderType.label(OrderType.delivery),
                      selected:
                          controller.orderType.value == OrderType.delivery,
                      onTap: () => controller.setOrderType(OrderType.delivery),
                    ),
                  ] else ...[
                    Icon(
                      Icons.people_outline_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'order_guest_count_label'.tr,
                      style: const TextStyle(fontSize: 13),
                    ),
                    const Spacer(),
                    QuantityStepper(
                      value: controller.guestCount.value,
                      min: 1,
                      max: 50,
                      size: 30,
                      onChanged: controller.setGuestCount,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            const _CustomerRow(),
          ],
        ],
      ),
    );
  }
}

class _CustomerRow extends GetView<CartController> {
  const _CustomerRow();

  Future<void> _openPicker() async {
    final result = await CustomerPickerDialog.show(
      currentCustomer: controller.selectedCustomer.value,
    );
    if (result == null) return;
    if (result.isClear) {
      controller.clearCustomer();
    } else if (result.customer != null) {
      controller.selectCustomer(result.customer!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final customer = controller.selectedCustomer.value;
      return InkWell(
        onTap: _openPicker,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: customer != null
                ? AppColors.primarySoft
                : AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Icon(
                Icons.person_outline_rounded,
                size: 16,
                color: customer != null
                    ? AppColors.brandInk
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  customer != null
                      ? 'order_cart_customer_selected'.trParams({
                          'name': customer.name,
                        })
                      : 'order_cart_select_customer'.tr,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: customer != null
                        ? AppColors.brandInk
                        : AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _TypeToggle extends StatelessWidget {
  const _TypeToggle({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: EdgeInsets.zero,
          backgroundColor: selected ? AppColors.primarySoft : null,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
          foregroundColor: selected
              ? AppColors.brandInk
              : AppColors.textSecondary,
        ),
        child: Text(label, style: const TextStyle(fontSize: 13)),
      ),
    );
  }
}

class _CartLineTile extends GetView<CartController> {
  const _CartLineTile({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final line = controller.lines[index];

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      line.menuItem.displayName,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (line.selectedOptions.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          line.optionsSummary,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (line.note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Icon(
                              Icons.edit_note_rounded,
                              size: 13,
                              color: AppColors.warningInk,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                line.note!,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.warningInk,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => controller.removeAt(index),
                icon: const Icon(Icons.close_rounded, size: 16),
                visualDensity: VisualDensity.compact,
                color: AppColors.textSecondary,
                tooltip: 'order_remove_item'.tr,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // สินค้าชั่งน้ำหนักไม่มีปุ่ม +/- (บรรทัดละ 1 ถุง) แตะน้ำหนักเพื่อชั่งใหม่แทน
              // Expanded + ellipsis: ชิปน้ำหนักยาวกว่าปุ่ม +/- มาก ("1.012 kg × ฿1,200.00/kg")
              // ในตะกร้าแคบ ๆ หรือตอนผู้ใช้ขยายตัวอักษรของระบบ Row เดิมล้นขวาจนยอดเงินหลุดจอ
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: line.isWeighed
                      ? ActionChip(
                          avatar: const Icon(Icons.scale_rounded, size: 16),
                          label: Text(
                            '${Formatters.weight(line.weightGrams!)} × '
                            '${Formatters.bahtPerKg(line.unitPrice)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          tooltip: 'order_weigh_again'.tr,
                          onPressed: () async {
                            final grams = await WeightEntryDialog.show(
                              line.menuItem,
                              options: line.selectedOptions,
                              initialGrams: line.weightGrams,
                            );
                            if (grams != null) {
                              controller.updateWeight(index, grams);
                            }
                          },
                        )
                      : QuantityStepper(
                          value: line.quantity,
                          size: 30,
                          min: 1,
                          onChanged: (value) =>
                              controller.updateQuantity(index, value),
                        ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                Formatters.baht(line.lineTotal),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CartFooter extends GetView<CartController> {
  const _CartFooter();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final preview = controller.preview;
      final settings = controller.settings.value;

      return Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          children: [
            _SummaryRow(
              label: 'order_subtotal_label'.tr,
              value: preview.subtotal,
            ),
            _SummaryRow(
              label: 'order_service_charge_percent_label'.trParams({
                'percent': settings.serviceChargePercent.toStringAsFixed(0),
              }),
              value: preview.serviceCharge,
            ),
            _SummaryRow(
              label: 'order_vat_percent_label'.trParams({
                'percent': settings.vatPercent.toStringAsFixed(0),
              }),
              value: preview.vat,
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Divider(height: 1),
            ),
            Row(
              children: [
                Text(
                  'order_total_label'.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                Text(
                  Formatters.baht(preview.total),
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.brandInk,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.isEmpty || controller.isSubmitting.value
                    ? null
                    : () => controller.submit(),
                icon: controller.isSubmitting.value
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.surface,
                        ),
                      )
                    : const Icon(Icons.soup_kitchen_rounded, size: 18),
                label: Text(
                  controller.isAddingToExistingOrder
                      ? 'order_confirm_add_items_button'.trParams({
                          'count': '${controller.totalQuantity}',
                        })
                      : 'order_confirm_send_kitchen_button'.trParams({
                          'count': '${controller.totalQuantity}',
                        }),
                ),
              ),
            ),
            if (!controller.isAddingToExistingOrder) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: controller.isEmpty || controller.isSubmitting.value
                      ? null
                      : () => controller.submit(sendToKitchenNow: false),
                  child: Text('order_save_draft_button'.tr),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const Spacer(),
          Text(Formatters.money(value), style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
