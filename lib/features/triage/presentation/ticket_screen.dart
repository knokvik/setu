import 'package:core_referral/core_referral.dart';
import 'package:core_triage/core_triage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../../localization/localization_extensions.dart';

/// Priority 2, features 10–12 — the ticket the family carries to the PHC.
///
/// Everything on this screen has to work on a phone with no signal, held up at
/// a counter, and on a printed photo of that screen. So: the band is a word and
/// an icon, the code is large and unambiguous, and the QR carries the clinical
/// essentials rather than a URL that would need a network to resolve.
class TicketScreen extends StatelessWidget {
  const TicketScreen({
    super.key,
    required this.ticket,
    this.referralNote,
    this.onDone,
  });

  final ReferralTicket ticket;
  final String? referralNote;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (colour, icon) = switch (ticket.band) {
      TriageBand.red => (AppTheme.red, Icons.emergency_rounded),
      TriageBand.yellow => (AppTheme.yellow, Icons.warning_amber_rounded),
      TriageBand.green => (AppTheme.green, Icons.check_circle_outline_rounded),
      _ => (AppTheme.teal, Icons.help_outline_rounded),
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.ticketTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: colour.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: colour, width: 2),
              ),
              child: Row(
                children: [
                  Icon(icon, size: 44, color: colour),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      l10n.bandLabel(ticket.band),
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: colour),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(l10n.ticketSubtitle, style: const TextStyle(fontSize: 17, height: 1.35)),
            const SizedBox(height: 22),

            // The code is the fallback that always works: it can be read aloud
            // down a phone line or copied onto a paper register.
            Text(l10n.ticketCode, style: const TextStyle(fontSize: 16, color: Colors.black54)),
            const SizedBox(height: 6),
            SelectableText(
              ticket.shortCode,
              style: const TextStyle(
                fontSize: 42,
                fontWeight: FontWeight.w900,
                letterSpacing: 4,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 6),
            Text(
              [
                if (ticket.patientLocalCode != null) ticket.patientLocalCode!,
                if (ticket.ageMonths != null) l10n.ageMonthsValue(ticket.ageMonths!),
                l10n.patientSexLabel(ticket.sex),
              ].join(' · '),
              style: const TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 24),
            Center(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: QrImageView(
                  // Self-contained payload: a PHC with no connectivity scans
                  // this and can act (see TicketQrPayload).
                  data: TicketQrPayload.encode(ticket),
                  version: QrVersions.auto,
                  size: 220,
                  // High correction so a creased or photographed ticket scans.
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.ticketScanHint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54, fontSize: 15),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.ticketNoIdentity,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black45, fontSize: 14),
            ),

            if (referralNote != null) ...[
              const SizedBox(height: 24),
              Text(l10n.referralNote,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F7F9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.black12),
                ),
                child: SelectableText(
                  referralNote!,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.35),
                ),
              ),
            ],

            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => Clipboard.setData(
                ClipboardData(text: '${ticket.shortCode}\n${referralNote ?? ''}'.trim()),
              ),
              icon: const Icon(Icons.copy_rounded),
              label: Text(l10n.ticketShare),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
            ),
            const SizedBox(height: 12),
            PrimaryAction(
              label: l10n.ticketDone,
              onPressed: onDone ??
                  () => Navigator.of(context).popUntil((route) => route.isFirst),
            ),
            const SizedBox(height: 16),
            const DisclaimerBanner(),
          ],
        ),
      ),
    );
  }
}
