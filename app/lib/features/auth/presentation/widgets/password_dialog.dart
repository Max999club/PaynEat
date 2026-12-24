// Copyright 2026 Suruch Chakrapeesirisuk
// SPDX-License-Identifier: Apache-2.0

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/widgets/app_dialogs.dart';
import '../controllers/auth_controller.dart';

/// บันทึกรหัสผ่านใหม่ — คืน null เมื่อสำเร็จ หรือข้อความผิดพลาดที่จะแสดงในกล่อง
typedef PasswordSubmit =
    Future<String?> Function(String currentPassword, String newPassword);

/// กล่องตั้งรหัสผ่าน ใช้ร่วมกันทั้งเปลี่ยนรหัสของตัวเอง ([changeOwn]) และตั้งรหัสใหม่ให้
/// พนักงานคนอื่น — กล่องปิดเมื่อบันทึกสำเร็จเท่านั้น ผิดพลาดแล้วสิ่งที่พิมพ์ไว้ยังอยู่
class PasswordDialog extends StatefulWidget {
  const PasswordDialog({
    required this.title,
    required this.username,
    required this.onSubmit,
    this.askCurrentPassword = false,
    super.key,
  });

  final String title;
  final String username;
  final bool askCurrentPassword;
  final PasswordSubmit onSubmit;

  /// เปลี่ยนรหัสผ่านของบัญชีที่ล็อกอินอยู่ (หน้าบัญชี และแถวของตัวเองในหน้าพนักงาน)
  static Future<void> changeOwn() async {
    final auth = Get.find<AuthController>();
    final changed = await Get.dialog<bool>(
      PasswordDialog(
        title: 'auth_change_password'.tr,
        username: auth.currentUser?.username ?? '',
        askCurrentPassword: true,
        onSubmit: auth.changePassword,
      ),
    );
    if (changed ?? false) {
      AppDialogs.success('auth_change_password_success'.tr);
    }
  }

  @override
  State<PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<PasswordDialog> {
  static const _minLength = 6;
  static const _maxLength = 72;

  /// อังกฤษ ตัวเลข และสัญลักษณ์บนแป้นอังกฤษ ไม่รวมช่องว่าง — ช่องรหัสผ่านมองไม่เห็นตัวอักษร
  /// ถ้าแป้นพิมพ์ค้างภาษาไทยอยู่ รหัสที่บันทึกจะไม่ใช่รหัสที่ตั้งใจและล็อกอินไม่ได้อีก
  static final _allowed = RegExp(r'^[\x21-\x7E]+$');

  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  bool _obscure = true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validateNew(String? value) {
    final password = value ?? '';
    if (password.isNotEmpty && !_allowed.hasMatch(password)) {
      return 'auth_new_password_charset'.tr;
    }
    if (password.length < _minLength) return 'auth_new_password_min_length'.tr;
    if (password.length > _maxLength) return 'auth_new_password_max_length'.tr;
    return null;
  }

  Future<void> _submit() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSubmit(_current.text, _next.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  Widget _field({
    required String name,
    required String label,
    required TextEditingController controller,
    required String? Function(String?) validator,
    String? helper,
    bool autofocus = false,
    bool last = false,
  }) => TextFormField(
    key: ValueKey('password-$name'),
    controller: controller,
    autofocus: autofocus,
    obscureText: _obscure,
    enableSuggestions: false,
    autocorrect: false,
    textInputAction: last ? TextInputAction.done : TextInputAction.next,
    onFieldSubmitted: last ? (_) => _submit() : null,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      helperText: helper,
      helperMaxLines: 2,
      errorMaxLines: 3,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: SizedBox(
        width: 360,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('@${widget.username}'),
              const SizedBox(height: 12),
              if (widget.askCurrentPassword) ...[
                _field(
                  name: 'current',
                  label: 'auth_current_password_label'.tr,
                  controller: _current,
                  autofocus: true,
                  validator: (value) => (value == null || value.isEmpty)
                      ? 'auth_password_required'.tr
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              _field(
                name: 'new',
                label: 'auth_new_password_label'.tr,
                helper: 'auth_new_password_helper'.tr,
                controller: _next,
                autofocus: !widget.askCurrentPassword,
                validator: _validateNew,
              ),
              const SizedBox(height: 12),
              _field(
                name: 'confirm',
                label: 'auth_confirm_password_label'.tr,
                controller: _confirm,
                last: true,
                validator: (value) => value != _next.text
                    ? 'auth_confirm_password_mismatch'.tr
                    : null,
              ),
              CheckboxListTile(
                value: !_obscure,
                onChanged: (show) =>
                    setState(() => _obscure = !(show ?? false)),
                title: Text('auth_show_password'.tr),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text('common_cancel'.tr),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text('auth_save_password'.tr),
        ),
      ],
    );
  }
}
