import 'package:flutter/material.dart';
import '../state/app_controller.dart';
import '../theme.dart';

class SettingsBottomSheet {
  static void show({
    required BuildContext context,
    required AppController controller,
  }) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusXl),
        ),
      ),
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final borderColor = AppTheme.getBorderColor(context);
        final cardBg = AppTheme.getMutedSurfaceColor(context);
        final activeTrack = isDark ? AppTheme.accentBlue : AppTheme.primaryBlue;

        return ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: borderColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Настройки',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.getTextPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: AppTheme.roundedLg,
                      border: Border.all(color: borderColor, width: 1),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SwitchListTile(
                          title: Text(
                            'Отправлять без цены и баллов',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: AppTheme.getTextPrimary(context),
                            ),
                          ),
                          subtitle: Text(
                            'Скрывать стоимость и баллы при отправке описания товара',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                          value: controller.hidePricePoints,
                          activeThumbColor: Colors.white,
                          activeTrackColor: activeTrack,
                          onChanged: (value) =>
                              controller.updateSettings(hidePricePoints: value),
                        ),
                        Divider(
                          height: 1,
                          indent: 16,
                          endIndent: 16,
                          color: borderColor,
                        ),
                        SwitchListTile(
                          title: Text(
                            'Отправлять с розничной ценой',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                              color: AppTheme.getTextPrimary(context),
                            ),
                          ),
                          subtitle: Text(
                            'При отправке указывать розничную цену вместо партнерской',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.getTextSecondary(context),
                            ),
                          ),
                          value: controller.sendRetailPrice,
                          activeThumbColor: Colors.white,
                          activeTrackColor: activeTrack,
                          onChanged: (value) =>
                              controller.updateSettings(sendRetailPrice: value),
                        ),
                      ],
                    ),
                  ),
                ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
