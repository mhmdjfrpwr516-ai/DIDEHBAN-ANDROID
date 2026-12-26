import 'package:flutter/material.dart';

/// کنترل دسترسی نقش‌ها؛ در صورت نداشتن مجوز پیام می‌دهد
bool allow(BuildContext context, bool permitted) {
  if (!permitted) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('نقش کاربری شما اجازه این کار را ندارد.')));
  }
  return permitted;
}
