import '../../../app/localization/app_strings.dart';

/// Clinical care-intensity tier assigned by the doctor (or default steady rhythm).
///
/// Governs how focused and frequent the adaptive daily ritual is without ever
/// overwhelming exhausted users (>3 items per sitting) or predicting relapse.
enum CareIntensityTier {
  steady,
  watchful,
  closerCare;

  static CareIntensityTier fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    if (normalized == 'watchful') return CareIntensityTier.watchful;
    if (normalized == 'closercare' || normalized == 'closer_care') {
      return CareIntensityTier.closerCare;
    }
    return CareIntensityTier.steady;
  }

  String localizedLabel(AppStrings strings) {
    return switch (this) {
      CareIntensityTier.steady => strings.careTierSteadyLabel,
      CareIntensityTier.watchful => strings.careTierWatchfulLabel,
      CareIntensityTier.closerCare => strings.careTierCloserCareLabel,
    };
  }

  String localizedSubtitle(AppStrings strings) {
    return switch (this) {
      CareIntensityTier.steady => strings.careTierSteadySubtitle,
      CareIntensityTier.watchful => strings.careTierWatchfulSubtitle,
      CareIntensityTier.closerCare => strings.careTierCloserCareSubtitle,
    };
  }
}
