import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../state/app_controller.dart';

/// Opens the connection panel as a modal sheet, matching the predecessor's
/// connection sheet presentation.
Future<void> showConnectionSheet(
  BuildContext context,
  AppController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.4,
      maxChildSize: 0.94,
      builder: (context, scrollController) => SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        child: JeConnectionBody(controller: controller),
      ),
    ),
  );
}

/// Discovery and connection content shared by the sheet and the full screen.
///
/// Scanning only ever starts from an explicit owner action; Auto Connect stays
/// passive and never prompts or activates Bluetooth on its own.
class JeConnectionBody extends StatefulWidget {
  const JeConnectionBody({super.key, required this.controller});

  final AppController controller;

  @override
  State<JeConnectionBody> createState() => _JeConnectionBodyState();
}

class _JeConnectionBodyState extends State<JeConnectionBody> {
  List<BleDeviceInfo> _devices = const <BleDeviceInfo>[];
  bool _scanning = false;
  String? _error;
  String? _knownCooler;

  @override
  void initState() {
    super.initState();
    _loadKnownCooler();
  }

  Future<void> _loadKnownCooler() async {
    final id = await widget.controller.knownCoolerId();
    if (mounted) setState(() => _knownCooler = id);
  }

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _error = null;
    });
    try {
      final devices = await widget.controller.scan();
      if (mounted) setState(() => _devices = devices);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _connect(BleDeviceInfo device) async {
    await widget.controller.connect(device);
    await _loadKnownCooler();
  }

  Future<void> _forget() async {
    await widget.controller.forgetKnownCooler();
    await _loadKnownCooler();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            JeCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.deviceName,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.remoteId ?? 'No device selected',
                          style: TextStyle(
                            fontSize: 11,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  JeStatusPill(
                    label: switch (state.linkState) {
                      LinkState.ready => 'READY',
                      LinkState.error => 'ERROR',
                      LinkState.disconnected => 'OFFLINE',
                      _ => 'BUSY',
                    },
                    tone: switch (state.linkState) {
                      LinkState.ready => JeStatusTone.positive,
                      LinkState.error => JeStatusTone.error,
                      LinkState.disconnected => JeStatusTone.neutral,
                      _ => JeStatusTone.warning,
                    },
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            // OverflowBar stacks the actions when large text leaves no room.
            OverflowBar(
              spacing: 8,
              overflowSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _scanning ? null : _scan,
                  icon: const Icon(PhosphorIconsRegular.bluetooth),
                  label: Text(_scanning ? 'Scanning…' : 'Scan for JE Cooler'),
                ),
                OutlinedButton(
                  onPressed: state.linkState == LinkState.disconnected
                      ? null
                      : () => widget.controller.disconnect(),
                  child: const Text('Disconnect'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_devices.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'No devices yet. Start a scan to look for a JE Cooler advertising the P1 service.',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            for (final device in _devices)
              JeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${device.address} · ${device.rssi} dBm',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton(
                      onPressed: () => _connect(device),
                      child: const Text('Connect'),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            JeSectionTitle(
              'Known cooler',
              subtitle: 'Stored locally on this device only',
            ),
            JeCard(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _knownCooler ?? 'No cooler remembered yet',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _knownCooler == null ? null : _forget,
                    child: const Text('Forget'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Identity: ${state.identityAuthorization}',
              style: TextStyle(
                fontSize: 10.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        );
      },
    );
  }
}
