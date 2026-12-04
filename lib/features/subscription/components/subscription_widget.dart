import "dart:async";

import "package:dth_v4/data/models/subscription_model.dart";
import "package:dth_v4/features/subscription/components/subscription_plan_card.dart";
import "package:dth_v4/features/subscription/view_model/subscription_checkout_view_model.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// Horizontal, snapping carousel of plan cards. The next card peeks in from
/// the right edge so users can tell there are more plans.
class SubscriptionWidget extends ConsumerWidget {
  const SubscriptionWidget({super.key, required this.plans});

  final List<SubscriptionModel> plans;

  static const double horizontalPadding = 16;
  static const double cardGap = 12;

  /// Width of the next card left visible on the right edge.
  static const double peek = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkoutVm = ref.watch(subscriptionCheckoutViewModelProvider);

    SubscriptionModel? activePlan;
    for (final p in plans) {
      if (p.isActiveSubscription) {
        activePlan = p;
        break;
      }
    }

    void onCTATap(SubscriptionModel plan) {
      if (activePlan != null && plan.uid == activePlan.uid) return;
      if (activePlan != null &&
          compareSubscriptionPlanTier(plan, activePlan) < 0) {
        return;
      }
      unawaited(checkoutVm.purchasePlan(plan));
      HapticFeedback.lightImpact();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final single = plans.length == 1;
        final cardWidth = single
            ? constraints.maxWidth - horizontalPadding * 2
            : constraints.maxWidth - horizontalPadding - cardGap - peek;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: single
              ? const NeverScrollableScrollPhysics()
              : _SnapToItemScrollPhysics(itemExtent: cardWidth + cardGap),
          padding: const EdgeInsets.symmetric(horizontal: horizontalPadding),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < plans.length; i++) ...[
                  if (i > 0) const SizedBox(width: cardGap),
                  SizedBox(
                    width: cardWidth,
                    child: SubscriptionPlanCard(
                      plan: plans[i],
                      activePlan: activePlan,
                      isCheckoutBusy: checkoutVm.isBaseBusy,
                      onCTATap: () => onCTATap(plans[i]),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Settles the scroll offset on a multiple of [itemExtent] (one card per fling).
class _SnapToItemScrollPhysics extends ScrollPhysics {
  const _SnapToItemScrollPhysics({required this.itemExtent, super.parent});

  final double itemExtent;

  @override
  _SnapToItemScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _SnapToItemScrollPhysics(
        itemExtent: itemExtent,
        parent: buildParent(ancestor),
      );

  double _targetPixels(ScrollMetrics position, double velocity) {
    final tol = toleranceFor(position);
    var page = position.pixels / itemExtent;
    if (velocity < -tol.velocity) {
      page -= 0.5;
    } else if (velocity > tol.velocity) {
      page += 0.5;
    }
    return (page.roundToDouble() * itemExtent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tol = toleranceFor(position);
    final target = _targetPixels(position, velocity);
    if ((target - position.pixels).abs() < tol.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tol,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
