import 'package:flutter/material.dart';
import '../../../app/navigation/app_web_router.dart';
import '../../../app/navigation/floating_web_navigation.dart';
import '../../../core/theme/fluid_web_theme.dart';
import '../../../shared/widgets/fluid_web.dart';
import '../../weather/views/widgets/atmospheric_scene.dart';

class WebAuthLayout extends StatelessWidget {
  const WebAuthLayout({
    super.key,
    required this.form,
    required this.register,
    required this.onLogin,
    required this.busy,
  });
  final Widget form;
  final bool register, busy;
  final VoidCallback onLogin;
  @override
  Widget build(BuildContext context) {
    final router = Router.of(context).routerDelegate as AppWebRouter;
    final motion = !FluidLayout.reducedMotion(context);
    final animation = ModalRoute.of(context)?.animation;
    final panel = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 470),
      child: FluidSurface(
        padding: EdgeInsets.all(
          MediaQuery.sizeOf(context).width > 520 ? 30 : 19,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Quay lại',
                  onPressed: busy ? null : () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, size: 19),
                ),
                const Expanded(child: Center(child: FloodWebMark())),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 20),
            form,
          ],
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        const AtmosphericScene(tab: 5),
        SafeArea(
          child: Column(
            children: [
              FloatingWebNavigation(
                selectedIndex: -1,
                onSelected: (i) {
                  if (!busy) router.leaveAuthForTab(i);
                },
                onLogin: register && !busy ? onLogin : null,
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    vertical: 30,
                    horizontal: 16,
                  ),
                  child: Center(
                    child: !motion || animation == null
                        ? panel
                        : FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: Tween(
                                begin: const Offset(0, .025),
                                end: Offset.zero,
                              ).animate(animation),
                              child: panel,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
