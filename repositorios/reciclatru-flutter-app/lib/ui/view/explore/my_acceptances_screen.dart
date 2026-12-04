/// Pantalla del reciclador que muestra sus pedidos aceptados e historial.
import 'package:flutter/material.dart';
import '../../designsystem/organisms/rt_accepted_order_card.dart';
import '../../designsystem/molecules/rt_refresh_indicator.dart';
import '../../designsystem/molecules/rt_snackbar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../model/explore/my_acceptance.dart';
import '../../../viewmodel/explore/my_acceptances_ui_state.dart';
import '../../../viewmodel/explore/my_acceptances_view_model.dart';
import '../../designsystem/atoms/rt_spinner.dart';
import '../../designsystem/molecules/rt_empty_state.dart';
import '../../designsystem/molecules/rt_error_state.dart';
import '../../designsystem/molecules/rt_tabs.dart';
import '../../designsystem/organisms/rt_bottom_nav.dart';
import '../../designsystem/organisms/rt_top_app_bar.dart';
import '../../designsystem/theme/rt_spacing.dart';
import '../orders/order_format.dart';

class MyAcceptancesScreen extends ConsumerStatefulWidget {
  const MyAcceptancesScreen({super.key});

  @override
  ConsumerState<MyAcceptancesScreen> createState() => _MyAcceptancesScreenState();
}

class _MyAcceptancesScreenState extends ConsumerState<MyAcceptancesScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.read(myAcceptancesProvider.notifier).onResume();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myAcceptancesProvider);
    final current = state.tab(state.selectedTab);
    final viewModel = ref.read(myAcceptancesProvider.notifier);

    ref.listen(myAcceptancesProvider.select((value) => value.message), (previous, message) {
      if (message == null || message == previous) return;
      showRtSnackbar(context, message: message);
      viewModel.onMessageShown();
    });

    return Scaffold(
      appBar: const PreferredSize(
        preferredSize: Size.fromHeight(RtSize.appbarHeight + RtStroke.divider),
        child: SafeArea(bottom: false, child: RtTopAppBar(title: 'Pedidos aceptados')),
      ),
      bottomNavigationBar: RtBottomNav(
        items: const [
          RtBottomNavItem(icon: Icons.travel_explore_rounded, label: 'Disponibles', route: 'available'),
          RtBottomNavItem(icon: Icons.assignment_turned_in_rounded, label: 'Aceptados', route: 'accepted'),
          RtBottomNavItem(icon: Icons.person_rounded, label: 'Perfil', route: 'profile'),
        ],
        selected: 'accepted',
        onSelect: (route) {
          if (route == 'available') context.go('/home');
          if (route == 'profile') context.push('/profile');
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            RtTabs(
              tabs: [
                RtTab(label: 'Activos', count: state.active.loaded ? state.active.acceptances.length : null),
                const RtTab(label: 'Historial'),
              ],
              selectedIndex: state.selectedTab == AcceptancesTab.active ? 0 : 1,
              onSelect: (index) => viewModel.onTabSelected(index == 0 ? AcceptancesTab.active : AcceptancesTab.history),
            ),
            Expanded(child: _content(context, state, current, viewModel)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, MyAcceptancesUiState state, AcceptancesTabState current, MyAcceptancesViewModel viewModel) {
    if (current.loading && !current.loaded) return const Center(child: RtSpinner(size: RtSpinnerSize.large));
    if (current.error != null && !current.loaded) {
      return Center(child: RtErrorState(title: 'No pudimos cargar tus pedidos aceptados', message: current.error!, onRetry: viewModel.onRetry));
    }
    if (current.acceptances.isEmpty) {
      return RtRefreshIndicator(
        onRefresh: viewModel.onRefresh,
        child: ListView(
          children: [
            const SizedBox(height: 120),
            if (state.selectedTab == AcceptancesTab.active)
              RtEmptyState(
                icon: Icons.assignment_turned_in_rounded,
                title: 'Aún no aceptaste pedidos',
                message: 'Revisa los pedidos disponibles de tu zona y acepta los que puedas recoger.',
                actionLabel: 'Ver pedidos disponibles',
                actionIcon: Icons.travel_explore_rounded,
                onAction: () => context.go('/home'),
              )
            else
              const RtEmptyState(
                icon: Icons.history_rounded,
                title: 'Tu historial está vacío',
                message: 'Aquí verás los pedidos recolectados, cancelados o en los que no te eligieron.',
              ),
          ],
        ),
      );
    }
    return RtRefreshIndicator(
      onRefresh: viewModel.onRefresh,
      child: ListView.builder(
        padding: const EdgeInsets.all(RtSpacing.s4),
        itemCount: current.acceptances.length + (current.nextCursor != null ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == current.acceptances.length) {
            if (!current.loadingMore) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) viewModel.onLoadMore();
              });
            }
            return const Padding(padding: EdgeInsets.all(RtSpacing.s3), child: Center(child: RtSpinner()));
          }
          final acceptance = current.acceptances[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: RtSpacing.s3),
            child: RtAcceptedOrderCard(acceptance: acceptance,
                weight: formatWeightKg(acceptance.totalWeightKg),
                date: acceptance.acceptedAt == null ? 'Fecha no disponible' : 'Aceptado ${formatAcceptedDate(acceptance.acceptedAt)}', onTap: () async {
              await context.push('/explore/${acceptance.orderId}');
              if (mounted) await viewModel.onRefresh();
            }),
          );
        },
      ),
    );
  }
}

