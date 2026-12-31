import 'dart:ui' show Color;

/// The parts of the app a gym may do without (the gym platform's ADR 0081).
enum GymFeature {
  classes('classes'),
  training('training'),
  progress('progress'),
  invoices('invoices'),
  onlinePayments('online_payments'),
  offers('offers');

  const GymFeature(this.apiName);

  final String apiName;
}

/// A gym the member belongs to. The API calls it an organization.
final class Organization {
  const Organization({
    required this.id,
    required this.name,
    required this.role,
    this.branding = const Branding(),
    this.features,
    this.paused = false,
    this.closed = false,
  });

  final String id;
  final String name;

  /// `member` in this app. Kept as text so a new role can't break parsing.
  final String role;
  final Branding branding;

  /// What to show at this gym, by [GymFeature.apiName]; null until the API
  /// has said. One is listed while the member may still use what they have,
  /// even when nothing new is sold. Hiding a feature is only UX; the API
  /// still authorizes every call.
  final Set<String>? features;

  bool shows(GymFeature feature) => features?.contains(feature.apiName) ?? true;

  /// The platform paused the gym: its routes answer `403 GYM_PAUSED` until
  /// it is back (the API's ADR 0043).
  final bool paused;

  /// The gym left the platform for good: its routes answer `403
  /// GYM_CLOSED` (the API's ADR 0048).
  final bool closed;
}

/// What a gym may customise: its logo, colours and contact. Nothing else is
/// server-driven.
final class Branding {
  const Branding({this.logoUrl, this.primaryColor, this.accentColor, this.contactPhone});

  final String? logoUrl;
  final Color? primaryColor;
  final Color? accentColor;
  final String? contactPhone;
}
