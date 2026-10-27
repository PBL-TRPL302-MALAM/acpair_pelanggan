import 'package:flutter/material.dart';
import 'mock_home_data.dart';

class OrderManager {
  static final ValueNotifier<bool> hasActiveOrder = ValueNotifier<bool>(false);
  static final ValueNotifier<ActiveOrderModel?> activeOrder =
      ValueNotifier<ActiveOrderModel?>(null);

  static void startSearchingOrder({ActiveOrderModel? customOrder}) {
    activeOrder.value = customOrder ?? MockHomeRepository.sampleActiveOrder;
    hasActiveOrder.value = true;
  }

  static void cancelOrder() {
    activeOrder.value = null;
    hasActiveOrder.value = false;
  }
}
