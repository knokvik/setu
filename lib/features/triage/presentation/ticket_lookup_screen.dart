import 'package:core_referral/core_referral.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../domain/records.dart';
import 'providers.dart';
import 'saved_case_screen.dart';
import 'ticket_screen.dart';

/// Priority 3 #19 — find a ticket by scanning its QR or typing its code.
///
/// The typed path is not a fallback bolted on afterwards: a creased ticket, a
/// cracked lens or a dark room all defeat a camera, and the short code was
/// designed to be read aloud precisely so identification never depends on one.
class TicketLookupScreen extends ConsumerStatefulWidget {
  const TicketLookupScreen({super.key});

  @override
  ConsumerState<TicketLookupScreen> createState() => _TicketLookupScreenState();
}

class _TicketLookupScreenState extends ConsumerState<TicketLookupScreen> {
  final _codeController = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _cameraFailed = false;

  /// Guards against the scanner firing repeatedly on the same frame.
  bool _handled = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _lookUp(String rawCode, {required bool fromScan}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    final l10n = AppLocalizations.of(context);
    final store = ref.read(clinicalStoreProvider);

    if (!TicketShortCode.isValid(rawCode)) {
      setState(() {
        _busy = false;
        _handled = false;
        _error = l10n.scanInvalidCode;
      });
      return;
    }

    final ticket = await store.tickets.findByShortCode(rawCode);
    if (!mounted) return;

    if (ticket == null) {
      setState(() {
        _busy = false;
        _handled = false;
        _error = l10n.scanNotFound;
      });
      return;
    }

    final record = await store.assessments.findById(ticket.assessmentId);
    if (!mounted) return;
    setState(() => _busy = false);

    _open(ticket, record);
  }

  void _open(ReferralTicket ticket, AssessmentRecord? record) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => record == null
            // The ticket exists but its assessment does not — show the ticket
            // rather than nothing, so the code still identifies the child.
            ? TicketScreen(ticket: ticket)
            : SavedCaseScreen(record: record, patientLabel: ticket.patientLocalCode),
      ),
    );
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || _busy) return;
    final raw = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (raw == null) return;

    _handled = true;
    final scanned = TicketQrPayload.decode(raw);
    if (scanned == null) {
      setState(() {
        _handled = false;
        _error = AppLocalizations.of(context).scanNotSetuCode;
      });
      return;
    }
    _lookUp(scanned.shortCode, fromScan: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.scanTicketTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            SectionTitle(l10n.scanTicketTitle, subtitle: l10n.scanTicketSubtitle),
            const SizedBox(height: 16),

            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(
                height: 260,
                child: _cameraFailed
                    ? Container(
                        color: const Color(0xFFF1F3F5),
                        alignment: Alignment.center,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            l10n.scanCameraUnavailable,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      )
                    : MobileScanner(
                        onDetect: _onDetect,
                        errorBuilder: (context, error, child) {
                          // A missing camera must never block identification.
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && !_cameraFailed) {
                              setState(() => _cameraFailed = true);
                            }
                          });
                          return const SizedBox.shrink();
                        },
                      ),
              ),
            ),

            const SizedBox(height: 20),
            TextField(
              controller: _codeController,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(fontSize: 24, letterSpacing: 3, fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: l10n.scanEnterCode,
                hintText: 'ABC-DEFG',
                border: const OutlineInputBorder(),
                errorText: _error,
              ),
              onSubmitted: (value) => _lookUp(value, fromScan: false),
            ),
            const SizedBox(height: 14),
            PrimaryAction(
              label: l10n.scanFind,
              icon: Icons.search_rounded,
              onPressed: _busy ? null : () => _lookUp(_codeController.text, fromScan: false),
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
