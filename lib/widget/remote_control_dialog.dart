import 'package:android_tool/page/common/key_code.dart';
import 'package:android_tool/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef RemoteControlTapCallback = Function(KeyCode);

class RemoteControlDialog extends StatelessWidget {
  final RemoteControlTapCallback? onTap;

  const RemoteControlDialog({
    Key? key,
    this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: RawKeyboardListener(
        focusNode: FocusNode(),
        autofocus: true,
        onKey: keyboardListener,
        child: SizedBox(
          width: 340,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text(
                      "遥控器",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    _controlButton(
                      Icons.close_rounded,
                      width: 32,
                      height: 32,
                      iconSize: 18,
                      onTap: () {
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                _buildDirectionWidget(),
                const SizedBox(height: 18),
                _buildVolumeWidget(),
                const SizedBox(height: 14),
                _buildManagerWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDirectionWidget() {
    return Container(
      width: 236,
      height: 236,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FA),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _controlButton(
            Icons.keyboard_arrow_up_rounded,
            width: 72,
            height: 72,
            iconSize: 28,
            circle: true,
            onTap: () {
              _onTapKey(KeyCode.dpadUp);
            },
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _controlButton(
                  Icons.keyboard_arrow_left_rounded,
                  width: 72,
                  height: 72,
                  iconSize: 28,
                  circle: true,
                  onTap: () {
                    _onTapKey(KeyCode.dpadLeft);
                  },
                ),
                Expanded(child: _buildOKButton()),
                _controlButton(
                  Icons.keyboard_arrow_right_rounded,
                  width: 72,
                  height: 72,
                  iconSize: 28,
                  circle: true,
                  onTap: () {
                    _onTapKey(KeyCode.dpadRight);
                  },
                ),
              ],
            ),
          ),
          _controlButton(
            Icons.keyboard_arrow_down_rounded,
            width: 72,
            height: 72,
            iconSize: 28,
            circle: true,
            onTap: () {
              _onTapKey(KeyCode.dpadDown);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeWidget() {
    return Container(
      width: 236,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _controlButton(
              Icons.volume_down_rounded,
              height: 50,
              iconSize: 24,
              borderRadius: 26,
              onTap: () {
                _onTapKey(KeyCode.volumeDown);
              },
            ),
          ),
          Container(width: 1, height: 20, color: AppColors.border),
          Expanded(
            child: _controlButton(
              Icons.volume_up_rounded,
              height: 50,
              iconSize: 24,
              borderRadius: 26,
              onTap: () {
                _onTapKey(KeyCode.volumeUp);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildManagerWidget() {
    return SizedBox(
      width: 236,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildRoundButton(
            Icons.arrow_back_rounded,
            () {
              _onTapKey(KeyCode.back);
            },
          ),
          _buildRoundButton(
            Icons.home_rounded,
            () {
              _onTapKey(KeyCode.home);
            },
          ),
          _buildRoundButton(
            Icons.menu_rounded,
            () {
              _onTapKey(KeyCode.menu);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton(IconData icon, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipOval(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 50,
              height: 50,
              child: Icon(icon, color: AppColors.textSecondary, size: 22),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOKButton() {
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.border),
        ),
        elevation: 1,
        shadowColor: const Color(0x220F172A),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            _onTapKey(KeyCode.dpadCenter);
          },
          child: const Center(
            child: Text(
              "OK",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _controlButton(
    IconData icon, {
    double? width,
    double? height,
    double iconSize = 22,
    bool circle = false,
    double borderRadius = 12,
    GestureTapCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: circle ? const CircleBorder() : null,
        borderRadius: circle ? null : BorderRadius.circular(borderRadius),
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: Icon(
            icon,
            color: AppColors.textSecondary,
            size: iconSize,
          ),
        ),
      ),
    );
  }

  void keyboardListener(event) {
    if (event.runtimeType == RawKeyUpEvent) {
      if (event.physicalKey == PhysicalKeyboardKey.arrowUp) {
        _onTapKey(KeyCode.dpadUp);
      } else if (event.physicalKey == PhysicalKeyboardKey.arrowDown) {
        _onTapKey(KeyCode.dpadDown);
      } else if (event.physicalKey == PhysicalKeyboardKey.arrowLeft) {
        _onTapKey(KeyCode.dpadLeft);
      } else if (event.physicalKey == PhysicalKeyboardKey.arrowRight) {
        _onTapKey(KeyCode.dpadRight);
      } else if (event.physicalKey == PhysicalKeyboardKey.enter) {
        _onTapKey(KeyCode.dpadCenter);
      }
    }
  }

  void _onTapKey(KeyCode keyCode) {
    onTap?.call(keyCode);
  }
}
