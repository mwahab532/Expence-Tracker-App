import 'package:flutter/material.dart';
import 'package:flutter_expence_tracker/providers/Network_conectivity_provider.dart';
import 'package:provider/provider.dart';

/// Wraps any screen and shows a thin banner at the top when offline, plus
/// a one-time snackbar at the moment connection is lost or restored.
/// Writes still queue locally via Firestore's offline persistence and
/// sync automatically once back online — this widget just makes that
/// state visible instead of silent.
class OfflineBanner extends StatefulWidget {
  final Widget child;
  const OfflineBanner({super.key, required this.child});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool? _previousStatus;

  void _handleStatusChange(bool isOnline) {
    // Only fire on an actual transition, not on every rebuild — and skip
    // the very first read (app startup), so there's no spurious "back
    // online" snackbar the instant the app opens.
    if (_previousStatus == null) {
      _previousStatus = isOnline;
      return;
    }
    if (_previousStatus == isOnline) return;
    _previousStatus = isOnline;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          showCloseIcon: true,
          closeIconColor: Colors.white,
          content: Row(
            children: [
              Icon(
                isOnline ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isOnline
                      ? 'Back online — syncing changes'
                      : 'No internet connection',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: isOnline
              ? const Color(0xFF15803D)
              : const Color(0xFFB91C1C),
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = context.watch<ConnectivityProvider>().isOnline;
    _handleStatusChange(isOnline);

    final topInset = MediaQuery.of(context).padding.top;

    return Column(
      children: [
        // Thin persistent strip while offline, so the state is visible even
        // after the snackbar is dismissed.
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: isOnline
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  color: const Color(0xFFB91C1C),
                  padding: EdgeInsets.only(
                    top: topInset + 6,
                    bottom: 6,
                    left: 16,
                    right: 16,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cloud_off_rounded, size: 16, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Offline — changes will sync when you reconnect',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        // Same widget structure online and offline so the app subtree keeps
        // its state when connectivity flips.
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: !isOnline,
            child: widget.child,
          ),
        ),
      ],
    );
  }
}
