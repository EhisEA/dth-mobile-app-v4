import "dart:async";

import "package:dth_v4/core/core.dart";
import "package:dth_v4/data/data.dart";
import "package:dth_v4/features/bottomNavBar/bottom_nav_bar.dart";
import "package:dth_v4/features/subscription/components/subscription_widget.dart";
import "package:dth_v4/features/subscription/components/voting_credits_prompt.dart";
import "package:dth_v4/features/subscription/view_model/subscription_checkout_view_model.dart";
import "package:dth_v4/features/voting/bottomsheet/show_top_up_voting_credits_sheet.dart";
import "package:dth_v4/widgets/widgets.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:flutter_svg/svg.dart";
import "package:flutter_utils/flutter_utils.dart";

class SubscriptionView extends ConsumerWidget {
  const SubscriptionView({super.key});

  static const String path = NavigatorRoutes.subscription;

  /// Page background below the header artwork (matches the image's bottom).
  static const Color _pageBg = Color(0xFF0C0C0C);

  /// Plans panel fill below its artwork (matches the image's bottom).
  static const Color _panelBg = Color(0xFF0F0F0F);
  static const double _panelRadius = 36;

  /// Space between the bottom of the status bar and the header artwork.
  static const double _headerTopGap = 101;

  void _close(BuildContext context) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    // Shown as a bottom-nav tab: "close" returns to Home.
    BottomNavBar.bottomNavBarKey.currentState?.changeTab(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkoutBusy = ref
        .watch(subscriptionCheckoutViewModelProvider)
        .isBaseBusy;
    final padding = MediaQuery.paddingOf(context);
    final plansState = ref.watch(subscriptionPlansStateProvider);
    final appModules = ref.watch(appModulesStateProvider).appModules;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Status bar only: SystemUiOverlayStyle.light would also restyle the
      // Android navigation bar while this tab is open.
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Loader.page(
        isLoading: checkoutBusy,
        child: Scaffold(
          backgroundColor: _pageBg,
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Image.asset(
                  ImageAssets.subscriptionHeaderBg,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                ),
              ),
              RefreshIndicator.adaptive(
                onRefresh: plansState.fetchPlans,
                edgeOffset: padding.top,
                child: CustomScrollView(
                  // Always scrollable so pull-to-refresh works when the plans
                  // fit on screen.
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        children: [
                          SizedBox(height: padding.top + _headerTopGap),
                          // Artwork is 393×134; fix the ratio so the sliver has
                          // a height before the SVG finishes loading.
                          AspectRatio(
                            aspectRatio: 393 / 134,
                            child: SvgPicture.asset(
                              SvgAssets.subscriptionHeader,
                              fit: BoxFit.fitWidth,
                            ),
                          ),
                          Gap.h16,
                          // Same gate as the profile's voting credits chip: no
                          // top-up offer when the voting module is off.
                          ValueListenableBuilder<AppModulesModel?>(
                            valueListenable: appModules,
                            builder: (context, modules, _) {
                              if (modules?.voting != true) return Gap.h8;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 24),
                                child: VotingCreditsPrompt(
                                  onTap: () => unawaited(
                                    showTopUpVotingCreditsSheet(context),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: EdgeInsets.only(
                          top: 16,
                          // Clears the nav bar drawn over this tab. On iOS the
                          // bar may already cover the inset; extra space there
                          // is harmless, too little hides content.
                          bottom: kBottomNavBarHeight + padding.bottom + 16,
                        ),
                        decoration: const BoxDecoration(
                          color: _panelBg,
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(_panelRadius),
                          ),
                          image: DecorationImage(
                            image: AssetImage(
                              ImageAssets.subscriptionPlansContainer,
                            ),
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                          ),
                        ),
                        child: const _PlansContent(),
                      ),
                    ),
                    // Carries the panel down to the bottom edge when the plans
                    // are shorter than the screen.
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 16),
                        child: ColoredBox(color: _panelBg),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: padding.top + 13,
                right: 21,
                child: _CloseButton(onTap: () => _close(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlansContent extends ConsumerWidget {
  const _PlansContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptionState = ref.watch(subscriptionPlansStateProvider);

    return AnimatedBuilder(
      animation: Listenable.merge([
        subscriptionState.plans,
        subscriptionState.fetchFailed,
      ]),
      builder: (context, _) {
        final failed = subscriptionState.fetchFailed.value;
        final plans = subscriptionState.plans.value;

        if (failed && plans == null) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText.semiBold(
                  "Could not load subscription plans.",
                  fontSize: 14,
                  color: AppColors.white,
                  textAlign: TextAlign.center,
                ),
                Gap.h16,
                AppButton.primary(
                  press: () => unawaited(subscriptionState.fetchPlans()),
                  text: "Retry",
                  height: 48,
                ),
              ],
            ),
          );
        }
        if (plans == null) {
          return const Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(child: CircularProgressIndicator.adaptive()),
          );
        }
        if (plans.isEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 0),
            child: AppText.regular(
              "No subscription plans are available right now.",
              fontSize: 14,
              color: AppColors.white,
              textAlign: TextAlign.center,
            ),
          );
        }
        return SubscriptionWidget(plans: plans);
      },
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Close",
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close_rounded, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}
