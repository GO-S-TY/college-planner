import 'package:flutter/material.dart';

import 'backend.dart';
import 'ui.dart';

/// The bright button in the menu. It only shows when there is something to update.
class UpdateButton extends StatelessWidget {
  final Updater? updater;
  final EdgeInsets padding;
  const UpdateButton(this.updater, {super.key, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final u = updater;
    if (u == null) return const SizedBox();
    return ValueListenableBuilder(
      valueListenable: u.state,
      builder: (_, s, _) {
        final (label, tap) = _action(u, s);
        return s.step.index < UpdateStep.available.index ? const SizedBox() : Padding(padding: padding, child: GradButton(label, icon: 'download', onTap: tap));
      },
    );
  }
}

(String, VoidCallback) _action(Updater u, UpdateState s) => switch (s.step) {
      UpdateStep.idle || UpdateStep.latest => ('Check for updates', u.check),
      UpdateStep.checking => ('Checking...', () {}),
      UpdateStep.available => (s.failed ? 'Try again' : 'Update to ${s.next}', u.download),
      UpdateStep.downloading => ('Downloading ${s.percent}%', () {}),
      UpdateStep.ready => ('Restart to update', u.install),
      UpdateStep.installing => ('Installing...', () {}),
    };

/// The row on the Settings page.
class UpdateRow extends StatelessWidget {
  final Updater updater;
  final Widget Function(String title, String desc, Widget button) row;
  const UpdateRow(this.updater, this.row, {super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: updater.state,
        builder: (_, s, _) {
          final (label, tap) = _action(updater, s);
          final text = switch (s.step) {
            UpdateStep.idle when s.failed => 'Could not check for updates. Check your internet connection and try again.',
            UpdateStep.latest => 'You have the latest version.',
            UpdateStep.available when s.failed => 'The update did not finish. Check your internet connection and try again.',
            UpdateStep.available => 'Version ${s.next} is ready to download. Your data stays as it is.',
            UpdateStep.downloading => 'Downloading version ${s.next}. You can keep using the app.',
            UpdateStep.ready => 'Version ${s.next} is downloaded. Restart now, or it installs when you close the app.',
            UpdateStep.installing => 'Installing version ${s.next}. This can take a minute or two, and the app opens again by itself.',
            _ => 'New versions show an update button in the menu.',
          };
          return row('Version ${s.current}', text, s.step.index < UpdateStep.available.index ? SoftButton(label, small: false, onTap: tap) : GradButton(label, onTap: tap));
        },
      );
}
