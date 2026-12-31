import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_headers.dart';
import 'fake_progress.dart';

/// Answers API calls inside the app until the Laravel API runs, using the
/// JSON shapes from the backend contract doc. Dev builds only; prod never
/// uses it (see `Env.usesFakeBackend`).
///
/// Sign-in: any Ethiopian mobile number, code [validCode]. [expiredCode]
/// is refused like a wrong code, as the API does; five wrong codes give 429.
/// Gyms are known by their slug, in the path (`/me/gyms/{slug}/…`).
/// [twoGymsPhone] belongs to two gyms, [noGymPhone] to none, any other
/// number to one. The membership depends on the number too: see
/// [endingSoonPhone], [expiredPhone], [frozenPhone] and [noPlanPhone], and
/// [pausedGymPhone]'s gym is paused; any
/// other number has a monthly plan with 18 days left. Payments made through
/// the fake checkout succeed, except for [paymentFailsPhone]. Each number
/// starts with a few notifications that fit its membership, and
/// `POST /dev/fake-push` makes a new one for the in-app fake push.
final class FakeBackend implements HttpClientAdapter {
  FakeBackend({this.latency = const Duration(milliseconds: 600), DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const validCode = '123456';
  static const expiredCode = '000000';
  static const twoGymsPhone = '+251911111111';
  static const noGymPhone = '+251900000000';
  static const endingSoonPhone = '+251922222222';
  static const expiredPhone = '+251933333333';
  static const frozenPhone = '+251944444444';
  static const noPlanPhone = '+251955555555';
  static const paymentFailsPhone = '+251966666666';

  /// In the gym's "Student" discount group: 20% off every plan.
  static const studentPhone = '+251977777777';

  /// A member of a gym the platform has paused: its routes answer
  /// `403 GYM_PAUSED` (the API's ADR 0043).
  static const pausedGymPhone = '+251988888888';

  /// A member of a gym that left the platform for good: its routes answer
  /// `403 GYM_CLOSED` (ADR 0048).
  static const closedGymPhone = '+251999999999';

  /// Owes on two invoices the gym raised (ADR 0071): a repeating locker
  /// due in 5 days, and towels part paid and overdue. A lost key is paid.
  static const invoicesPhone = '+251910101010';

  /// Has personal training with Dawit (ADR 0052): 5 sessions left to book,
  /// one booked and one asked for, and 2,000 ETB still owed. Has measured
  /// their weight and waist three times (ADR 0074), once with Dawit, who set
  /// them a weight goal; a waist goal is reached.
  static const trainingPhone = '+251920202020';

  /// Books group classes (ADR 0055) on a visit pack: booked into Yoga
  /// tomorrow morning, waiting for a place in tomorrow's full HIIT, with
  /// Boxing open only on their 5 classes pass (ADR 0057), sold at the desk
  /// and half paid. An older drop-in is used up.
  static const classesPhone = '+251930303030';

  /// Changed from Monthly to Quarterly 3 days ago at the desk (ADR 0078),
  /// with 900 ETB of Monthly not used, and paid the rest.
  static const changedPlanPhone = '+251940404040';

  /// Pays in parts at Bole Iron Gym, as agreed at the desk (ADR 0077): 2,600
  /// ETB of Quarterly, 1,300 of it 3 days late and the rest in 27 days;
  /// 2,000 of training, half in 4 days and half in 34; and the last 600 of a
  /// class pass in 11 days.
  static const partsPhone = '+251950505050';

  /// Invited 3 friends to Bole Iron Gym (ADR 0076): 2 joined, and one paid
  /// for their first plan in full, which earned them [friendCode].
  static const referralsPhone = '+251960606060';

  /// At Bole Iron Gym as it would be without much of the platform (ADR
  /// 0081): no training, invoices, offers or paying in the app, and
  /// measurements to look at but not add to. Classes are as ever, but no class
  /// pass is sold any more.
  static const fewFeaturesPhone = '+251970707070';
  static const _fewFeatures = ['classes', 'progress'];

  /// Tests' "the gym stops using some of it" while the app is open.
  bool losesFeatures = false;

  bool _hasFewFeatures(String phone) => losesFeatures || phone == fewFeaturesPhone;

  /// At Bole Iron Gym as it would be without its sign-up page: friends are
  /// invited with the code alone.
  static const noJoinPagePhone = '+251980808080';

  /// At Bole Iron Gym as it would be with fees for cancelling late and not
  /// coming (ADR 0087). Booked into a Yoga class that starts within the hour
  /// and into tomorrow's; trains with Dawit in 5 hours and in 2 days; and
  /// didn't come to a class 3 days ago, which cost them [lateFees]' amount.
  static const lateFeesPhone = '+251990909090';

  /// [lateFeesPhone]'s gym's fees in minor units, by the API's names; tests
  /// change them while the app is open.
  final lateFees = {
    'class_late_cancel': 5000,
    'class_no_show': 10000,
    'session_late_cancel': 15000,
    'session_no_show': 25000,
  };

  Map<String, Object?>? _fee(String phone, String name) => switch (phone == lateFeesPhone ? lateFees[name] ?? 0 : 0) {
    0 => null,
    final minor => _money(minor),
  };

  /// `late_cancel_fee` and `no_show_fee` of a `class` or a `session`.
  Map<String, Object?> _feesJson(String phone, String kind) => {
    'late_cancel_fee': _fee(phone, '${kind}_late_cancel'),
    'no_show_fee': _fee(phone, '${kind}_no_show'),
  };

  /// Why a late cancel can't go through as asked: the member hasn't agreed
  /// to what it costs. Null when they have, as [request]'s `fee`.
  ResponseBody? _feeRefusal(_Request request, Map<String, Object?> fee) {
    final minor = fee['amount_minor']! as int;
    final text = '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';
    if (request.body['fee'] == text) return null;
    final reason = 'It is too late to cancel free. Cancelling now costs $text ETB.';
    return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'fee': [reason]});
  }

  /// The invoice a late cancel costs, due in 7 days.
  void _chargeLateCancel(String phone, String gym, Map<String, Object?> branch, String what, Map<String, Object?> fee) {
    final invoices = _invoicesFor(phone, gym);
    final number = invoices.fold(0, (most, invoice) => max(most, int.parse(invoice.number.split('-').last))) + 1;
    invoices.insert(
      0,
      _Invoice(
        id: 300 + number,
        number: 'INV-$number',
        issuedOn: _today,
        dueOn: _today.add(const Duration(days: 7)),
        branch: branch,
        lines: [('Late cancel: $what', 1, fee['amount_minor']! as int)],
      ),
    );
  }

  /// "Yoga, 14 Oct 10:00".
  static String _bookedText(String what, DateTime at) =>
      '$what, ${at.day} ${_monthNames[at.month - 1]} ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}';
  static const _monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  /// A promo code: 10% off Monthly and Quarterly, not Annual. [usedCode]
  /// is one the member has used; any other code doesn't exist.
  static const promoCode = 'NEWYEAR';
  static const usedCode = 'USED';

  /// Codes the gym gave [classesPhone] alone (ADR 0061): 15% off anything,
  /// ending in 20 days, and 200 ETB off a class pass, ending in 5. Anyone
  /// else typing one is told it is for another member.
  static const memberCode = 'ABEBE15';
  static const passCode = 'PASS200';

  /// Earned by [referralsPhone] for a friend: 300 ETB off anything, ending in
  /// 88 days.
  static const friendCode = 'GIFT-7K2QXM';

  /// Each code: percent off, or minor units off; whether it covers plans,
  /// training and class passes; the member it was given to; days to its end.
  static const _codes = <String, (int?, int?, bool, bool, bool, String?, int?)>{
    promoCode: (10, null, true, false, false, null, null),
    memberCode: (15, null, true, true, true, classesPhone, 20),
    passCode: (null, 20000, false, false, true, classesPhone, 5),
    friendCode: (null, 30000, true, true, true, referralsPhone, 88),
  };

  static const _tokenPrefix = 'fake-token:';
  static const _maxWrongCodes = 5;

  final Duration latency;
  final DateTime Function() _now;
  final _random = Random();
  final _wrongCodes = <String, int>{};

  /// Phone number to its signed-in devices.
  final _devices = <String, List<_Device>>{};

  /// `phone|gym|device` to that device's QR credential.
  final _credentials = <String, _Credential>{};

  /// `phone|gym` to what was bought there in this session.
  final _heldPlans = <String, _HeldPlan>{};

  /// Each number's photo, as a data link the app can show offline.
  final _photos = <String, String>{};
  var _nextFreezeId = 100;

  /// `phone|gym` to what is owed on the membership there, in minor units.
  /// [endingSoonPhone] owes for its renewal until it pays.
  /// [partsPhone] owes two parts of three.
  final _owed = <String, int>{'$endingSoonPhone|bole-iron-gym': 150000, '$partsPhone|bole-iron-gym': 260000};

  /// `phone|gym` to the receipts there, newest first.
  final _receipts = <String, List<Map<String, Object?>>>{};

  /// Payment links by id.
  final _links = <int, _Link>{};

  /// `phone|gym` to the member's training there, newest first.
  final _trainings = <String, List<_Training>>{};
  var _nextSessionId = 900;

  /// `phone|gym` to the member's measurements and goals there.
  final _progress = <String, FakeProgress>{};
  var _nextMeasurementId = 320;
  var _nextGoalId = 50;

  /// `phone|gym` to the timetable there and the member's places.
  final _timetables = <String, _Timetable>{};
  var _nextClassBookingId = 810;

  /// `phone|gym` to the member's class passes there, newest first.
  final _classPasses = <String, List<_ClassPass>>{};

  /// `phone|gym` to the invoices the gym raised there, newest first.
  final _invoices = <String, List<_Invoice>>{};

  /// `phone|gym` to the member's notifications there, newest first.
  final _notifications = <String, List<Map<String, Object?>>>{};
  final _notificationPreferences = <String, Map<String, bool>>{};
  var _testPushes = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await Future<void>.delayed(latency);
    final request = _Request(options);
    // The picture has to be read first, so its upload is answered here.
    if (options.method == 'PUT' && request.path == '/me/photo') {
      final phone = _phoneOf(request);
      if (phone == null) return _error(401, 'UNAUTHENTICATED', 'Unauthenticated.', request);
      return _savePhoto(request, options, phone);
    }
    return switch ((options.method, request.path)) {
      ('GET', '/app-config') => _json(200, {
        'data': {
          'min_supported_build': 1,
          'latest_build': 1,
          'update_url': 'https://play.google.com/store/apps/details?id=com.volt.member',
          'maintenance': {'active': false, 'message': null},
        },
      }),
      ('POST', '/auth/sms-codes') => _requestCode(request),
      ('POST', '/auth/sms-tokens') => _verifyCode(request),
      ('GET', '/me') => _signedIn(request, (phone) => _json(200, {
        'data': {'user': _user(phone), 'staff': <Object?>[]},
      })),
      ('GET', '/me/gyms') => _signedIn(request, (phone) => _json(200, {'data': _gyms(phone)})),
      ('DELETE', '/auth/tokens/current') => _signedIn(request, (phone) {
        _revokeDevice(phone, request.deviceId, 'signed_out');
        return _noContent();
      }),
      ('GET', '/dashboard') => _inGym(request, _dashboard),
      ('GET', '/check-ins') => _inGym(request, (phone, gym) => _attendance(request, phone, gym)),
      ('POST', '/access-credential') => _inGym(request, (phone, gym) => _issueCredential(request, phone, gym)),
      ('GET', '/access-credential') => _inGym(request, (phone, gym) => _currentCredential(request, phone, gym)),
      ('GET', '/me/devices') => _signedIn(request, (phone) => _listDevices(request, phone)),
      ('GET', '/branches') => _inGym(request, (phone, gym) => _json(200, {'data': _branchesWithHours(gym)})),
      ('GET', '/memberships') => _inGym(request, (phone, gym) => _json(200, {'data': _allMemberships(phone, gym)})),
      ('GET', '/plans') => _inGym(request, (phone, gym) {
        final code = request.query['promo_code'];
        if (code != null && code.isNotEmpty) {
          if (_codeRefusal(code, phone) case final reason?) {
            return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
          }
        }
        return _json(200, {'data': _plans(phone, gym, code: code)});
      }),
      ('POST', final path) when _purchase.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _buyPlan(request, phone, gym, _purchase.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _payMembership.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _payWhatIsOwed(request, phone, gym, _payMembership.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _freezeMembership.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _freeze(request, phone, gym, _freezeMembership.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _endFreeze.hasMatch(path) => _inGym(request, (phone, gym) {
        final match = _endFreeze.firstMatch(path)!;
        return _endFreezeEarly(request, phone, gym, match.group(1)!, int.parse(match.group(2)!));
      }),
      ('GET', final path) when _paymentLink.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _linkAsItStands(request, phone, gym, _paymentLink.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _checkLink.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _checkWithChapa(request, phone, gym, _checkLink.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/invoices') => _inGym(
        request,
        (phone, gym) => _json(200, {'data': [for (final invoice in _invoicesFor(phone, gym)) invoice.toJson(_today)]}),
      ),
      ('GET', final path) when _invoice.hasMatch(path) => _inGym(request, (phone, gym) {
        final invoice = _invoiceOf(phone, gym, _invoice.firstMatch(path)!.group(1)!);
        return invoice == null ? _error(404, 'NOT_FOUND', 'Not found.', request) : _json(200, {'data': invoice.toJson(_today)});
      }),
      ('POST', final path) when _payInvoice.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _payInvoiceOwed(request, phone, gym, _payInvoice.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/training') => _inGym(
        request,
        (phone, gym) => _json(200, {
          'data': [for (final training in _trainingsFor(phone, gym)) training.toJson(this, phone)],
        }),
      ),
      ('GET', '/training-packages') => _inGym(request, (phone, gym) => _trainingShop(request, phone, gym)),
      ('POST', final path) when _buyTraining.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _buyTrainingPackage(request, phone, gym, _buyTraining.firstMatch(path)!.group(1)!),
      ),
      ('GET', final path) when _oneTraining.hasMatch(path) => _inGym(request, (phone, gym) {
        final training = _trainingOf(phone, gym, _oneTraining.firstMatch(path)!.group(1)!);
        return training == null
            ? _error(404, 'NOT_FOUND', 'Not found.', request)
            : _json(200, {'data': training.toJson(this, phone, withSessions: true)});
      }),
      ('GET', final path) when _freeTimes.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _trainerFreeTimes(request, phone, gym, _freeTimes.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _askSession.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _askForSession(request, phone, gym, _askSession.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _payTraining.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _payTrainingOwed(request, phone, gym, _payTraining.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _cancelSession.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _cancelTrainingSession(request, phone, gym, _cancelSession.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/classes') => _inGym(
        request,
        (phone, gym) => _json(200, {
          'data': [
            for (final groupClass in _timetableFor(phone, gym).classes)
              if (!groupClass.startsAt.isBefore(_gymNowMinute) &&
                  groupClass.day.isBefore(DateTime(_today.year, _today.month, _today.day + 14)))
                _timetableFor(phone, gym).describe(groupClass),
          ],
        }),
      ),
      ('GET', '/class-bookings') => _inGym(request, (phone, gym) {
        final bookings = _timetableFor(phone, gym).bookings.reversed.toList();
        return _json(200, {
          'data': [for (final booking in bookings) _timetableFor(phone, gym).bookingJson(booking, _gymNowMinute)],
          'meta': {'current_page': 1, 'last_page': 1, 'total': bookings.length},
        });
      }),
      ('POST', final path) when _bookClass.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _bookClassPlace(request, phone, gym, _bookClass.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _cancelClassBooking.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _giveUpPlace(request, phone, gym, _cancelClassBooking.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/class-pass-types') => _inGym(request, (phone, gym) => _classPassShop(request, phone, gym)),
      ('GET', '/promo-codes') => _inGym(request, (phone, gym) => _json(200, {'data': _memberCodes(phone)})),
      ('GET', '/referrals') => _inGym(request, (phone, gym) => _json(200, {'data': _referrals(phone, gym)})),
      ('GET', '/class-passes') => _inGym(
        request,
        (phone, gym) => _json(200, {
          'data': [for (final pass in _classPassesFor(phone, gym)) _classPassJson(phone, gym, pass)],
        }),
      ),
      ('POST', final path) when _buyClassPass.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _buyClassPassType(request, phone, gym, _buyClassPass.firstMatch(path)!.group(1)!),
      ),
      ('POST', final path) when _payClassPass.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _payClassPassOwed(request, phone, gym, _payClassPass.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/progress') => _inGym(
        request,
        (phone, gym) => _json(200, {
          'data': {..._progressFor(phone, gym).overview(), 'can_record': !_hasFewFeatures(phone)},
        }),
      ),
      ('GET', '/measurements') => _inGym(
        request,
        (phone, gym) => _json(200, _progressFor(phone, gym).list(measure: request.query['measure'])),
      ),
      ('POST', '/measurements') => _inGym(request, (phone, gym) => _recordMeasurements(request, phone, gym)),
      ('DELETE', final path) when _oneMeasurement.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _deleteMeasurement(request, phone, gym, _oneMeasurement.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/goals') => _inGym(request, (phone, gym) => _json(200, _progressFor(phone, gym).goalList())),
      ('POST', '/goals') => _inGym(request, (phone, gym) => _setGoal(request, phone, gym)),
      ('POST', final path) when _stopGoal.hasMatch(path) => _inGym(
        request,
        (phone, gym) => _stopGoalOf(request, phone, gym, _stopGoal.firstMatch(path)!.group(1)!),
      ),
      ('GET', '/my-data') => _inGym(request, (phone, gym) => _myData(request, phone, gym)),
      ('GET', '/payments') => _inGym(request, (phone, gym) => _json(200, {
        'data': _receiptsFor(phone, gym),
        'links': {'next': null, 'prev': null},
        'meta': {'current_page': 1, 'last_page': 1, 'per_page': 25, 'total': _receiptsFor(phone, gym).length},
      })),
      ('GET', final path) when _receipt.hasMatch(path) => _inGym(request, (phone, gym) {
        final id = int.parse(_receipt.firstMatch(path)!.group(1)!);
        final receipt = _receiptsFor(phone, gym).where((receipt) => receipt['id'] == id).firstOrNull;
        return receipt == null ? _error(404, 'NOT_FOUND', 'Not found.', request) : _json(200, {'data': receipt});
      }),
      ('POST', final path) when path.startsWith('/dev/fake-chapa/') => _signedIn(
        request,
        (phone) => _fakeCheckout(request, phone, path.substring('/dev/fake-chapa/'.length)),
      ),
      ('GET', '/notifications') => _inGym(request, (phone, gym) => _listNotifications(request, phone, gym)),
      ('POST', '/notifications/read-all') => _inGym(request, (phone, gym) {
        for (final notification in _notificationsFor(phone, gym)) {
          notification['read_at'] ??= _now().toUtc().toIso8601String();
        }
        return _noContent();
      }),
      ('POST', final path) when path.startsWith('/notifications/') && path.endsWith('/read') => _inGym(
        request,
        (phone, gym) => _markRead(request, phone, gym, path.split('/')[2]),
      ),
      ('GET', '/notification-preferences') => _inGym(
        request,
        (phone, gym) => _json(200, {'data': _preferencesFor(phone, gym)}),
      ),
      ('PATCH', '/notification-preferences') => _inGym(
        request,
        (phone, gym) => _updatePreferences(request, phone, gym),
      ),
      ('PUT', '/me/push-token') => _signedIn(request, (phone) => _savePushToken(request, phone)),
      ('DELETE', '/me/photo') => _signedIn(request, (phone) {
        _photos.remove(phone);
        return _noContent();
      }),
      ('PUT', '/me/language') => _signedIn(request, (_) {
        final language = request.body['language'];
        if (language != 'am' && language != 'en') {
          return _error(422, 'VALIDATION_FAILED', 'The selected language is invalid.', request, errors: {
            'language': ['The selected language is invalid.'],
          });
        }
        return _noContent();
      }),
      ('POST', '/dev/fake-push') => _inGym(request, _fakePush),
      ('DELETE', final path) when path.startsWith('/me/devices/') => _signedIn(
        request,
        (phone) => _removeDevice(request, phone, path.substring('/me/devices/'.length)),
      ),
      _ => _error(404, 'NOT_FOUND', 'Not found.', request),
    };
  }

  // Sign-in

  ResponseBody _requestCode(_Request request) {
    final phone = request.body['phone'];
    if (phone is! String || !RegExp(r'^\+251[79]\d{8}$').hasMatch(phone)) {
      return _error(422, 'VALIDATION_FAILED', 'The phone field must be a valid phone number.', request, errors: {
        'phone': ['The phone field must be a valid phone number.'],
      });
    }
    return _json(202, {'message': 'If this number is registered at a gym, a code is on its way by SMS.'});
  }

  ResponseBody _verifyCode(_Request request) {
    final phone = request.body['phone'];
    final code = request.body['code'];
    if (phone is! String || code is! String) {
      return _error(422, 'VALIDATION_FAILED', 'The phone and code fields are required.', request);
    }
    final wrongCodes = _wrongCodes[phone] ?? 0;
    if (wrongCodes >= _maxWrongCodes) {
      return _error(429, 'TOO_MANY_ATTEMPTS', 'Too Many Attempts.', request, retryAfterSeconds: 60);
    }
    if (code != validCode) {
      _wrongCodes[phone] = wrongCodes + 1;
      return _error(422, 'VALIDATION_FAILED', 'The code is wrong or has expired.', request, errors: {
        'code': ['The code is wrong or has expired.'],
      });
    }
    _wrongCodes.remove(phone);
    _registerDevice(phone, {'device_id': request.deviceId, 'device_name': request.body['device_name']});
    return _json(201, {
      'data': {'token': '$_tokenPrefix$phone', 'user': _user(phone)},
    });
  }

  Map<String, Object?> _user(String phone) => {'id': 7, 'name': 'Abebe Kebede', 'email': null, 'phone': phone};

  /// What `GET /me/gyms` lists: every gym where the number is a member.
  List<Map<String, Object?>> _gyms(String phone) => [
    for (final gym in _memberGyms(phone))
      {
        'slug': gym['id'],
        'name': gym['name'],
        'paused': phone == pausedGymPhone || phone == closedGymPhone,
        'closed': phone == closedGymPhone,
        'member': {'id': 7, 'full_name': 'Abebe Kebede', 'photo_url': _photos[phone], 'home_branch': null},
        'membership': null,
        'balance_due': _money(0),
        'features': _hasFewFeatures(phone) ? _fewFeatures : gym['features'],
      },
  ];

  List<Map<String, Object?>> _memberGyms(String phone) => [
    if (phone != noGymPhone) _boleIronGym,
    if (phone == twoGymsPhone) _kazanchisFitClub,
  ];

  // Membership and visits

  ResponseBody _dashboard(String phone, String gym) => _json(200, {
    'data': {
      'membership': switch (_membership(phone, gym)) {
        final membership? => {
          ...membership,
          'frozen_until': switch (_held(phone, gym)?.frozenToday) {
            final freeze? => _iso(_today.add(Duration(days: freeze.end))),
            null => null,
          },
        },
        null => null,
      },
      'next_membership': null,
      'next_part': _nextPart(phone, gym),
      'recent_check_ins': _visits(phone, gym).take(5).toList(),
      'balance_due': _money(
        (_owed[_key(phone, gym)] ?? 0) +
            _invoicesFor(phone, gym).fold(0, (owed, invoice) => owed + invoice.balanceMinor),
      ),
      'open_payment_link': null,
      'unread_notifications': 0,
    },
  });

  /// The check-ins, newest first, 25 a page like Laravel's paginator.
  ResponseBody _attendance(_Request request, String phone, String gym) {
    const perPage = 25;
    final all = _visits(phone, gym);
    final page = max(1, int.tryParse(request.query['page'] ?? '') ?? 1);
    final from = min((page - 1) * perPage, all.length);
    final to = min(from + perPage, all.length);
    final lastPage = max(1, (all.length / perPage).ceil());
    return _json(200, {
      'data': all.sublist(from, to),
      'links': {'next': page < lastPage ? '?page=${page + 1}' : null, 'prev': page > 1 ? '?page=${page - 1}' : null},
      'meta': {'current_page': page, 'last_page': lastPage, 'per_page': perPage, 'total': all.length},
    });
  }

  /// The membership as the API sends it, with what is still owed on it.
  Map<String, Object?>? _membership(String phone, String gym) {
    final held = _held(phone, gym);
    if (held == null) return null;
    String day(int offset) => _iso(_today.add(Duration(days: offset)));
    final owed = _owed[_key(phone, gym)] ?? 0;
    final price = _plans(phone, gym).firstWhere((plan) => plan['name'] == held.name)['price']! as Map<String, Object?>;
    final priceMinor = price['amount_minor']! as int;
    return {
      'id': _membershipId(gym),
      'plan': {'id': _planId(held.name), 'name': held.name},
      'status': held.status == 'active' && held.frozenToday != null ? 'frozen' : held.status,
      'starts_on': day(held.start),
      'ends_on': day(held.end),
      'price': price,
      'amount_paid': _money(max(0, priceMinor - owed)),
      'balance_due': _money(owed),
      ..._partsJson(_membershipParts(phone, gym), owed),
      'valid_at_all_branches': false,
      'branches': _branchesOf(gym),
      ...switch (phone) {
        // A 12-visit pack, 4 used: booked classes hold visits too.
        classesPhone => {
          'visits_remaining': max(0, 8 - _timetableFor(phone, gym).visitsHeld(_gymNowMinute)),
          'visits_held': _timetableFor(phone, gym).visitsHeld(_gymNowMinute),
        },
        _ => {'visits_remaining': null, 'visits_held': 0},
      },
      'freeze_days_allowed': held.freezeDaysAllowed,
      'freeze_days_used': held.freezeDaysUsed,
      'freeze_days_left': max(0, held.freezeDaysAllowed - held.freezeDaysUsed),
      'freezes': [
        for (final freeze in held.freezes)
          {
            'id': freeze.id,
            'starts_on': day(freeze.start),
            'ends_on': day(freeze.end),
            'days': freeze.days,
            'frozen_in_app': freeze.inApp,
          },
      ],
      'sold_in_app': false,
      'cancelled_at': null,
      'changed_to': null,
      'changed_from': _changedPlans(phone, gym) ? _changedPlan(gym, 'Monthly', -15, -4, id: _membershipId(gym) - 1) : null,
      'unused_value': null,
      'left_to_refund': _money(0),
      'open_payment_link': null,
    };
  }

  /// [changedPlanPhone], until they buy another plan.
  bool _changedPlans(String phone, String gym) =>
      phone == changedPlanPhone && !_heldPlans.containsKey(_key(phone, gym)) && gym == _boleIronGym['id'];

  /// The membership on the other side of a change of plan, in short.
  Map<String, Object?> _changedPlan(String gym, String name, int start, int end, {required int id}) => {
    'id': id,
    'plan': {'id': _planId(name), 'name': name},
    'starts_on': _iso(_today.add(Duration(days: start))),
    'ends_on': _iso(_today.add(Duration(days: end))),
  };

  /// Every membership, newest first: one coming after an ending-soon plan,
  /// the current one, and last month's, expired and paid.
  List<Map<String, Object?>> _allMemberships(String phone, String gym) {
    final current = _membership(phone, gym);
    final held = _held(phone, gym);
    if (current == null || held == null) return const [];
    String day(int offset) => _iso(_today.add(Duration(days: offset)));
    final price = current['price']! as Map<String, Object?>;
    Map<String, Object?> other(int id, String status, int start, int end, {required bool paid}) => {
      ...current,
      'id': id,
      'status': status,
      'starts_on': day(start),
      'ends_on': day(end),
      'amount_paid': paid ? price : _money(0),
      'balance_due': paid ? _money(0) : price,
      'due_now': paid ? _money(0) : price,
      'parts': const <Object?>[],
      'freezes': const <Object?>[],
      'freeze_days_used': 0,
      'freeze_days_left': held.freezeDaysAllowed,
    };
    return [
      if (phone == endingSoonPhone) other(_membershipId(gym) + 1, 'upcoming', held.end + 1, held.end + 30, paid: false),
      current,
      if (_changedPlans(phone, gym))
        // 12 of Monthly's 30 days used.
        {
          ...other(_membershipId(gym) - 1, 'expired', -15, -4, paid: true),
          'plan': {'id': _planId('Monthly'), 'name': 'Monthly'},
          'price': _money(150000),
          'amount_paid': _money(60000),
          'changed_to': _changedPlan(gym, held.name, held.start, held.end, id: _membershipId(gym)),
          'changed_from': null,
          'unused_value': _money(90000),
        }
      else
        other(_membershipId(gym) - 1, 'expired', held.start - 30, held.start - 1, paid: true),
    ];
  }

  static int _membershipId(String gym) => gym == _kazanchisFitClub['id'] ? 202 : 101;

  List<Map<String, Object?>> _branchesOf(String gym) =>
      gym == _kazanchisFitClub['id'] ? [_kazanchisBranch] : [_boleBranch, _megenagnaBranch];

  static String _key(String phone, String gym) => '$phone|$gym';

  /// The gym's branches by name, with their weeks: Bole opens Monday to
  /// Saturday 06:00 to 22:00 and Sunday 08:00 to 14:00, Megenagna has no
  /// hours (always open), Kazanchis Monday to Saturday 05:30 to 21:00.
  List<Map<String, Object?>> _branchesWithHours(String gym) {
    Map<String, Object?> day(int weekday, String opens, String closes) =>
        {'weekday': weekday, 'opens_at': opens, 'closes_at': closes};
    final weekdays = [for (var weekday = 1; weekday <= 6; weekday++) weekday];
    final hours = <Object?, List<Map<String, Object?>>>{
      _boleBranch['id']: [for (final weekday in weekdays) day(weekday, '06:00', '22:00'), day(7, '08:00', '14:00')],
      _megenagnaBranch['id']: const [],
      _kazanchisBranch['id']: [for (final weekday in weekdays) day(weekday, '05:30', '21:00')],
    };
    // Bole closes tomorrow for Timket, every year on Tir 11, and keeps
    // short hours in five days.
    final closures = <Object?, List<Map<String, Object?>>>{
      _boleBranch['id']: [
        {
          'id': 41,
          'branch_id': _boleBranch['id'],
          'starts_on': _iso(_today.add(const Duration(days: 1))),
          'ends_on': _iso(_today.add(const Duration(days: 1))),
          'reason': 'Timket',
          'opens_at': null,
          'closes_at': null,
          'repeats_yearly': true,
          'ethiopian_date': 'Tir 11',
        },
        {
          'id': 42,
          'branch_id': _boleBranch['id'],
          'starts_on': _iso(_today.add(const Duration(days: 5))),
          'ends_on': _iso(_today.add(const Duration(days: 5))),
          'reason': 'Staff training',
          'opens_at': '08:00',
          'closes_at': '12:00',
          'repeats_yearly': false,
          'ethiopian_date': null,
        },
      ],
    };
    return [
      for (final branch in _branchesOf(gym)..sort((a, b) => '${a['name']}'.compareTo('${b['name']}')))
        {...branch, 'opening_hours': hours[branch['id']], 'closures': closures[branch['id']] ?? const <Object?>[]},
    ];
  }

  /// The member's plan at [gym], in days from today: what they bought here
  /// in this session, or what their number starts with.
  _HeldPlan? _held(String phone, String gym) {
    if (_heldPlans['$phone|$gym'] case final bought?) return bought;
    if (gym == _kazanchisFitClub['id']) return const _HeldPlan('Quarterly', -26, 64);
    return switch (phone) {
      endingSoonPhone => const _HeldPlan('Monthly', -27, 3),
      expiredPhone => const _HeldPlan('Monthly', -36, -6, status: 'expired'),
      changedPlanPhone => const _HeldPlan('Quarterly', -3, 86),
      partsPhone => const _HeldPlan('Quarterly', -33, 56),
      frozenPhone => const _HeldPlan('Monthly', -10, 30, freezeDaysAllowed: 10, freezes: [_Freeze(31, 0, 7)]),
      noPlanPhone => null,
      _ => const _HeldPlan('Monthly', -12, 18),
    };
  }

  /// A few weeks of morning visits, newest first, with one late-night scan
  /// the gym turned away.
  List<Map<String, Object?>> _visits(String phone, String gym) {
    if (phone == noPlanPhone) return const [];
    final branches = _branchesOf(gym);
    final today = _today;
    final visits = <Map<String, Object?>>[];
    for (var i = 0, daysAgo = 0; i < 26; i++, daysAgo += (i % 3 == 0) ? 2 : 1) {
      if (phone == frozenPhone && daysAgo < 3) continue;
      final lateNight = i == 3;
      final at = DateTime(today.year, today.month, today.day - daysAgo, lateNight ? 22 : 6, lateNight ? 40 : (5 + i * 7) % 60);
      final expired = phone == expiredPhone && daysAgo < 6;
      visits.add({
        'id': 900 + i,
        'decision': lateNight || expired ? 'deny' : 'allow',
        'reason_code': expired ? 'MEMBERSHIP_EXPIRED' : (lateNight ? 'OUTSIDE_HOURS' : null),
        'method': 'qr',
        'checked_in_at': at.toUtc().toIso8601String(),
        'branch': branches[i % branches.length],
      });
    }
    return visits;
  }

  // QR credentials

  ResponseBody _issueCredential(_Request request, String phone, String gym) {
    // One active phone per member and gym: the newest one wins.
    for (final MapEntry(:key, :value) in _credentials.entries) {
      if (key.startsWith('$phone|$gym|') && value.status == 'active') {
        value
          ..status = 'revoked'
          ..reason = 'replaced';
      }
    }
    final credential = _Credential(id: _ulid(), secret: _hex(32));
    _credentials['$phone|$gym|${request.deviceId}'] = credential;
    return _json(201, {
      'data': {
        'credential_id': credential.id,
        'algorithm': 'GQ1',
        'status': 'active',
        'revoked_reason': null,
        'issued_at': _now().toUtc().toIso8601String(),
        // Base64 of the 32 bytes, as the API sends it.
        'secret': base64.encode([
          for (var i = 0; i < credential.secret.length; i += 2) int.parse(credential.secret.substring(i, i + 2), radix: 16),
        ]),
      },
    });
  }

  ResponseBody _currentCredential(_Request request, String phone, String gym) {
    final credential = _credentials['$phone|$gym|${request.deviceId}'];
    if (credential == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    return _json(200, {
      'data': {
        'credential_id': credential.id,
        'algorithm': 'GQ1',
        'status': credential.status,
        'revoked_reason': credential.reason,
        'issued_at': _now().toUtc().toIso8601String(),
      },
    });
  }

  // Billing and Chapa

  static final _purchase = RegExp(r'^/plans/(\d+)/purchase$');
  static final _payMembership = RegExp(r'^/memberships/(\d+)/payment-link$');
  static final _freezeMembership = RegExp(r'^/memberships/(\d+)/freezes$');
  static final _endFreeze = RegExp(r'^/memberships/(\d+)/freezes/(\d+)/end$');
  static final _paymentLink = RegExp(r'^/payment-links/(\d+)$');
  static final _checkLink = RegExp(r'^/payment-links/(\d+)/check$');
  static final _receipt = RegExp(r'^/payments/(\d+)$');
  static final _invoice = RegExp(r'^/invoices/(\d+)$');
  static final _oneTraining = RegExp(r'^/training/(\d+)$');
  static final _freeTimes = RegExp(r'^/training/(\d+)/free-times$');
  static final _askSession = RegExp(r'^/training/(\d+)/sessions$');
  static final _payTraining = RegExp(r'^/training/(\d+)/payment-link$');
  static final _buyTraining = RegExp(r'^/training-packages/(\d+)/purchase$');
  static final _cancelSession = RegExp(r'^/training-sessions/(\d+)/cancel$');
  static final _bookClass = RegExp(r'^/classes/(\d+)/book$');
  static final _oneMeasurement = RegExp(r'^/measurements/(\d+)$');
  static final _stopGoal = RegExp(r'^/goals/(\d+)/stop$');
  static final _buyClassPass = RegExp(r'^/class-pass-types/(\d+)/purchase$');
  static final _payClassPass = RegExp(r'^/class-passes/(\d+)/payment-link$');
  static final _cancelClassBooking = RegExp(r'^/class-bookings/(\d+)/cancel$');
  static final _payInvoice = RegExp(r'^/invoices/(\d+)/payment-link$');

  /// `phone|CODE` for the codes used once paid for: a member's own code
  /// is used once, then gone.
  final _usedCodes = <String>{};

  /// Why [phone] can't use [code], as the API says it, or null.
  String? _codeRefusal(String code, String phone) {
    final upper = code.trim().toUpperCase();
    final known = _codes[upper];
    return switch (known) {
      _ when upper == usedCode || _usedCodes.contains('$phone|$upper') => 'You have already used this code.',
      null => "This code doesn't exist.",
      (_, _, _, _, _, final member?, _) when member != phone => 'This promo code is for another member.',
      _ => null,
    };
  }

  /// The price of [name] with [code], if the code covers it as [kind]
  /// (`plan`, `training` or `class_pass`). NEWYEAR leaves Annual out.
  static int? _withCode(String code, String kind, String name, int listMinor) {
    final upper = code.trim().toUpperCase();
    final (percent, minorOff, plans, training, passes, _, _) = _codes[upper]!;
    final covers = switch (kind) {
      'training' => training,
      'class_pass' => passes,
      _ => plans && !(upper == promoCode && name == 'Annual'),
    };
    if (!covers) return null;
    return percent != null ? listMinor * (100 - percent) ~/ 100 : max(0, listMinor - minorOff!);
  }

  /// [phone]'s own codes they can still use, soonest ending first.
  List<Map<String, Object?>> _memberCodes(String phone) => [
    for (final MapEntry(key: code, value: (percent, minorOff, plans, training, passes, member, days))
        in _codes.entries.toList()..sort((a, b) => (a.value.$7 ?? 999).compareTo(b.value.$7 ?? 999)))
      if (member == phone && !_usedCodes.contains('$phone|$code'))
        {
          'id': 90 + code.length,
          'code': code,
          'discount': percent != null ? '$percent%' : '${minorOff! ~/ 100}',
          'starts_on': null,
          'ends_on': days == null ? null : _iso(_today.add(Duration(days: days))),
          'covers_plans': plans,
          'training_cover': training ? 'all' : 'none',
          'class_passes_cover': passes ? 'all' : 'none',
        },
  ];

  /// Refer a friend: 300 ETB off for a friend who joins Bole Iron Gym, and
  /// 10% off for the friend. Kazanchis gives nothing for it.
  Map<String, Object?> _referrals(String phone, String gym) {
    final on = gym == _boleIronGym['id'] && !_hasFewFeatures(phone);
    final code = _inviteCode(phone);
    final (sent, joined, rewarded) = on && phone == referralsPhone ? (3, 2, 1) : (0, 0, 0);
    return {
      'on': on,
      'code': code,
      'link': phone == noJoinPagePhone ? null : 'https://gym.example.com/join/$gym?ref=$code',
      'you_get': on ? {'discount': '300', 'days': 90} : null,
      'friend_gets': on ? {'discount': '10%', 'days': 30} : null,
      'friends': {'sent': sent, 'joined': joined, 'rewarded': rewarded},
    };
  }

  /// The same for a phone every time, in the API's letters and digits.
  static String _inviteCode(String phone) {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    var left = int.parse(phone.substring(4)) * 7919;
    return [
      for (var index = 0; index < 6; index++)
        () {
          final letter = letters[left % letters.length];
          left ~/= letters.length;
          return letter;
        }(),
    ].join();
  }

  /// The code from a purchase's body: refused, or not for this [kind].
  ResponseBody? _refuseCode(_Request request, String phone, String? code, String kind, Map<String, Object?> priced) {
    if (code == null) return null;
    final reason =
        _codeRefusal(code, phone) ??
        (priced['price_with_code'] == null
            ? switch (kind) {
                'training' => "This code can't be used for this training.",
                'class_pass' => "This code can't be used for this class pass.",
                _ => "This code can't be used for this plan.",
              }
            : null);
    return reason == null ? null : _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
  }

  /// What [phone] pays for [name] instead of [listMinor], with why: the
  /// Student group's 20% off, or [code]'s 10% on Monthly and Quarterly,
  /// whichever is lower, never both. `your_price` is null at full price.
  Map<String, Object?> _memberPrice(String phone, String name, int listMinor, {String? code, String kind = 'plan'}) {
    final student = phone == studentPhone ? listMinor * 80 ~/ 100 : null;
    final withCode = code != null && _codeRefusal(code, phone) == null ? _withCode(code, kind, name, listMinor) : null;
    final codeName = code?.trim().toUpperCase();
    final (yours, discount) = switch ((student, withCode)) {
      (final s?, final c?) when c < s => (c, {'source': 'promo_code', 'name': codeName}),
      (final s?, _) => (s, {'source': 'discount_group', 'name': 'Student'}),
      (null, final c?) => (c, {'source': 'promo_code', 'name': codeName}),
      _ => (null, null),
    };
    return {
      'price_with_code': withCode == null ? null : _money(withCode),
      'your_price': yours == null ? null : _money(yours),
      'your_discount': discount,
    };
  }

  /// The plans on sale, cheapest first, with the dates each would run if
  /// bought now: from the day after the member's plan ends, or today.
  List<Map<String, Object?>> _plans(String phone, String gym, {String? code}) {
    final held = _held(phone, gym);
    final startsIn = held != null && held.status != 'expired' && held.end >= 0 ? held.end + 1 : 0;
    Map<String, Object?> plan(String name, int days, int priceMinor) => {
      'id': _planId(name),
      'name': name,
      'description': null,
      'price': _money(priceMinor),
      'duration': {'count': days, 'unit': 'day'},
      ..._memberPrice(phone, name, priceMinor, code: code),
      'freeze_days_allowed': 7,
      'valid_at_all_branches': true,
      'starts_on': _iso(_today.add(Duration(days: startsIn))),
      'ends_on': _iso(_today.add(Duration(days: startsIn + days - 1))),
    };
    return gym == _kazanchisFitClub['id']
        ? [plan('Monthly', 30, 180000), plan('Quarterly', 90, 500000)]
        : [plan('Monthly', 30, 150000), plan('Quarterly', 90, 400000), plan('Annual', 365, 1400000)];
  }

  /// Money as the API sends it.
  static Map<String, Object?> _money(int amountMinor) => {
    'amount_minor': amountMinor,
    'currency': 'ETB',
    'formatted': _birr(amountMinor),
  };

  /// Like the receipts: "4,000.00 ETB".
  static String _birr(int amountMinor) {
    final whole = '${amountMinor ~/ 100}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
    return '$whole.${(amountMinor % 100).toString().padLeft(2, '0')} ETB';
  }

  static int _planId(String name) => switch (name) {
    'Monthly' => 11,
    'Quarterly' => 12,
    _ => 13,
  };

  /// Receipts, newest first: every member but [noPlanPhone] paid for their
  /// plan when it started.
  List<Map<String, Object?>> _receiptsFor(String phone, String gym) => _receipts.putIfAbsent(_key(phone, gym), () {
    if (phone == noPlanPhone) return [];
    if (_changedPlans(phone, gym)) {
      DateTime day(int offset) => _today.add(Duration(days: offset));
      // What was moved is two receipts, off one plan and onto the other.
      return [
        _receiptFor(gym, 'R-2026-0153', 'Quarterly', 310000, day(-3)),
        _receiptFor(gym, 'R-2026-0152', 'Quarterly', 90000, day(-3))
          ..['method'] = 'plan_change'
          ..['reference'] = null,
        _receiptFor(gym, 'R-2026-0151', 'Monthly', 90000, day(-3))
          ..['type'] = 'refund'
          ..['method'] = 'plan_change'
          ..['reference'] = null,
        _receiptFor(gym, 'R-2026-0142', 'Monthly', 150000, day(-15)),
      ];
    }
    if (phone == partsPhone && gym == _boleIronGym['id']) {
      return [_receiptFor(gym, 'R-2026-0131', 'Quarterly', 140000, _today.subtract(const Duration(days: 33)))];
    }
    final invoiceReceipts = [
      for (final invoice in _invoicesFor(phone, gym))
        for (final paid in invoice.payments) _invoiceReceipt(gym, invoice, paid.$1, paid.$2, paid.$3),
    ];
    final paidDaysAgo = phone == expiredPhone ? 36 : 12;
    final receipt = _receiptFor(gym, 'R-2026-0142', 'Monthly', 150000, _today.subtract(Duration(days: paidDaysAgo)));
    // The expired member was brought in with the gym's members, so their
    // plan was paid before the gym joined the platform (ADR 0044).
    if (phone == expiredPhone) {
      receipt
        ..['method'] = 'brought_in'
        ..['reference'] = null;
    }
    return [...invoiceReceipts, receipt]
      ..sort((a, b) => (b['paid_on']! as String).compareTo(a['paid_on']! as String));
  });

  var _receiptCount = 0;

  Map<String, Object?> _receiptFor(String gym, String number, String planName, int amountMinor, DateTime paidOn) => {
    'id': 500 + _receiptCount++,
    'receipt_number': number,
    'type': 'payment',
    'amount': _money(amountMinor),
    'method': 'chapa',
    'reference': 'CH${_ulid().substring(16)}',
    'paid_on': _iso(paidOn),
    'branch': _branchesOf(gym).first,
    'membership': {
      'id': _membershipId(gym),
      'plan': {'id': _planId(planName), 'name': planName},
    },
    'voided': false,
  };

  /// A receipt for a payment on [invoice], as `GET payments` gives it.
  Map<String, Object?> _invoiceReceipt(String gym, _Invoice invoice, String number, int amountMinor, DateTime paidOn) => {
    'id': 500 + _receiptCount++,
    'receipt_number': number,
    'type': 'payment',
    'amount': _money(amountMinor),
    'method': 'cash',
    'reference': null,
    'paid_on': _iso(paidOn),
    'branch': _branchesOf(gym).first,
    'membership': null,
    'invoice': {'id': invoice.id, 'number': invoice.number},
    'voided': false,
  };

  /// [invoicesPhone]'s invoices at its first gym; nobody else has any.
  List<_Invoice> _invoicesFor(String phone, String gym) => _invoices.putIfAbsent(_key(phone, gym), () {
    if ((phone != invoicesPhone && phone != lateFeesPhone) || gym != _boleIronGym['id']) return [];
    DateTime day(int offset) => _today.add(Duration(days: offset));
    final branch = _branchesOf(gym).first;
    if (phone == lateFeesPhone) {
      return [
        _Invoice(
          id: 315,
          number: 'INV-15',
          issuedOn: day(-3),
          dueOn: day(4),
          branch: branch,
          lines: [("Didn't come: ${_bookedText('Spinning', day(-3).add(const Duration(hours: 18)))}", 1, lateFees['class_no_show']!)],
        ),
      ];
    }
    return [
      _Invoice(
        id: 312,
        number: 'INV-12',
        issuedOn: day(-2),
        dueOn: day(5),
        branch: branch,
        lines: [('Locker for a month', 1, 30000)],
        repeating: true,
      ),
      _Invoice(
        id: 309,
        number: 'INV-9',
        issuedOn: day(-20),
        dueOn: day(-6),
        branch: branch,
        lines: [('Towel', 2, 5000), ('Padlock', 1, 15000)],
        note: 'Two towels not given back on Tuesday.',
        payments: [('R-2026-0158', 10000, day(-15))],
      ),
      _Invoice(
        id: 304,
        number: 'INV-4',
        issuedOn: day(-40),
        dueOn: day(-33),
        branch: branch,
        lines: [('Lost key', 1, 20000)],
        payments: [('R-2026-0131', 20000, day(-38))],
      ),
    ];
  });

  _Invoice? _invoiceOf(String phone, String gym, String id) =>
      _invoicesFor(phone, gym).where((invoice) => '${invoice.id}' == id).firstOrNull;

  /// The open link for what is owed on an invoice, made if there is none.
  ResponseBody _payInvoiceOwed(_Request request, String phone, String gym, String id) {
    final invoice = _invoiceOf(phone, gym, id);
    if (invoice == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (invoice.balanceMinor <= 0) {
      const reason = 'Nothing is due on this invoice.';
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'invoice': [reason]});
    }
    final open = _links.values.where((link) => _isOpen(link, phone, gym) && link.invoiceId == invoice.id).firstOrNull;
    if (open != null) return _json(200, {'data': open.toJson()});
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: invoice.balanceMinor,
      invoiceId: invoice.id,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  // Personal training

  static const _dawit = {'id': 31, 'name': 'Dawit Tesfaye'};
  static const _hana = {'id': 32, 'name': 'Hana Girma'};

  /// Packages on sale at Bole Iron Gym: (id, name, sessions, days, price).
  static const _packages = [
    (41, '5 sessions', 5, 30, 250000),
    (42, '10 sessions', 10, 60, 450000),
  ];

  /// The gym's clock now: the fake's gyms are all at +03:00.
  DateTime get _gymNow => _now().toUtc().add(const Duration(hours: 3));

  static String _gymIso(DateTime day, int hour, int minute) =>
      '${_iso(day)}T${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:00+03:00';

  ResponseBody _trainingShop(_Request request, String phone, String gym) {
    final code = switch (request.query['promo_code']) {
      final code? when code.isNotEmpty => code,
      _ => null,
    };
    if (code != null) {
      if (_codeRefusal(code, phone) case final reason?) {
        return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
      }
    }
    if (_hasFewFeatures(phone)) return _json(200, {'can_buy': false, 'data': <Object>[]});
    if (gym != _boleIronGym['id']) return _json(200, {'can_buy': true, 'data': <Object>[]});
    return _json(200, {
      'can_buy': true,
      'data': [
        for (final (id, name, sessions, days, priceMinor) in _packages)
          {
            'id': id,
            'name': name,
            'description': sessions == 10 ? 'Our most chosen: twice a week for five weeks.' : null,
            'sessions_count': sessions,
            'valid_days': days,
            'price': _money(priceMinor),
            'price_per_session': _money(priceMinor ~/ sessions),
            ..._memberPrice(phone, name, priceMinor, code: code, kind: 'training'),
            'branches': [
              {..._boleBranch, 'trainers': [_dawit, _hana]},
              {..._megenagnaBranch, 'trainers': [_hana]},
            ],
          },
      ],
    });
  }

  /// [trainingPhone]'s training with Dawit at Bole, and an older one used up;
  /// [partsPhone]'s, paid in parts.
  List<_Training> _trainingsFor(String phone, String gym) => _trainings.putIfAbsent(_key(phone, gym), () {
    if (!const {trainingPhone, partsPhone, lateFeesPhone}.contains(phone) || gym != _boleIronGym['id']) return [];
    final today = DateTime(_today.year, _today.month, _today.day);
    DateTime day(int offset) => today.add(Duration(days: offset));
    _TrainingSession session(int id, int pack, int offset, int hour, String status, {bool inApp = false}) =>
        _TrainingSession(id, pack, day(offset), hour, 0, 60, status, inApp: inApp);
    if (phone == lateFeesPhone) {
      // On the hour, 5 hours from now or a little more.
      final soon = _gymNowMinute.add(const Duration(hours: 5, minutes: 59));
      return [
        _Training(
          id: 608,
          package: {'id': 42, 'name': '10 sessions'},
          trainer: _dawit,
          branch: _boleBranch,
          startsOn: day(-10),
          endsOn: day(50),
          count: 10,
          priceMinor: 450000,
          paidMinor: 450000,
          sessions: [
            session(922, 608, 2, 18, 'booked'),
            _TrainingSession(921, 608, DateTime(soon.year, soon.month, soon.day), soon.hour, 0, 60, 'booked'),
            session(920, 608, -4, 18, 'done'),
          ],
        ),
      ];
    }
    if (phone == partsPhone) {
      return [
        _Training(
          id: 605,
          package: {'id': 42, 'name': '10 sessions'},
          trainer: _hana,
          branch: _boleBranch,
          startsOn: day(-6),
          endsOn: day(53),
          count: 10,
          priceMinor: 450000,
          paidMinor: 250000,
          sessions: [session(911, 605, -2, 17, 'done'), session(910, 605, -5, 17, 'done')],
          parts: [(day(4), 100000), (day(34), 100000)],
        ),
      ];
    }
    return [
      _Training(
        id: 601,
        package: {'id': 42, 'name': '10 sessions'},
        trainer: _dawit,
        branch: _boleBranch,
        startsOn: day(-10),
        endsOn: day(50),
        count: 10,
        priceMinor: 450000,
        paidMinor: 250000,
        sessions: [
          session(906, 601, 4, 7, 'requested', inApp: true),
          session(904, 601, 2, 18, 'booked'),
          session(903, 601, -2, 7, 'declined', inApp: true),
          session(902, 601, -3, 18, 'done'),
          session(901, 601, -6, 18, 'done'),
          session(900, 601, -9, 18, 'done'),
        ],
      ),
      _Training(
        id: 590,
        package: {'id': 41, 'name': '5 sessions'},
        trainer: _hana,
        branch: _megenagnaBranch,
        startsOn: day(-70),
        endsOn: day(-40),
        count: 5,
        priceMinor: 250000,
        paidMinor: 250000,
        sessions: [for (var i = 0; i < 5; i++) session(880 + i, 590, -68 + i * 6, 17, 'done')],
      ),
    ];
  });

  _Training? _trainingOf(String phone, String gym, String id) =>
      _trainingsFor(phone, gym).where((training) => '${training.id}' == id).firstOrNull;

  /// The trainer's free starts that day, every 30 minutes from 07:00 to
  /// 10:00 and 17:00 to 20:00, none on Sundays: within the training's days,
  /// not past, and not over a session asked for or booked.
  List<String> _freeStarts(_Training training, DateTime day, int minutes) {
    if (day.weekday == DateTime.sunday) return [];
    final start = DateTime(training.startsOn.year, training.startsOn.month, training.startsOn.day);
    if (day.isBefore(start) || day.isAfter(training.endsOn)) return [];
    final taken = [
      for (final session in training.sessions)
        if (session.isComing && _sameDay(session.day, day)) (session.startMinute, session.startMinute + session.minutes),
    ];
    final now = _gymNow;
    return [
      for (final (from, to) in const [(7 * 60, 10 * 60), (17 * 60, 20 * 60)])
        for (var at = from; at + minutes <= to; at += 30)
          if (!taken.any((busy) => at < busy.$2 && at + minutes > busy.$1) &&
              DateTime(day.year, day.month, day.day, at ~/ 60, at % 60).isAfter(DateTime(now.year, now.month, now.day, now.hour, now.minute)))
            _gymIso(day, at ~/ 60, at % 60),
    ];
  }

  static bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  ResponseBody _trainerFreeTimes(_Request request, String phone, String gym, String id) {
    final training = _trainingOf(phone, gym, id);
    if (training == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    final date = DateTime.tryParse(request.query['date'] ?? '');
    final minutes = int.tryParse(request.query['minutes'] ?? '');
    if (date == null) return _error(422, 'VALIDATION_FAILED', 'The date field is required.', request);
    if (minutes == null || !_TrainingSession.lengths.contains(minutes)) {
      return _error(422, 'VALIDATION_FAILED', 'The selected minutes is invalid.', request);
    }
    return _json(200, {'data': _freeStarts(training, date, minutes)});
  }

  ResponseBody _askForSession(_Request request, String phone, String gym, String id) {
    final training = _trainingOf(phone, gym, id);
    if (training == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    ResponseBody refuse(String field, String message) =>
        _error(422, 'VALIDATION_FAILED', message, request, errors: {field: [message]});
    final startsAt = request.body['starts_at'];
    final minutes = request.body['minutes'];
    if (minutes is! int || !_TrainingSession.lengths.contains(minutes)) {
      return refuse('minutes', 'The selected minutes is invalid.');
    }
    if (training.leftToBook <= 0) return refuse('training_pack', 'No sessions are left to book on this training.');
    final match = startsAt is String ? RegExp(r'^(\d{4}-\d{2}-\d{2})T(\d{2}):(\d{2})').firstMatch(startsAt) : null;
    if (match == null) return refuse('starts_at', 'The starts at field must be a date and time.');
    final day = DateTime.parse(match[1]!);
    if (!_freeStarts(training, day, minutes).contains(startsAt)) {
      return refuse('starts_at', '${training.trainer['name']} is busy then. Choose another time.');
    }
    final session = _TrainingSession(
      _nextSessionId++,
      training.id,
      day,
      int.parse(match[2]!),
      int.parse(match[3]!),
      minutes,
      'requested',
      inApp: true,
    );
    training.sessions.insert(0, session);
    return _json(201, {'data': session.toJson(this, phone)});
  }

  ResponseBody _cancelTrainingSession(_Request request, String phone, String gym, String id) {
    final training = _trainingsFor(
      phone,
      gym,
    ).where((training) => training.sessions.any((session) => '${session.id}' == id)).firstOrNull;
    final session = training?.sessions.firstWhere((session) => '${session.id}' == id);
    if (training == null || session == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    final fee = session.feeNow(this, phone);
    if (fee != null) {
      if (_feeRefusal(request, fee) case final refusal?) return refusal;
      final what = _bookedText('Training with ${training.trainer['name']}', session.startsAt);
      _chargeLateCancel(phone, gym, training.branch, what, fee);
    } else if (!session.canCancel(_gymNow)) {
      final reason = session.isComing
          ? 'A session can be cancelled in the app up to 12 hours before. Call the gym.'
          : 'This session is not booked.';
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'training_session': [reason]});
    }
    session.status = 'cancelled';
    return _json(200, {'data': session.toJson(this, phone)});
  }

  ResponseBody _payTrainingOwed(_Request request, String phone, String gym, String id) {
    final training = _trainingOf(phone, gym, id);
    if (training == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (training.balanceMinor <= 0) {
      const reason = 'Nothing is due on this training.';
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'training_pack': [reason]});
    }
    final amountMinor = _amountChosen(request, training.parts, training.balanceMinor);
    if (_linkToPayWith(request, phone, gym, amountMinor, (link) => link.trainingId == training.id) case final open?) {
      return _json(200, {'data': open.toJson()});
    }
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: amountMinor,
      trainingId: training.id,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  /// One purchase at a time: another choice cancels the unpaid one.
  ResponseBody _buyTrainingPackage(_Request request, String phone, String gym, String id) {
    final package = _packages.where((package) => '${package.$1}' == id).firstOrNull;
    if (package == null || gym != _boleIronGym['id']) return _error(404, 'NOT_FOUND', 'Not found.', request);
    ResponseBody refuse(String field, String message) =>
        _error(422, 'VALIDATION_FAILED', message, request, errors: {field: [message]});
    final branchId = request.body['branch_id'];
    final trainerId = request.body['trainer_staff_id'];
    if (branchId != 1 && branchId != 2) return refuse('branch_id', 'The selected branch is invalid.');
    final trainer = [_dawit, _hana].where((trainer) => trainer['id'] == trainerId).firstOrNull;
    if (trainer == null || (branchId == 2 && trainer == _dawit)) {
      return refuse('trainer_staff_id', "This trainer doesn't work at that branch.");
    }
    final (packageId, name, _, _, priceMinor) = package;
    final code = request.body['promo_code'] is String ? (request.body['promo_code'] as String).trim().toUpperCase() : null;
    final priced = _memberPrice(phone, name, priceMinor, code: code, kind: 'training');
    if (_refuseCode(request, phone, code, 'training', priced) case final refused?) return refused;
    final usesCode = (priced['your_discount'] as Map<String, Object?>?)?['source'] == 'promo_code';
    for (final link in _links.values.where((link) => _isOpen(link, phone, gym) && link.trainingPackage != null).toList()) {
      if (link.trainingPackage!['id'] == packageId &&
          link.trainer == trainer &&
          link.branchId == branchId &&
          link.promoCode == (usesCode ? code : null)) {
        return _json(200, {'data': link.toJson()});
      }
      link.state = 'cancelled';
    }
    final yours = (priced['your_price'] as Map<String, Object?>?)?['amount_minor'] as int?;
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: yours ?? priceMinor,
      listAmountMinor: yours == null ? null : priceMinor,
      promoCode: usesCode ? code : null,
      trainingPackage: {'id': packageId, 'name': name},
      trainer: trainer,
      branchId: branchId as int,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  // Progress

  /// [trainingPhone]'s progress at Bole Iron Gym: three days measured, the
  /// middle one by Dawit, who set a weight goal; their own waist goal,
  /// reached, and a body fat goal whose day has passed. Empty for anyone else.
  FakeProgress _progressFor(String phone, String gym) => _progress.putIfAbsent(_key(phone, gym), () {
    if ((phone != trainingPhone && phone != fewFeaturesPhone) || gym != _boleIronGym['id']) return FakeProgress(_now);
    final today = DateTime(_today.year, _today.month, _today.day);
    DateTime day(int offset) => today.add(Duration(days: offset));
    return FakeProgress(
      _now,
      measurements: [
        FakeMeasurement(301, day(-60), {'weight': 82.0, 'height': 175.0, 'waist': 92.0}),
        FakeMeasurement(
          302,
          day(-30),
          {'weight': 80.4, 'body_fat': 24.5, 'waist': 90.0},
          note: 'After the first month',
          recordedBy: _dawit,
        ),
        FakeMeasurement(303, day(-5), {'weight': 79.1, 'waist': 88.5}),
      ],
      goals: [
        FakeGoal(40, 'waist', 92.0, 90.0, reachedAt: day(-30)),
        FakeGoal(41, 'weight', 82.0, 76.0, byOn: day(60), setBy: _dawit),
        FakeGoal(42, 'body_fat', 24.5, 22.0, byOn: day(-2)),
      ],
    );
  });

  ResponseBody _refusedProgress(_Request request, FakeRefusal refusal) => _error(
    422,
    'VALIDATION_FAILED',
    refusal.message,
    request,
    errors: {
      refusal.field: [refusal.message],
    },
  );

  ResponseBody _recordMeasurements(_Request request, String phone, String gym) {
    try {
      final measurement = _progressFor(phone, gym).record(
        request.body,
        nextId: () => _nextMeasurementId++,
        onReached: (goal, message) => _notify(
          phone,
          gym,
          'progress_goal_reached',
          'Goal reached',
          message,
          data: {'goal_id': '${goal.id}', 'measure': goal.measure},
        ),
      );
      return _json(201, {'data': measurement.toJson()});
    } on FakeRefusal catch (refusal) {
      return _refusedProgress(request, refusal);
    }
  }

  ResponseBody _deleteMeasurement(_Request request, String phone, String gym, String id) {
    final all = _progressFor(phone, gym).measurements;
    final measurement = all.where((measurement) => '${measurement.id}' == id).firstOrNull;
    if (measurement == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (measurement.recordedBy != null) {
      return _error(403, 'FORBIDDEN', 'Only the staff member who recorded it, an owner or a manager can delete it.', request);
    }
    all.remove(measurement);
    return _noContent();
  }

  ResponseBody _setGoal(_Request request, String phone, String gym) {
    final progress = _progressFor(phone, gym);
    try {
      return _json(201, {'data': progress.goalJson(progress.setGoal(request.body, nextId: () => _nextGoalId++))});
    } on FakeRefusal catch (refusal) {
      return _refusedProgress(request, refusal);
    }
  }

  ResponseBody _stopGoalOf(_Request request, String phone, String gym, String id) {
    final progress = _progressFor(phone, gym);
    final goal = progress.goals.where((goal) => '${goal.id}' == id).firstOrNull;
    if (goal == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    try {
      progress.stop(goal);
      return _json(200, {'data': progress.goalJson(goal)});
    } on FakeRefusal catch (refusal) {
      return _refusedProgress(request, refusal);
    }
  }

  // Group classes

  /// The gym's clock now, to the minute, as a plain [DateTime].
  DateTime get _gymNowMinute {
    final now = _gymNow;
    return DateTime(now.year, now.month, now.day, now.hour, now.minute);
  }

  /// [classesPhone]'s timetable at Bole Iron Gym, [fewFeaturesPhone]'s and
  /// [lateFeesPhone]'s; empty for anyone else.
  _Timetable _timetableFor(String phone, String gym) => _timetables.putIfAbsent(_key(phone, gym), () {
    if (!const {classesPhone, fewFeaturesPhone, lateFeesPhone}.contains(phone) || gym != _boleIronGym['id']) {
      return _Timetable(this, phone, [], []);
    }
    final today = DateTime(_today.year, _today.month, _today.day);
    DateTime day(int offset) => today.add(Duration(days: offset));
    const yoga = {'id': 1, 'name': 'Yoga', 'description': 'Stretch and breathe, for every level. Bring a mat.'};
    const hiit = {'id': 2, 'name': 'HIIT', 'description': 'Short, hard rounds with rests between.'};
    const spinning = {'id': 3, 'name': 'Spinning', 'description': null};
    const zumba = {'id': 4, 'name': 'Zumba', 'description': null};
    const boxing = {'id': 5, 'name': 'Boxing', 'description': 'Pads and gloves are lent at the desk.'};
    const pilates = {'id': 6, 'name': 'Pilates', 'description': null};
    final classes = [
      _GroupClass(
        690,
        spinning,
        day(-3),
        18,
        0,
        45,
        branch: _boleBranch,
        room: 'Studio 1',
        capacity: 12,
        trainer: 'Hana Girma',
      ),
      _GroupClass(
        701,
        yoga,
        day(1),
        7,
        0,
        60,
        branch: _boleBranch,
        room: 'Studio 2',
        capacity: 15,
        others: 9,
        trainer: 'Hana Girma',
      ),
      _GroupClass(
        702,
        hiit,
        day(1),
        18,
        0,
        45,
        branch: _boleBranch,
        room: 'Studio 1',
        capacity: 10,
        others: 10,
        othersWaiting: 2,
        trainer: 'Dawit Tesfaye',
      ),
      _GroupClass(
        703,
        spinning,
        day(2),
        18,
        0,
        45,
        branch: _boleBranch,
        room: 'Studio 1',
        capacity: 12,
        others: 5,
        trainer: 'Hana Girma',
      ),
      _GroupClass(704, zumba, day(2), 19, 0, 60, branch: _boleBranch, capacity: 20, others: 20),
      _GroupClass(
        705,
        pilates,
        day(3),
        18,
        0,
        60,
        branch: _megenagnaBranch,
        capacity: 8,
        others: 2,
        trainer: 'Hana Girma',
        refusal: 'No valid membership or class pass that day includes this class at this branch.',
      ),
      _GroupClass(
        706,
        boxing,
        day(4),
        7,
        0,
        60,
        branch: _boleBranch,
        capacity: 12,
        others: 3,
        trainer: 'Dawit Tesfaye',
        pass: '5 classes',
      ),
      _GroupClass(
        707,
        yoga,
        day(8),
        18,
        0,
        60,
        branch: _boleBranch,
        room: 'Studio 2',
        capacity: 15,
        others: 4,
        trainer: 'Hana Girma',
      ),
    ];
    _GroupClass byId(int id) => classes.firstWhere((groupClass) => groupClass.id == id);
    if (phone == lateFeesPhone) {
      // Two classes too late to give up free: one booked, starting at the
      // next half hour that is 30 minutes away or more, and one an hour
      // after it.
      final now = _gymNowMinute;
      final soon = now.add(Duration(minutes: 30 + (30 - now.minute % 30) % 30));
      _GroupClass at(int id, Map<String, Object?> type, DateTime start) => _GroupClass(
        id,
        type,
        DateTime(start.year, start.month, start.day),
        start.hour,
        start.minute,
        45,
        branch: _boleBranch,
        room: 'Studio 2',
        capacity: 15,
        others: 6,
        trainer: 'Hana Girma',
      );
      classes.addAll([at(708, yoga, soon), at(709, zumba, soon.add(const Duration(hours: 1)))]);
      return _Timetable(this, phone, classes, [
        _ClassBooking(799, byId(690), 'no_show'),
        _ClassBooking(801, byId(701), 'booked'),
        _ClassBooking(808, byId(708), 'booked'),
      ]);
    }
    return _Timetable(this, phone, classes, [
      _ClassBooking(799, byId(690), 'attended'),
      _ClassBooking(801, byId(701), 'booked'),
      _ClassBooking(802, byId(702), 'waiting'),
    ]);
  });

  ResponseBody _bookClassPlace(_Request request, String phone, String gym, String id) {
    final timetable = _timetableFor(phone, gym);
    final groupClass = timetable.classes.where((groupClass) => '${groupClass.id}' == id).firstOrNull;
    if (groupClass == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    ResponseBody refuse(String field, String message) => _error(
      422,
      'VALIDATION_FAILED',
      message,
      request,
      errors: {
        field: [message],
      },
    );
    if (!groupClass.startsAt.isAfter(_gymNowMinute)) return refuse('group_class', 'This class has already started.');
    if (timetable.placeIn(groupClass) != null) {
      return refuse('member_id', 'This member already has a place in this class.');
    }
    if (groupClass.refusal case final refusal?) return refuse('member_id', refusal);
    final clash = timetable.bookings.any(
      (booking) =>
          booking.isComing &&
          booking.groupClass.startsAt.isBefore(groupClass.endsAt) &&
          groupClass.startsAt.isBefore(booking.groupClass.endsAt),
    );
    if (clash) return refuse('member_id', 'This member has another class then.');
    final booking = _ClassBooking(
      _nextClassBookingId++,
      groupClass,
      timetable.placesLeft(groupClass) > 0 ? 'booked' : 'waiting',
      pass: groupClass.pass,
    );
    timetable.bookings.add(booking);
    return _json(201, {'data': timetable.bookingJson(booking, _gymNowMinute)});
  }

  /// A booked place up to 2 hours before, or later for the gym's fee; a
  /// waiting one until it starts. A
  /// freed place goes to the first member waiting.
  ResponseBody _giveUpPlace(_Request request, String phone, String gym, String id) {
    final timetable = _timetableFor(phone, gym);
    final booking = timetable.bookings.where((booking) => '${booking.id}' == id).firstOrNull;
    if (booking == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    final fee = timetable.feeNow(booking, _gymNowMinute);
    if (fee != null) {
      if (_feeRefusal(request, fee) case final refusal?) return refusal;
      final what = _bookedText('${booking.groupClass.type['name']}', booking.groupClass.startsAt);
      _chargeLateCancel(phone, gym, booking.groupClass.branch, what, fee);
    } else if (!booking.canCancel(_gymNowMinute)) {
      final reason = booking.isComing
          ? 'A class can be cancelled in the app up to 2 hours before. Call the gym.'
          : "This place isn't booked.";
      return _error(
        422,
        'VALIDATION_FAILED',
        reason,
        request,
        errors: {
          'class_booking': [reason],
        },
      );
    }
    if (booking.status == 'booked' && booking.groupClass.othersWaiting > 0) {
      booking.groupClass
        ..othersWaiting -= 1
        ..others += 1;
    }
    booking.status = 'cancelled';
    return _json(200, {'data': timetable.bookingJson(booking, _gymNowMinute)});
  }

  // Class passes

  /// Passes on sale at Bole Iron Gym: (id, name, classes, days, price,
  /// the classes it covers or null for every class, its branches).
  static const _passTypes = [
    (61, 'Drop-in', 1, 7, 25000, null, [1, 2]),
    (62, '5 classes', 5, 30, 120000, ['Boxing', 'Spinning'], [1]),
    (63, '10 classes', 10, 60, 200000, null, [1, 2]),
  ];

  ResponseBody _classPassShop(_Request request, String phone, String gym) {
    final code = switch (request.query['promo_code']) {
      final code? when code.isNotEmpty => code,
      _ => null,
    };
    if (code != null) {
      if (_codeRefusal(code, phone) case final reason?) {
        return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
      }
    }
    if (_hasFewFeatures(phone)) return _json(200, {'can_buy': false, 'data': <Object>[]});
    if (gym != _boleIronGym['id']) return _json(200, {'can_buy': true, 'data': <Object>[]});
    return _json(200, {
      'can_buy': true,
      'data': [
        for (final (id, name, classes, days, priceMinor, covers, branches) in _passTypes)
          {
            'id': id,
            'name': name,
            'description': classes == 10 ? 'Our best price a class.' : null,
            'classes_count': classes,
            'valid_days': days,
            'price': _money(priceMinor),
            'price_per_class': _money(priceMinor ~/ classes),
            ..._memberPrice(phone, name, priceMinor, code: code, kind: 'class_pass'),
            'covers_every_class': covers == null,
            'class_types': [
              for (final (index, type) in (covers ?? const <String>[]).indexed) {'id': 5 - index * 2, 'name': type},
            ],
            'branches': [
              for (final branch in [_boleBranch, _megenagnaBranch])
                if (branches.contains(branch['id'])) {'id': branch['id'], 'name': branch['name']},
            ],
          },
      ],
    });
  }

  /// [classesPhone]'s 5 classes pass, half paid, and a drop-in used up;
  /// [partsPhone]'s, the rest of it agreed as one part.
  List<_ClassPass> _classPassesFor(String phone, String gym) => _classPasses.putIfAbsent(_key(phone, gym), () {
    if ((phone != classesPhone && phone != partsPhone) || gym != _boleIronGym['id']) return [];
    final today = DateTime(_today.year, _today.month, _today.day);
    DateTime day(int offset) => today.add(Duration(days: offset));
    if (phone == partsPhone) {
      return [
        _ClassPass(
          id: 55,
          typeId: 62,
          name: '5 classes',
          classTypes: const ['Boxing', 'Spinning'],
          branch: _boleBranch,
          startsOn: day(-3),
          endsOn: day(26),
          count: 5,
          priceMinor: 120000,
          paidMinor: 60000,
          parts: [(day(11), 60000)],
        ),
      ];
    }
    return [
      _ClassPass(
        id: 51,
        typeId: 62,
        name: '5 classes',
        classTypes: const ['Boxing', 'Spinning'],
        branch: _boleBranch,
        startsOn: day(-10),
        endsOn: day(19),
        count: 5,
        used: 2,
        priceMinor: 120000,
        paidMinor: 60000,
      ),
      _ClassPass(
        id: 48,
        typeId: 61,
        name: 'Drop-in',
        branch: _boleBranch,
        startsOn: day(-40),
        endsOn: day(-34),
        count: 1,
        used: 1,
        priceMinor: 25000,
        paidMinor: 25000,
      ),
    ];
  });

  Map<String, Object?> _classPassJson(String phone, String gym, _ClassPass pass) {
    final today = DateTime(_today.year, _today.month, _today.day);
    final booked = _timetableFor(phone, gym).bookings
        .where((booking) => booking.pass == pass.name && booking.status == 'booked' && booking.groupClass.startsAt.isAfter(_gymNowMinute))
        .length;
    return {
      'id': pass.id,
      'name': pass.name,
      'status': pass.used >= pass.count
          ? 'used_up'
          : pass.endsOn.isBefore(today)
          ? 'expired'
          : 'active',
      'classes_count': pass.count,
      'classes_left': pass.count - pass.used,
      'classes_booked': booked,
      'starts_on': _iso(pass.startsOn),
      'ends_on': _iso(pass.endsOn),
      'covers_every_class': pass.classTypes == null,
      'class_types': [
        for (final (index, type) in (pass.classTypes ?? const <String>[]).indexed) {'id': 5 - index * 2, 'name': type},
      ],
      'branch': {'id': pass.branch['id'], 'name': pass.branch['name']},
      'price': _money(pass.priceMinor),
      'amount_paid': _money(pass.paidMinor),
      'balance_due': _money(pass.balanceMinor),
      ..._partsJson(pass.parts, pass.balanceMinor),
    };
  }

  /// One purchase at a time: another choice cancels the unpaid one.
  ResponseBody _buyClassPassType(_Request request, String phone, String gym, String id) {
    final type = _passTypes.where((type) => '${type.$1}' == id).firstOrNull;
    if (type == null || gym != _boleIronGym['id']) return _error(404, 'NOT_FOUND', 'Not found.', request);
    final (typeId, name, _, _, priceMinor, _, branches) = type;
    final branchId = request.body['branch_id'];
    if (branchId is! int || !branches.contains(branchId)) {
      const reason = "This class pass isn't sold at this branch.";
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'branch_id': [reason]});
    }
    final code = request.body['promo_code'] is String ? (request.body['promo_code'] as String).trim().toUpperCase() : null;
    final priced = _memberPrice(phone, name, priceMinor, code: code, kind: 'class_pass');
    if (_refuseCode(request, phone, code, 'class_pass', priced) case final refused?) return refused;
    final usesCode = (priced['your_discount'] as Map<String, Object?>?)?['source'] == 'promo_code';
    for (final link in _links.values.where((link) => _isOpen(link, phone, gym) && link.classPassType != null).toList()) {
      if (link.classPassType!['id'] == typeId && link.branchId == branchId && link.promoCode == (usesCode ? code : null)) {
        return _json(200, {'data': link.toJson()});
      }
      link.state = 'cancelled';
    }
    final yours = (priced['your_price'] as Map<String, Object?>?)?['amount_minor'] as int?;
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: yours ?? priceMinor,
      listAmountMinor: yours == null ? null : priceMinor,
      promoCode: usesCode ? code : null,
      classPassType: {'id': typeId, 'name': name},
      branchId: branchId,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  ResponseBody _payClassPassOwed(_Request request, String phone, String gym, String id) {
    final pass = _classPassesFor(phone, gym).where((pass) => '${pass.id}' == id).firstOrNull;
    if (pass == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (pass.balanceMinor <= 0) {
      const reason = 'Nothing is due on this class pass.';
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'class_pass': [reason]});
    }
    final amountMinor = _amountChosen(request, pass.parts, pass.balanceMinor);
    if (_linkToPayWith(request, phone, gym, amountMinor, (link) => link.classPassId == pass.id) case final open?) {
      return _json(200, {'data': open.toJson()});
    }
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: amountMinor,
      classPassId: pass.id,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  /// Records the receipt, then pays towards the pass or starts the one
  /// bought, from today.
  void _settleClassPass(_Link link, List<Map<String, Object?>> receipts) {
    final passes = _classPassesFor(link.phone, link.gym);
    var pass = passes.where((pass) => pass.id == link.classPassId).firstOrNull;
    if (pass == null) {
      final type = _passTypes.firstWhere((type) => type.$1 == link.classPassType!['id']);
      final today = DateTime(_today.year, _today.month, _today.day);
      pass = _ClassPass(
        id: 70 + passes.length,
        typeId: type.$1,
        name: type.$2,
        classTypes: type.$6,
        branch: link.branchId == 2 ? _megenagnaBranch : _boleBranch,
        startsOn: today,
        endsOn: today.add(Duration(days: type.$4 - 1)),
        count: type.$3,
        priceMinor: link.amountMinor,
      );
      passes.insert(0, pass);
      link.classPassId = pass.id;
    }
    pass.paidMinor += link.amountMinor;
    final receipt = {
      'id': 500 + _receiptCount++,
      'receipt_number': 'R-${_now().year}-${2000 + receipts.length}',
      'type': 'payment',
      'amount': _money(link.amountMinor),
      'method': 'chapa',
      'reference': 'CH${_ulid().substring(16)}',
      'paid_on': _iso(_now()),
      'branch': pass.branch,
      'membership': null,
      'class_pass': {'id': pass.id, 'name': pass.name},
      'voided': false,
    };
    receipts.insert(0, receipt);
    link
      ..state = 'paid'
      ..settled = true
      ..settledAt = _now()
      ..payment = {'id': receipt['id'], 'receipt_number': receipt['receipt_number'], 'paid_on': receipt['paid_on']};
  }

  /// Records the receipt, then pays towards the training or starts the one
  /// bought, from today.
  void _settleTraining(_Link link, List<Map<String, Object?>> receipts) {
    final trainings = _trainingsFor(link.phone, link.gym);
    var training = trainings.where((training) => training.id == link.trainingId).firstOrNull;
    if (training == null) {
      final package = _packages.firstWhere((package) => package.$1 == link.trainingPackage!['id']);
      final today = DateTime(_today.year, _today.month, _today.day);
      training = _Training(
        id: 610 + trainings.length,
        package: {'id': package.$1, 'name': package.$2},
        trainer: link.trainer!,
        branch: link.branchId == 2 ? _megenagnaBranch : _boleBranch,
        startsOn: today,
        endsOn: today.add(Duration(days: package.$4 - 1)),
        count: package.$3,
        priceMinor: link.amountMinor,
        paidMinor: 0,
        sessions: [],
      );
      trainings.insert(0, training);
      link.trainingId = training.id;
    }
    training.paidMinor += link.amountMinor;
    final receipt = {
      'id': 500 + _receiptCount++,
      'receipt_number': 'R-${_now().year}-${2000 + receipts.length}',
      'type': 'payment',
      'amount': _money(link.amountMinor),
      'method': 'chapa',
      'reference': 'CH${_ulid().substring(16)}',
      'paid_on': _iso(_now()),
      'branch': training.branch,
      'membership': null,
      'training_pack': {'id': training.id, 'package': training.package},
      'voided': false,
    };
    receipts.insert(0, receipt);
    link
      ..state = 'paid'
      ..settled = true
      ..settledAt = _now()
      ..payment = {'id': receipt['id'], 'receipt_number': receipt['receipt_number'], 'paid_on': receipt['paid_on']};
  }

  bool _isOpen(_Link link, String phone, String gym) =>
      link.phone == phone && link.gym == gym && link.state != 'cancelled' && !link.settled;

  /// One purchase at a time: choosing another plan cancels the unpaid one.
  ResponseBody _buyPlan(_Request request, String phone, String gym, String planId) {
    final code = request.body['promo_code'] is String ? request.body['promo_code'] as String : null;
    if (code != null) {
      if (_codeRefusal(code, phone) case final reason?) {
        return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
      }
    }
    final plan = _plans(phone, gym, code: code).where((plan) => '${plan['id']}' == planId).firstOrNull;
    if (plan == null) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (code != null && plan['price_with_code'] == null) {
      const reason = "This code can't be used for this plan.";
      return _error(422, 'VALIDATION_FAILED', reason, request, errors: {'promo_code': [reason]});
    }
    for (final link in _links.values.where((link) => _isOpen(link, phone, gym) && link.plan != null).toList()) {
      if (link.plan!['id'] == plan['id'] && link.promoCode == code) return _json(200, {'data': link.toJson()});
      link.state = 'cancelled';
    }
    final price = plan['price']! as Map<String, Object?>;
    final pays = (plan['your_price'] ?? price) as Map<String, Object?>;
    final usesCode = (plan['your_discount'] as Map<String, Object?>?)?['source'] == 'promo_code';
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: pays['amount_minor']! as int,
      listAmountMinor: usesCode ? price['amount_minor']! as int : null,
      promoCode: usesCode ? code!.trim().toUpperCase() : null,
      plan: plan,
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  /// Freezes the member's own membership, with the API's rules: from today
  /// or later, inside the membership, not over another freeze, and within
  /// the freeze days left. The end date moves later by the frozen days.
  ResponseBody _freeze(_Request request, String phone, String gym, String membershipId) {
    final held = _held(phone, gym);
    if ('${_membershipId(gym)}' != membershipId || held == null) {
      return _error(404, 'NOT_FOUND', 'Not found.', request);
    }
    ResponseBody refuse(String field, String message) =>
        _error(422, 'VALIDATION_FAILED', message, request, errors: {field: [message]});
    int? offset(Object? iso) => iso is String ? DateTime.tryParse(iso)?.difference(_today).inDays : null;

    final start = request.body['starts_on'] == null ? 0 : offset(request.body['starts_on']);
    final end = offset(request.body['ends_on']);
    if (start == null) return refuse('starts_on', 'The starts on field must match the format Y-m-d.');
    if (end == null) return refuse('ends_on', 'The ends on field is required.');
    if (held.status != 'active') return refuse('membership', 'This membership has already ended.');
    if (start < 0) return refuse('starts_on', 'A freeze can start today at the earliest.');
    if (end < start) return refuse('ends_on', 'The last day of the freeze can\'t be before its first day.');
    if (start < held.start || start > held.end) {
      return refuse(
        'starts_on',
        'A freeze must start while the membership runs, from ${_longDate(held.start)} to ${_longDate(held.end)}.',
      );
    }
    if (held.freezes.where((freeze) => freeze.start <= end && freeze.end >= start).firstOrNull case final clash?) {
      return refuse(
        'starts_on',
        'This membership is already frozen from ${_longDate(clash.start)} to ${_longDate(clash.end)}.',
      );
    }
    final days = end - start + 1;
    final daysLeft = max(0, held.freezeDaysAllowed - held.freezeDaysUsed);
    if (days > daysLeft) {
      return refuse(
        'ends_on',
        daysLeft > 0
            ? 'This membership can be frozen for $daysLeft more ${daysLeft == 1 ? 'day' : 'days'}.'
            : 'This membership has no freeze days left.',
      );
    }

    _heldPlans[_key(phone, gym)] = held.copyWith(
      end: held.end + days,
      freezes: [...held.freezes, _Freeze(_nextFreezeId++, start, end, inApp: true)],
    );
    return _json(201, {'data': _membership(phone, gym)});
  }

  /// The member is back: a freeze that started ends yesterday, one that
  /// hasn't is cancelled, and the unused days come off the end date.
  ResponseBody _endFreezeEarly(_Request request, String phone, String gym, String membershipId, int freezeId) {
    final held = _held(phone, gym);
    final freeze = held?.freezes.where((freeze) => freeze.id == freezeId).firstOrNull;
    if ('${_membershipId(gym)}' != membershipId || held == null || freeze == null) {
      return _error(404, 'NOT_FOUND', 'Not found.', request);
    }
    if (freeze.end < 0) {
      return _error(422, 'VALIDATION_FAILED', 'This freeze has already ended.', request, errors: {
        'freeze': ['This freeze has already ended.'],
      });
    }
    final started = freeze.start < 0;
    final daysBack = started ? freeze.end + 1 : freeze.days;
    _heldPlans[_key(phone, gym)] = held.copyWith(
      end: held.end - daysBack,
      freezes: [
        for (final other in held.freezes)
          if (other.id != freezeId) other else if (started) _Freeze(other.id, other.start, -1, inApp: other.inApp),
      ],
    );
    return _json(200, {'data': _membership(phone, gym)});
  }

  // Paying in parts (ADR 0077)

  /// The parts of [partsPhone]'s Quarterly, until they buy another plan.
  List<(DateTime, int)> _membershipParts(String phone, String gym) {
    if (phone != partsPhone || gym != _boleIronGym['id'] || _heldPlans.containsKey(_key(phone, gym))) return const [];
    final today = DateTime(_today.year, _today.month, _today.day);
    DateTime day(int offset) => today.add(Duration(days: offset));
    return [(day(-33), 140000), (day(-3), 130000), (day(27), 130000)];
  }

  /// Where each part stands: what is still owed sits on the last ones, as
  /// payments fill them in order.
  List<Map<String, Object?>> _standings(List<(DateTime, int)> parts, int owedMinor) {
    final today = DateTime(_today.year, _today.month, _today.day);
    var left = owedMinor;
    final standings = <Map<String, Object?>>[];
    for (final (index, (dueOn, amountMinor)) in parts.indexed.toList().reversed) {
      final owed = min(left, amountMinor);
      left -= owed;
      standings.insert(0, {
        'number': index + 1,
        'due_on': _iso(dueOn),
        'amount': _money(amountMinor),
        'owed': _money(owed),
        'status': switch (dueOn.compareTo(today)) {
          _ when owed == 0 => 'paid',
          < 0 => 'late',
          0 => 'due_today',
          _ => 'upcoming',
        },
      });
    }
    return standings;
  }

  static int _owedOn(Map<String, Object?> standing) => (standing['owed']! as Map<String, Object?>)['amount_minor']! as int;

  /// Everything late or due today, or else the next part; without parts,
  /// everything owed.
  int _dueNow(List<(DateTime, int)> parts, int owedMinor) {
    final open = _standings(parts, owedMinor).where((part) => part['status'] != 'paid').toList();
    if (open.isEmpty) return owedMinor;
    final due = open.where((part) => part['status'] != 'upcoming').toList();
    return due.isEmpty ? _owedOn(open.first) : due.fold(0, (sum, part) => sum + _owedOn(part));
  }

  Map<String, Object?> _partsJson(List<(DateTime, int)> parts, int owedMinor) => {
    'due_now': _money(_dueNow(parts, owedMinor)),
    'parts': _standings(parts, owedMinor),
  };

  /// The first part with something owed, over everything paid in parts.
  Map<String, Object?>? _nextPart(String phone, String gym) {
    final next = <Map<String, Object?>>[];
    void add(String name, String idKey, int id, List<(DateTime, int)> parts, int owedMinor) {
      final part = _standings(parts, owedMinor).where((part) => part['status'] != 'paid').firstOrNull;
      if (part == null) return;
      next.add({
        'for': name,
        'membership_id': null,
        'training_pack_id': null,
        'class_pass_id': null,
        idKey: id,
        'due_on': part['due_on'],
        'owed': part['owed'],
        'status': part['status'],
        'due_now': _money(_dueNow(parts, owedMinor)),
      });
    }

    add(
      _held(phone, gym)?.name ?? '',
      'membership_id',
      _membershipId(gym),
      _membershipParts(phone, gym),
      _owed[_key(phone, gym)] ?? 0,
    );
    for (final training in _trainingsFor(phone, gym)) {
      add(training.package['name']! as String, 'training_pack_id', training.id, training.parts, training.balanceMinor);
    }
    for (final pass in _classPassesFor(phone, gym)) {
      add(pass.name, 'class_pass_id', pass.id, pass.parts, pass.balanceMinor);
    }
    next.sort((a, b) => (a['due_on']! as String).compareTo(b['due_on']! as String));
    return next.firstOrNull;
  }

  /// What the member chose to pay: what is due now, or everything.
  int _amountChosen(_Request request, List<(DateTime, int)> parts, int owedMinor) =>
      request.body['pay'] == 'due_now' ? _dueNow(parts, owedMinor) : owedMinor;

  /// The open link that [paysThis], if there is one. The member's own link
  /// for another amount than they now chose is cancelled for a new one.
  _Link? _linkToPayWith(_Request request, String phone, String gym, int amountMinor, bool Function(_Link link) paysThis) {
    final open = _links.values.where((link) => _isOpen(link, phone, gym) && paysThis(link)).firstOrNull;
    if (open != null && request.body['pay'] != null && open.amountMinor != amountMinor) {
      open.state = 'cancelled';
      return null;
    }
    return open;
  }

  /// The open link for what is owed on the membership, made if there is none.
  ResponseBody _payWhatIsOwed(_Request request, String phone, String gym, String membershipId) {
    if ('${_membershipId(gym)}' != membershipId || _held(phone, gym) == null) {
      return _error(404, 'NOT_FOUND', 'Not found.', request);
    }
    final owed = _owed[_key(phone, gym)] ?? 0;
    if (owed <= 0) {
      return _error(422, 'VALIDATION_FAILED', 'Nothing is due on this membership.', request, errors: {
        'membership': ['Nothing is due on this membership.'],
      });
    }
    final amountMinor = _amountChosen(request, _membershipParts(phone, gym), owed);
    bool paysThis(_Link link) => link.plan == null && link.membershipId == _membershipId(gym);
    if (_linkToPayWith(request, phone, gym, amountMinor, paysThis) case final open?) {
      return _json(200, {'data': open.toJson()});
    }
    final link = _Link(
      id: 700 + _links.length,
      phone: phone,
      gym: gym,
      amountMinor: amountMinor,
      membershipId: _membershipId(gym),
      createdAt: _now(),
    );
    _links[link.id] = link;
    return _json(201, {'data': link.toJson()});
  }

  ResponseBody _linkAsItStands(_Request request, String phone, String gym, String id) {
    final link = _links[int.parse(id)];
    if (link == null || link.phone != phone || link.gym != gym) return _error(404, 'NOT_FOUND', 'Not found.', request);
    return _json(200, {'data': link.toJson()});
  }

  /// Like asking Chapa: a payment made on the fake checkout is still being
  /// confirmed on the first check, and settles on the next. A declined
  /// payment stays pending, as Chapa never reports it as paid.
  ResponseBody _checkWithChapa(_Request request, String phone, String gym, String id) {
    final link = _links[int.parse(id)];
    if (link == null || link.phone != phone || link.gym != gym) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (link.state == 'paid_on_chapa') {
      link.state = 'confirming';
    } else if (link.state == 'confirming') {
      _settle(link);
      _notify(
        phone,
        gym,
        'payment_succeeded',
        'Payment received',
        '${_birr(link.amountMinor)} received. Thank you!',
        data: {
          'payment_id': '${link.payment!['id']}',
          if (link.invoiceId case final invoiceId?)
            'invoice_id': '$invoiceId'
          else if (link.trainingId case final trainingId?)
            'training_pack_id': '$trainingId'
          else if (link.classPassId case final passId?)
            'class_pass_id': '$passId'
          else
            'membership_id': '${_membershipId(gym)}',
        },
      );
    }
    return _json(200, {'data': link.toJson()});
  }

  /// Stands in for the member paying on Chapa's page. Only the in-app fake
  /// checkout calls it. [paymentFailsPhone]'s payments are declined.
  ResponseBody _fakeCheckout(_Request request, String phone, String path) {
    final parts = path.split('/');
    final link = _links[int.tryParse(parts.first) ?? -1];
    if (link == null || link.phone != phone) return _error(404, 'NOT_FOUND', 'Not found.', request);
    if (parts.last == 'pay' && link.state == 'pending' && phone != paymentFailsPhone) link.state = 'paid_on_chapa';
    return _noContent();
  }

  /// What the API does once Chapa confirms the payment: record the receipt,
  /// and either settle what was owed or start the plan bought.
  void _settle(_Link link) {
    final receipts = _receiptsFor(link.phone, link.gym);
    // A member's own code is used once; shared codes, such as NEWYEAR, stay.
    if (link.promoCode case final code? when _codes[code]?.$6 != null) _usedCodes.add('${link.phone}|$code');
    if (link.trainingId != null || link.trainingPackage != null) {
      _settleTraining(link, receipts);
      return;
    }
    if (link.classPassId != null || link.classPassType != null) {
      _settleClassPass(link, receipts);
      return;
    }
    if (_invoiceOf(link.phone, link.gym, '${link.invoiceId}') case final invoice?) {
      final number = 'R-${_now().year}-${2000 + receipts.length}';
      invoice.payments.add((number, link.amountMinor, _now()));
      final receipt = _invoiceReceipt(link.gym, invoice, number, link.amountMinor, _now())..['method'] = 'chapa';
      receipts.insert(0, receipt);
      link
        ..state = 'paid'
        ..settled = true
        ..settledAt = _now()
        ..payment = {'id': receipt['id'], 'receipt_number': number, 'paid_on': receipt['paid_on']};
      return;
    }
    final held = _held(link.phone, link.gym);
    final planName = (link.plan?['name'] as String?) ?? held?.name ?? 'Monthly';
    final receipt = _receiptFor(link.gym, 'R-${_now().year}-${2000 + receipts.length}', planName, link.amountMinor, _now());
    receipts.insert(0, receipt);
    link
      ..state = 'paid'
      ..settled = true
      ..settledAt = _now()
      ..payment = {'id': receipt['id'], 'receipt_number': receipt['receipt_number'], 'paid_on': receipt['paid_on']};
    if (link.plan case final plan?) {
      final days = (plan['duration']! as Map<String, Object?>)['count']! as int;
      final continues = held != null && held.status != 'expired' && held.end >= 0;
      _heldPlans[_key(link.phone, link.gym)] =
          _HeldPlan(planName, continues ? held.start : 0, (continues ? held.end : -1) + days, freezes: continues ? held.freezes : const []);
      link.membershipId = _membershipId(link.gym);
    } else {
      final key = _key(link.phone, link.gym);
      _owed[key] = max(0, (_owed[key] ?? 0) - link.amountMinor);
    }
  }

  // Notifications

  List<Map<String, Object?>> _notificationsFor(String phone, String gym) =>
      _notifications.putIfAbsent('$phone|$gym', () {
        DateTime at(int daysAgo, int hour, int minute) =>
            DateTime(_today.year, _today.month, _today.day - daysAgo, hour, minute);
        final kazanchis = gym == _kazanchisFitClub['id'];
        final notifications = [
          if (kazanchis)
            _notification(
              'announcement',
              'Spin classes start Monday',
              'Spin classes run at 6:30 and 18:00 on weekdays. Book a bike at the front desk.',
              at(2, 10, 0),
            )
          else
            _notification(
              'announcement',
              'Holiday hours on Saturday',
              'For Meskel, both branches open from 8:00 to 14:00. Happy holiday!',
              at(1, 18, 30),
            ),
          if (phone == endingSoonPhone) ...[
            _notification(
              'membership_expiring',
              'Your plan ends in 3 days',
              'Renew your Monthly plan to keep checking in.',
              at(0, 8, 0),
            ),
            _notification(
              'payment_due',
              'Payment due',
              '1,500.00 ETB is due on your Monthly plan.',
              at(1, 9, 15),
            ),
          ],
          if (phone == trainingPhone && !kazanchis) ...[
            _notification(
              'training_session_booked',
              'Session booked',
              'Dawit booked your session in 2 days at 18:00.',
              at(1, 12, 0),
              data: {'training_pack_id': '601', 'training_session_id': '904'},
            ),
            _notification(
              'training_session_declined',
              "Dawit can't take your session",
              'Ask for another time in the app.',
              at(3, 9, 40),
              read: true,
              data: {'training_pack_id': '601', 'training_session_id': '903'},
            ),
          ],
          if (phone == classesPhone && !kazanchis)
            _notification(
              'class_reminder',
              'Yoga tomorrow at 7:00',
              'Your place is booked at Bole, Studio 2.',
              at(0, 7, 0),
              data: {'group_class_id': '701'},
            ),
          if (phone == invoicesPhone && _invoicesFor(phone, gym).isNotEmpty) ...[
            _notification(
              'invoice_raised',
              'New invoice INV-12',
              'Locker for a month: 300.00 ETB, due in 5 days.',
              at(2, 9, 0),
              data: {'invoice_id': '312'},
            ),
            _notification(
              'invoice_overdue',
              'Invoice INV-9 is overdue',
              '150.00 ETB is still owed. Pay in the app or at the front desk.',
              at(0, 8, 30),
              data: {'invoice_id': '309'},
            ),
          ],
          if (phone == changedPlanPhone)
            _notification(
              'plan_changed',
              'Your plan is now Quarterly',
              "Taken off its price for what you didn't use: 900.00 ETB. Left to pay: 0.00 ETB.",
              at(3, 10, 0),
              data: {'membership_id': '${_membershipId(gym)}'},
            ),
          if (phone == referralsPhone && !kazanchis)
            _notification(
              'referral_rewarded',
              'Your friend joined: 300.00 ETB off',
              'A friend you invited joined Bole Iron Gym. Thank you! Your code $friendCode takes 300.00 ETB off. '
                  'Use it in the app or at the desk.',
              at(2, 13, 0),
              data: {'promo_code_id': '101', 'code': friendCode},
            ),
          if (phone == partsPhone && !kazanchis) ...[
            _notification(
              'part_late',
              'Payment for Quarterly is late',
              'Your part for Quarterly at Bole Iron Gym was due 3 days ago. Still owed on it: 1,300.00 ETB. '
                  'Pay it at the desk or in the app.',
              at(0, 8, 30),
              data: {'agreement_id': '71', 'membership_id': '${_membershipId(gym)}'},
            ),
            _notification(
              'parts_agreed',
              'Paying for 10 sessions in parts',
              'You agreed with Bole Iron Gym to pay 2,000.00 ETB for 10 sessions in 2 parts. '
                  'Pay at the desk or in the app.',
              at(6, 17, 0),
              read: true,
              data: {'agreement_id': '72', 'training_pack_id': '605'},
            ),
          ],
          if (phone == expiredPhone)
            _notification(
              'membership_expired',
              'Your plan has ended',
              'Renew to check in again. Your visit history stays.',
              at(6, 0, 5),
            ),
          if (phone == frozenPhone)
            _notification(
              'membership_frozen',
              'Your plan is on hold',
              "Your days are kept until it resumes. We'll see you soon.",
              at(3, 11, 0),
              read: true,
            ),
          if (phone != noPlanPhone && !kazanchis) ...[
            _notification(
              'visit_denied',
              'Check-in turned away',
              "Megenagna, 22:40: outside your plan's hours.",
              at(4, 22, 41),
              read: true,
            ),
            _notification(
              'payment_succeeded',
              'Payment received',
              '1,500.00 ETB for your Monthly plan. Thank you!',
              at(phone == expiredPhone ? 36 : 12, 7, 11),
              read: true,
              data: {'payment_id': '${_receiptsFor(phone, gym).last['id']}'},
            ),
          ],
        ];
        return notifications..sort((a, b) => (b['created_at']! as String).compareTo(a['created_at']! as String));
      });

  Map<String, Object?> _notification(
    String type,
    String title,
    String body,
    DateTime at, {
    Map<String, String> data = const {},
    bool read = false,
  }) => {
    'id': _ulid(),
    'type': type,
    'title': title,
    'body': body,
    'data': data,
    'created_at': at.toUtc().toIso8601String(),
    'read_at': read ? at.add(const Duration(hours: 1)).toUtc().toIso8601String() : null,
  };

  Map<String, Object?> _notify(
    String phone,
    String gym,
    String type,
    String title,
    String body, {
    Map<String, String> data = const {},
  }) {
    final notification = _notification(type, title, body, _now(), data: data);
    _notificationsFor(phone, gym).insert(0, notification);
    return notification;
  }

  /// The inbox, newest first, 25 a page, with the unread count across all.
  ResponseBody _listNotifications(_Request request, String phone, String gym) {
    const perPage = 25;
    final all = _notificationsFor(phone, gym);
    final page = max(1, int.tryParse(request.query['page'] ?? '') ?? 1);
    final from = min((page - 1) * perPage, all.length);
    final to = min(from + perPage, all.length);
    final lastPage = max(1, (all.length / perPage).ceil());
    return _json(200, {
      'data': all.sublist(from, to),
      'links': {'next': page < lastPage ? '?page=${page + 1}' : null, 'prev': page > 1 ? '?page=${page - 1}' : null},
      'meta': {
        'current_page': page,
        'last_page': lastPage,
        'per_page': perPage,
        'unread_count': all.where((notification) => notification['read_at'] == null).length,
      },
    });
  }

  ResponseBody _markRead(_Request request, String phone, String gym, String id) {
    final notification = _notificationsFor(phone, gym).where((notification) => notification['id'] == id).firstOrNull;
    if (notification == null) return _error(404, 'NOT_FOUND', 'No such notification.', request);
    notification['read_at'] ??= _now().toUtc().toIso8601String();
    return _noContent();
  }

  Map<String, bool> _preferencesFor(String phone, String gym) => _notificationPreferences.putIfAbsent(
    '$phone|$gym',
    () => {
      'membership': true,
      'training': true,
      'classes': true,
      'payments': true,
      'visits': true,
      'announcements': true,
    },
  );

  ResponseBody _updatePreferences(_Request request, String phone, String gym) {
    final preferences = _preferencesFor(phone, gym);
    final changes = request.body;
    final valid =
        changes.isNotEmpty &&
        changes.entries.every((change) => preferences.containsKey(change.key) && change.value is bool);
    if (!valid) return _error(422, 'VALIDATION_FAILED', 'Send true or false for known topics.', request);
    for (final MapEntry(:key, :value) in changes.entries) {
      preferences[key] = value as bool;
    }
    return _json(200, {'data': preferences});
  }

  ResponseBody _savePushToken(_Request request, String phone) {
    final token = request.body['token'];
    if (token is! String || token.isEmpty) {
      return _error(422, 'VALIDATION_FAILED', 'The token field is required.', request);
    }
    final device = _devices[phone]?.where((device) => device.id == request.deviceId).firstOrNull;
    device
      ?..pushToken = token
      ..pushLocale = '${request.body['locale'] ?? 'en'}';
    return _noContent();
  }

  /// Makes a notification, as the API would before pushing it, and returns
  /// the FCM message for the in-app fake push. Cycles through gym news, a
  /// plan reminder and a receipt, to try each kind of tap.
  ResponseBody _fakePush(String phone, String gym) {
    final invoiceId = switch (_receiptsFor(phone, gym).firstOrNull?['id']) {
      final Object id => '$id',
      null => null,
    };
    final notification = switch (_testPushes++ % 4) {
      0 => _notify(
        phone,
        gym,
        'announcement',
        'Test: news from your gym',
        'This came from the fake backend. News opens in full in the inbox.',
      ),
      1 => _notify(phone, gym, 'membership_expiring', 'Test: your plan', 'Tap to open your membership.'),
      3 => _notify(
        phone,
        gym,
        'branch_closed',
        'Test: Bole is closed tomorrow',
        'Bole is closed tomorrow for Timket. Tap to see its hours.',
        data: {'branch_id': '1'},
      ),
      _ => _notify(
        phone,
        gym,
        'payment_succeeded',
        'Test: a receipt',
        'Tap to open your latest receipt.',
        data: {'payment_id': ?invoiceId},
      ),
    };
    return _json(200, {
      'data': {
        'title': notification['title'],
        'body': notification['body'],
        'data': {
          'type': notification['type'],
          'notification_id': notification['id'],
          'organization_id': gym,
          'gym': gym,
          ...notification['data']! as Map<String, String>,
        },
      },
    });
  }

  // Devices

  void _registerDevice(String phone, Object? device) {
    if (device is! Map<String, dynamic>) return;
    final devices = _devices.putIfAbsent(
      phone,
      () => [
        _Device(
          id: 'other-phone',
          name: 'TECNO Spark 10 Pro',
          platform: 'android',
          appVersion: '1.0.0',
          lastSeenAt: _now().subtract(const Duration(days: 3)),
        ),
        // The same person works at the desk too (ADR 0046 lists both apps).
        _Device(
          id: 'desk-tablet',
          name: 'Front desk tablet',
          platform: 'staff',
          appVersion: '1.0.0',
          lastSeenAt: _now().subtract(const Duration(days: 1)),
        ),
      ],
    );
    final id = device['device_id'];
    if (id is! String) return;
    devices
      ..removeWhere((existing) => existing.id == id)
      ..insert(
        0,
        _Device(
          id: id,
          name: '${device['device_name'] ?? 'Phone'}',
          platform: '${device['platform'] ?? 'android'}',
          appVersion: '${device['app_version'] ?? ''}',
          lastSeenAt: _now(),
        ),
      );
  }

  ResponseBody _listDevices(_Request request, String phone) => _json(200, {
    'data': [
      for (final device in _devices[phone] ?? const <_Device>[])
        {
          'id': device.id,
          'name': device.name,
          'app': device.platform == 'staff' ? 'staff' : 'members',
          'last_used_at': device.lastSeenAt.toUtc().toIso8601String(),
          'signed_in_at': device.lastSeenAt.subtract(const Duration(days: 20)).toUtc().toIso8601String(),
          'current': device.id == request.deviceId,
        },
    ],
  });

  ResponseBody _removeDevice(_Request request, String phone, String id) {
    final devices = _devices[phone];
    if (devices == null || !devices.any((device) => device.id == id)) {
      return _error(404, 'NOT_FOUND', 'No such device.', request);
    }
    devices.removeWhere((device) => device.id == id);
    _revokeDevice(phone, id, 'device_removed');
    return _noContent();
  }

  void _revokeDevice(String phone, String? deviceId, String reason) {
    for (final MapEntry(:key, :value) in _credentials.entries) {
      if (key.startsWith('$phone|') && key.endsWith('|$deviceId') && value.status == 'active') {
        value
          ..status = 'revoked'
          ..reason = reason;
      }
    }
  }

  // Plumbing

  /// The signed-in number, from the fake's token, or null.
  String? _phoneOf(_Request request) {
    final authorization = request.headers[ApiHeaders.authorization];
    final token = authorization is String && authorization.startsWith('Bearer ') ? authorization.substring(7) : null;
    return token == null || !token.startsWith(_tokenPrefix) ? null : token.substring(_tokenPrefix.length);
  }

  /// Keeps the uploaded picture as a data link, with the API's limits: an
  /// image, up to 5 MB.
  Future<ResponseBody> _savePhoto(_Request request, RequestOptions options, String phone) async {
    final form = options.data;
    final file = form is FormData ? form.files.where((entry) => entry.key == 'photo').firstOrNull?.value : null;
    if (file == null) {
      return _error(422, 'VALIDATION_FAILED', 'The photo field is required.', request, errors: {
        'photo': ['The photo field is required.'],
      });
    }
    // Dio has already read the original for the request.
    final bytes = <int>[for (final chunk in await file.clone().finalize().toList()) ...chunk];
    if (bytes.length > 5 * 1024 * 1024) {
      return _error(422, 'VALIDATION_FAILED', 'The photo may not be bigger than 5 MB.', request, errors: {
        'photo': ['The photo may not be bigger than 5 MB.'],
      });
    }
    _photos[phone] = 'data:image/jpeg;base64,${base64.encode(bytes)}';
    return _noContent();
  }

  ResponseBody _signedIn(_Request request, ResponseBody Function(String phone) respond) {
    final authorization = request.headers[ApiHeaders.authorization];
    final token = authorization is String && authorization.startsWith('Bearer ') ? authorization.substring(7) : null;
    if (token == null || !token.startsWith(_tokenPrefix)) {
      return _error(401, 'UNAUTHENTICATED', 'Unauthenticated.', request);
    }
    return respond(token.substring(_tokenPrefix.length));
  }

  /// Like the API: the gym in the path must be one of the member's, and any
  /// other answers 404.
  ResponseBody _inGym(_Request request, ResponseBody Function(String phone, String gym) respond) => _signedIn(
    request,
    (phone) {
      final gym = request.gym;
      final member = [for (final organization in _memberGyms(phone)) organization['id']];
      if (gym is! String || !member.contains(gym)) {
        return _error(404, 'NOT_FOUND', 'Not found.', request);
      }
      if (phone == pausedGymPhone) {
        return _error(403, 'GYM_PAUSED', 'Bole Iron is paused for now. Ask at the gym.', request);
      }
      if (phone == closedGymPhone) {
        return _error(403, 'GYM_CLOSED', 'Bole Iron has left the platform.', request);
      }
      if (_hasFewFeatures(phone) && request.method == 'POST' && _startsWhatIsGone.hasMatch(request.path)) {
        return _error(403, 'NOT_IN_PACKAGE', "This gym doesn't offer this in the app. Please ask at the gym.", request);
      }
      return respond(phone, gym);
    },
  );

  /// Buying training, passes or a plan, paying, recording and setting goals.
  static final _startsWhatIsGone = RegExp(r'(/purchase|/payment-link|^/measurements|^/goals)$');

  DateTime get _today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  /// A day [offset] days from today as the API writes it in messages:
  /// "14 October 2026".
  String _longDate(int offset) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    final day = _today.add(Duration(days: offset));
    return '${day.day} ${months[day.month - 1]} ${day.year}';
  }

  static String _iso(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  String _ulid() {
    const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
    return '01K7Z9${[for (var i = 0; i < 20; i++) alphabet[_random.nextInt(alphabet.length)]].join()}';
  }

  String _hex(int bytes) => [for (var i = 0; i < bytes; i++) _random.nextInt(256).toRadixString(16).padLeft(2, '0')].join();

  ResponseBody _json(int status, Object? body, {Map<String, List<String>> headers = const {}}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
          'date': [HttpDate.format(_now().toUtc())],
          ...headers,
        },
      );

  /// How many times each member downloaded their data at each gym.
  final _dataDownloads = <String, int>{};

  /// A small ZIP of the member's data, at most 3 an hour, as the API allows
  /// (ADR 0049).
  ResponseBody _myData(_Request request, String phone, String gym) {
    final count = _dataDownloads.update(_key(phone, gym), (count) => count + 1, ifAbsent: () => 1);
    if (count > 3) {
      return _error(429, 'TOO_MANY_REQUESTS', 'You can download your data 3 times an hour. Try again later.', request);
    }
    // An empty ZIP: the end-of-archive record alone.
    return ResponseBody.fromBytes(
      [0x50, 0x4B, 0x05, 0x06, ...List<int>.filled(18, 0)],
      200,
      headers: {
        Headers.contentTypeHeader: ['application/zip'],
      },
    );
  }

  ResponseBody _noContent() => ResponseBody.fromString('', 204, headers: {
    'date': [HttpDate.format(_now().toUtc())],
  });

  ResponseBody _error(
    int status,
    String code,
    String message,
    _Request request, {
    Map<String, List<String>>? errors,
    int? retryAfterSeconds,
  }) => _json(
    status,
    {'message': message, 'code': code, 'errors': ?errors, 'request_id': request.headers[ApiHeaders.requestId]},
    headers: {
      if (retryAfterSeconds != null) 'retry-after': ['$retryAfterSeconds'],
    },
  );

  static const _boleBranch = {'id': 1, 'code': 'BOLE', 'name': 'Bole', 'address': null};
  static const _megenagnaBranch = {'id': 2, 'code': 'MEG', 'name': 'Megenagna', 'address': null};
  static const _kazanchisBranch = {'id': 3, 'code': 'KAZ', 'name': 'Kazanchis', 'address': null};

  static const _boleIronGym = {
    'id': 'bole-iron-gym',
    'name': 'Bole Iron Gym',
    'role': 'member',
    'branding': {
      'logo_url': null,
      'primary_color': '#0E7C66',
      'accent_color': '#F5A524',
      'contact_phone': '+251 11 000 0001',
    },
    'features': ['classes', 'training', 'progress', 'invoices', 'online_payments', 'offers'],
  };

  static const _kazanchisFitClub = {
    'id': 'kazanchis-fit-club',
    'name': 'Kazanchis Fit Club',
    'role': 'member',
    'branding': {
      'logo_url': null,
      'primary_color': '#4F46E5',
      'accent_color': null,
      'contact_phone': '+251 11 000 0002',
    },
    'features': ['classes', 'training', 'progress', 'invoices', 'online_payments', 'offers'],
  };

  @override
  void close({bool force = false}) {}
}

final class _Request {
  _Request(RequestOptions options)
    : headers = options.headers,
      method = options.method,
      gym = _gymPath.firstMatch(options.path)?.group(1),
      path = switch (_gymPath.firstMatch(options.path)) {
        final match? => match.group(2) ?? '/',
        null => options.path,
      },
      body = switch (options.data) {
        final Map<String, dynamic> map => map,
        _ => const <String, dynamic>{},
      },
      query = {for (final MapEntry(:key, :value) in options.queryParameters.entries) key: '$value'};

  /// `/me/gyms/{slug}/…`: the gym's slug, and the rest of the path.
  static final _gymPath = RegExp(r'^/me/gyms/([^/]+)(/.*)?$');

  final Map<String, dynamic> headers;
  final String method;
  final Map<String, dynamic> body;
  final Map<String, String> query;

  /// The gym's slug from the path, or null outside `/me/gyms/{slug}/…`.
  final String? gym;

  /// The path within the gym for gym paths, otherwise the whole path.
  final String path;

  String? get deviceId => switch (headers[ApiHeaders.deviceId]) {
    final String id => id,
    _ => null,
  };
}

final class _Device {
  _Device({required this.id, required this.name, required this.platform, required this.appVersion, required this.lastSeenAt});

  final String id;
  final String name;
  final String platform;
  final String appVersion;
  final DateTime lastSeenAt;
  String? pushToken;
  String? pushLocale;
}

final class _Credential {
  _Credential({required this.id, required this.secret});

  final String id;
  final String secret;
  String status = 'active';
  String? reason;
}

final class _HeldPlan {
  const _HeldPlan(
    this.name,
    this.start,
    this.end, {
    this.status = 'active',
    this.freezeDaysAllowed = 7,
    this.freezes = const [],
  });

  final String name;

  /// Days from today; negative is in the past.
  final int start;
  final int end;
  final String status;
  final int freezeDaysAllowed;
  final List<_Freeze> freezes;

  _HeldPlan copyWith({required int end, required List<_Freeze> freezes}) =>
      _HeldPlan(name, start, end, status: status, freezeDaysAllowed: freezeDaysAllowed, freezes: freezes);

  int get freezeDaysUsed => freezes.fold(0, (days, freeze) => days + freeze.days);

  /// The freeze covering today, which makes the membership frozen.
  _Freeze? get frozenToday => freezes.where((freeze) => freeze.start <= 0 && freeze.end >= 0).firstOrNull;
}

/// A freeze, in days from today like [_HeldPlan], both days included.
final class _Freeze {
  const _Freeze(this.id, this.start, this.end, {this.inApp = false});

  final int id;
  final int start;
  final int end;

  /// Made by the member in the app, not by the gym.
  final bool inApp;

  int get days => end - start + 1;
}

final class _Link {
  _Link({
    required this.id,
    required this.phone,
    required this.gym,
    required this.amountMinor,
    required this.createdAt,
    this.plan,
    this.membershipId,
    this.listAmountMinor,
    this.promoCode,
    this.invoiceId,
    this.trainingId,
    this.trainingPackage,
    this.trainer,
    this.branchId,
    this.classPassId,
    this.classPassType,
  });

  final int id;
  final String phone;
  final String gym;
  final int amountMinor;
  final DateTime createdAt;

  /// The plan's price when a promo code made [amountMinor] lower.
  final int? listAmountMinor;
  final String? promoCode;

  /// The plan being bought, or null when paying what a membership owes.
  final Map<String, Object?>? plan;
  int? membershipId;

  /// The invoice it pays (ADR 0071), or null.
  final int? invoiceId;

  /// The training it pays for, or the one bought once paid (ADR 0053).
  int? trainingId;

  /// The package being bought, with [trainer] at [branchId].
  final Map<String, Object?>? trainingPackage;
  final Map<String, Object?>? trainer;
  final int? branchId;

  /// The class pass it pays for, or the one bought once paid (ADR 0057).
  int? classPassId;

  /// The class pass being bought, at [branchId].
  final Map<String, Object?>? classPassType;

  /// pending, paid_on_chapa, confirming, paid or cancelled.
  String state = 'pending';
  bool settled = false;
  DateTime? settledAt;
  Map<String, Object?>? payment;

  Map<String, Object?> toJson() => {
    'id': id,
    'status': switch (state) {
      'paid_on_chapa' || 'confirming' => 'pending',
      final other => other,
    },
    'amount': FakeBackend._money(amountMinor),
    'list_amount': listAmountMinor == null ? null : FakeBackend._money(listAmountMinor!),
    'promo_code': promoCode,
    'checkout_url': state == 'paid' || state == 'cancelled' ? null : 'https://checkout.chapa.co/checkout/payment/fake-$id',
    'return_url': state == 'paid' || state == 'cancelled' ? null : 'https://api.test/payments/returned',
    'membership_id': membershipId,
    'invoice_id': invoiceId,
    'training_pack_id': trainingId,
    'training_package': trainingPackage == null ? null : {'id': trainingPackage!['id'], 'name': trainingPackage!['name']},
    'trainer': trainer,
    'class_pass_id': classPassId,
    'class_pass_type': classPassType,
    'plan': plan == null ? null : {'id': plan!['id'], 'name': plan!['name']},
    'created_at': createdAt.toUtc().toIso8601String(),
    'settled_at': settledAt?.toUtc().toIso8601String(),
    'payment': payment,
  };
}

/// An invoice the gym raised, with what was paid on it.
final class _Invoice {
  _Invoice({
    required this.id,
    required this.number,
    required this.issuedOn,
    required this.branch,
    required this.lines,
    this.dueOn,
    this.note,
    this.repeating = false,
    List<(String, int, DateTime)>? payments,
  }) : payments = payments ?? [];

  final int id;
  final String number;
  final DateTime issuedOn;
  final DateTime? dueOn;
  final Map<String, Object?> branch;

  /// Description, quantity and unit price in minor units.
  final List<(String, int, int)> lines;
  final String? note;
  final bool repeating;

  /// Receipt number, amount and day of each payment.
  final List<(String, int, DateTime)> payments;

  int get totalMinor => lines.fold(0, (total, line) => total + line.$2 * line.$3);
  int get paidMinor => payments.fold(0, (paid, payment) => paid + payment.$2);
  int get balanceMinor => max(0, totalMinor - paidMinor);

  Map<String, Object?> toJson(DateTime today) => {
    'id': id,
    'number': number,
    'status': balanceMinor == 0 ? 'paid' : (paidMinor > 0 ? 'part_paid' : 'open'),
    'issued_on': FakeBackend._iso(issuedOn),
    'due_on': dueOn == null ? null : FakeBackend._iso(dueOn!),
    'overdue': balanceMinor > 0 && dueOn != null && dueOn!.isBefore(today),
    'branch': {'id': branch['id'], 'name': branch['name']},
    'lines': [
      for (final (description, quantity, unitMinor) in lines)
        {
          'description': description,
          'quantity': quantity,
          'unit_price': FakeBackend._money(unitMinor),
          'amount': FakeBackend._money(quantity * unitMinor),
        },
    ],
    'note': note,
    'repeating': repeating,
    'total': FakeBackend._money(totalMinor),
    'amount_paid': FakeBackend._money(paidMinor),
    'balance_due': FakeBackend._money(balanceMinor),
    'cancelled': false,
  };
}

/// A training pack the member has, with its sessions, newest first.
final class _Training {
  _Training({
    required this.id,
    required this.package,
    required this.trainer,
    required this.branch,
    required this.startsOn,
    required this.endsOn,
    required this.count,
    required this.priceMinor,
    required this.paidMinor,
    required this.sessions,
    this.parts = const [],
  });

  final int id;
  final Map<String, Object?> package;
  final Map<String, Object?> trainer;
  final Map<String, Object?> branch;
  final DateTime startsOn;
  final DateTime endsOn;
  final int count;
  final int priceMinor;
  int paidMinor;
  final List<_TrainingSession> sessions;

  /// Each part agreed: the day it is due, and how much.
  final List<(DateTime, int)> parts;

  int get used => sessions.where((session) => session.status == 'done' || session.status == 'no_show').length;
  int get booked => sessions.where((session) => session.isComing).length;
  int get leftToBook => max(0, count - used - booked);
  int get balanceMinor => max(0, priceMinor - paidMinor);

  String status(DateTime today) => switch (today) {
    _ when today.isBefore(startsOn) => 'upcoming',
    _ when today.isAfter(endsOn) => 'expired',
    _ when used >= count => 'used_up',
    _ => 'active',
  };

  Map<String, Object?> toJson(FakeBackend backend, String phone, {bool withSessions = false}) {
    final now = backend._gymNow;
    return {
      'id': id,
      'package': package,
      'trainer': trainer,
      'branch': branch,
      'status': status(DateTime(now.year, now.month, now.day)),
      'starts_on': FakeBackend._iso(startsOn),
      'ends_on': FakeBackend._iso(endsOn),
      'sessions': {'count': count, 'used': used, 'booked': booked, 'left_to_book': leftToBook},
      'session_lengths': _TrainingSession.lengths,
      ...backend._feesJson(phone, 'session'),
      'price': FakeBackend._money(priceMinor),
      'amount_paid': FakeBackend._money(paidMinor),
      'balance_due': FakeBackend._money(balanceMinor),
      ...backend._partsJson(parts, balanceMinor),
      if (withSessions) 'session_list': [for (final session in sessions) session.toJson(backend, phone)],
    };
  }
}

final class _TrainingSession {
  _TrainingSession(
    this.id,
    this.trainingId,
    this.day,
    int hour,
    int minute,
    this.minutes,
    this.status, {
    this.inApp = false,
  }) : startMinute = hour * 60 + minute;

  /// As the API's TrainingSession::LENGTHS.
  static const lengths = [30, 45, 60, 90, 120];

  final int id;
  final int trainingId;
  final DateTime day;
  final int startMinute;
  final int minutes;
  final bool inApp;
  String status;

  bool get isComing => status == 'requested' || status == 'booked';

  DateTime get startsAt => DateTime(day.year, day.month, day.day, startMinute ~/ 60, startMinute % 60);

  /// The last moment a booked one can be cancelled free.
  DateTime get cancelUntil => startsAt.subtract(const Duration(hours: 12));

  /// What cancelling it costs now, or null when it is free or too late.
  Map<String, Object?>? feeNow(FakeBackend backend, String phone) {
    final now = backend._gymNowMinute;
    return status == 'booked' && startsAt.isAfter(now) && now.isAfter(cancelUntil)
        ? backend._fee(phone, 'session_late_cancel')
        : null;
  }

  /// One asked for any time; a booked one up to 12 hours before.
  bool canCancel(DateTime gymNow) =>
      status == 'requested' ||
      (status == 'booked' &&
          startsAt.difference(DateTime(gymNow.year, gymNow.month, gymNow.day, gymNow.hour, gymNow.minute)) >=
              const Duration(hours: 12));

  Map<String, Object?> toJson(FakeBackend backend, String phone) => {
    'id': id,
    'training_pack_id': trainingId,
    'starts_at': FakeBackend._gymIso(day, startMinute ~/ 60, startMinute % 60),
    'minutes': minutes,
    'status': status,
    'asked_for_in_the_app': inApp,
    'can_cancel': canCancel(backend._gymNow),
    'cancel_until': FakeBackend._gymIso(cancelUntil, cancelUntil.hour, cancelUntil.minute),
    ...backend._feesJson(phone, 'session'),
    'cancel_fee_now': feeNow(backend, phone),
  };
}

/// A class on the fake's timetable. [others] are booked by other members,
/// [othersWaiting] wait for a place; [refusal] is why this member can't
/// book it, and [pass] the class pass a place in it would use.
final class _GroupClass {
  _GroupClass(
    this.id,
    this.type,
    this.day,
    int hour,
    int minute,
    this.minutes, {
    required this.branch,
    required this.capacity,
    this.trainer,
    this.room,
    this.others = 0,
    this.othersWaiting = 0,
    this.refusal,
    this.pass,
  }) : startsAt = DateTime(day.year, day.month, day.day, hour, minute);

  final int id;
  final Map<String, Object?> type;
  final DateTime day;
  final DateTime startsAt;
  final int minutes;
  final Map<String, Object?> branch;
  final int capacity;
  final String? trainer;
  final String? room;
  final String? refusal;
  final String? pass;
  int others;
  int othersWaiting;

  DateTime get endsAt => startsAt.add(Duration(minutes: minutes));

  /// The last moment a booked place can be given up free.
  DateTime get cancelUntil => startsAt.subtract(const Duration(hours: 2));

  Map<String, Object?> toJson() => {
    'id': id,
    'class_type': type,
    'branch': {'id': branch['id'], 'name': branch['name']},
    'trainer': trainer,
    'starts_at': FakeBackend._gymIso(day, startsAt.hour, startsAt.minute),
    'cancel_until': FakeBackend._gymIso(cancelUntil, cancelUntil.hour, cancelUntil.minute),
    'minutes': minutes,
    'room': room,
    'capacity': capacity,
    'cancelled': false,
  };
}

final class _ClassBooking {
  _ClassBooking(this.id, this.groupClass, this.status, {this.pass});

  final int id;
  final _GroupClass groupClass;
  final String? pass;
  String status;

  bool get isComing => status == 'booked' || status == 'waiting';

  bool canCancel(DateTime gymNow) =>
      (status == 'waiting' && groupClass.startsAt.isAfter(gymNow)) ||
      (status == 'booked' && groupClass.startsAt.difference(gymNow) >= const Duration(hours: 2));

  Map<String, Object?> get bookedWith => {
    'kind': pass == null ? 'plan' : 'class_pass',
    'class_pass': pass == null ? null : {'id': 51, 'name': pass},
  };
}

final class _Timetable {
  _Timetable(this._backend, this._phone, this.classes, this.bookings);

  final FakeBackend _backend;
  final String _phone;
  final List<_GroupClass> classes;

  /// The member's places, oldest first.
  final List<_ClassBooking> bookings;

  _ClassBooking? placeIn(_GroupClass groupClass) =>
      bookings.where((booking) => booking.groupClass == groupClass && booking.status != 'cancelled').firstOrNull;

  int placesLeft(_GroupClass groupClass) =>
      max(0, groupClass.capacity - groupClass.others - (placeIn(groupClass)?.status == 'booked' ? 1 : 0));

  /// Visits on the pack held by places booked through the plan, still to come.
  int visitsHeld(DateTime gymNow) => bookings
      .where(
        (booking) => booking.status == 'booked' && booking.pass == null && booking.groupClass.startsAt.isAfter(gymNow),
      )
      .length;

  /// What giving the place up costs now, or null when it is free or too late.
  Map<String, Object?>? feeNow(_ClassBooking booking, DateTime gymNow) =>
      booking.status == 'booked' &&
          booking.groupClass.startsAt.isAfter(gymNow) &&
          gymNow.isAfter(booking.groupClass.cancelUntil)
      ? _backend._fee(_phone, 'class_late_cancel')
      : null;

  Map<String, Object?> describe(_GroupClass groupClass) {
    final mine = placeIn(groupClass);
    final canBook = mine == null && groupClass.refusal == null;
    return {
      ...groupClass.toJson(),
      'places_left': placesLeft(groupClass),
      'waiting': groupClass.othersWaiting + (mine?.status == 'waiting' ? 1 : 0),
      'my_booking': mine == null ? null : {'id': mine.id, 'status': mine.status, 'booked_with': mine.bookedWith},
      ..._backend._feesJson(_phone, 'class'),
      'can_book': canBook,
      'why_not': mine == null ? groupClass.refusal : null,
      'books_with': canBook
          ? {
              'kind': groupClass.pass == null ? 'plan' : 'class_pass',
              'class_pass': groupClass.pass == null ? null : {'id': 51, 'name': groupClass.pass},
            }
          : null,
    };
  }

  Map<String, Object?> bookingJson(_ClassBooking booking, DateTime gymNow) => {
    'id': booking.id,
    'status': booking.status,
    'booked_with': booking.bookedWith,
    'can_cancel': booking.canCancel(gymNow),
    ..._backend._feesJson(_phone, 'class'),
    'cancel_fee_now': feeNow(booking, gymNow),
    'class': booking.groupClass.toJson(),
  };
}

/// A member's class pass in the fake: [classTypes] null covers every class.
final class _ClassPass {
  _ClassPass({
    required this.id,
    required this.typeId,
    required this.name,
    required this.branch,
    required this.startsOn,
    required this.endsOn,
    required this.count,
    required this.priceMinor,
    this.classTypes,
    this.used = 0,
    this.paidMinor = 0,
    this.parts = const [],
  });

  final int id;
  final int typeId;
  final String name;
  final List<String>? classTypes;
  final Map<String, Object?> branch;
  final DateTime startsOn;
  final DateTime endsOn;
  final int count;
  final int priceMinor;
  int used;
  int paidMinor;

  /// Each part agreed: the day it is due, and how much.
  final List<(DateTime, int)> parts;

  int get balanceMinor => max(0, priceMinor - paidMinor);
}
