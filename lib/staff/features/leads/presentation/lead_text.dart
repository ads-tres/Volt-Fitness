import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../domain/desk_lead.dart';

String leadStatusName(AppLocalizations l10n, LeadStatus status) => switch (status) {
  LeadStatus.fresh => l10n.leadStatusNew,
  LeadStatus.contacted => l10n.leadStatusContacted,
  LeadStatus.trial => l10n.leadStatusTrial,
  LeadStatus.joined => l10n.leadStatusJoined,
  LeadStatus.lost => l10n.leadStatusLost,
  LeadStatus.unknown => l10n.statusUnknown,
};

String leadSourceName(AppLocalizations l10n, LeadSource source) => switch (source) {
  LeadSource.desk => l10n.leadSourceDesk,
  LeadSource.phoneCall => l10n.leadSourcePhoneCall,
  LeadSource.socialMedia => l10n.leadSourceSocialMedia,
  LeadSource.referral => l10n.leadSourceReferral,
  LeadSource.other => l10n.leadSourceOther,
  LeadSource.onlineForm => l10n.leadSourceOnlineForm,
};

String leadNoteName(AppLocalizations l10n, LeadNoteKind kind) => switch (kind) {
  LeadNoteKind.call => l10n.leadKindCall,
  LeadNoteKind.visit => l10n.leadKindVisit,
  LeadNoteKind.note => l10n.leadKindNote,
  LeadNoteKind.sms => l10n.leadKindSms,
  LeadNoteKind.signedUp => l10n.leadKindSignedUp,
  LeadNoteKind.trial => l10n.leadKindTrial,
  LeadNoteKind.joined => l10n.leadStatusJoined,
  LeadNoteKind.lost => l10n.leadStatusLost,
  LeadNoteKind.reopened => l10n.leadKindReopened,
};

/// The day of [moment] on the phone, as its dates are shown.
String leadDay(DateText dates, DateTime moment) => dates.date(LocalDate.of(moment.toLocal()));
