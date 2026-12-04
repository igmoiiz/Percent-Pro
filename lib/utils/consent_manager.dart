import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Wraps Google's User Messaging Platform (UMP) so the app collects
/// GDPR/UK consent before ads are requested.
///
/// The consent message itself is configured in AdMob under
/// Privacy & messaging. Until a message is published there, the update call
/// may fail. Every path still completes, so the app always starts and ads
/// still load. AdMob then decides what may be served.
class ConsentManager {
  ConsentManager._();

  /// Requests the latest consent info and shows the consent form if the
  /// user still needs to answer it. Never throws, always completes.
  static Future<void> gatherConsent() {
    final completer = Completer<void>();

    void finish([FormError? error]) {
      if (error != null) {
        debugPrint('Consent: ${error.errorCode} ${error.message}');
      }
      if (!completer.isCompleted) completer.complete();
    }

    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () => ConsentForm.loadAndShowConsentFormIfRequired(finish)
            .catchError((Object e) => finish()),
        finish,
      );
    } catch (e) {
      debugPrint('Consent: $e');
      finish();
    }

    return completer.future;
  }

  /// Whether the app must offer a way to reopen the consent form
  /// (true for users in regions where consent applies).
  static Future<bool> isPrivacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  /// Reopens the consent form so the user can change their choices.
  static Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) {
          debugPrint('Privacy options: ${error.errorCode} ${error.message}');
        }
      });
    } catch (e) {
      debugPrint('Privacy options: $e');
    }
  }
}
