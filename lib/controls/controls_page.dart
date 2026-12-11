import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'controls_mapping.dart';
import 'controls_service.dart';
import '../ui/app_theme.dart';

/// Settings → Controls: press the handheld's buttons to see them light up
/// on the pad; tap a pad button, then press a physical button to assign it.
class ControlsController extends GetxController {
  final controls = Get.find<ControlsService>();

  @override
  void onInit() {
    super.onInit();
    controls.pressed.clear();
    controls.testing.value = true;
    controls.refreshGamepads();
  }

  Future<void> confirmReset() async {
    final ok = await Get.dialog<bool>(AlertDialog(
      title: Text('controls_reset'.tr),
      content: Text('controls_reset_confirm'.tr),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text('controls_reset'.tr)),
      ],
    ));
    if (ok == true) controls.resetToDefaults();
  }

  @override
  void onClose() {
    controls.cancelCapture();
    controls.testing.value = false;
    controls.pressed.clear();
    super.onClose();
  }
}

class ControlsBinding extends Bindings {
  @override
  void dependencies() => Get.lazyPut(ControlsController.new);
}

class ControlsPage extends GetView<ControlsController> {
  const ControlsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = controller.controls;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        title: AppTitle(subtitle: 'controls'.tr),
        actions: const [KofiButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Obx(() => _Gamepads(pads: c.gamepads.toList())),
          const SizedBox(height: 16),
          Obx(() {
            final b = c.capturing.value;
            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: b == null ? Colors.white10 : Colors.amber.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                b == null
                    ? 'controls_help'.tr
                    : 'controls_press_for'.trParams({'button': b.label}),
                textAlign: TextAlign.center,
                style: t.bodyLarge,
              ),
            );
          }),
          const SizedBox(height: 16),
          const FittedBox(child: _Pad()),
          const SizedBox(height: 12),
          Obx(() {
            final k = c.lastKey.value;
            return Text(
              k == null
                  ? 'controls_no_key'.tr
                  : 'controls_last_key'.trParams({'key': ControlsMapping.keyName(k)}),
              textAlign: TextAlign.center,
              style: t.bodySmall,
            );
          }),
          const SizedBox(height: 16),
          Center(
            child: Obx(() => FilledButton.tonalIcon(
                  onPressed: c.mapping.value.isDefault ? null : controller.confirmReset,
                  icon: const Icon(Icons.restore),
                  label: Text('controls_reset'.tr),
                )),
          ),
          const SizedBox(height: 24),
          Text('controls_scope'.tr, style: t.bodySmall),
        ],
      ),
    );
  }
}

class _Gamepads extends StatelessWidget {
  const _Gamepads({required this.pads});
  final List<Gamepad> pads;

  @override
  Widget build(BuildContext context) {
    if (pads.isEmpty) {
      return ListTile(
        leading: const Icon(Icons.gamepad_outlined),
        title: Text('controls_no_gamepad'.tr),
        subtitle: Text('controls_no_gamepad_help'.tr),
      );
    }
    return Column(children: [
      for (final p in pads)
        ListTile(
          leading: const Icon(Icons.sports_esports, color: Colors.greenAccent),
          title: Text(p.name),
          subtitle: Text(p.external == false
              ? 'controls_builtin'.tr
              : (p.external == true ? 'controls_external'.tr : 'controls_connected'.tr)),
        ),
    ]);
  }
}

/// SNES-style pad, drawn at a fixed 640×300 and scaled to fit.
class _Pad extends StatelessWidget {
  const _Pad();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 640,
      height: 300,
      child: Stack(children: [
        Positioned.fill(
          top: 30,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF2A2A2E),
              borderRadius: BorderRadius.circular(130),
              border: Border.all(color: Colors.white24, width: 2),
            ),
          ),
        ),
        const Positioned(left: 40, top: 0, child: _Btn(SnesButton.l, w: 150, h: 44)),
        const Positioned(right: 40, top: 0, child: _Btn(SnesButton.r, w: 150, h: 44)),
        // D-pad
        const Positioned(left: 105, top: 90, child: _Btn(SnesButton.up, w: 50, h: 56)),
        const Positioned(left: 105, top: 196, child: _Btn(SnesButton.down, w: 50, h: 56)),
        const Positioned(left: 49, top: 146, child: _Btn(SnesButton.left, w: 56, h: 50)),
        const Positioned(left: 155, top: 146, child: _Btn(SnesButton.right, w: 56, h: 50)),
        const Positioned(left: 255, top: 160, child: _Btn(SnesButton.select, w: 60, h: 30)),
        const Positioned(left: 325, top: 160, child: _Btn(SnesButton.start, w: 60, h: 30)),
        // Face buttons (SNES colours)
        const Positioned(left: 490, top: 80, child: _Btn(SnesButton.x, round: true)),
        const Positioned(left: 430, top: 140, child: _Btn(SnesButton.y, round: true)),
        const Positioned(left: 550, top: 140, child: _Btn(SnesButton.a, round: true)),
        const Positioned(left: 490, top: 200, child: _Btn(SnesButton.b, round: true)),
      ]),
    );
  }
}

class _Btn extends GetView<ControlsController> {
  const _Btn(this.button, {this.w = 64, this.h = 64, this.round = false});

  final SnesButton button;
  final double w;
  final double h;
  final bool round;

  static const _colors = {
    SnesButton.a: Color(0xFFD7263D),
    SnesButton.b: Color(0xFFF2C14E),
    SnesButton.x: Color(0xFF2E86DE),
    SnesButton.y: Color(0xFF2BAE66),
  };

  @override
  Widget build(BuildContext context) {
    final c = controller.controls;
    return Obx(() {
      final down = c.isPressed(button);
      final waiting = c.capturing.value == button;
      final key = c.mapping.value.keys[button];
      final base = _colors[button] ?? const Color(0xFF55555C);
      return Semantics(
        button: true,
        label: 'controls_button_semantics'.trParams({
          'button': button.label,
          'key': key == null ? '—' : ControlsMapping.keyName(key),
        }),
        child: GestureDetector(
          onTap: () => c.capture(button),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 80),
            width: w,
            height: h,
            decoration: BoxDecoration(
              color: down ? Colors.white : base.withValues(alpha: waiting ? 1 : 0.85),
              shape: round ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: round ? null : BorderRadius.circular(10),
              border: Border.all(
                color: waiting ? Colors.amberAccent : Colors.black54,
                width: waiting ? 4 : 2,
              ),
              boxShadow: down
                  ? const [BoxShadow(color: Colors.white70, blurRadius: 16)]
                  : null,
            ),
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(button.label,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: down ? Colors.black : Colors.white)),
                  Text(
                    waiting ? '…' : (key == null ? '—' : ControlsMapping.keyName(key)),
                    style: TextStyle(fontSize: 10, color: down ? Colors.black54 : Colors.white70),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
    });
  }
}
