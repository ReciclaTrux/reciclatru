/// Construye la pantalla o navegación de my orders screen conservando el flujo de usuario de Kotlin.
import 'dart:async';

import 'package:flutter/material.dart';
import '../../designsystem/atoms/rt_button.dart';
import '../../designsystem/molecules/rt_confirm_dialog.dart';
import '../../designsystem/molecules/rt_refresh_indicator.dart';
import '../../designsystem/molecules/rt_snackbar.dart';
import '../../../di/orders_module.dart';
import '../../designsystem/molecules/rt_inline_alert.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../model/orders/order.dart';
import '../../../model/orders/order_summary.dart';
import '../../../viewmodel/orders/my_orders_view_model.dart';
import '../../../viewmodel/orders/my_orders_ui_state.dart';
import '../../designsystem/organisms/rt_top_app_bar.dart';
import '../../designsystem/organisms/rt_bottom_nav.dart';
import '../../designsystem/organisms/rt_order_card.dart';
import '../../designsystem/atoms/rt_status_chip.dart';
import '../../designsystem/molecules/rt_tabs.dart';
import '../../designsystem/molecules/rt_empty_state.dart';
import '../../designsystem/molecules/rt_error_state.dart';
import '../../designsystem/atoms/rt_spinner.dart';
import '../../designsystem/theme/rt_spacing.dart';
import 'order_format.dart';

/// Pantalla inicial del vecino con diseño idéntico a Kotlin.
class MyOrdersScreen extends ConsumerStatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen> with WidgetsBindingObserver {
  late final StreamSubscription<void> _uploads;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _uploads = ref.read(publicationQueueProvider).completed.stream.listen((_) {
      if (mounted) ref.read(myOrdersProvider.notifier).onRefresh();
    });
  }

  Future<void> _reviewUpload() async {
    final queue = ref.read(publicationQueueProvider);
    final retry = await showDialog<bool>(
      context: context,
      builder: (context)  => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: RtConfirmDialog(
          title: 'Revisar publicación',
          message: 'Comprueba el pedido y sus fotos con internet. Si ya está completo, puedes quitar la copia pendiente. Reintenta solo si confirmaste que falta el último envío.',
          confirmLabel: 'Reintentar',
          onConfirm: () => Navigator.pop(context, true),
          onDismiss: () => Navigator.pop(context),
          notice: RtButton(text: 'Quitar copia local', variant: RtButtonVariant.text,
              onClick: () => Navigator.pop(context, false)),
        ),
      ),
    );
    if (retry != null && mounted) await queue.resolveReview(retry: retry);
  }

  @override
  void dispose() {
    _uploads.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(publicationQueueProvider).sync();
      ref.read(myOrdersProvider.notifier).onResume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final uiState = ref.watch(myOrdersProvider);
    final current = uiState.tab(uiState.selectedTab);
    final viewModel = ref.read(myOrdersProvider.notifier);

    ref.listen(myOrdersProvider.select((state) => state.message), (
      previous,
      message,
    ) {
      if (message == null || message == previous) return;
      showRtSnackbar(context, message: message);
      viewModel.onMessageShown();
    });

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      bottomNavigationBar: RtBottomNav(
        selected: 'orders',
        items: const [
          RtBottomNavItem(
            icon: Icons.receipt_long_rounded,
            label: 'Mis pedidos',
            route: 'orders',
          ),
          RtBottomNavItem(
            icon: Icons.add_circle_rounded,
            label: 'Publicar',
            route: 'publish',
          ),
          RtBottomNavItem(
            icon: Icons.person_rounded,
            label: 'Perfil',
            route: 'profile',
          ),
        ],
        onSelect: (route) async {
          if (route == 'publish') {
            await context.push('/orders/create');
            viewModel.onRefresh();
          }
          if (route == 'profile') context.push('/profile');
        },
      ),
      body: SafeArea(
        child: Column(
          children: [
            const RtTopAppBar(title: 'Mis pedidos'),
            ValueListenableBuilder<String?>(
              valueListenable: ref.watch(publicationQueueProvider).notice,
              builder: (_, message, __) => message == null
                  ? const SizedBox.shrink()
                  : RtInlineAlert(
                      tone: RtInlineAlertTone.info,
                      message: message,
                      actionLabel: ref.read(publicationQueueProvider).needsReview ? 'Revisar envío' : null,
                      onAction: ref.read(publicationQueueProvider).needsReview ? _reviewUpload : null,
                    ),
            ),
            RtTabs(
              tabs: [
                RtTab(
                  label: 'Activos',
                  count: uiState.active.loaded
                      ? uiState.active.orders.length
                      : null,
                ),
                RtTab(
                  label: 'Historial',
                  count: uiState.history.loaded
                      ? uiState.history.orders.length
                      : null,
                ),
              ],
              selectedIndex: uiState.selectedTab == OrdersTab.active ? 0 : 1,
              onSelect: (index) => viewModel.onTabSelected(
                index == 0 ? OrdersTab.active : OrdersTab.history,
              ),
            ),
            Expanded(
              child: current.loading && !current.loaded
                  ? const Center(child: RtSpinner(size: RtSpinnerSize.large))
                  : current.error != null && !current.loaded
                  ? Center(
                      child: RtErrorState(
                        title: 'No pudimos cargar tus pedidos',
                        message: current.error!,
                        onRetry: viewModel.onRetry,
                      ),
                    )
                  : RtRefreshIndicator(
                      onRefresh: viewModel.onRefresh,
                      child: current.orders.isEmpty
                          ? ListView(
                              children: [
                                const SizedBox(height: 120),
                                if (uiState.selectedTab == OrdersTab.active)
                                  RtEmptyState(
                                    icon: Icons.recycling_rounded,
                                    title: 'Aún no publicaste pedidos',
                                    message: 'Publica el material que tienes y un reciclador de tu zona lo recogerá.',
                                    actionLabel: 'Publicar pedido',
                                    actionIcon: Icons.add_rounded,
                                    onAction: () async {
                                      await context.push('/orders/create');
                                      viewModel.onRefresh();
                                    },
                                  )
                                else
                                  const RtEmptyState(
                                    icon: Icons.history_rounded,
                                    title: 'Tu historial está vacío',
                                    message: 'Aquí verás tus pedidos recolectados y cancelados.',
                                  ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(RtSpacing.s4),
                              itemCount:
                                  current.orders.length +
                                  (current.loadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= current.orders.length) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(RtSpacing.s4),
                                      child: RtSpinner(),
                                    ),
                                  );
                                }
                                final order = current.orders[index];
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: RtSpacing.s3,
                                  ),
                                  child: RtOrderCard(
                                    title: formatOrderDate(order.createdAt),
                                    status: _mapStatus(order.status),
                                    items: formatItemCount(order.itemCount),
                                    weight: formatWeightKg(order.totalWeightKg),
                                    onClick: () async {
                                      await context.push('/orders/${order.id}');
                                      viewModel.onRefresh();
                                    },
                                    footer: _mapFooter(order),
                                    thumbnail: order.thumbnailUrl,
                                  ),
                                );
                              },
                            ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  RtOrderStatus _mapStatus(OrderStatus status) => switch (status) {
    OrderStatus.pending => RtOrderStatus.pending,
    OrderStatus.confirmed => RtOrderStatus.confirmed,
    OrderStatus.collected => RtOrderStatus.collected,
    OrderStatus.cancelled => RtOrderStatus.cancelled,
  };

  RtOrderCardFooter? _mapFooter(OrderSummary order) {
    if (order.status == OrderStatus.pending) {
      final count = order.acceptanceCount;
      if (count == null || count == 0)
        return const RtOrderCardFooter(
          icon: Icons.group_rounded,
          text: 'Sin aceptaciones aún',
        );
      if (count == 1)
        return const RtOrderCardFooter(
          icon: Icons.group_rounded,
          text: '1 aceptación',
        );
      return RtOrderCardFooter(
        icon: Icons.group_rounded,
        text: '$count aceptaciones',
      );
    }
    if (order.status == OrderStatus.confirmed &&
        order.chosenRecyclerName != null) {
      return RtOrderCardFooter(
        icon: Icons.person_rounded,
        text: order.chosenRecyclerName!,
      );
    }
    return null;
  }
}
