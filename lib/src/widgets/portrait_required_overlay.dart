import 'dart:async';

import 'package:appscrip_live_stream_component/appscrip_live_stream_component.dart';
import 'package:flutter/material.dart';

/// Full-screen prompt asking the user to hold the phone upright.
///
/// Purely visual: it ignores pointer events, so stream controls drawn above
/// it (end stream, chat) and below it stay usable. Hosts can replace it with
/// [IsmLiveStreamScreenConfigure.portraitRequiredBuilder].
class IsmLivePortraitRequiredOverlay extends StatelessWidget {
  const IsmLivePortraitRequiredOverlay({
    super.key,
    required this.videoPaused,
  });

  /// `true` on the live screen, where the camera is paused while sideways.
  final bool videoPaused;

  @override
  Widget build(BuildContext context) {
    final custom = IsmLiveDelegate.streamScreenConfigure.portraitRequiredBuilder
        ?.call(context, videoPaused);
    return IgnorePointer(
      child: custom ??
          ColoredBox(
            color: Colors.black.withValues(alpha: 0.75),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.screen_rotation_rounded,
                      color: Colors.white,
                      size: 56,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      IsmLiveStrings.rotateToPortrait,
                      style: IsmLiveStyles.whiteBold16,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      videoPaused
                          ? IsmLiveStrings.portraitOnlyVideoPaused
                          : IsmLiveStrings.portraitOnlyHint,
                      style: IsmLiveStyles.white12,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}

/// Shows [IsmLivePortraitRequiredOverlay] whenever the phone is physically in
/// landscape. Used on screens without a publishing guard (Go Live preview).
class IsmLiveLandscapePrompt extends StatefulWidget {
  const IsmLiveLandscapePrompt({super.key});

  @override
  State<IsmLiveLandscapePrompt> createState() => _IsmLiveLandscapePromptState();
}

class _IsmLiveLandscapePromptState extends State<IsmLiveLandscapePrompt> {
  StreamSubscription<IsmLiveDeviceOrientation>? _subscription;
  bool _isLandscape = false;

  @override
  void initState() {
    super.initState();
    _isLandscape = IsmLiveDeviceOrientationService.current.isLandscape;
    _subscription = IsmLiveDeviceOrientationService.stream.listen((o) {
      final isLandscape = o.isLandscape;
      if (isLandscape != _isLandscape && mounted) {
        setState(() => _isLandscape = isLandscape);
      }
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _isLandscape
      ? const IsmLivePortraitRequiredOverlay(videoPaused: false)
      : const SizedBox.shrink();
}
