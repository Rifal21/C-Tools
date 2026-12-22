import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_info.dart';
import 'pro.dart';
import 'store.dart';

/// Results before the app first asks for a rating, and how many more after "later".
const askAfter = 5, askAgainAfter = 15;

/// Whether to ask for a rating on this result screen. Never after one was sent, and rarely otherwise.
bool shouldAskRating(Settings s) {
  final done = int.tryParse(s.values['jobs_done'] ?? '') ?? 0;
  final state = s.values['rate_state'] ?? '';
  if (state == 'sent') return false;
  final later = int.tryParse(state.replaceFirst('later:', ''));
  return later == null ? done >= askAfter : done >= later + askAgainAfter;
}

/// Sends a rating, a message, or both to fkstudio. Device details only when the user allows it.
Future<void> sendFeedback(
  Ref ref, {
  int? rating,
  String kind = 'other',
  String message = '',
  String email = '',
  String? tool,
  bool details = true,
}) async {
  final device = await ref.read(engineProvider).device();
  await ref
      .read(proShopProvider)
      .send(
        'POST',
        '/feedback',
        body: {
          // An anonymous code: lets the server count phones and stop floods, and says nothing about the person.
          'device': device.id,
          'rating': ?rating,
          'kind': kind,
          if (message.trim().isNotEmpty) 'message': message.trim(),
          if (email.trim().isNotEmpty) 'email': email.trim(),
          if (details) ...{
            'tool': ?tool,
            'app_version': appVersion,
            'device_name': device.name,
            'android': ?device.android,
            'pro': ref.read(proProvider).active,
          },
        },
      );
  await ref.read(settingsProvider.notifier).set({'rate_state': 'sent'});
}

final feedbackProvider = Provider<FeedbackSender>(FeedbackSender.new);

/// A seam for tests, which replace the network.
class FeedbackSender {
  FeedbackSender(this.ref);

  final Ref ref;

  Future<void> send({int? rating, String kind = 'other', String message = '', String email = '', String? tool, bool details = true}) =>
      sendFeedback(ref, rating: rating, kind: kind, message: message, email: email, tool: tool, details: details);

  Future<void> later() async {
    final s = ref.read(settingsProvider).values;
    await ref.read(settingsProvider.notifier).set({'rate_state': 'later:${s['jobs_done'] ?? '0'}'});
  }
}
