import "package:dth_v4/core/core.dart";
import "package:dth_v4/widgets/widgets.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_svg/svg.dart";
import "package:flutter_utils/flutter_utils.dart";

/// Gradient pill under the subscription header: "Get voting credits instead?".
class VotingCreditsPrompt extends StatelessWidget {
  const VotingCreditsPrompt({super.key, required this.onTap});

  final VoidCallback onTap;

  static const double _width = 307;
  static const double _height = 52;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: "Get voting credits instead",
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          width: _width,
          height: _height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage(ImageAssets.votingCreditPromptBg),
              fit: BoxFit.fill,
            ),
          ),
          child: Row(
            children: [
              SvgPicture.asset(
                SvgAssets.subscriptionCoin,
                width: 24,
                height: 24,
              ),
              Gap.w12,
              Expanded(
                child: AppText.semiBold(
                  "Get voting credits instead?",
                  fontSize: 16,
                  color: AppColors.white,
                  maxLines: 1,
                ),
              ),
              Gap.w8,
              SvgPicture.asset(
                SvgAssets.subscriptionArrowCircle,
                width: 28,
                height: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
