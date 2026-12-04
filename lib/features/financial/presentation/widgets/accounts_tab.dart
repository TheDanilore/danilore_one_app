import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:danilore_one_app/core/constants/app_permissions.dart';
import 'package:danilore_one_app/core/services/app_feedback_service.dart';
import 'package:danilore_one_app/core/theme/app_colors.dart';
import 'package:danilore_one_app/core/widgets/app_empty_state.dart';
import 'package:danilore_one_app/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:danilore_one_app/features/financial/domain/entities/financial_account_entity.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_cubit.dart';
import 'package:danilore_one_app/features/financial/presentation/bloc/financial_accounts/financial_accounts_state.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/account_form_sheet.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/account_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/accounts_global_balance_card.dart';
import 'package:danilore_one_app/features/financial/presentation/widgets/accounts/accounts_skeleton.dart';

class AccountsTab extends StatefulWidget {
  final bool showFab;
  final String? selectedAccountId;
  final ValueChanged<FinancialAccountEntity>? onSelectAccount;
  final VoidCallback? onSelectAll;

  const AccountsTab({
    super.key,
    this.showFab = true,
    this.selectedAccountId,
    this.onSelectAccount,
    this.onSelectAll,
  });

  @override
  State<AccountsTab> createState() => _AccountsTabState();
}

class _AccountsTabState extends State<AccountsTab> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _isFabExtended = ValueNotifier<bool>(true);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset > 10 && _isFabExtended.value) {
      _isFabExtended.value = false;
    } else if (_scrollController.offset <= 10 && !_isFabExtended.value) {
      _isFabExtended.value = true;
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _isFabExtended.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openEdit(FinancialAccountEntity account) async {
    final updated = await AccountFormSheet.show(context, account: account);
    if (updated == true && mounted) {
      await context.read<FinancialAccountsCubit>().fetchAccounts(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canManageAccounts = context.select<AuthCubit, bool>((cubit) {
      final user = cubit.state.currentUser;
      return user?.isAdmin == true ||
          (user?.hasPermission(AppPermissions.financialAccountsManage) ??
              false);
    });

    return BlocBuilder<FinancialAccountsCubit, FinancialAccountsState>(
      builder: (context, state) {
        final accounts = switch (state) {
          FinancialAccountsLoaded(:final accounts) => accounts,
          FinancialAccountSaving(:final previousAccounts) => previousAccounts,
          FinancialAccountSaved(:final accounts) => accounts,
          FinancialAccountSaveError(:final previousAccounts) =>
            previousAccounts,
          _ => <FinancialAccountEntity>[],
        };
        final isLoading = state is FinancialAccountsLoading;
        final isRefreshing =
            state is FinancialAccountsLoaded && state.isRefreshing;

        if (state is FinancialAccountsError && accounts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_rounded,
                    color: AppColors.danger,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.txtPrimary(context),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed:
                        () => context
                            .read<FinancialAccountsCubit>()
                            .fetchAccounts(force: true),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.teal,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          );
        }

        final activeAccounts = accounts.where((a) => a.isActive).toList();
        final inactiveAccounts = accounts.where((a) => !a.isActive).toList();

        return Stack(
          children: [
            Column(
              children: [
                if (isRefreshing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.teal,
                    backgroundColor: Colors.transparent,
                  ),
                Expanded(
                  child:
                      isLoading && accounts.isEmpty
                          ? const AccountsSkeleton()
                          : accounts.isEmpty
                          ? RefreshIndicator(
                            onRefresh:
                                () => context
                                    .read<FinancialAccountsCubit>()
                                    .fetchAccounts(force: true),
                            child: ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              children: const [
                                SizedBox(height: 80),
                                AppEmptyState(
                                  icon: Icons.account_balance_wallet_rounded,
                                  title: 'Sin Cuentas',
                                  message:
                                      'No hay cuentas financieras registradas.',
                                ),
                              ],
                            ),
                          )
                          : RefreshIndicator(
                            onRefresh:
                                () => context
                                    .read<FinancialAccountsCubit>()
                                    .fetchAccounts(force: true),
                            child: CustomScrollView(
                              controller: _scrollController,
                              physics: const AlwaysScrollableScrollPhysics(),
                              slivers: [
                                SliverPadding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    80,
                                  ),
                                  sliver: SliverMainAxisGroup(
                                    slivers: [
                                      SliverToBoxAdapter(
                                        child: AccountsGlobalBalanceCard(
                                          activeAccounts: activeAccounts,
                                          isSelected:
                                              widget.selectedAccountId == null,
                                          onTap: widget.onSelectAll,
                                        ),
                                      ),
                                      if (activeAccounts.isNotEmpty) ...[
                                        SliverToBoxAdapter(
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              top: 12,
                                              bottom: 10,
                                              left: 4,
                                            ),
                                            child: Row(
                                              children: [
                                                Text(
                                                  'CUENTAS ACTIVAS',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.txtMuted(
                                                      context,
                                                    ),
                                                    letterSpacing: 1.1,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.chipBg(
                                                      context,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          99,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    '${activeAccounts.length}',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.txtSecondary(
                                                            context,
                                                          ),
                                                      fontFeatures:
                                                          AppColors
                                                              .tabularFigures,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        SliverList.builder(
                                          itemCount: activeAccounts.length,
                                          itemBuilder: (context, index) {
                                            final acc = activeAccounts[index];
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 10,
                                              ),
                                              child: AccountCard(
                                                key: ValueKey(acc.id),
                                                account: acc,
                                                isSelected:
                                                    widget.selectedAccountId ==
                                                    acc.id,
                                                canManage: canManageAccounts,
                                                onTap: () {
                                                  if (widget.onSelectAccount !=
                                                      null) {
                                                    widget.onSelectAccount!(
                                                      acc,
                                                    );
                                                  } else if (canManageAccounts) {
                                                    _openEdit(acc);
                                                  }
                                                },
                                                onEdit: () => _openEdit(acc),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                      if (inactiveAccounts.isNotEmpty) ...[
                                        SliverToBoxAdapter(
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              top: 16,
                                              bottom: 10,
                                              left: 4,
                                            ),
                                            child: Row(
                                              children: [
                                                Text(
                                                  'CUENTAS INACTIVAS',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.txtMuted(
                                                      context,
                                                    ),
                                                    letterSpacing: 1.1,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.chipBg(
                                                      context,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          99,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    '${inactiveAccounts.length}',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          AppColors.txtSecondary(
                                                            context,
                                                          ),
                                                      fontFeatures:
                                                          AppColors
                                                              .tabularFigures,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        SliverList.builder(
                                          itemCount: inactiveAccounts.length,
                                          itemBuilder: (context, index) {
                                            final acc = inactiveAccounts[index];
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 10,
                                              ),
                                              child: AccountCard(
                                                key: ValueKey(acc.id),
                                                account: acc,
                                                isSelected:
                                                    widget.selectedAccountId ==
                                                    acc.id,
                                                canManage: canManageAccounts,
                                                onTap: () {
                                                  if (widget.onSelectAccount !=
                                                      null) {
                                                    widget.onSelectAccount!(
                                                      acc,
                                                    );
                                                  } else if (canManageAccounts) {
                                                    _openEdit(acc);
                                                  }
                                                },
                                                onEdit: () => _openEdit(acc),
                                              ),
                                            );
                                          },
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                ),
              ],
            ),
            if (widget.showFab && canManageAccounts)
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton.extended(
                  heroTag: 'fab_accounts',
                  onPressed:
                      isLoading
                          ? null
                          : () {
                            AppFeedbackService.mediumImpact();
                            AccountFormSheet.show(context);
                          },
                  backgroundColor: AppColors.primary,
                  icon: const Icon(Icons.add_rounded, color: Colors.white),
                  label: ValueListenableBuilder<bool>(
                    valueListenable: _isFabExtended,
                    builder: (context, isExtended, _) {
                      return AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        child:
                            isExtended
                                ? const Text(
                                  'Nueva Cuenta',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                                : const SizedBox.shrink(),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
