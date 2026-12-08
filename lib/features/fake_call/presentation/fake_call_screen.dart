import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nirbhaya/app/theme.dart';
import 'package:nirbhaya/shared/extensions/context_extensions.dart';
import 'package:nirbhaya/features/fake_call/providers/fake_call_provider.dart';

class FakeCallScreen extends ConsumerStatefulWidget {
  const FakeCallScreen({super.key});

  @override
  ConsumerState<FakeCallScreen> createState() => _FakeCallScreenState();
}

class _FakeCallScreenState extends ConsumerState<FakeCallScreen> {
  bool _isMuted = false;
  bool _isSpeakerOn = false;

  String _formatDuration(int seconds) {
    final minutes = (seconds / 60).floor();
    final remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  void _safePop() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fakeCallProvider);
    final notifier = ref.read(fakeCallProvider.notifier);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          notifier.endCall();
          _safePop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.darkCardElevated,
                AppColors.darkBackground,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Caller Info
                Padding(
                  padding: const EdgeInsets.only(top: 56.0, left: 24, right: 24),
                  child: Column(
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.brandCrimson.withValues(alpha: 0.2),
                          border: Border.all(
                            color: AppColors.brandRose.withValues(alpha: 0.65),
                            width: 2.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            state.callerName.isNotEmpty
                                ? state.callerName[0].toUpperCase()
                                : '?',
                            style: context.textTheme.displayMedium?.copyWith(
                              color: AppColors.brandBlush,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        state.callerName,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.headlineLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.callerRelation,
                        style: const TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        state.isInCall
                            ? _formatDuration(state.callDuration)
                            : (state.isRinging
                                ? 'Incoming voice call...'
                                : 'Ringing in ${state.delaySeconds}s...'),
                        style: context.textTheme.titleMedium?.copyWith(
                          color: state.isInCall ? AppColors.safeGreen : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                // Controls
                Padding(
                  padding: const EdgeInsets.only(bottom: 48.0),
                  child: state.isInCall
                      ? _buildInCallControls(context, notifier)
                      : _buildRingingControls(context, state, notifier),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRingingControls(
    BuildContext context,
    FakeCallState state,
    FakeCallNotifier notifier,
  ) {
    if (!state.isRinging && !state.isInCall && state.delaySeconds > 0) {
      return Column(
        children: [
          FloatingActionButton.large(
            onPressed: () {
              notifier.endCall();
              _safePop();
            },
            backgroundColor: AppColors.emergencyRed,
            elevation: 0,
            child: const Icon(Icons.close, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 10),
          const Text('Cancel Scheduled Call', style: TextStyle(color: Colors.white60)),
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.large(
              heroTag: 'decline',
              onPressed: () {
                notifier.declineCall();
                _safePop();
              },
              backgroundColor: AppColors.emergencyRed,
              elevation: 0,
              child: const Icon(Icons.call_end, color: Colors.white, size: 36),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('Decline', style: TextStyle(color: Colors.white)),
          ],
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.large(
              heroTag: 'accept',
              onPressed: () {
                notifier.acceptCall();
              },
              backgroundColor: AppColors.safeGreen,
              elevation: 0,
              child: const Icon(Icons.call, color: Colors.white, size: 36),
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text('Accept', style: TextStyle(color: Colors.white)),
          ],
        ),
      ],
    );
  }

  Widget _buildInCallControls(BuildContext context, FakeCallNotifier notifier) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildIconButton(
              icon: _isMuted ? Icons.mic_off : Icons.mic_none,
              label: _isMuted ? 'Muted' : 'Mute',
              isActive: _isMuted,
              onTap: () => setState(() => _isMuted = !_isMuted),
            ),
            _buildIconButton(
              icon: Icons.dialpad,
              label: 'Keypad',
              isActive: false,
              onTap: () {},
            ),
            _buildIconButton(
              icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_up_outlined,
              label: 'Speaker',
              isActive: _isSpeakerOn,
              onTap: () => setState(() => _isSpeakerOn = !_isSpeakerOn),
            ),
          ],
        ),
        const SizedBox(height: 40),
        FloatingActionButton.large(
          onPressed: () {
            notifier.endCall();
            _safePop();
          },
          backgroundColor: AppColors.emergencyRed,
          elevation: 0,
          child: const Icon(Icons.call_end, color: Colors.white, size: 36),
        ),
      ],
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              color: isActive ? Colors.black : Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }
}
