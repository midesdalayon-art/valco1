import 'package:flutter/material.dart';

class GoogleContinueButton extends StatelessWidget {
  const GoogleContinueButton({super.key, this.onPressed, this.isBusy = false});

  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 34,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF1F1F1F),
          backgroundColor: Colors.white,
          disabledForegroundColor: const Color(0xFF7A7A7A),
          disabledBackgroundColor: Colors.white,
          side: const BorderSide(color: Color(0x1A000000)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: EdgeInsets.zero,
          minimumSize: const Size.fromHeight(34),
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isBusy)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Color(0xFF1F1F1F),
                      ),
                    ),
                  )
                else
                  const Icon(Icons.g_mobiledata_rounded, size: 20),
                SizedBox(width: 8),
                Text(
                  isBusy ? 'SIGNING IN...' : 'Continue with Google',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
