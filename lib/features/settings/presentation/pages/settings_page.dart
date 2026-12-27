import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:app_settings/app_settings.dart';

import '../../../../core/bloc/app_preferences_cubit.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../bloc/printer_bloc.dart';
import '../bloc/printer_event.dart';
import '../bloc/printer_state.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  void initState() {
    super.initState();
    context.read<PrinterBloc>().add(InitPrinterEvent());
  }

  void _showLanguageDialog(BuildContext context, String currentLang) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('language'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildLanguageOption(
                  context: bottomSheetContext,
                  title: 'العربية (المغرب)',
                  subtitle: 'الواجهة باللغة العربية مع محاذاة من اليمين لليسار',
                  code: 'ar',
                  isSelected: currentLang == 'ar',
                ),
                const SizedBox(height: 8),
                _buildLanguageOption(
                  context: bottomSheetContext,
                  title: 'Français',
                  subtitle: 'Interface en français (de gauche à droite)',
                  code: 'fr',
                  isSelected: currentLang == 'fr',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPrinterPickerSheet(BuildContext context) {
    context.read<PrinterBloc>().add(ScanPrintersEvent());
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final primaryColor = Theme.of(context).primaryColor;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.65,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: BlocBuilder<PrinterBloc, PrinterState>(
                builder: (context, state) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Icon(Icons.print, color: primaryColor),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.tr('pairedDevices'),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.refresh, color: primaryColor),
                            onPressed: state.status == PrinterStatus.scanning
                                ? null
                                : () => context
                                    .read<PrinterBloc>()
                                    .add(ScanPrintersEvent()),
                          ),
                          IconButton(
                            icon: const Icon(Icons.settings_bluetooth,
                                color: Colors.grey),
                            onPressed: () {
                              AppSettings.openAppSettings(
                                  type: AppSettingsType.bluetooth);
                            },
                          ),
                        ],
                      ),
                      const Divider(),
                      if (state.status == PrinterStatus.scanning ||
                          state.status == PrinterStatus.connecting)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (state.devices.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              context.tr(state.errorKey ?? 'noPairedDevices'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            itemCount: state.devices.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final device = state.devices[index];
                              final isCurrent =
                                  state.connectedMac == device.macAdress &&
                                      state.isLiveConnected;
                              return Container(
                                decoration: BoxDecoration(
                                  color: isCurrent
                                      ? primaryColor.withValues(alpha: 0.06)
                                      : Colors.grey[50],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isCurrent
                                        ? primaryColor
                                        : Colors.grey[200]!,
                                  ),
                                ),
                                child: ListTile(
                                  leading: Icon(
                                    Icons.bluetooth,
                                    color: isCurrent
                                        ? primaryColor
                                        : Colors.grey[600],
                                  ),
                                  title: Text(
                                    device.name.isNotEmpty
                                        ? device.name
                                        : device.macAdress,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  subtitle: Text(
                                    device.macAdress,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  trailing: isCurrent
                                      ? TextButton(
                                          onPressed: () {
                                            context
                                                .read<PrinterBloc>()
                                                .add(DisconnectPrinterEvent());
                                          },
                                          child: Text(
                                            context.tr('disconnect'),
                                            style: const TextStyle(
                                              color: Colors.red,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: primaryColor,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 8),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                          onPressed: () {
                                            context.read<PrinterBloc>().add(
                                                  ConnectPrinterEvent(
                                                    mac: device.macAdress,
                                                    name: device.name,
                                                  ),
                                                );
                                            Navigator.pop(sheetContext);
                                          },
                                          child: Text(
                                            context.tr('connect'),
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String code,
    required bool isSelected,
  }) {
    final primaryColor = Theme.of(this.context).primaryColor;
    return InkWell(
      onTap: () {
        this.context.read<AppPreferencesCubit>().setLanguage(code);
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: 0.08)
              : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey[200]!,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.w600,
                      color: isSelected ? primaryColor : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            if (isSelected) Icon(Icons.check_circle, color: primaryColor),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('settings'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Section
            Container(
              width: double.infinity,
              color: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
              child: BlocBuilder<ShopBloc, ShopState>(
                builder: (context, state) {
                  String shopName = context.tr('defaultShopName');
                  String initials = 'DK';
                  if (state is ShopLoaded && state.shop.name.trim().isNotEmpty) {
                    shopName = state.shop.name.trim();
                    final parts = shopName
                        .split(RegExp(r'\s+'))
                        .where((p) => p.isNotEmpty)
                        .toList();
                    initials = parts
                        .take(2)
                        .map((p) => p.characters.first.toUpperCase())
                        .join('');
                    if (initials.isEmpty) initials = 'DK';
                  }

                  return Column(
                    children: [
                      Container(
                        width: 90,
                        height: 90,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.25),
                              blurRadius: 15,
                              spreadRadius: 4,
                            )
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        shopName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 20),

            // Preferences Section
            _buildSectionHeader(context.tr('preferences')),
            BlocBuilder<AppPreferencesCubit, AppPreferencesState>(
              builder: (context, prefs) {
                final currentLangCode = prefs.locale.languageCode;
                final currentLangName = currentLangCode == 'ar'
                    ? 'العربية (المغرب)'
                    : 'Français';

                return _buildListGroup(
                  children: [
                    _buildListItem(
                      icon: Icons.language,
                      title: context.tr('language'),
                      subtitle: currentLangName,
                      trailingWidget: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          currentLangCode.toUpperCase(),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: primaryColor,
                          ),
                        ),
                      ),
                      onTap: () =>
                          _showLanguageDialog(context, currentLangCode),
                    ),
                    _buildDivider(),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(Icons.palette_outlined,
                                    color: primaryColor, size: 20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.tr('themeColor'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      context.tr('themeColorSub'),
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500]),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: AppTheme.availableColors.map((opt) {
                              final isSelected =
                                  prefs.primaryColor.toARGB32() ==
                                      opt.color.toARGB32();
                              return GestureDetector(
                                onTap: () {
                                  context
                                      .read<AppPreferencesCubit>()
                                      .setPrimaryColor(opt.color);
                                },
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: opt.color,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.transparent,
                                      width: 3,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: opt.color.withValues(
                                            alpha: isSelected ? 0.45 : 0.2),
                                        blurRadius: isSelected ? 8 : 4,
                                        spreadRadius: isSelected ? 2 : 0,
                                      ),
                                    ],
                                  ),
                                  child: isSelected
                                      ? const Icon(Icons.check,
                                          color: Colors.white, size: 22)
                                      : null,
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 20),

            // Management Section
            _buildSectionHeader(context.tr('management')),
            _buildListGroup(
              children: [
                _buildListItem(
                  icon: Icons.bar_chart_rounded,
                  title: context.tr('salesReports'),
                  subtitle: context.tr('salesReportsSub'),
                  onTap: () => context.push('/sales'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.menu_book_rounded,
                  title: context.tr('creditBook'),
                  subtitle: context.tr('creditBookSub'),
                  onTap: () => context.push('/credits'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.history_rounded,
                  title: context.tr('auditLogTitle'),
                  subtitle: context.tr('auditLogSub'),
                  onTap: () => context.push('/audit-log'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.qr_code_scanner,
                  title: context.tr('productsMenu'),
                  subtitle: context.tr('productsMenuSub'),
                  onTap: () => context.push('/products'),
                ),
                _buildDivider(),
                _buildListItem(
                  icon: Icons.storefront,
                  title: context.tr('shopDetailsMenu'),
                  subtitle: context.tr('shopDetailsMenuSub'),
                  onTap: () => context.push('/shop'),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Hardware Section
            _buildSectionHeader(context.tr('hardware')),
            BlocConsumer<PrinterBloc, PrinterState>(
              listenWhen: (previous, current) =>
                  previous.status != current.status,
              listener: (context, state) {
                if (state.errorKey != null &&
                    (state.status == PrinterStatus.scanFailure ||
                        state.status == PrinterStatus.connectionFailure ||
                        state.status == PrinterStatus.testPrintFailure)) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text(context.tr(state.errorKey!)),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ));
                } else if (state.status == PrinterStatus.connected) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text(context.tr('printerConnected')),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ));
                } else if (state.status == PrinterStatus.disconnected) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text(context.tr('printerDisconnected')),
                      behavior: SnackBarBehavior.floating,
                    ));
                } else if (state.status == PrinterStatus.testPrintSuccess) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(
                      content: Text(context.tr('testPrintSuccess')),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ));
                }
              },
              builder: (context, state) {
                final isBusy = state.status == PrinterStatus.scanning ||
                    state.status == PrinterStatus.connecting ||
                    state.status == PrinterStatus.testPrinting;

                return _buildListGroup(
                  children: [
                    _buildListItem(
                      icon: Icons.print,
                      title: context.tr('printerDevice'),
                      onTap: () => _showPrinterPickerSheet(context),
                      subtitleWidget: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            state.connectedMac != null
                                ? (state.connectedName ??
                                    state.connectedMac!)
                                : context.tr('noPrinterConnected'),
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[600]),
                          ),
                          if (state.isLiveConnected)
                            _buildStatusPill(
                              context.tr('connected'),
                              Colors.teal[100]!,
                              Colors.teal[700]!,
                            )
                          else if (state.connectedMac != null)
                            _buildStatusPill(
                              context.tr('printerSavedOffline'),
                              Colors.amber[100]!,
                              Colors.amber[900]!,
                            ),
                        ],
                      ),
                      trailingWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isBusy)
                            const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            IconButton(
                              icon: const Icon(Icons.bluetooth_searching),
                              tooltip: context.tr('selectPrinter'),
                              onPressed: () => _showPrinterPickerSheet(context),
                              color: primaryColor,
                            ),
                          IconButton(
                            icon: const Icon(Icons.settings),
                            onPressed: () {
                              AppSettings.openAppSettings(
                                  type: AppSettingsType.bluetooth);
                            },
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                    if (state.connectedMac != null) ...[
                      _buildDivider(),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.receipt_outlined,
                                    size: 18),
                                label: Text(context.tr('testPrint')),
                                onPressed: isBusy
                                    ? null
                                    : () {
                                        final shopState =
                                            context.read<ShopBloc>().state;
                                        final shopName =
                                            shopState is ShopLoaded &&
                                                    shopState.shop.name
                                                        .trim()
                                                        .isNotEmpty
                                                ? shopState.shop.name.trim()
                                                : 'DOKANI';
                                        context.read<PrinterBloc>().add(
                                              TestPrintEvent(
                                                shopName: shopName,
                                                title: context
                                                    .tr('receiptTestTitle'),
                                                message: context
                                                    .tr('receiptTestOk'),
                                                isRtl: context.loc.isArabic,
                                              ),
                                            );
                                      },
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                side: BorderSide(
                                    color: Colors.red.withValues(alpha: 0.4)),
                              ),
                              icon: const Icon(Icons.link_off, size: 18),
                              label: Text(context.tr('disconnect')),
                              onPressed: isBusy
                                  ? null
                                  : () => context
                                      .read<PrinterBloc>()
                                      .add(DisconnectPrinterEvent()),
                            ),
                          ],
                        ),
                      ),
                    ],
                    _buildDivider(),
                    // Paper Width Selector (58mm / 80mm)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(Icons.straighten,
                                color: primaryColor, size: 20),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  context.tr('paperWidth'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  context.tr('paperWidthSub'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildPaperChip(
                                context,
                                label: '58mm',
                                selected: state.paperWidthMm == 58,
                                onTap: () => context
                                    .read<PrinterBloc>()
                                    .add(const ChangePaperWidthEvent(58)),
                              ),
                              const SizedBox(width: 6),
                              _buildPaperChip(
                                context,
                                label: '80mm',
                                selected: state.paperWidthMm == 80,
                                onTap: () => context
                                    .read<PrinterBloc>()
                                    .add(const ChangePaperWidthEvent(80)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                context.tr('bluetoothHint'),
                style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: Colors.grey[500]),
              ),
            ),

            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildPaperChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? primaryColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : Colors.grey[700],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
              letterSpacing: 1.2),
        ),
      ),
    );
  }

  Widget _buildListGroup({required List<Widget> children}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(
        height: 1, thickness: 1, color: Colors.grey[100], indent: 64);
  }

  Widget _buildListItem({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? subtitleWidget,
    Widget? trailingWidget,
    IconData? trailingIcon = Icons.arrow_forward_ios,
    VoidCallback? onTap,
  }) {
    final primaryColor = Theme.of(context).primaryColor;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: primaryColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[500])),
                  ],
                  if (subtitleWidget != null) ...[
                    const SizedBox(height: 4),
                    subtitleWidget,
                  ]
                ],
              ),
            ),
            if (trailingWidget != null)
              trailingWidget
            else if (trailingIcon != null)
              Icon(trailingIcon, color: Colors.grey[300], size: 16),
          ],
        ),
      ),
    );
  }
}
