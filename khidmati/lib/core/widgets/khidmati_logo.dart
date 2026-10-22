import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class KhidmatiLogo extends StatelessWidget {
  final double size;

  const KhidmatiLogo({
    super.key,
    this.size = 82,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppTheme.green,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/app_icon.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.work_outline_rounded,
            color: Colors.white,
            size: size * 0.55,
          );
        },
      ),
    );
  }
}
