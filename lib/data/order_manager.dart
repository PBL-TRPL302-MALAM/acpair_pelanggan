import 'package:flutter/material.dart';
import '../models/home_content_models.dart';

class OrderManager {
  static final ValueNotifier<bool> hasActiveOrder = ValueNotifier<bool>(false);
  static final ValueNotifier<ActiveOrderModel?> activeOrder =
      ValueNotifier<ActiveOrderModel?>(null);

  static void startSearchingOrder({ActiveOrderModel? customOrder}) {
    if (customOrder == null) return;
    activeOrder.value = customOrder;
    hasActiveOrder.value = true;
  }

  static void cancelOrder() {
    activeOrder.value = null;
    hasActiveOrder.value = false;
  }
}
