import 'dart:convert';
import 'dart:io' show HttpDate;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';

import '../core/access/gq1.dart';
import '../core/network/api_headers.dart';
import '../core/network/fake_progress.dart';

/// Answers the front desk app's calls in dev builds, with the paths and JSON
/// of the gym platform's staff API, as the member app's fake does.
///
/// Sign in with [staffPhone] (Demo Gym, both branches), [twoGymsPhone]
/// (Demo Gym's Main Branch, and Bole Fitness) or [accountantPhone] (Demo
/// Gym's Main Branch, who may not add members) or [trainerPhone] (Dawit
/// Tesfaye, who teaches Spinning at Main Branch and trains Meron), password
/// [password].
///
/// Any GQ1 code lets Hana Girma in; one with `EXPIRED` in it is Tigist
/// Haile's ended membership, and one with `OWES` lets Abebe Kebede in with
/// 1,000.00 ETB still to pay. A code scanned twice is `CODE_ALREADY_USED`.
/// While [noInternet] is on, every call fails as if the desk had no
/// internet, so the desk decides from its door list; offline scans sent
/// later are recorded at the time they were made, flagged for review when
/// the fake would have decided otherwise.
/// At the desk, Tigist is turned away and anyone else let in. Meron Bekele's
/// plan is paid, but they owe on training, a class pass and two invoices. Dawit has a
/// session of Meron's to mark this morning, and one they asked for in the app. Today's list
/// holds every check-in made here, newest first, after two from earlier.
/// Selamawit signed up online and Rahel's free trial was yesterday, both to
/// follow up today. The receptionist handed the owner 1,000 ETB this
/// morning, for them to confirm. The shop at Main Branch has one gym towel
/// left. The demo members' plans run from days counted from today, so there
/// is always one to freeze, change or cancel. Meron pays the class pass in
/// parts, one of them 3 days late. Meron sent Rahel, and earns a code once
/// Rahel's first plan is paid in full; Meron's invite code is MRN7K2.
/// The receptionist works 08:00 to 16:00 but Sundays, and hasn't clocked in
/// yet today; Dawit's shifts follow their hours. Every screen shows
/// [clockInCode], and five wrong codes mean waiting ten minutes. Liya, the
/// evening receptionist ([eveningPhone]), asks them to exchange a shift and
/// offers another to everyone; one the two agreed on waits for the owner, and
/// so does time off Dawit asked for.
/// Pay for last month waits for the owner: Dawit's with a suggestion nobody
/// decided on, the receptionist's with an advance taken back; Liya's is
/// approved and the accountant's paid. The month before is paid, and this one
/// is being prepared. Liya entered another bank account, for the owner to
/// confirm, and one of Dawit's was refused.
/// Dawit measures Meron, now 81.5 kg on the way from 84 to a goal of 78;
/// the owner measured them once too, and Meron at home.
///
/// The inbox starts with one unread message of each staff type at each gym;
/// choices start push on, SMS off, and are kept until the app restarts.
final class FakeFrontDesk implements HttpClientAdapter {
  FakeFrontDesk({this.latency = const Duration(milliseconds: 400), DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const staffPhone = '+251911000001';
  static const twoGymsPhone = '+251911000002';
  static const accountantPhone = '+251911000003';
  static const trainerPhone = '+251911000004';
  static const eveningPhone = '+251911000006';
  static const password = 'password';

  static const _tokenPrefix = 'fake-desk-token:';

  final Duration latency;

  /// Dev builds' "No internet" switch in the desk menu, and tests'.
  bool noInternet = false;

  /// Dev builds' "Pause the gym" switch: every gym route answers
  /// `403 GYM_PAUSED`, as when the platform pauses a gym (ADR 0043).
  bool paused = false;

  /// Dev builds' "Fewer features" switch: Demo Gym as its owners might have
  /// it, with [fewer] in place of everything (ADR 0081 and 0082).
  bool fewerFeatures = false;

  /// A gym that stopped using some of the platform. Classes and offers are
  /// still in use; there are no shifts, so trainers add their own time off.
  static const fewer = {
    'training': 'finishing',
    'progress': 'finishing',
    'shifts': 'not_included',
    'staff_pay': 'not_included',
    'shop': 'not_included',
    'invoices': 'finishing',
    'online_payments': 'not_included',
    'leads': 'finishing',
    'insights': 'not_included',
  };

  /// What tests say of features instead, by the API's names.
  Map<String, String> features = {};

  /// The most members with a running plan the platform plan allows, reached
  /// already; tests set it, and null is no limit.
  int? mostMembers;

  /// After how many minutes the door may let a member in again, and a member
  /// let in counts as gone.
  int checkInAgainMinutes = 5;
  int insideMinutes = 90;

  /// The fees for cancelling late and not coming, at every branch, in minor
  /// units by the API's names (ADR 0087): free up to 2 hours before a class
  /// and 12 before a session. No-shows aren't charged here, which takes an
  /// hour.
  final lateFees = {
    'class_late_cancel_fee': 5000,
    'class_no_show_fee': 10000,
    'session_late_cancel_fee': 15000,
    'session_no_show_fee': 25000,
  };

  /// Late fees staff left off, as the money log would say.
  final feesLeftOff = <String>[];

  /// What cancelling something booked for [startsAt] costs now, or null. A
  /// gym without invoices has no fees.
  int? _lateFee(String name, DateTime startsAt, {required int freeHours}) {
    final now = _now();
    final late = startsAt.isAfter(now) && now.isAfter(startsAt.subtract(Duration(hours: freeHours)));
    final minor = lateFees[name] ?? 0;
    return late && minor > 0 && _features['invoices'] == 'included' ? minor : null;
  }

  int? _placeFee(_FakeClass groupClass, _FakePlace place) => place.status == 'booked'
      ? _lateFee('class_late_cancel_fee', groupClass.startsAt, freeHours: 2)
      : null;

  int? _sessionFee(_FakeSession session) => session.status == 'booked'
      ? _lateFee('session_late_cancel_fee', session.startsAt, freeHours: 12)
      : null;

  /// Charges the member the fee, or leaves it off when staff said so.
  void _chargeLateCancel(RequestOptions options, int memberId, String what, int minor) {
    if ((options.data as Map?)?['charge_fee'] == false) {
      feesLeftOff.add('$what: $minor');
      return;
    }
    final number = _invoices.map((invoice) => invoice.number).fold(0, (most, each) => each > most ? each : most) + 1;
    _otherDues.add(
      _FakeInvoice(
        id: 300 + number,
        number: number,
        memberId: memberId,
        lines: [_line(null, 'Late cancel: $what', 1, minor)],
        owedMinor: minor,
        startsOn: _todayDate,
        dueOn: _inDays(7),
        issuedBy: null,
      ),
    );
  }

  /// Tests' "the gym left the platform": every gym route answers `403
  /// GYM_CLOSED` (ADR 0048).
  bool closed = false;
  /// The most parts a receptionist may agree, and days to the last (ADR
  /// 0077); tests set 0 parts, which leaves it to owners and managers.
  int mostParts = 3;
  int mostDays = 30;

  /// What the gym gives the member and the friend (ADR 0076); tests set both
  /// null, which turns refer a friend off.
  String? reward = '300';
  String? welcome = '10%';
  final DateTime Function() _now;
  final _scanned = <String>{};
  var _checkIns = 0;

  /// Every check-in made, oldest first, with its branch id.
  late final _history = <Map<String, Object?>>[
    _checkIn(_branch(1, 'MAIN', 'Main Branch'), member: _abebe, owedMinor: 0, endsOn: _iso(_inDays(18)), minutesAgo: 90),
    _checkIn(_branch(1, 'MAIN', 'Main Branch'), deny: 'OUTSIDE_HOURS', member: _hana, owedMinor: 0, endsOn: _iso(_inDays(18)), minutesAgo: 60),
  ];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    await Future<void>.delayed(latency);
    if (noInternet) throw DioException.connectionError(requestOptions: options, reason: 'No internet at the desk (demo)');
    final body = switch (options.data) {
      final Map<String, dynamic> map => map,
      _ => const <String, dynamic>{},
    };
    final gymPath = RegExp(r'^/organizations/([^/]+)(/.*)$').firstMatch(options.path);
    // A photo has to be read first, so its upload is answered here.
    final photoPath = gymPath == null ? null : RegExp(r'^/members/(\d+)/photo$').firstMatch(gymPath.group(2)!);
    if (photoPath != null && options.method == 'PUT') {
      final authorization = options.headers[ApiHeaders.authorization];
      if (authorization is! String || !authorization.startsWith('Bearer $_tokenPrefix')) {
        return _json(401, {'message': 'Unauthenticated.'});
      }
      return _savePhoto(options, int.parse(photoPath.group(1)!));
    }
    // Signing takes a moment, so the door list is answered here.
    if (gymPath != null && options.method == 'GET' && gymPath.group(2)!.startsWith('/door-list')) {
      final authorization = options.headers[ApiHeaders.authorization];
      final token = authorization is String && authorization.startsWith('Bearer ') ? authorization.substring(7) : null;
      if (token == null || !token.startsWith(_tokenPrefix)) return _json(401, {'message': 'Unauthenticated.'});
      return gymPath.group(2) == '/door-list/public-key'
          ? _publicKey()
          : _doorList(
              token.substring(_tokenPrefix.length),
              gymPath.group(1)!,
              int.tryParse('${options.queryParameters['branch_id'] ?? ''}'),
            );
    }
    return switch ((options.method, options.path)) {
      ('POST', '/auth/tokens') => _signIn(body),
      ('GET', '/me') => _signedIn(options, (phone) => _json(200, {'data': _me(phone)})),
      ('DELETE', '/auth/tokens/current') => _signedIn(options, (_) => _empty()),
      ('PUT' || 'DELETE', '/me/push-token') => _signedIn(options, (_) => _empty()),
      _ when gymPath != null && closed => _signedIn(
        options,
        (_) => _json(403, {'message': 'This gym has left the platform.', 'code': 'GYM_CLOSED'}),
      ),
      _ when gymPath != null && paused => _signedIn(
        options,
        (_) => _json(403, {
          'message': 'This gym is paused by the platform. Contact the platform to switch it back on.',
          'code': 'GYM_PAUSED',
        }),
      ),
      _ when gymPath != null => _signedIn(options, (phone) => _inGym(options, phone, gymPath.group(1)!, gymPath.group(2)!)),
      _ => _json(404, {'message': 'Not found.'}),
    };
  }

  ResponseBody _signIn(Map<String, dynamic> body) {
    final phone = body['phone'];
    if (!const [staffPhone, twoGymsPhone, accountantPhone, trainerPhone, eveningPhone].contains(phone) || body['password'] != password) {
      return _json(422, {
        'message': 'These credentials do not match our records.',
        'errors': {
          'phone': ['These credentials do not match our records.'],
        },
      });
    }
    return _json(201, {
      'data': {'token': '$_tokenPrefix$phone', 'user': _user(phone! as String)},
    });
  }

  Map<String, Object?> _user(String phone) => {
    'id': switch (phone) {
      staffPhone => 1,
      twoGymsPhone => 2,
      trainerPhone => 4,
      eveningPhone => 6,
      _ => 3,
    },
    'name': switch (phone) {
      staffPhone => 'Demo Owner',
      twoGymsPhone => 'Demo Receptionist',
      trainerPhone => 'Dawit Tesfaye',
      eveningPhone => 'Liya Mekonnen',
      _ => 'Demo Accountant',
    },
    'email': null,
    'phone': phone,
  };

  Map<String, Object?> _me(String phone) => {
    'user': _user(phone),
    'staff': [
      {
        'organization': {'slug': 'demo-gym', 'name': 'Demo Gym', 'paused': paused || closed, 'closed': closed},
        'role': switch (phone) {
          staffPhone => 'owner',
          twoGymsPhone || eveningPhone => 'receptionist',
          trainerPhone => 'trainer',
          _ => 'accountant',
        },
        'works_at_all_branches': phone == staffPhone,
      },
      if (phone == twoGymsPhone)
        {
          'organization': {'slug': 'bole-fitness', 'name': 'Bole Fitness'},
          'role': 'receptionist',
          'works_at_all_branches': true,
        },
    ],
  };

  ResponseBody _inGym(RequestOptions options, String phone, String gym, String path) {
    final gyms = [for (final staff in _me(phone)['staff']! as List<Object?>) ((staff! as Map)['organization']! as Map)['slug']];
    if (!gyms.contains(gym)) return _json(404, {'message': 'Not found.'});
    if (_notInPackage(options.method, path) case final refusal?) return refusal;
    return switch ((options.method, path)) {
      ('GET', final path) when RegExp(r'^/branches/\d+/rules$').hasMatch(path) => _json(200, {
        'data': {
          'own': {
            'check_in_again_minutes': null,
            'inside_minutes': null,
            for (final name in lateFees.keys) name: null,
          },
          'in_force': {
            'check_in_again_minutes': checkInAgainMinutes,
            'inside_minutes': insideMinutes,
            for (final MapEntry(key: name, value: minor) in lateFees.entries)
              name: '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}',
          },
        },
      }),
      ('GET', '/branches') => _json(200, {'data': _branches(phone, gym)}),
      ('GET', '/plans') => _planList(phone, gym),
      ('GET', '/payments' || '/invoices' || '/payment-links') when phone == trainerPhone => _json(403, {
        'message': 'This action is unauthorized.',
      }),
      ('GET', '/payments') => _payments(options),
      ('GET', '/cash-counts/expected') => _expectedCash(phone, gym),
      ('GET', '/cash-counts') => _cashCounts(options, phone),
      ('POST', '/cash-counts') => _closeCash(options, phone, gym),
      ('POST', final path) when RegExp(r'^/cash-counts/\d+/check$').hasMatch(path) => _checkCash(options, phone, int.parse(path.split('/')[2])),
      ('GET', final path) when RegExp(r'^/members/\d+$').hasMatch(path) => _member(int.parse(path.split('/')[2])),
      ('GET', final path) when RegExp(r'^/members/\d+/data$').hasMatch(path) => phone == staffPhone
          ? ResponseBody.fromBytes([0x50, 0x4B, 0x05, 0x06, ...List<int>.filled(18, 0)], 200, headers: {
              Headers.contentTypeHeader: ['application/zip'],
            })
          : _json(403, {'message': 'This action is unauthorized.'}),
      ('PUT', final path) when RegExp(r'^/members/\d+$').hasMatch(path) => _updateMember(
        options,
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('PATCH', final path) when RegExp(r'^/members/\d+$').hasMatch(path) => _recordSender(
        options,
        phone,
        int.parse(path.split('/')[2]),
      ),
      ('POST', '/members') => _addMember(options, phone, gym),
      ('POST', final path) when RegExp(r'^/memberships/\d+/freezes$').hasMatch(path) => _freeze(options, phone, int.parse(path.split('/')[2])),
      ('POST', final path) when RegExp(r'^/memberships/\d+/freezes/\d+/end$').hasMatch(path) => _endFreeze(
        phone,
        int.parse(path.split('/')[2]),
        int.parse(path.split('/')[4]),
      ),
      ('POST', final path) when RegExp(r'^/memberships/\d+/cancellation$').hasMatch(path) => _cancel(options, phone, int.parse(path.split('/')[2])),
      ('GET' || 'POST', final path) when RegExp(r'^/memberships/\d+/plan-change$').hasMatch(path) => _changePlan(
        options,
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('POST', final path) when RegExp(r'^/memberships/\d+/refunds$').hasMatch(path) => _giveBack(
        options,
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('POST', final path) when RegExp(r'^/members/\d+/memberships$').hasMatch(path) => _sell(options, phone, int.parse(path.split('/')[2])),
      ('POST', '/check-ins/scan') => _scan(options, phone, gym),
      ('GET', '/members') => _json(200, {'data': _search('${options.queryParameters['search'] ?? ''}')}),
      ('POST', final path) when RegExp(r'^/members/\d+/check-ins$').hasMatch(path) => _atDesk(
        options,
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('GET', '/check-ins') => _today(options),
      ('GET', '/dashboard') => _dashboard(options, phone),
      ('GET', final path) when path.startsWith('/insights/') => _insight(options, phone, path.substring('/insights/'.length)),
      ('DELETE', final path) when RegExp(r'^/members/\d+/photo$').hasMatch(path) => () {
        _photos.remove(int.parse(path.split('/')[2]));
        return _empty();
      }(),
      ('POST', '/check-ins/offline') => _offline(options, phone, gym),
      ('GET', final path) when RegExp(r'^/members/\d+/memberships$').hasMatch(path) => _memberships(int.parse(path.split('/')[2])),
      ('POST', final path) when _payPath.hasMatch(path) => _pay(options, phone, gym, _dueAt(_payPath.firstMatch(path)!)),
      ('POST', final path) when _linkPath.hasMatch(path) => _openLink(options, phone, gym, _dueAt(_linkPath.firstMatch(path)!)),
      ('GET', '/payment-links') => _openLinks(options),
      ('GET', '/settings') => _json(200, {
        'data': {
          'message_language': 'en',
          'refer_a_friend': {'on': _refersFriends, 'reward': reward, 'welcome': welcome},
          'pay_in_parts': {'most_parts': mostParts, 'most_days': mostDays},
          'rules': {'check_in_again_minutes': checkInAgainMinutes, 'inside_minutes': insideMinutes},
          'package': {
            'plan': 'Everything',
            'features': _features,
            'limits': {
              'members': {'most': mostMembers, 'now': 4},
            },
          },
        },
      }),
      ('POST', final path) when _agreementPath.hasMatch(path) => _agree(options, phone, _dueAt(_agreementPath.firstMatch(path)!)),
      ('POST', final path) when _endAgreementPath.hasMatch(path) => _endAgreement(
        options,
        phone,
        _dueAt(_endAgreementPath.firstMatch(path)!),
      ),
      ('GET', '/staff') => _staffList(options, phone),
      ('GET', '/training-packages') => _packageList(options),
      ('GET', '/training-packs') => _trainingList(options, phone, gym),
      ('POST', '/training-packs') => _sellTraining(options, phone, gym),
      ('GET', final path) when RegExp(r'^/training-packs/\d+$').hasMatch(path) => _onTraining(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (training) => _json(200, {'data': _trainingJson(training, phone)}),
      ),
      ('GET', final path) when RegExp(r'^/training-packs/\d+/free-times$').hasMatch(path) => _onTraining(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (training) => _freeTimes(options, training),
      ),
      ('POST', final path) when RegExp(r'^/training-packs/\d+/(sessions|cancel)$').hasMatch(path) => _onTraining(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (training) =>
            path.endsWith('/cancel') ? _cancelTraining(options, phone, training) : _bookSession(options, phone, training),
      ),
      (_, final path) when _progressPath.hasMatch(path) => _onProgress(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (progress) => _progressOf(options, phone, progress, path.split('/')[3]),
      ),
      ('DELETE', final path) when RegExp(r'^/measurements/\d+$').hasMatch(path) => _deleteMeasurement(
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('POST', final path) when RegExp(r'^/progress-goals/\d+/stop$').hasMatch(path) => _stopGoal(
        phone,
        gym,
        int.parse(path.split('/')[2]),
      ),
      ('GET', '/training-sessions') => _sessionList(options, phone, gym),
      ('POST', final path) when RegExp(r'^/training-sessions/\d+/(done|no-show|confirm|decline|cancel)$').hasMatch(path) =>
        _changeSession(options, phone, gym, int.parse(path.split('/')[2]), path.split('/')[3]),
      ('GET', final path) when RegExp(r'^/trainers/\d+/hours$').hasMatch(path) => _hours(int.parse(path.split('/')[2])),
      ('PUT', final path) when RegExp(r'^/trainers/\d+/hours$').hasMatch(path) => _setHours(options, phone, int.parse(path.split('/')[2])),
      ('GET', '/trainer-time-off') => _timeOffList(options, phone),
      ('POST', '/trainer-time-off') => _addTimeOff(options, phone),
      ('DELETE', final path) when RegExp(r'^/trainer-time-off/\d+$').hasMatch(path) => _removeTimeOff(phone, int.parse(path.split('/')[2])),
      ('GET', '/class-passes') => phone == trainerPhone
          ? _json(403, {'message': 'This action is unauthorized.'})
          : _json(200, {'data': _passesOf(options)}),
      ('GET', '/class-pass-types') => _passTypeList(options),
      ('POST', '/class-passes') => _sellClassPass(options, phone, gym),
      ('POST', final path) when RegExp(r'^/class-passes/\d+/cancel$').hasMatch(path) => _cancelClassPass(options, phone, int.parse(path.split('/')[2])),
      ('GET', '/group-classes') => _classList(options, phone, gym),
      ('GET', final path) when RegExp(r'^/group-classes/\d+$').hasMatch(path) => _onClass(phone, gym, int.parse(path.split('/')[2]), _classWithPlaces),
      ('POST', final path) when RegExp(r'^/group-classes/\d+/(bookings|mark-rest-no-show|cancel)$').hasMatch(path) => _onClass(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (groupClass) => switch (path.split('/')[3]) {
          'bookings' => _bookClass(options, phone, groupClass),
          'cancel' => _cancelClass(options, phone, groupClass),
          _ => _markRestNoShow(phone, groupClass),
        },
      ),
      ('POST', final path) when RegExp(r'^/class-bookings/\d+/(cancel|mark)$').hasMatch(path) => _onPlace(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        path.endsWith('/mark') ? (groupClass, place) => _markPlace(options, groupClass, place)
            : (groupClass, place) => _giveUpPlace(options, groupClass, place),
      ),
      (_, final path) when phone == trainerPhone && RegExp('^/(stock|shop-sales)').hasMatch(path) => _json(403, {
        'message': 'This action is unauthorized.',
      }),
      ('GET', '/stock') => _stockList(phone, gym),
      ('POST', '/stock/deliveries') => _receiveDelivery(options, phone, gym),
      ('POST', '/stock/counts') => _countStock(options, phone, gym),
      ('GET', '/shop-sales') => _saleList(options, phone, gym),
      ('POST', '/shop-sales') => _sellProducts(options, phone, gym),
      ('GET', final path) when RegExp(r'^/shop-sales/\d+$').hasMatch(path) => _onSale(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (sale) => _json(200, {'data': _saleJson(sale)}),
      ),
      ('POST', final path) when RegExp(r'^/shop-sales/\d+/void$').hasMatch(path) => _onSale(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (sale) => _voidSale(options, phone, sale),
      ),
      ('GET', '/expense-categories') => phone == trainerPhone
          ? _json(403, {'message': 'This action is unauthorized.'})
          : _json(200, {'data': _expenseCategories}),
      ('GET', '/expenses') => _expenseList(options, phone, gym),
      ('POST', '/expenses') => _recordExpense(options, phone, gym),
      ('POST', final path) when RegExp(r'^/expenses/\d+/void$').hasMatch(path) => _voidExpense(options, phone, gym, int.parse(path.split('/')[2])),
      ('GET', '/cash-handovers') => _handoverList(options, phone, gym),
      ('POST', '/cash-handovers') => _handOver(options, phone, gym),
      ('GET', final path) when RegExp(r'^/cash-handovers/\d+$').hasMatch(path) => _onHandover(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (handover) => _json(200, {'data': _handoverJson(handover)}),
      ),
      ('POST', final path) when RegExp(r'^/cash-handovers/\d+/(confirm|cancel)$').hasMatch(path) => _onHandover(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (handover) => path.endsWith('/confirm')
            ? _confirmHandover(phone, handover)
            : _cancelHandover(options, phone, handover),
      ),
      ('GET', '/leads') => _leadList(options, phone, gym),
      ('POST', '/leads') => _addLead(options, phone, gym),
      ('GET', final path) when RegExp(r'^/leads/\d+$').hasMatch(path) => _onLead(phone, gym, int.parse(path.split('/')[2]), _oneLead),
      ('PATCH', final path) when RegExp(r'^/leads/\d+$').hasMatch(path) => _onLead(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (lead) => _changeLead(options, phone, gym, lead),
      ),
      ('POST', final path) when RegExp(r'^/leads/\d+/(notes|trial|lost|reopen)$').hasMatch(path) => _onLead(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (lead) => switch (path.split('/')[3]) {
          'notes' => _logLead(options, phone, lead),
          'trial' => _startTrial(options, phone, gym, lead),
          'lost' => _loseLead(options, phone, lead),
          _ => _reopenLead(phone, lead),
        },
      ),
      ('GET', '/charges') => _json(200, {'data': _charges}),
      ('GET', '/invoices') => _invoiceList(options),
      ('POST', '/invoices') => _raiseInvoice(options, phone, gym),
      ('POST', final path) when RegExp(r'^/invoices/\d+/cancel$').hasMatch(path) => _cancelInvoice(options, phone, int.parse(path.split('/')[2])),
      ('POST', final path) when RegExp(r'^/payment-links/\d+/sms$').hasMatch(path) => _textLink(int.parse(path.split('/')[2])),
      ('GET', '/my-shifts') => _myShifts(options, phone, gym),
      ('GET', '/staff-hours/mine') => _myHours(options, phone, gym),
      ('GET', '/clock-in') => _clockStatus(phone, gym),
      ('POST', '/clock-in') => _clockIn(options, phone, gym),
      ('POST', '/clock-out') => _clockOut(options, phone),
      ('GET', '/staff-in-now') => _staffInNow(phone, gym),
      ('GET', '/rota') => _rota(options, phone, gym),
      ('GET' || 'PUT', final path) when RegExp(r'^/staff/\d+/week$').hasMatch(path) =>
        _onStaffRota(options, phone, int.parse(path.split('/')[2]), 'week'),
      ('PUT', final path) when RegExp(r'^/staff/\d+/shifts$').hasMatch(path) =>
        _onStaffRota(options, phone, int.parse(path.split('/')[2]), 'shifts'),
      ('POST', final path) when RegExp(r'^/staff/\d+/time-off$').hasMatch(path) =>
        _onStaffRota(options, phone, int.parse(path.split('/')[2]), 'time-off'),
      ('DELETE', final path) when RegExp(r'^/staff-time-off/\d+$').hasMatch(path) =>
        _removeStaffTimeOff(phone, int.parse(path.split('/')[2])),
      ('POST', final path) when RegExp(r'^/shifts/\d+/(take-off|undo)$').hasMatch(path) =>
        _onShift(options, phone, int.parse(path.split('/')[2]), path.split('/')[3]),
      ('GET', '/staff-hours') => _everyonesHours(options, phone, gym),
      ('GET', '/clock-ins') => _clockInList(options, phone, gym),
      ('POST', '/clock-ins') => _recordTime(options, phone),
      ('PATCH', final path) when RegExp(r'^/clock-ins/\d+$').hasMatch(path) =>
        _onClockIn(options, phone, int.parse(path.split('/')[2]), removes: false),
      ('POST', final path) when RegExp(r'^/clock-ins/\d+/remove$').hasMatch(path) =>
        _onClockIn(options, phone, int.parse(path.split('/')[2]), removes: true),
      ('GET', '/leave-requests') => _leaveRequestList(options, phone, gym),
      ('POST', '/leave-requests') => _askForLeave(options, phone),
      ('GET', final path) when RegExp(r'^/leave-requests/\d+$').hasMatch(path) => _onLeaveRequest(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (request) => _json(200, {'data': _leaveRequestInFull(request, phone)}),
      ),
      ('POST', final path) when RegExp(r'^/leave-requests/\d+/(withdraw|approve|refuse)$').hasMatch(path) => _onLeaveRequest(
        phone,
        gym,
        int.parse(path.split('/')[2]),
        (request) => _answerLeave(options, phone, request, path.split('/')[3]),
      ),
      ('GET', '/leave/mine') => _json(200, {
        ..._leaveYear(_dayIn(options)),
        'data': _leaveOf(_staffId(phone), _dayIn(options).year),
      }),
      ('GET', '/leave') => _everyonesLeave(options, phone),
      ('PUT', final path) when RegExp(r'^/staff/\d+/leave$').hasMatch(path) => _setLeave(options, phone, int.parse(path.split('/')[2])),
      ('GET', final path) when RegExp(r'^/shifts/\d+/colleagues$').hasMatch(path) => _swapColleagues(
        phone,
        int.parse(path.split('/')[2]),
      ),
      ('GET', '/shift-swaps') => _swapList(options, phone, gym),
      ('POST', '/shift-swaps') => _askToSwap(options, phone),
      ('POST', final path) when RegExp(r'^/shift-swaps/\d+/(accept|decline|withdraw|approve|refuse)$').hasMatch(path) =>
        _answerSwap(options, phone, gym, int.parse(path.split('/')[2]), path.split('/')[3]),
      ('GET', '/my-pay') => _myPay(phone, gym),
      ('GET', '/my-pay/account') => _json(200, {'data': _accountsJson(phone, gym), 'banks': _bankList}),
      ('PUT', '/my-pay/account') => _enterAccount(options, phone, gym),
      ('DELETE', '/my-pay/account') => _removeAccount(phone, gym),
      ('GET', '/pay-accounts') => _accountsToConfirm(phone),
      ('POST', final path) when RegExp(r'^/pay-accounts/\d+/(confirm|refuse)$').hasMatch(path) =>
        _answerAccount(options, phone, int.parse(path.split('/')[2]), confirms: path.endsWith('/confirm')),
      ('GET', '/staff-pay') => _monthOfPay(options, phone, gym),
      ('GET', final path) when RegExp(r'^/staff-pay/\d+$').hasMatch(path) =>
        _onPay(options, phone, int.parse(path.split('/')[2]), null),
      ('POST', final path) when RegExp(r'^/staff-pay/\d+/(approve|mark-paid)$').hasMatch(path) =>
        _onPay(options, phone, int.parse(path.split('/')[2]), path.split('/')[3]),
      ('GET', '/notifications') => _inbox(phone, gym),
      ('POST', '/notifications/read-all') => _readAll(phone, gym),
      ('POST', final path) when RegExp(r'^/notifications/[^/]+/read$').hasMatch(path) => _read(phone, gym, path.split('/')[2]),
      ('GET', '/notification-preferences') => _json(200, {'data': _choices(phone, gym)}),
      ('PATCH', '/notification-preferences') => _choose(options, phone, gym),
      _ => _json(404, {'message': 'Not found.'}),
    };
  }

  // What the gym has of the platform

  Map<String, String> get _features => {
    for (final name in const [
      'classes', 'training', 'progress', 'shifts', 'shop', 'invoices', 'online_payments', 'offers', 'leads', //
      'staff_pay', 'insights',
    ])
      name: 'included',
    if (fewerFeatures) ...fewer,
    ...features,
  };

  /// What each path belongs to, and what of it starts something new.
  static final _partOf = <(String, RegExp, RegExp)>[
    ('classes', RegExp('^/(group-classes|class-)'), RegExp(r'^/class-passes$')),
    ('training', RegExp('^/training-'), RegExp(r'^/training-packs$')),
    ('progress', RegExp(r'^/members/\d+/(progress|measurements|goals)$'), RegExp('(measurements|goals)\$')),
    ('shop', RegExp('^/(stock|shop-sales)'), RegExp(r'^/(shop-sales|stock/deliveries)$')),
    ('invoices', RegExp('^/(invoices|charges)'), RegExp(r'^/invoices$')),
    ('leads', RegExp('^/leads'), RegExp(r'^/leads$')),
    ('insights', RegExp('^/insights/'), RegExp('^\$')),
    // A gym only finishing with it may still approve and pay; a new bank
    // account is refused by itself.
    ('staff_pay', RegExp('^/(my-pay|staff-pay|pay-accounts)'), RegExp('^\$')),
    (
      'shifts',
      RegExp(
        r'^/(my-shifts|clock-in|clock-out|staff-in-now|staff-hours|leave|shift-swaps|shifts/|rota|staff-time-off/|'
        r'staff/\d+/(leave|week|shifts|time-off)$)',
      ),
      RegExp(
        r'^/(clock-ins?|leave-requests|shift-swaps|shifts/\d+/colleagues|staff-time-off/\d+|'
        r'staff/\d+/(leave|week|shifts|time-off))$',
      ),
    ),
  ];

  /// The API's refusal of a part the gym doesn't have, or of something new
  /// in one it is only finishing.
  ResponseBody? _notInPackage(String method, String path) {
    bool isRefused(String feature, {required bool starts}) => switch (_features[feature]) {
      'included' => false,
      'finishing' => starts,
      _ => true,
    };
    var part = _partOf.where((part) => part.$2.hasMatch(path)).firstOrNull;
    // Who a shift could be swapped with is only asked to start a swap, and
    // someone's week to set it.
    var starts =
        (const {'POST', 'PUT', 'DELETE'}.contains(method) || path.endsWith('/colleagues') || path.endsWith('/week')) &&
        (part?.$3.hasMatch(path) ?? false);
    if (path.startsWith('/payment-links') || _linkPath.hasMatch(path)) {
      part = ('online_payments', _linkPath, _linkPath);
      starts = _linkPath.hasMatch(path);
    }
    if (part == null || !isRefused(part.$1, starts: starts)) return null;
    return _json(403, {
      'message': "The gym's platform plan doesn't include this: ${part.$1.replaceAll('_', ' ')}. An owner can ask for a bigger plan.",
      'code': 'NOT_IN_PACKAGE',
    });
  }

  /// Owners, managers and receptionists, who sell and book for members.
  static bool _isAtTheDesk(String phone) => phone == staffPhone || _isReceptionist(phone);

  static bool _isReceptionist(String phone) => phone == twoGymsPhone || phone == eveningPhone;

  // Photos

  /// Each member's photo, as a data link the desk can show offline.
  final _photos = <Object?, String>{};

  /// Keeps a photo taken at the desk, with the API's limits: an image, up
  /// to 5 MB.
  Future<ResponseBody> _savePhoto(RequestOptions options, int memberId) async {
    final form = options.data;
    final file = form is FormData ? form.files.where((entry) => entry.key == 'photo').firstOrNull?.value : null;
    if (file == null) {
      return _json(422, {
        'message': 'The photo field is required.',
        'errors': {
          'photo': ['The photo field is required.'],
        },
      });
    }
    // Dio has already read the original for the request.
    final bytes = <int>[for (final chunk in await file.clone().finalize().toList()) ...chunk];
    if (bytes.length > 5 * 1024 * 1024) {
      return _json(422, {
        'message': 'The photo may not be bigger than 5 MB.',
        'errors': {
          'photo': ['The photo may not be bigger than 5 MB.'],
        },
      });
    }
    _photos[memberId] = 'data:image/jpeg;base64,${base64.encode(bytes)}';
    return _empty();
  }

  // Payments

  /// Every membership, oldest first. Abebe's started this month and he
  /// owes 1,000 ETB of it; Tigist's ended last week; Hana's is current.
  late final _sold = <_FakeMembership>[
    _FakeMembership(id: 101, memberId: 1, plan: _plans[0], startsOn: _inDays(-12), endsOn: _inDays(18), priceMinor: 150000, owedMinor: 100000),
    _FakeMembership(id: 102, memberId: 2, plan: _plans[0], startsOn: _inDays(-35), endsOn: _inDays(-6), priceMinor: 150000),
    // Hana is away for three days next week, so her plan ends three days later.
    _FakeMembership(id: 103, memberId: 3, plan: _plans[0], startsOn: _inDays(-12), endsOn: _inDays(21), priceMinor: 150000)
      ..freezes.add(_FakeFreeze(id: 301, startsOn: _inDays(6), endsOn: _inDays(8), reason: 'Travelling')),
    _FakeMembership(id: 104, memberId: 4, plan: _plans[1], startsOn: _inDays(-43), endsOn: _inDays(47), priceMinor: 400000),
    // Rahel's free trial was yesterday.
    _FakeMembership(id: 105, memberId: 5, plan: _trialDay, startsOn: _inDays(-1), endsOn: _inDays(-1), priceMinor: 0),
  ];

  /// What members owe on besides memberships, oldest first: Meron's
  /// training, class pass and invoices, one of them overdue. Invoices raised
  /// at the desk join them.
  late final _otherDues = <_FakeDue>[
    _FakeTraining(id: 601, memberId: 4, package: _packages[1], trainer: _dawit, owedMinor: 200000, startsOn: _inDays(-20), endsOn: _inDays(39)),
    _FakeClassPass(id: 51, memberId: 4, type: _passTypes[1], priceMinor: 100000, owedMinor: 60000, startsOn: _inDays(-10), endsOn: _inDays(19), usedBefore: 2),
    _FakeInvoice(id: 304, number: 4, memberId: 4, lines: [_line(1, 'Locker for a month', 1, 30000)], owedMinor: 0, startsOn: _inDays(-45), dueOn: _inDays(-38)),
    _FakeInvoice(id: 309, number: 9, memberId: 4, lines: [_line(1, 'Locker for a month', 1, 30000), _line(2, 'Towel', 2, 5000)], owedMinor: 30000, startsOn: _inDays(-15), dueOn: _inDays(-8), repeats: true),
    _FakeInvoice(id: 312, number: 12, memberId: 4, lines: [_line(null, 'A lost locker key', 1, 15000)], owedMinor: 15000, startsOn: _inDays(-1), dueOn: _inDays(6), note: 'Lost on Monday.'),
    _FakeTraining(id: 602, memberId: 3, package: _packages[0], trainer: _sara, owedMinor: 0, startsOn: _inDays(-10), endsOn: _inDays(19)),
  ];

  DateTime _inDays(int days) => _todayDate.add(Duration(days: days));

  List<_Payable> get _payables => [..._sold, ..._otherDues];
  var _receipts = 0;

  /// Pay-online links not paid yet, by id: what each pays for and when the
  /// link was last texted.
  final _links = <int, ({_Payable due, int amountMinor, DateTime? textedAt})>{};

  DateTime get _todayDate => DateTime(_now().year, _now().month, _now().day);

  /// Everything [member] owes: on memberships, training, class passes and
  /// invoices.
  int _owed(Map<String, Object?> member) => _payables
      .where((each) => each.memberId == member['id'] && each.cancelReason == null)
      .fold(0, (sum, each) => sum + each.owedMinor);

  /// The member's membership today, or else their latest.
  _FakeMembership? _currentOf(Map<String, Object?> member) {
    final theirs = _sold.where((each) => each.memberId == member['id']).toList();
    return theirs.where((each) => each.covers(_todayDate)).firstOrNull ?? theirs.lastOrNull;
  }

  Map<String, Object?> _membershipJson(_FakeMembership membership, {bool withMoney = false}) {
    final link = _links.entries.where((entry) => entry.value.due == membership).firstOrNull;
    return {
      'id': membership.id,
      'member_id': membership.memberId,
      'plan': {'id': membership.plan.id, 'name': membership.plan.name, 'for_trials': membership.plan == _trialDay},
      'status': membership.statusOn(_todayDate),
      'starts_on': _iso(membership.startsOn),
      'ends_on': _iso(membership.endsOn),
      if (withMoney) ...{
        'list_price': _money(membership.plan.priceMinor),
        'price': _money(membership.priceMinor),
        'discount': membership.discountReason == null
            ? null
            : {'amount': _money(membership.plan.priceMinor - membership.priceMinor), 'reason': membership.discountReason},
        'amount_paid': _money(membership.paidMinor),
        'balance_due': _money(membership.owedMinor),
        ..._agreedJson(membership),
        'changed_to': _changedJson(membership.changedTo),
        'changed_from': _changedJson(membership.changedFrom),
        'unused_value': membership.changedTo == null ? null : _money(membership.unusedMinor),
        // A cancelled one may give back all that was paid.
        'left_to_refund': _money(
          membership.changedTo == null && membership.cancelReason != null
              ? membership.paidMinor
              : membership.leftToRefundMinor,
        ),
        'freeze_days_allowed': membership.freezeDaysAllowed,
        'freeze_days_used': membership.freezeDaysUsed,
        'freezes': [
          for (final freeze in membership.freezes)
            {
              'id': freeze.id,
              'starts_on': _iso(freeze.startsOn),
              'ends_on': _iso(freeze.endsOn),
              'days': freeze.days,
              'reason': freeze.reason,
              'frozen_in_app': false,
            },
        ],
        'cancellation': membership.cancelReason == null ? null : {'cancelled_at': _now().toUtc().toIso8601String(), 'reason': membership.cancelReason},
        'open_payment_link': link == null
            ? null
            : {'id': link.key, 'amount': _money(link.value.amountMinor), 'checkout_url': 'https://checkout.chapa.co/demo'},
      },
    };
  }

  Map<String, Object?>? _changedJson(_FakeMembership? other) => other == null
      ? null
      : {
          'id': other.id,
          'plan': {'id': other.plan.id, 'name': other.plan.name},
          'starts_on': _iso(other.startsOn),
          'ends_on': _iso(other.endsOn),
        };

  /// Changes a membership to another plan today (`POST`), or says what that
  /// comes to (`GET`), with the API's sums (ADR 0078). Visits used aren't
  /// kept here, so a visit pack counts by its days.
  ResponseBody _changePlan(RequestOptions options, String phone, String gym, int membershipId) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final old = _sold.where((each) => each.id == membershipId).firstOrNull;
    if (old == null) return _json(404, {'message': 'Not found.'});
    final making = options.method == 'POST';
    final fields = making ? _fields(options) : options.queryParameters;
    final plan = _plans.where((plan) => '${plan.id}' == '${fields['plan_id']}').firstOrNull;
    if (plan == null) return _refuse('plan_id', 'Choose a plan of this gym that is still on sale.');
    if (old.cancelReason != null) return _refuse('membership', 'This membership is cancelled.');
    if (old.endsOn.isBefore(_todayDate)) return _refuse('membership', 'This membership has already ended.');
    if (plan == _trialDay) {
      return _refuse('plan_id', 'This plan is for free trials. Start a trial from the lead instead, or sell another plan.');
    }
    if (plan == old.plan) return _refuse('plan_id', 'The member is already on this plan. Renew it instead.');
    final sale = _salePrice(Map<String, dynamic>.of(fields), plan.priceMinor, owner: phone == staffPhone);
    if (sale.refusal case final refusal?) return refusal;

    final startsOn = old.startsOn.isAfter(_todayDate) ? old.startsOn : _todayDate;
    final endsOn = DateTime(startsOn.year, startsOn.month + plan.months, startsOn.day).subtract(const Duration(days: 1));
    int daysFrom(DateTime from) {
      final frozen = old.freezes.fold(0, (sum, freeze) {
        final first = freeze.startsOn.isAfter(from) ? freeze.startsOn : from;
        return first.isAfter(freeze.endsOn) ? sum : sum + _daysBetween(first, freeze.endsOn) + 1;
      });
      return _daysBetween(from, old.endsOn) + 1 - frozen;
    }

    final (days, daysLeft) = (daysFrom(old.startsOn), daysFrom(startsOn));
    // Down to a whole birr, unless nothing was used.
    final unused = daysLeft == days ? old.priceMinor : old.priceMinor * daysLeft ~/ days ~/ 100 * 100;
    final paidLessUsed = old.paidMinor - (old.priceMinor - unused);
    final credit = paidLessUsed > 0 ? paidLessUsed : 0;
    final moved = credit > sale.priceMinor ? sale.priceMinor : credit;
    final toGiveBack = credit - moved;
    final stillOwed = paidLessUsed < 0 ? -paidLessUsed : 0;
    final queued = [
      for (final each in _sold)
        if (each.memberId == old.memberId && each.cancelReason == null && each.startsOn.isAfter(old.endsOn)) each,
    ];
    // Booked classes the new plan doesn't include: a class pass that covers
    // one keeps the place, while it has classes left.
    final (kept, lost) = (<(_FakePlace, _FakeClassPass)>[], <(_FakeClass, _FakePlace)>[]);
    final left = <_FakeClassPass, int>{};
    for (final groupClass in _classes) {
      if (groupClass.cancelReason != null || _started(groupClass) || groupClass.type != _spinning || plan.id == 3) continue;
      for (final place in groupClass.places) {
        if (place.memberId != old.memberId || place.status != 'booked' || place.pass != null) continue;
        final pass = _passesFor(old.memberId, groupClass)
            .where((pass) => left.putIfAbsent(pass, () => _passLeft(pass)) > 0)
            .firstOrNull;
        if (pass == null) {
          lost.add((groupClass, place));
        } else {
          left[pass] = left[pass]! - 1;
          kept.add((place, pass));
        }
      }
    }

    if (!making) {
      return _json(200, {
        'data': {
          'membership_id': old.id,
          'plan': {'id': plan.id, 'name': plan.name},
          'starts_on': _iso(startsOn),
          'ends_on': _iso(endsOn),
          'list_price': _money(plan.priceMinor),
          'price': _money(sale.priceMinor),
          'unused': {
            'days': days,
            'days_left': daysLeft,
            'visits': old.plan.visitLimit,
            'visits_left': old.plan.visitLimit,
            'value': _money(unused),
          },
          'credit': _money(moved),
          'to_pay': _money(sale.priceMinor - moved),
          'left_to_refund': _money(toGiveBack),
          'still_owed': _money(stillOwed),
          'can_make': toGiveBack == 0 || phone == staffPhone,
          'memberships_moved': queued.length,
          'places_cancelled': [
            for (final (groupClass, _) in lost)
              {
                'class_id': groupClass.id,
                'class_type': {'id': groupClass.type.id, 'name': groupClass.type.name},
                'branch': {'id': groupClass.branchId, 'name': _branchNames[groupClass.branchId]},
                'starts_at': _withOffset(groupClass.startsAt),
              },
          ],
        },
      });
    }

    if (toGiveBack > 0 && phone != staffPhone) {
      return _refuse(
        'plan_id',
        'This change leaves ${_money(toGiveBack)['formatted']} to give back, so an owner or manager has to make it.',
      );
    }
    final daysLater = _daysBetween(old.endsOn, endsOn);
    for (final each in queued) {
      each
        ..startsOn = each.startsOn.add(Duration(days: daysLater))
        ..endsOn = each.endsOn.add(Duration(days: daysLater));
    }
    final changed = _FakeMembership(
      id: 200 + _sold.length,
      memberId: old.memberId,
      plan: plan,
      startsOn: startsOn,
      endsOn: endsOn,
      priceMinor: sale.priceMinor,
      owedMinor: sale.priceMinor - moved,
      discountReason: sale.reason,
    )..changedFrom = old;
    if (moved > 0) {
      for (final (due, type) in [(old, 'refund'), (changed, 'payment')]) {
        _paid.add(
          _receiptJson(
            due,
            id: 900 + _receipts,
            number: 'R-${(++_receipts).toString().padLeft(6, '0')}',
            amountMinor: moved,
            method: 'plan_change',
            paidOn: _iso(_todayDate),
          )..['type'] = type,
        );
      }
    }
    old
      ..changedTo = changed
      ..unusedMinor = unused
      ..owedMinor = stillOwed
      ..leftToRefundMinor = toGiveBack
      ..freezes.removeWhere((freeze) => !freeze.startsOn.isBefore(startsOn));
    if (old.startsOn.isBefore(startsOn)) {
      old.endsOn = startsOn.subtract(const Duration(days: 1));
    } else {
      old.cancelReason = 'Changed to ${plan.name}.';
    }
    _links.removeWhere((_, link) => link.due == old);
    _sold.add(changed);
    for (final (place, pass) in kept) {
      place.pass = pass;
    }
    for (final (groupClass, place) in lost) {
      _freePlace(groupClass, place);
    }
    return _json(201, {'data': _membershipJson(changed, withMoney: true)});
  }

  /// Whole days from one day to another, whatever the clocks do between.
  static int _daysBetween(DateTime from, DateTime to) =>
      DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  /// Records money given back on a membership changed to another plan.
  /// Owners and the accountant; cash comes off their drawer.
  ResponseBody _giveBack(RequestOptions options, String phone, String gym, int membershipId) {
    if (phone != staffPhone && phone != accountantPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final membership = _sold.where((each) => each.id == membershipId).firstOrNull;
    if (membership == null) return _json(404, {'message': 'Not found.'});
    final body = _fields(options);
    final amount = _minorOf(body['amount']);
    if (amount == null || amount <= 0) return _refuse('amount', 'The amount must be more than zero.');
    if (membership.changedTo == null) {
      return _refuse('membership', 'Only a cancelled membership can be refunded. Cancel it first.');
    }
    if (amount > membership.leftToRefundMinor) {
      return _refuse(
        'amount',
        membership.leftToRefundMinor == 0
            ? 'Nothing is left to refund on this membership.'
            : 'Only ${_money(membership.leftToRefundMinor)['formatted']} is left to refund on this membership.',
      );
    }
    final reference = '${body['reference'] ?? ''}'.trim();
    if (body['method'] != 'cash' && reference.isEmpty) {
      return _refuse('reference', 'Enter the transaction number from the payment confirmation.');
    }
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    if (branch == null) return _refuse('branch_id', 'Choose the branch where the money was taken.');
    membership.leftToRefundMinor -= amount;
    final refund = _receiptJson(
      membership,
      id: 900 + _receipts,
      number: 'R-${(++_receipts).toString().padLeft(6, '0')}',
      amountMinor: amount,
      method: '${body['method']}',
      reference: reference.isEmpty ? null : reference,
      paidOn: _iso(_todayDate),
      branch: branch,
    )..['type'] = 'refund';
    _paid.add(refund);
    if (body['method'] == 'cash') _addCash(phone, branch['id']! as int, -amount);
    return _json(201, {'data': refund});
  }

  static String _iso(DateTime day) => day.toIso8601String().substring(0, 10);

  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

  /// As the API writes dates in its messages: "2 November 2026".
  static String _longDate(DateTime day) => '${day.day} ${_months[day.month - 1]} ${day.year}';

  ResponseBody _memberships(int memberId) {
    if (!_members.any((member) => member['id'] == memberId)) return _json(404, {'message': 'Not found.'});
    return _json(200, {
      'data': [
        for (final membership in _sold.reversed)
          if (membership.memberId == memberId) _membershipJson(membership, withMoney: true),
      ],
    });
  }

  // Freezes and cancellations

  var _freezeIds = 400;

  /// Freezes a membership, with the API's rules: from today at the earliest
  /// and within the plan's freeze days unless an owner, one freeze at a time,
  /// while the membership runs. Its end moves later by the frozen days.
  ResponseBody _freeze(RequestOptions options, String phone, int membershipId) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final membership = _sold.where((each) => each.id == membershipId).firstOrNull;
    if (membership == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final owner = phone == staffPhone;
    final reason = '${body['reason'] ?? ''}'.trim();
    if (body['ends_on'] is! String) return _refuse('ends_on', 'The ends on field is required.');
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    final startsOn = body['starts_on'] is String ? DateTime.parse(body['starts_on']! as String) : _todayDate;
    final endsOn = DateTime.parse(body['ends_on']! as String);
    if (startsOn.isBefore(_todayDate) && !owner) {
      return _refuse('starts_on', 'Only owners and managers can start a freeze on a past date.');
    }
    if (membership.cancelReason != null) return _refuse('membership', 'This membership is cancelled.');
    if (membership.endsOn.isBefore(_todayDate)) return _refuse('membership', 'This membership has already ended.');
    if (endsOn.isBefore(startsOn)) return _refuse('ends_on', "The last day of the freeze can't be before its first day.");
    if (!membership.covers(startsOn)) {
      return _refuse(
        'starts_on',
        'A freeze must start while the membership runs, from ${_longDate(membership.startsOn)} to ${_longDate(membership.endsOn)}.',
      );
    }
    final clash = membership.freezes.where((each) => !startsOn.isAfter(each.endsOn) && !endsOn.isBefore(each.startsOn)).firstOrNull;
    if (clash != null) {
      return _refuse('starts_on', 'This membership is already frozen from ${_longDate(clash.startsOn)} to ${_longDate(clash.endsOn)}.');
    }
    final days = endsOn.difference(startsOn).inDays + 1;
    final left = membership.freezeDaysAllowed - membership.freezeDaysUsed;
    if (days > left && !owner) {
      return _refuse(
        'ends_on',
        left > 0 ? 'This membership can be frozen for $left more ${left == 1 ? 'day' : 'days'}.' : 'This membership has no freeze days left.',
      );
    }
    membership
      ..freezes.add(_FakeFreeze(id: _freezeIds++, startsOn: startsOn, endsOn: endsOn, reason: reason))
      ..endsOn = membership.endsOn.add(Duration(days: days));
    return _json(201, {'data': _membershipJson(membership, withMoney: true)});
  }

  /// Ends a freeze early: one that started stops yesterday, one still to come
  /// is removed, and the membership ends that many days sooner.
  ResponseBody _endFreeze(String phone, int membershipId, int freezeId) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final membership = _sold.where((each) => each.id == membershipId).firstOrNull;
    final freeze = membership?.freezes.where((each) => each.id == freezeId).firstOrNull;
    if (membership == null || freeze == null) return _json(404, {'message': 'Not found.'});
    if (membership.cancelReason != null) return _refuse('membership', 'This membership is cancelled.');
    if (freeze.endsOn.isBefore(_todayDate)) return _refuse('freeze', 'This freeze has already ended.');
    final int daysBack;
    if (freeze.startsOn.isBefore(_todayDate)) {
      daysBack = freeze.endsOn.difference(_todayDate).inDays + 1;
      freeze.endsOn = _todayDate.subtract(const Duration(days: 1));
    } else {
      daysBack = freeze.days;
      membership.freezes.remove(freeze);
    }
    membership.endsOn = membership.endsOn.subtract(Duration(days: daysBack));
    return _json(200, {'data': _membershipJson(membership, withMoney: true)});
  }

  /// Cancels a membership that runs or is still to come; owners only here.
  ResponseBody _cancel(RequestOptions options, String phone, int membershipId) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final membership = _sold.where((each) => each.id == membershipId).firstOrNull;
    if (membership == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final reason = '${body['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (membership.cancelReason != null) return _refuse('membership', 'This membership is already cancelled.');
    if (membership.endsOn.isBefore(_todayDate)) return _refuse('membership', 'This membership has already ended.');
    membership.cancelReason = reason;
    return _json(200, {'data': _membershipJson(membership, withMoney: true)});
  }

  // Plans

  static const _plans = [
    _FakePlan(id: 2, name: 'Monthly', priceMinor: 150000, months: 1),
    _FakePlan(id: 3, name: '3 months', priceMinor: 400000, months: 3),
    _FakePlan(id: 4, name: '10 visits', priceMinor: 120000, months: 2, visitLimit: 10, branchIds: [1]),
    _trialDay,
  ];

  /// Given to leads as a free trial, never sold (ADR 0075).
  static const _trialDay = _FakePlan(id: 5, name: 'Trial day', priceMinor: 0, months: 0, days: 1);

  ResponseBody _planList(String phone, String gym) => _json(200, {
    'data': [
      for (final plan in _plans)
        {
          'id': plan.id,
          'name': plan.name,
          'description': null,
          'price': _money(plan.priceMinor),
          'duration': {'count': plan.days ?? plan.months, 'unit': plan.days == null ? 'month' : 'day'},
          'freeze_days_allowed': 7,
          'visit_limit': plan.visitLimit,
          'for_trials': plan == _trialDay,
          'available_at_all_branches': plan.branchIds == null,
          'branches': [
            if (plan.branchIds case final ids?)
              for (final branch in _branches(phone, gym))
                if (ids.contains(branch['id'])) branch,
          ],
        },
    ],
  });

  /// Sells a plan, with the API's rules: the first free day unless one is
  /// given, past days and typed discounts only for owners, the promo code
  /// VOLT10 for 10% off.
  ResponseBody _sell(RequestOptions options, String phone, int memberId) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final member = _members.where((member) => member['id'] == memberId).firstOrNull;
    if (member == null) return _json(404, {'message': 'Not found.'});
    final plan = _plans.where((plan) => plan.id == body['plan_id']).firstOrNull;
    if (plan == null) return _refuse('plan_id', 'Choose a plan of this gym that is still on sale.');
    if (plan == _trialDay) {
      return _refuse('plan_id', 'This plan is for free trials. Start a trial from the lead instead, or sell another plan.');
    }
    final owner = phone == staffPhone;
    final theirs = _sold.where((each) => each.memberId == memberId && each.cancelReason == null).toList();
    final lastEnd = theirs.map((each) => each.endsOn).fold<DateTime?>(null, (latest, end) => latest == null || end.isAfter(latest) ? end : latest);
    final firstFree = lastEnd == null || lastEnd.isBefore(_todayDate) ? _todayDate : lastEnd.add(const Duration(days: 1));
    final startsOn = switch (body['starts_on']) {
      final String day => DateTime.parse(day),
      _ => firstFree,
    };
    if (startsOn.isBefore(_todayDate) && !owner) {
      return _refuse('starts_on', 'Only owners and managers can start a membership on a past date.');
    }
    final sale = _salePrice(body, plan.priceMinor, owner: owner);
    if (sale.refusal case final refusal?) return refusal;
    final endsOn = DateTime(startsOn.year, startsOn.month + plan.months, startsOn.day).subtract(const Duration(days: 1));
    final clash = theirs.where((each) => !startsOn.isAfter(each.endsOn) && !endsOn.isBefore(each.startsOn)).firstOrNull;
    if (clash != null) {
      return _refuse(
        'starts_on',
        'The member already has a membership from ${_longDate(clash.startsOn)} to ${_longDate(clash.endsOn)}. '
            'The first free start date is ${_longDate(firstFree)}.',
      );
    }
    final membership = _FakeMembership(
      id: 200 + _sold.length,
      memberId: memberId,
      plan: plan,
      startsOn: startsOn,
      endsOn: endsOn,
      priceMinor: sale.priceMinor,
      owedMinor: sale.priceMinor,
      discountReason: sale.reason,
    );
    _sold.add(membership);
    _leadJoined(member, plan, phone);
    return _json(201, {'data': _membershipJson(membership, withMoney: true)});
  }

  /// What a sale costs, with the API's rules for its promo code or discount,
  /// the same for a plan and a class pass.
  ({int priceMinor, String? reason, ResponseBody? refusal}) _salePrice(
    Map<String, dynamic> body,
    int listMinor, {
    required bool owner,
  }) {
    final discount = '${body['discount'] ?? ''}'.trim();
    final promo = '${body['promo_code'] ?? ''}'.trim();
    ({int priceMinor, String? reason, ResponseBody? refusal}) refuse(String field, String message) =>
        (priceMinor: listMinor, reason: null, refusal: _refuse(field, message));
    if (discount.isNotEmpty && !owner) return refuse('discount', 'Only owners and managers can give a discount.');
    if (discount.isNotEmpty && promo.isNotEmpty) return refuse('promo_code', 'The promo code field prohibits discount from being present.');
    if (discount.isNotEmpty && '${body['discount_reason'] ?? ''}'.trim().isEmpty) {
      return refuse('discount_reason', 'The discount reason field is required when discount is present.');
    }
    if (discount.isNotEmpty) {
      final percent = RegExp(r'^(\d+)%$').firstMatch(discount);
      final off = percent == null ? _minorOf(discount) : listMinor * int.parse(percent.group(1)!) ~/ 100;
      if (off == null) {
        return refuse('discount', 'Cannot read [$discount] as a discount. Expected an amount like 500 or a percentage like 10%.');
      }
      if (off <= 0) return refuse('discount', 'A discount must be more than zero, not [$discount].');
      if (off > listMinor) return refuse('discount', 'The discount is more than the price of ${_money(listMinor)['formatted']}.');
      return (priceMinor: listMinor - off, reason: '${body['discount_reason']}'.trim(), refusal: null);
    }
    if (promo.isNotEmpty) {
      if (promo.toUpperCase() != 'VOLT10') return refuse('promo_code', "This promo code doesn't exist. Check how it is spelled.");
      return (priceMinor: listMinor - listMinor ~/ 10, reason: 'Promo code VOLT10', refusal: null);
    }
    return (priceMinor: listMinor, reason: null, refusal: null);
  }

  /// "1,000.50" as santim, or null when it isn't an amount.
  static int? _minorOf(Object? amount) {
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch('${amount ?? ''}'.replaceAll(',', ''));
    if (match == null) return null;
    return int.parse(match.group(1)!) * 100 + int.parse((match.group(2) ?? '0').padRight(2, '0'));
  }

  ResponseBody _refuse(String field, String message) => _json(422, {
    'message': message,
    'errors': {
      field: [message],
    },
  });

  static final _payPath = RegExp(r'^/(memberships|training-packs|class-passes|invoices)/(\d+)/payments$');
  static final _linkPath = RegExp(r'^/(memberships/\d+/payment-links|(?:training-packs|class-passes|invoices)/\d+/payment-link)$');

  /// What a payment or link path is about.
  _Payable? _dueAt(RegExpMatch match) {
    final [kind, id, ...] = match.group(0)!.substring(1).split('/');
    return _payables.where((each) => each.kind == kind && '${each.id}' == id).firstOrNull;
  }

  // Paying in parts (ADR 0077)

  static final _agreementPath = RegExp(r'^/(memberships|training-packs|class-passes)/(\d+)/agreement$');
  static final _endAgreementPath = RegExp(r'^/(memberships|training-packs|class-passes)/(\d+)/agreement/end$');

  /// The parts agreed on what members owe, as they run now.
  late final _agreements = <_Payable, _FakeAgreement>{
    // Meron's class pass: half was due 3 days ago.
    _otherDues[1]: _FakeAgreement(
      id: 71,
      parts: [(_inDays(-3), 30000), (_inDays(11), 30000)],
      agreedOn: _inDays(-10),
      agreedBy: 'Demo Owner',
      note: 'Pays after payday.',
    ),
  };
  var _nextAgreementId = 72;

  /// Where each part stands: what is still owed sits on the last ones, as
  /// payments fill them in order.
  List<({DateTime dueOn, int amountMinor, int owedMinor, String status})> _standings(_Payable due) {
    final agreement = _agreements[due];
    if (agreement == null || due.cancelReason != null) return const [];
    var left = due.owedMinor;
    final standings = <({DateTime dueOn, int amountMinor, int owedMinor, String status})>[];
    for (final (dueOn, amountMinor) in agreement.parts.reversed) {
      final owed = left < amountMinor ? left : amountMinor;
      left -= owed;
      standings.insert(0, (
        dueOn: dueOn,
        amountMinor: amountMinor,
        owedMinor: owed,
        status: switch (dueOn.compareTo(_todayDate)) {
          _ when owed == 0 => 'paid',
          < 0 => 'late',
          0 => 'due_today',
          _ => 'upcoming',
        },
      ));
    }
    return standings;
  }

  int _lateOn(_Payable due) =>
      _standings(due).where((part) => part.status == 'late').fold(0, (sum, part) => sum + part.owedMinor);

  Map<String, Object?> _agreedJson(_Payable due) {
    final standings = _standings(due);
    final open = standings.where((part) => part.status != 'paid').toList();
    final dueByNow = open.where((part) => part.status != 'upcoming').fold(0, (sum, part) => sum + part.owedMinor);
    final late = _lateOn(due);
    final agreement = _agreements[due];
    return {
      'due_now': _money(
        due.cancelReason != null
            ? 0
            : dueByNow > 0
            ? dueByNow
            : open.firstOrNull?.owedMinor ?? due.owedMinor,
      ),
      'parts': [
        for (final (index, part) in standings.indexed)
          {
            'number': index + 1,
            'due_on': _iso(part.dueOn),
            'amount': _money(part.amountMinor),
            'owed': _money(part.owedMinor),
            'status': part.status,
          },
      ],
      'agreement': agreement == null || standings.isEmpty
          ? null
          : {
              'id': agreement.id,
              'status': late > 0 ? 'late' : (open.isEmpty ? 'paid' : 'on_time'),
              'late': _money(late),
              'agreed_on': _iso(agreement.agreedOn),
              'agreed_by': {'id': 1, 'name': agreement.agreedBy},
              'note': agreement.note,
            },
    };
  }

  /// What the member is late with, for the answer to a check-in; trainers
  /// aren't told.
  List<Map<String, Object?>>? _lateOf(int? memberId, String phone) => phone == trainerPhone
      ? null
      : [
          for (final due in _agreements.keys)
            if (due.memberId == memberId && _lateOn(due) > 0)
              {
                'agreement_id': _agreements[due]!.id,
                'for': switch (due) {
                  final _FakeMembership membership => membership.plan.name,
                  final _FakeDue other => other.name,
                  _ => '',
                },
                'membership_id': due.kind == 'memberships' ? due.id : null,
                'training_pack_id': due.kind == 'training-packs' ? due.id : null,
                'class_pass_id': due.kind == 'class-passes' ? due.id : null,
                'amount': _money(_lateOn(due)),
                'due_on': _iso(_standings(due).firstWhere((part) => part.status == 'late').dueOn),
              },
        ];

  /// Agrees parts, in place of any before, with the API's rules.
  ResponseBody _agree(RequestOptions options, String phone, _Payable? due) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    if (due == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final parts = <(DateTime, int)>[];
    for (final (index, part) in (body['parts'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>().indexed) {
      final dueOn = DateTime.tryParse('${part['due_on']}');
      if (dueOn == null) return _refuse('parts.$index.due_on', 'Each part needs a date.');
      parts.add((dueOn, _minorOf(part['amount']) ?? 0));
    }
    final paid = switch (due) {
      final _FakeMembership membership => membership.paidMinor > 0,
      final _FakeDue other => other.priceMinor > other.owedMinor,
      _ => false,
    };
    final sum = parts.fold(0, (sum, part) => sum + part.$2);
    ResponseBody no(String reason) => _refuse('parts', reason);
    if (due.cancelReason != null) return no('This is cancelled, so nothing is owed on it.');
    if (due.owedMinor <= 0) return no('Nothing is owed on this.');
    if (parts.length < (paid ? 1 : 2)) return no('Agree at least two parts. One is enough once something is paid.');
    if (parts.length > 12) return no('Agree 12 parts at most.');
    for (final (index, (dueOn, amountMinor)) in parts.indexed) {
      if (amountMinor <= 0) return no('Each part needs an amount.');
      if (dueOn.isBefore(_todayDate)) return no("A part can't be due before today.");
      if (index > 0 && !dueOn.isAfter(parts[index - 1].$1)) return no('Each part is due after the one before it.');
    }
    if (sum != due.owedMinor) {
      return no('The parts add up to ${_money(sum)['formatted']}, but ${_money(due.owedMinor)['formatted']} is owed.');
    }
    final before = _agreements[due];
    final firstAgreedOn = before?.firstAgreedOn ?? _todayDate;
    if (phone != staffPhone) {
      final lastDay = DateTime(firstAgreedOn.year, firstAgreedOn.month, firstAgreedOn.day + mostDays);
      if (mostParts == 0) return no('Only owners and managers agree parts here.');
      if (_lateOn(due) > 0) return no('A part is late, so only an owner or manager can agree new dates.');
      if (parts.length > mostParts) {
        return no(
          mostParts == 1
              ? 'You can agree 1 part at most. Ask an owner or manager for more.'
              : 'You can agree $mostParts parts at most. Ask an owner or manager for more.',
        );
      }
      if (parts.last.$1.isAfter(lastDay)) {
        const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
        return no(
          'The last part can be due on ${lastDay.day} ${months[lastDay.month - 1]} ${lastDay.year} at the latest. '
          'Ask an owner or manager for longer.',
        );
      }
    }
    _agreements[due] = _FakeAgreement(
      id: _nextAgreementId++,
      parts: parts,
      agreedOn: _todayDate,
      firstAgreedOn: firstAgreedOn,
      agreedBy: _user(phone)['name']! as String,
      note: _textIn(body, 'note'),
    );
    return _json(201, {'data': {'id': due.id, ..._agreedJson(due)}});
  }

  ResponseBody _endAgreement(RequestOptions options, String phone, _Payable? due) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    if (due == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    if (_textIn(body, 'reason') == null) return _refuse('reason', 'The reason field is required.');
    if (_agreements.remove(due) == null) return _refuse('agreement', 'No parts are agreed on this.');
    return _json(200, {'data': {'id': due.id, ..._agreedJson(due)}});
  }

  /// Records cash or a transfer, with the API's rules.
  ResponseBody _pay(RequestOptions options, String phone, String gym, _Payable? due) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    if (due == null) return _json(404, {'message': 'Not found.'});
    final amount = _minorOf(body['amount']);
    if (amount == null) return _refuse('amount', 'The amount must be an amount written as text, like "2,500" or "2500.50".');
    if (amount <= 0) return _refuse('amount', 'The amount must be more than zero.');
    final method = body['method'];
    if (!const ['cash', 'telebirr', 'cbe_birr', 'bank_transfer'].contains(method)) {
      return _refuse('method', 'The selected method is invalid.');
    }
    final reference = '${body['reference'] ?? ''}'.trim();
    if (method != 'cash' && reference.isEmpty) return _refuse('reference', 'Enter the transaction number from the payment confirmation.');
    if (method == 'cash' && reference.isNotEmpty) return _refuse('reference', 'A cash payment has no transaction number.');
    if (!_branches(phone, gym).any((branch) => branch['id'] == body['branch_id'])) {
      return _refuse('branch_id', 'Choose the branch where the money was taken.');
    }
    if (body['paid_on'] case final String paidOn) {
      final today = DateTime(_now().year, _now().month, _now().day);
      final day = DateTime.parse(paidOn);
      if (day.isAfter(today)) return _refuse('paid_on', "A payment can't be dated in the future.");
      if (day.isBefore(today) && phone != staffPhone) {
        return _refuse('paid_on', 'Only owners, managers and accountants can date a payment in the past.');
      }
    }
    final owed = due.owedMinor;
    if (amount > owed) {
      return _refuse(
        'amount',
        owed > 0 ? 'Only ${_money(owed)['formatted']} is still due on this ${due.noun}.' : 'Nothing is due on this ${due.noun}.',
      );
    }
    due.owedMinor = owed - amount;
    if (owed == amount) _links.removeWhere((_, link) => link.due == due);
    final payment = _receiptJson(
      due,
      id: 900 + _receipts,
      number: 'R-${(++_receipts).toString().padLeft(6, '0')}',
      amountMinor: amount,
      method: '$method',
      reference: method == 'cash' ? null : reference,
      paidOn: '${body['paid_on'] ?? _now().toIso8601String().substring(0, 10)}',
      branch: _branches(phone, gym).firstWhere((branch) => branch['id'] == body['branch_id']),
    );
    _paid.add(payment);
    if (method == 'cash') _addCash(phone, body['branch_id']! as int, amount);
    return _json(201, {'data': payment});
  }

  /// Every payment, oldest first: one from before for each demo member
  /// (Tigist's brought in with the gym's members), then those taken here.
  late final _paid = <Map<String, Object?>>[
    _receiptJson(_sold[0], id: 890, number: 'R-2026-0090', amountMinor: 50000, method: 'cash', paidOn: _iso(_inDays(-12))),
    _receiptJson(_sold[1], id: 891, number: 'R-2026-0061', amountMinor: 150000, method: 'brought_in', paidOn: _iso(_inDays(-35))),
    _receiptJson(_sold[2], id: 892, number: 'R-2026-0091', amountMinor: 150000, method: 'telebirr', reference: 'TB7781', paidOn: _iso(_inDays(-12))),
    _receiptJson(_sold[3], id: 893, number: 'R-2026-0052', amountMinor: 400000, method: 'cash', paidOn: _iso(_inDays(-43))),
    _receiptJson(_otherDues[2], id: 894, number: 'R-2026-0070', amountMinor: 30000, method: 'cash', paidOn: _iso(_inDays(-40))),
    _receiptJson(_otherDues[0], id: 895, number: 'R-2026-0084', amountMinor: 300000, method: 'telebirr', reference: 'TB6120', paidOn: _iso(_inDays(-20))),
    _receiptJson(_otherDues[3], id: 896, number: 'R-2026-0096', amountMinor: 10000, method: 'cash', paidOn: _iso(_inDays(-12))),
  ];

  Map<String, Object?> _receiptJson(
    _Payable due, {
    required int id,
    required String number,
    required int amountMinor,
    required String method,
    required String paidOn,
    String? reference,
    Map<String, Object?>? branch,
  }) {
    final member = _members.firstWhere((member) => member['id'] == due.memberId);
    return {
      'id': id,
      'receipt_number': number,
      'type': 'payment',
      'amount': _money(amountMinor),
      'method': method,
      'reference': reference,
      'paid_on': paidOn,
      'branch': branch ?? _branch(1, 'MAIN', 'Main Branch'),
      'member': {'id': member['id'], 'full_name': member['full_name'], 'phone': member['phone']},
      'membership': null,
      'training_pack': null,
      'class_pass': null,
      'invoice': null,
      'shop_sale': null,
      ...due.asPaidFor,
      'void': null,
    };
  }

  /// One page of 25 from [all], with the next page's link.
  ResponseBody _paged(RequestOptions options, List<Map<String, Object?>> all) {
    final page = int.tryParse('${options.queryParameters['page'] ?? ''}') ?? 1;
    final from = ((page - 1) * 25).clamp(0, all.length);
    final to = (from + 25).clamp(0, all.length);
    return _json(200, {
      'data': all.sublist(from, to),
      'links': {'next': to < all.length ? '?page=${page + 1}' : null},
      'meta': {'current_page': page},
    });
  }

  /// The gym's payments, newest first, for one member when asked.
  ResponseBody _payments(RequestOptions options) {
    final memberId = int.tryParse('${options.queryParameters['member_id'] ?? ''}');
    return _paged(options, [
      for (final payment in _paid.reversed)
        // A walk-in's payment for a shop sale names no member.
        if (memberId == null || (payment['member'] as Map?)?['id'] == memberId) payment,
    ]);
  }

  /// One member as the staff API shows them, with their details.
  ResponseBody _member(int memberId, {int status = 200}) {
    final member = _members.where((member) => member['id'] == memberId).firstOrNull;
    if (member == null) return _json(404, {'message': 'Not found.'});
    final abebe = memberId == 1;
    return _json(status, {
      'data': {
        ...member,
        ..._details.putIfAbsent(memberId, () => {
          'email': abebe ? 'abebe@example.com' : null,
          'gender': switch (memberId) {
            1 => 'male',
            2 || 3 => 'female',
            _ => null,
          },
          'date_of_birth': abebe ? '1994-05-12' : null,
          'emergency_contact': abebe ? {'name': 'Almaz Kebede', 'phone': '+251911998877'} : null,
          'message_language': memberId == 3 ? 'am' : 'en',
          'home_branch': _branch(1, 'MAIN', 'Main Branch'),
        }),
        'photo_url': _photos[memberId],
        'membership': switch (_currentOf(member)) {
          final membership? => _membershipJson(membership),
          null => null,
        },
        'balance_due': _money(_owed(member)),
        'discount_group': abebe ? {'id': 1, 'name': 'Student', 'discount': '20%', 'until': null} : null,
        'registered_at': memberId <= 5 ? '2026-09-01T07:00:00Z' : _now().toUtc().toIso8601String(),
        'referral_code': _inviteCodeOf(memberId),
        'referred_by': _sentBy[memberId],
        'friends': _friendsOf(memberId),
      },
    });
  }

  /// The member's links not paid yet, with what each pays for.
  ResponseBody _openLinks(RequestOptions options) {
    final memberId = int.tryParse('${options.queryParameters['member_id'] ?? ''}');
    return _json(200, {
      'data': [
        for (final MapEntry(key: id, value: link) in _links.entries)
          if (memberId == null || link.due.memberId == memberId)
            {
              'id': id,
              'status': 'pending',
              'amount': _money(link.amountMinor),
              'checkout_url': 'https://checkout.chapa.co/demo',
              'membership': null,
              'training_pack': null,
              'class_pass': null,
              'invoice': null,
              ...link.due.asPaidFor,
            },
      ],
      'links': {'next': null},
      'meta': {'current_page': 1},
    });
  }

  // Class passes and invoices

  /// A member's class passes, newest first.
  List<Map<String, Object?>> _passesOf(RequestOptions options) {
    final memberId = int.tryParse('${options.queryParameters['member_id'] ?? ''}');
    return [
      for (final pass in _otherDues.reversed.whereType<_FakeClassPass>())
        if (memberId == null || pass.memberId == memberId)
          {
            'id': pass.id,
            'member': _memberJson(pass.memberId),
            ..._passJson(pass),
            'branch': _branch(1, 'MAIN', 'Main Branch'),
            'status': _passStatus(pass),
            'starts_on': _iso(pass.startsOn),
            'ends_on': _iso(pass.endsOn!),
            'price': _money(pass.priceMinor),
            'amount_paid': _money(pass.priceMinor - pass.owedMinor),
            'balance_due': _money(pass.cancelReason == null ? pass.owedMinor : 0),
            ..._agreedJson(pass),
            'cancelled': pass.cancelReason == null ? null : {'at': _now().toUtc().toIso8601String(), 'reason': pass.cancelReason},
          },
    ];
  }

  Map<String, Object?> _memberJson(int memberId) {
    final member = _members.firstWhere((member) => member['id'] == memberId);
    return {'id': memberId, 'full_name': member['full_name'], 'phone': member['phone']};
  }

  /// The gym's price list.
  static final _charges = [
    {'id': 3, 'name': 'Day guest', 'price': _money(20000)},
    {'id': 1, 'name': 'Locker for a month', 'price': _money(30000)},
    {'id': 2, 'name': 'Towel', 'price': _money(5000)},
  ];

  static _FakeLine _line(int? chargeId, String description, int quantity, int unitMinor) =>
      (chargeId: chargeId, description: description, quantity: quantity, unitMinor: unitMinor);

  bool _isOverdue(_FakeInvoice invoice) =>
      invoice.cancelReason == null && invoice.owedMinor > 0 && (invoice.dueOn?.isBefore(_todayDate) ?? false);

  Iterable<_FakeInvoice> get _invoices => _otherDues.whereType<_FakeInvoice>();

  Map<String, Object?> _invoiceJson(_FakeInvoice invoice) => {
    'id': invoice.id,
    'number': invoice.name,
    'member': _memberJson(invoice.memberId),
    'branch': _branch(1, 'MAIN', 'Main Branch'),
    'status': invoice.status,
    'issued_on': _iso(invoice.startsOn),
    'due_on': invoice.dueOn == null ? null : _iso(invoice.dueOn!),
    'overdue': _isOverdue(invoice),
    'lines': [
      for (final (index, line) in invoice.lines.indexed)
        {
          'id': invoice.id * 10 + index,
          'charge_id': line.chargeId,
          'description': line.description,
          'quantity': line.quantity,
          'unit_price': _money(line.unitMinor),
          'amount': _money(line.unitMinor * line.quantity),
        },
    ],
    'total': _money(invoice.priceMinor),
    'amount_paid': _money(invoice.priceMinor - invoice.owedMinor),
    'balance_due': _money(invoice.owedMinor),
    'note': invoice.note,
    'repeating': invoice.repeats ? {'id': 1} : null,
    'issued_by': invoice.issuedBy == null ? null : {'id': 1, 'name': invoice.issuedBy},
    'cancelled': invoice.cancelReason == null
        ? null
        : {'at': _now().toUtc().toIso8601String(), 'reason': invoice.cancelReason},
  };

  /// Invoices, newest first, by member, status or overdue.
  ResponseBody _invoiceList(RequestOptions options) {
    final query = options.queryParameters;
    final memberId = int.tryParse('${query['member_id'] ?? ''}');
    return _paged(options, [
      for (final invoice in _invoices.toList().reversed)
        if ((memberId == null || invoice.memberId == memberId) &&
            (query['status'] == null || invoice.status == query['status']) &&
            ('${query['overdue'] ?? 0}' != '1' || _isOverdue(invoice)))
          _invoiceJson(invoice),
    ]);
  }

  /// Raises an invoice, with the API's rules. Accountants may not.
  ResponseBody _raiseInvoice(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    if (!_members.any((member) => member['id'] == body['member_id'])) return _json(404, {'message': 'Not found.'});
    if (!_branches(phone, gym).any((branch) => branch['id'] == body['branch_id'])) {
      return _refuse('branch_id', 'Choose a branch you work at.');
    }
    final lines = <_FakeLine>[];
    for (final (index, line) in (body['lines'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>().indexed) {
      final charge = _charges.where((charge) => charge['id'] == line['charge_id']).firstOrNull;
      final listed = charge?['price'] as Map<String, Object?>?;
      final price = line['unit_price'] == null ? (listed?['amount_minor'] as int?) : _minorOf(line['unit_price']);
      final description = '${line['description'] ?? charge?['name'] ?? ''}'.trim();
      final quantity = line['quantity'] as int? ?? 1;
      if (description.isEmpty) return _refuse('lines.$index.description', 'Say what each line is for.');
      if (price == null || price <= 0) return _refuse('lines', 'Each line needs a price.');
      if (quantity < 1 || quantity > 99) return _refuse('lines', "Each line's quantity is from 1 to 99.");
      lines.add(_line(charge?['id'] as int?, description, quantity, price));
    }
    if (lines.isEmpty) return _refuse('lines', 'Add at least one line.');
    final dueOn = body['due_on'] is String ? DateTime.parse(body['due_on']! as String) : null;
    if (dueOn != null && dueOn.isBefore(_todayDate)) return _refuse('due_on', "The due date can't be before today.");
    final number = _invoices.map((invoice) => invoice.number).fold(0, (most, each) => each > most ? each : most) + 1;
    final invoice = _FakeInvoice(
      id: 300 + number,
      number: number,
      memberId: body['member_id']! as int,
      lines: lines,
      owedMinor: lines.fold(0, (sum, line) => sum + line.unitMinor * line.quantity),
      startsOn: _todayDate,
      dueOn: dueOn,
      note: body['note'] as String?,
      issuedBy: _staffName(phone),
    );
    _otherDues.add(invoice);
    return _json(201, {'data': _invoiceJson(invoice)});
  }

  /// Cancels an invoice nothing is paid on; owners only here.
  ResponseBody _cancelInvoice(RequestOptions options, String phone, int id) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final invoice = _invoices.where((invoice) => invoice.id == id).firstOrNull;
    if (invoice == null) return _json(404, {'message': 'Not found.'});
    final reason = '${(options.data as Map?)?['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (invoice.cancelReason != null) return _refuse('invoice', 'This invoice is already cancelled.');
    if (_sales.where((sale) => sale.invoice == invoice).firstOrNull case final sale?) {
      return _refuse('invoice', 'This invoice is for shop sale ${sale.label}. Void the sale instead, so its stock goes back.');
    }
    if (invoice.owedMinor < invoice.priceMinor) {
      return _refuse('invoice', 'Something is paid on this invoice. Void the payments first.');
    }
    invoice.cancelReason = reason;
    _links.removeWhere((_, link) => link.due == invoice);
    return _json(200, {'data': _invoiceJson(invoice)});
  }

  /// Opens a pay-online link; only Demo Gym has connected Chapa.
  ResponseBody _openLink(RequestOptions options, String phone, String gym, _Payable? due) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    if (due == null) return _json(404, {'message': 'Not found.'});
    if (gym != 'demo-gym') return _refuse('chapa_account', "Connect the gym's Chapa account first.");
    if (_links.values.any((link) => link.due == due)) {
      return _refuse(due.field, 'This ${due.noun} already has an open payment link. Cancel it to create a new one.');
    }
    final owed = due.owedMinor;
    final amount = body['amount'] == null ? owed : _minorOf(body['amount']);
    if (amount == null) return _refuse('amount', 'The amount must be an amount written as text, like "2,500" or "2500.50".');
    if (amount <= 0 || owed <= 0) return _refuse('amount', 'Nothing is due on this ${due.noun}.');
    if (amount > owed) return _refuse('amount', 'Only ${_money(owed)['formatted']} is still due on this ${due.noun}.');
    final id = 700 + _links.length;
    _links[id] = (due: due, amountMinor: amount, textedAt: null);
    return _json(201, {
      'data': {'id': id, 'status': 'pending', 'amount': _money(amount), 'checkout_url': 'https://checkout.chapa.co/demo'},
    });
  }

  /// Texts a link, at most once every 5 minutes.
  ResponseBody _textLink(int linkId) {
    final link = _links[linkId];
    if (link == null) return _refuse('payment_link', 'This payment link is no longer open.');
    final texted = link.textedAt;
    if (texted != null && _now().difference(texted) < const Duration(minutes: 5)) {
      return _refuse(
        'payment_link',
        'The link was texted to the member a moment ago. Wait a few minutes before sending it again.',
      );
    }
    _links[linkId] = (due: link.due, amountMinor: link.amountMinor, textedAt: _now());
    return _json(202, {
      'data': {'id': linkId, 'status': 'pending', 'amount': _money(link.amountMinor)},
    });
  }

  // Group classes and class passes

  /// Yoga and Zumba are in every plan; Spinning only in 3 months.
  static const _yoga = (id: 1, name: 'Yoga'), _zumba = (id: 2, name: 'Zumba'), _spinning = (id: 3, name: 'Spinning');

  static const _passTypes = [
    _FakePassType(id: 1, name: 'Drop-in', classes: 1, days: 7, priceMinor: 25000),
    _FakePassType(id: 2, name: '5 classes', classes: 5, days: 30, priceMinor: 100000),
    _FakePassType(id: 3, name: '10 Spinning', classes: 10, days: 60, priceMinor: 180000, covers: [(id: 3, name: 'Spinning')]),
  ];

  /// Two weeks back and ahead, the same every day. At Main Branch Yoga at
  /// 07:00 has Abebe and Hana to mark, Spinning at 18:00 has Meron, and Zumba
  /// at 19:30 is full, with Meron waiting; tomorrow's Yoga is cancelled.
  late final _classes = <_FakeClass>[
    for (var day = -14; day <= 14; day++) ..._classesOn(day),
  ];

  /// Bookings are numbered as they are made, across all classes.
  var _placeIds = 5000;

  List<_FakeClass> _classesOn(int day) {
    final date = _inDays(day);
    final first = 2000 + (day + 14) * 10;
    DateTime at(int hour, [int minute = 0]) => DateTime(date.year, date.month, date.day, hour, minute);
    _FakePlace place(int memberId, {bool inTheApp = false, String status = 'booked'}) =>
        _FakePlace(id: ++_placeIds, memberId: memberId, status: status, inTheApp: inTheApp);
    // Classes over before today are marked already.
    final past = day < 0 ? 'attended' : 'booked';
    return [
      _FakeClass(id: first + 1, type: _yoga, branchId: 1, startsAt: at(7), minutes: 60, capacity: 12, trainer: _sara, room: 'Studio', cancelReason: day == 1 ? 'Sara is ill.' : null)
        ..places.addAll([place(1, inTheApp: true, status: past), place(3, status: past)]),
      _FakeClass(id: first + 2, type: _yoga, branchId: 2, startsAt: at(17), minutes: 60, capacity: 12, trainer: _sara),
      _FakeClass(id: first + 3, type: _spinning, branchId: 1, startsAt: at(18), minutes: 45, capacity: 10, trainer: _dawit, room: 'Bike room')
        ..places.add(place(4, inTheApp: true, status: past)),
      _FakeClass(id: first + 4, type: _zumba, branchId: 1, startsAt: at(19, 30), minutes: 45, capacity: 2)
        ..places.addAll([place(1, inTheApp: true, status: past), place(3, status: past), if (day >= 0) place(4, inTheApp: true, status: 'waiting')]),
    ];
  }

  /// A moment as the API writes it, with the gym's offset; the gym's clock
  /// here is the phone's.
  static String _withOffset(DateTime at) {
    final offset = at.timeZoneOffset;
    String two(int number) => number.abs().toString().padLeft(2, '0');
    return '${at.toIso8601String().substring(0, 19)}${offset.isNegative ? '-' : '+'}${two(offset.inHours)}:${two(offset.inMinutes.remainder(60))}';
  }

  Map<String, Object?> _classJson(_FakeClass groupClass) => {
    'id': groupClass.id,
    'class_type': {'id': groupClass.type.id, 'name': groupClass.type.name},
    'branch': {'id': groupClass.branchId, 'name': groupClass.branchId == 1 ? 'Main Branch' : 'Bole Branch'},
    'trainer': groupClass.trainer == null ? null : {'id': groupClass.trainer!.id, 'name': groupClass.trainer!.name},
    'starts_at': _withOffset(groupClass.startsAt),
    'minutes': groupClass.minutes,
    'capacity': groupClass.capacity,
    'booked': groupClass.taken,
    'waiting': groupClass.places.where((place) => place.status == 'waiting').length,
    'room': groupClass.room,
    'class_schedule_id': groupClass.type.id,
    'cancelled': groupClass.cancelReason == null ? null : {'at': _now().toUtc().toIso8601String(), 'reason': groupClass.cancelReason},
  };

  ResponseBody _classWithPlaces(_FakeClass groupClass, {int status = 200}) => _json(status, {
    'data': {
      ..._classJson(groupClass),
      'bookings': [
        for (final place in groupClass.places)
          if (place.status != 'cancelled')
            {
              'id': place.id,
              'member': _memberJson(place.memberId),
              'status': place.status,
              'in_the_app': place.inTheApp,
              'cancel_fee_now': switch (_placeFee(groupClass, place)) {
                final minor? => _money(minor),
                null => null,
              },
            },
      ],
    },
  });

  /// Everyone sees the classes at their branches, a trainer those they teach.
  bool _seesClass(String phone, String gym, _FakeClass groupClass) =>
      gym == 'demo-gym' &&
      _branches(phone, gym).any((branch) => branch['id'] == groupClass.branchId) &&
      (phone != trainerPhone || groupClass.trainer?.id == _staffId(phone));

  ResponseBody _classList(RequestOptions options, String phone, String gym) {
    final query = options.queryParameters;
    final from = DateTime.tryParse('${query['from'] ?? ''}') ?? _todayDate;
    final to = DateTime.tryParse('${query['to'] ?? ''}');
    final branchId = int.tryParse('${query['branch_id'] ?? ''}');
    final found = [
      for (final groupClass in _classes)
        if (_seesClass(phone, gym, groupClass) &&
            (branchId == null || groupClass.branchId == branchId) &&
            !groupClass.startsAt.isBefore(from) &&
            (to == null || groupClass.startsAt.isBefore(to.add(const Duration(days: 1)))))
          groupClass,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final page = int.tryParse('${query['page'] ?? ''}') ?? 1;
    return _json(200, {
      'data': [for (final groupClass in found.skip((page - 1) * 50).take(50)) _classJson(groupClass)],
      'links': {'next': found.length > page * 50 ? '?page=${page + 1}' : null},
      'meta': {'current_page': page, 'last_page': found.isEmpty ? 1 : (found.length / 50).ceil(), 'total': found.length},
    });
  }

  ResponseBody _onClass(String phone, String gym, int id, ResponseBody Function(_FakeClass groupClass) respond) {
    final groupClass = _classes.where((groupClass) => groupClass.id == id).firstOrNull;
    if (groupClass == null) return _json(404, {'message': 'Not found.'});
    if (!_seesClass(phone, gym, groupClass)) return _json(403, {'message': 'This action is unauthorized.'});
    return respond(groupClass);
  }

  /// Accountants see classes, but don't run them.
  ResponseBody _onPlace(
    String phone,
    String gym,
    int id,
    ResponseBody Function(_FakeClass groupClass, _FakePlace place) respond,
  ) {
    for (final groupClass in _classes) {
      for (final place in groupClass.places) {
        if (place.id != id) continue;
        if (phone == accountantPhone || !_seesClass(phone, gym, groupClass)) {
          return _json(403, {'message': 'This action is unauthorized.'});
        }
        return respond(groupClass, place);
      }
    }
    return _json(404, {'message': 'Not found.'});
  }

  bool _started(_FakeClass groupClass) => !groupClass.startsAt.isAfter(_now());

  /// Whether a plan of the member's running that day includes the class.
  bool _planIncludes(int memberId, _FakeClass groupClass) {
    final day = DateTime(groupClass.startsAt.year, groupClass.startsAt.month, groupClass.startsAt.day);
    return _sold.any(
      (each) =>
          each.memberId == memberId &&
          each.covers(day) &&
          each.statusOn(day) == 'active' &&
          (groupClass.type != _spinning || each.plan.id == 3),
    );
  }

  int _passUsed(_FakeClassPass pass) =>
      pass.usedBefore + _placesWith(pass).where((place) => place.status == 'attended' || place.status == 'no_show').length;
  int _passHeld(_FakeClassPass pass) => _placesWith(pass).where((place) => place.status == 'booked').length;
  int _passLeft(_FakeClassPass pass) => (pass.type.classes - _passUsed(pass) - _passHeld(pass)).clamp(0, pass.type.classes);
  Iterable<_FakePlace> _placesWith(_FakeClassPass pass) =>
      _classes.expand((groupClass) => groupClass.places).where((place) => place.pass == pass);

  String _passStatus(_FakeClassPass pass) => pass.cancelReason != null
      ? 'cancelled'
      : _passUsed(pass) >= pass.type.classes
      ? 'used_up'
      : _todayDate.isAfter(pass.endsOn!)
      ? 'expired'
      : 'active';

  /// The member's passes that cover the class, the one ending soonest first.
  List<_FakeClassPass> _passesFor(int memberId, _FakeClass groupClass) => [
    for (final pass in _otherDues.whereType<_FakeClassPass>())
      if (pass.memberId == memberId &&
          pass.cancelReason == null &&
          !groupClass.startsAt.isBefore(pass.startsOn) &&
          groupClass.startsAt.isBefore(pass.endsOn!.add(const Duration(days: 1))) &&
          (pass.type.covers.isEmpty || pass.type.covers.contains(groupClass.type)))
        pass,
  ]..sort((a, b) => a.endsOn!.compareTo(b.endsOn!));

  ResponseBody _bookClass(RequestOptions options, String phone, _FakeClass groupClass) {
    if (phone == accountantPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final memberId = (options.data as Map?)?['member_id'];
    if (memberId is! int || !_members.any((member) => member['id'] == memberId)) return _json(404, {'message': 'Not found.'});
    if (groupClass.cancelReason != null) return _refuse('group_class', 'This class is cancelled.');
    if (_started(groupClass)) return _refuse('group_class', 'This class has already started.');
    if (groupClass.places.any((place) => place.memberId == memberId && place.status != 'cancelled')) {
      return _refuse('member_id', 'This member already has a place in this class.');
    }
    final inPlan = _planIncludes(memberId, groupClass);
    final passes = _passesFor(memberId, groupClass);
    final pass = passes.where((pass) => _passLeft(pass) > 0).firstOrNull;
    if (!inPlan && passes.isEmpty) {
      return _refuse('member_id', 'No valid membership or class pass that day includes this class at this branch.');
    }
    if (!inPlan && pass == null) {
      return _refuse('member_id', "No class is left on the member's class pass. Sell another, or cancel a place booked with it.");
    }
    final another = _classes.any(
      (each) =>
          each != groupClass &&
          each.cancelReason == null &&
          each.startsAt.isBefore(groupClass.endsAt) &&
          each.endsAt.isAfter(groupClass.startsAt) &&
          each.places.any((place) => place.memberId == memberId && (place.status == 'booked' || place.status == 'waiting')),
    );
    if (another) return _refuse('member_id', 'This member has another class then.');
    final full = groupClass.taken >= groupClass.capacity;
    groupClass.places.add(
      _FakePlace(id: ++_placeIds, memberId: memberId, status: full ? 'waiting' : 'booked', inTheApp: false)
        ..pass = full || inPlan ? null : pass,
    );
    return _classWithPlaces(groupClass, status: 201);
  }

  /// Gives up a place; the first member waiting who can gets it.
  ResponseBody _giveUpPlace(RequestOptions options, _FakeClass groupClass, _FakePlace place) {
    if (place.status != 'booked' && place.status != 'waiting') return _refuse('class_booking', "This place isn't booked.");
    if (_started(groupClass)) return _refuse('group_class', 'This class has already started.');
    if (_placeFee(groupClass, place) case final fee?) {
      _chargeLateCancel(options, place.memberId, groupClass.type.name, fee);
    }
    _freePlace(groupClass, place);
    return _classWithPlaces(groupClass);
  }

  void _freePlace(_FakeClass groupClass, _FakePlace place) {
    final wasBooked = place.status == 'booked';
    place.status = 'cancelled';
    if (wasBooked) {
      for (final waiting in groupClass.places.where((each) => each.status == 'waiting')) {
        final pass = _passesFor(waiting.memberId, groupClass).where((pass) => _passLeft(pass) > 0).firstOrNull;
        final inPlan = _planIncludes(waiting.memberId, groupClass);
        if (!inPlan && pass == null) continue;
        waiting
          ..status = 'booked'
          ..pass = inPlan ? null : pass;
        break;
      }
    }
  }

  ResponseBody _markPlace(RequestOptions options, _FakeClass groupClass, _FakePlace place) {
    final status = (options.data as Map?)?['status'];
    if (status != 'attended' && status != 'no_show') return _refuse('status', 'The selected status is invalid.');
    if (!const {'booked', 'attended', 'no_show'}.contains(place.status)) return _refuse('class_booking', "This place isn't booked.");
    if (groupClass.cancelReason != null) return _refuse('group_class', 'This class is cancelled.');
    if (!_started(groupClass)) return _refuse('group_class', 'Who came can be marked once the class has started.');
    place.status = status as String;
    return _classWithPlaces(groupClass);
  }

  ResponseBody _markRestNoShow(String phone, _FakeClass groupClass) {
    if (phone == accountantPhone) return _json(403, {'message': 'This action is unauthorized.'});
    if (groupClass.cancelReason != null) return _refuse('group_class', 'This class is cancelled.');
    if (!_started(groupClass)) return _refuse('group_class', 'Who came can be marked once the class has started.');
    for (final place in groupClass.places.where((place) => place.status == 'booked')) {
      place.status = 'no_show';
    }
    return _classWithPlaces(groupClass);
  }

  /// Cancels a class still to come; owners only here.
  ResponseBody _cancelClass(RequestOptions options, String phone, _FakeClass groupClass) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final reason = '${(options.data as Map?)?['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (groupClass.cancelReason != null) return _refuse('group_class', 'This class is cancelled.');
    if (_started(groupClass)) return _refuse('group_class', 'This class has already started.');
    groupClass.cancelReason = reason;
    return _classWithPlaces(groupClass);
  }

  /// Passes on sale, cheapest first; 10 Spinning only at Main Branch.
  ResponseBody _passTypeList(RequestOptions options) {
    final branchId = int.tryParse('${options.queryParameters['branch_id'] ?? ''}');
    return _json(200, {
      'data': [
        for (final type in _passTypes)
          if (type.covers.isEmpty || branchId == null || branchId == 1)
            {
              'id': type.id,
              'name': type.name,
              'description': null,
              'classes_count': type.classes,
              'valid_days': type.days,
              'price': _money(type.priceMinor),
              'covers_every_class': type.covers.isEmpty,
              'class_types': [for (final covered in type.covers) {'id': covered.id, 'name': covered.name}],
              'branch_ids': type.covers.isEmpty ? null : [1],
            },
      ],
    });
  }

  /// What a class pass has beyond other things owed on.
  Map<String, Object?> _passJson(_FakeClassPass pass) => {
    'pass_type': {'id': pass.type.id, 'name': pass.type.name},
    'covers_every_class': pass.type.covers.isEmpty,
    'class_types': [for (final covered in pass.type.covers) {'id': covered.id, 'name': covered.name}],
    'classes': {
      'count': pass.type.classes,
      'used': _passUsed(pass),
      'booked': _passHeld(pass),
      'left_to_book': _passLeft(pass),
    },
    'sold_in_app': false,
    'list_price': _money(pass.type.priceMinor),
    'discount_reason': pass.discountReason,
  };

  ResponseBody _onePass(_FakeClassPass pass, {int status = 200}) => _json(status, {
    'data': _passesOf(RequestOptions()).firstWhere((each) => each['id'] == pass.id),
  });

  ResponseBody _sellClassPass(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final type = _passTypes.where((type) => type.id == body['class_pass_type_id']).firstOrNull;
    if (type == null || !_members.any((member) => member['id'] == body['member_id'])) return _json(404, {'message': 'Not found.'});
    if (!_branches(phone, gym).any((branch) => branch['id'] == body['branch_id'])) {
      return _refuse('branch_id', 'Choose a branch you work at.');
    }
    if (type.covers.isNotEmpty && body['branch_id'] != 1) {
      return _refuse('class_pass_type_id', "This class pass isn't sold at this branch.");
    }
    final sale = _salePrice(body, type.priceMinor, owner: phone == staffPhone);
    if (sale.refusal case final refusal?) return refusal;
    final pass = _FakeClassPass(
      id: 51 + _otherDues.whereType<_FakeClassPass>().length,
      memberId: body['member_id']! as int,
      type: type,
      priceMinor: sale.priceMinor,
      owedMinor: sale.priceMinor,
      startsOn: _todayDate,
      endsOn: _inDays(type.days - 1),
      discountReason: sale.reason,
    );
    _otherDues.add(pass);
    return _onePass(pass, status: 201);
  }

  /// Cancels a class pass; owners only here.
  ResponseBody _cancelClassPass(RequestOptions options, String phone, int id) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final pass = _otherDues.whereType<_FakeClassPass>().where((pass) => pass.id == id).firstOrNull;
    if (pass == null) return _json(404, {'message': 'Not found.'});
    final reason = '${(options.data as Map?)?['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (pass.cancelReason != null) return _refuse('class_pass', 'This class pass is already cancelled.');
    pass.cancelReason = reason;
    _links.removeWhere((_, link) => link.due == pass);
    return _onePass(pass);
  }

  // Personal training

  static const _dawit = (id: 4, name: 'Dawit Tesfaye'), _sara = (id: 5, name: 'Sara Alemu');

  static const _packages = [
    _FakePackage(id: 2, name: '5 sessions', sessions: 5, days: 30, priceMinor: 300000),
    _FakePackage(id: 1, name: '10 sessions', sessions: 10, days: 60, priceMinor: 500000),
  ];

  /// Every session, oldest first. Meron's with Dawit: two already used, one
  /// from yesterday and one of 08:00 today to mark, one booked for tomorrow
  /// and one asked for in the app. Hana's with Sara is this evening.
  late final _sessions = <_FakeSession>[
    _FakeSession(id: 801, training: _trainingAt(601), startsAt: _at(-5, 17), minutes: 60, status: 'no_show'),
    _FakeSession(id: 802, training: _trainingAt(601), startsAt: _at(-2, 17), minutes: 60, status: 'done'),
    _FakeSession(id: 803, training: _trainingAt(601), startsAt: _at(-1, 17), minutes: 60, status: 'booked'),
    _FakeSession(id: 804, training: _trainingAt(601), startsAt: _at(0, 8), minutes: 60, status: 'booked', note: 'Legs and core'),
    _FakeSession(id: 805, training: _trainingAt(601), startsAt: _at(1, 16), minutes: 60, status: 'booked'),
    _FakeSession(id: 806, training: _trainingAt(601), startsAt: _at(2, 16), minutes: 60, status: 'requested', note: 'My back is still sore.'),
    _FakeSession(id: 807, training: _trainingAt(602), startsAt: _at(0, 17), minutes: 45, status: 'booked'),
  ];

  /// Dawit works weekday mornings and afternoons and Saturday morning; Sara
  /// whenever the branch is open, here from 06:00 to 21:00.
  final _trainerHours = <int, List<_FakeWindow>>{
    4: [
      for (var weekday = 1; weekday <= 5; weekday++) ...[
        (weekday: weekday, branchId: 1, startsAt: '07:00', endsAt: '11:00'),
        (weekday: weekday, branchId: 1, startsAt: '15:00', endsAt: '19:00'),
      ],
      (weekday: 6, branchId: 1, startsAt: '08:00', endsAt: '12:00'),
    ],
    5: [],
  };

  /// Everyone's; only trainers' are listed with their hours.
  late final _timeOff = <_FakeTimeOff>[
    (id: 69, trainerId: 2, startsOn: _inDays(-20), endsOn: _inDays(-19), reason: 'Travelling', kind: 'annual'),
    (id: 70, trainerId: 6, startsOn: _inDays(3), endsOn: _inDays(4), reason: null, kind: 'annual'),
    (id: 71, trainerId: 4, startsOn: _inDays(20), endsOn: _inDays(22), reason: 'Family visit', kind: 'annual'),
  ];

  _FakeTraining _trainingAt(int id) => _otherDues.whereType<_FakeTraining>().firstWhere((training) => training.id == id);

  DateTime _at(int day, int hour) {
    final date = _inDays(day);
    return DateTime(date.year, date.month, date.day, hour);
  }

  Iterable<_FakeSession> _sessionsOf(_FakeTraining training) => _sessions.where((session) => session.training == training);
  int _sessionsUsed(_FakeTraining training) =>
      _sessionsOf(training).where((session) => session.status == 'done' || session.status == 'no_show').length;
  int _sessionsHeld(_FakeTraining training) => _sessionsOf(training).where((session) => session.holds).length;
  int _sessionsLeft(_FakeTraining training) =>
      (training.package.sessions - _sessionsUsed(training) - _sessionsHeld(training)).clamp(0, training.package.sessions);

  String _trainingStatus(_FakeTraining training) => training.cancelReason != null
      ? 'cancelled'
      : _sessionsUsed(training) >= training.package.sessions
      ? 'used_up'
      : _todayDate.isAfter(training.endsOn!)
      ? 'expired'
      : _todayDate.isBefore(training.startsOn)
      ? 'upcoming'
      : 'active';

  /// The gym's staff, for owners and managers.
  ResponseBody _staffList(RequestOptions options, String phone) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    Map<String, Object?> staff(int id, String name, String role, {bool everywhere = false}) => {
      'id': id,
      'name': name,
      'phone': '+25191100000$id',
      'email': null,
      'role': role,
      'works_at_all_branches': everywhere,
      'branches': everywhere ? <Object?>[] : [_branch(1, 'MAIN', 'Main Branch')],
      'invite_pending': false,
      'archived_at': null,
      'added_at': '2026-09-01T07:00:00Z',
    };
    return _paged(options, [
      staff(1, 'Demo Owner', 'owner', everywhere: true),
      staff(2, 'Demo Receptionist', 'receptionist'),
      staff(3, 'Demo Accountant', 'accountant'),
      staff(_dawit.id, _dawit.name, 'trainer'),
      staff(_sara.id, _sara.name, 'trainer', everywhere: true),
      staff(6, 'Liya Mekonnen', 'receptionist'),
    ]);
  }

  ResponseBody _packageList(RequestOptions options) => _json(200, {
    'data': [
      for (final package in _packages)
        {
          'id': package.id,
          'name': package.name,
          'description': null,
          'sessions_count': package.sessions,
          'valid_days': package.days,
          'price': _money(package.priceMinor),
          'price_per_session': _money(package.priceMinor ~/ package.sessions),
          'branch_ids': null,
        },
    ],
  });

  /// Training as the API shows it: a trainer isn't told its money.
  Map<String, Object?> _trainingJson(_FakeTraining training, String phone) {
    final seesMoney = phone != trainerPhone;
    final cancelled = training.cancelReason != null;
    return {
      'id': training.id,
      'member': _memberJson(training.memberId),
      'package': {'id': training.package.id, 'name': training.package.name},
      'trainer': {'id': training.trainer.id, 'name': training.trainer.name},
      'branch': _branch(1, 'MAIN', 'Main Branch'),
      'status': _trainingStatus(training),
      'starts_on': _iso(training.startsOn),
      'ends_on': _iso(training.endsOn!),
      'sessions': {
        'count': training.package.sessions,
        'used': _sessionsUsed(training),
        'booked': _sessionsHeld(training),
        'left_to_book': _sessionsLeft(training),
      },
      'price': seesMoney ? _money(training.priceMinor) : null,
      'list_price': seesMoney ? _money(training.package.priceMinor) : null,
      'discount_reason': seesMoney ? training.discountReason : null,
      'amount_paid': seesMoney ? _money(training.priceMinor - training.owedMinor) : null,
      'balance_due': seesMoney ? _money(cancelled ? 0 : training.owedMinor) : null,
      ...seesMoney ? _agreedJson(training) : {'due_now': null, 'parts': null, 'agreement': null},
      'cancelled': cancelled ? {'at': _now().toUtc().toIso8601String(), 'reason': training.cancelReason} : null,
    };
  }

  /// Everyone sees the training at Demo Gym, a trainer their own.
  bool _seesTraining(String phone, String gym, _FakeTraining training) =>
      gym == 'demo-gym' && (phone != trainerPhone || training.trainer.id == _staffId(phone));

  /// Members' training, newest first.
  ResponseBody _trainingList(RequestOptions options, String phone, String gym) {
    final query = options.queryParameters;
    final memberId = int.tryParse('${query['member_id'] ?? ''}');
    return _json(200, {
      'data': [
        for (final training in _otherDues.reversed.whereType<_FakeTraining>())
          if (_seesTraining(phone, gym, training) &&
              (memberId == null || training.memberId == memberId) &&
              (query['status'] == null || _trainingStatus(training) == query['status']))
            _trainingJson(training, phone),
      ],
    });
  }

  ResponseBody _onTraining(String phone, String gym, int id, ResponseBody Function(_FakeTraining training) respond) {
    final training = _otherDues.whereType<_FakeTraining>().where((training) => training.id == id).firstOrNull;
    if (training == null) return _json(404, {'message': 'Not found.'});
    if (!_seesTraining(phone, gym, training)) return _json(403, {'message': 'This action is unauthorized.'});
    return respond(training);
  }

  // Progress

  static final _progressPath = RegExp(r'^/members/\d+/(progress|measurements|goals)$');
  var _nextMeasurementId = 520;
  var _nextGoalId = 60;

  /// Each member's measurements and goals. Meron's since training with Dawit
  /// began, with one by the owner and one of their own.
  late final _progress = <int, FakeProgress>{
    4: FakeProgress(
      _now,
      measurements: [
        FakeMeasurement(
          501,
          _inDays(-20),
          {'weight': 84.0, 'height': 168.0, 'body_fat': 29.5, 'waist': 94.0, 'resting_heart_rate': 72.0},
          note: 'First assessment',
          recordedBy: _byStaff(trainerPhone),
        ),
        FakeMeasurement(502, _inDays(-13), {'weight': 83.2, 'waist': 93.1}, recordedBy: _byStaff(staffPhone)),
        FakeMeasurement(503, _inDays(-6), {'weight': 82.3, 'waist': 91.8}, recordedBy: _byStaff(trainerPhone)),
        FakeMeasurement(504, _inDays(-2), {'weight': 81.5}, note: 'Home scale'),
      ],
      goals: [
        FakeGoal(51, 'waist', 94.0, 92.0, setBy: _byStaff(trainerPhone), reachedAt: _inDays(-6)),
        FakeGoal(52, 'weight', 84.0, 78.0, byOn: _inDays(70), setBy: _byStaff(trainerPhone)),
      ],
    ),
  };

  Map<String, Object?> _byStaff(String phone) => {'id': _staffId(phone), 'name': _staffName(phone)};

  /// The owner any member's, a trainer theirs with training not cancelled.
  bool _mayTrack(String phone, int memberId) =>
      phone == staffPhone ||
      (phone == trainerPhone &&
          _otherDues.whereType<_FakeTraining>().any(
            (training) =>
                training.memberId == memberId && training.trainer.id == _staffId(phone) && training.cancelReason == null,
          ));

  ResponseBody _onProgress(String phone, String gym, int memberId, ResponseBody Function(FakeProgress progress) respond) {
    if (gym != 'demo-gym' || !_members.any((member) => member['id'] == memberId)) {
      return _json(404, {'message': 'Not found.'});
    }
    if (!_mayTrack(phone, memberId)) return _json(403, {'message': 'This action is unauthorized.'});
    try {
      return respond(_progress.putIfAbsent(memberId, () => FakeProgress(_now)));
    } on FakeRefusal catch (refusal) {
      return _refuse(refusal.field, refusal.message);
    }
  }

  ResponseBody _progressOf(RequestOptions options, String phone, FakeProgress progress, String what) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    return switch ((options.method, what)) {
      ('GET', 'progress') => _json(200, {'data': progress.overview()}),
      ('GET', 'measurements') => _json(200, progress.list(measure: options.queryParameters['measure'] as String?)),
      ('POST', 'measurements') => _json(201, {
        'data': progress.record(body, nextId: () => _nextMeasurementId++, by: _byStaff(phone)).toJson(),
      }),
      ('GET', 'goals') => _json(200, progress.goalList()),
      ('POST', 'goals') => _json(201, {
        'data': progress.goalJson(progress.setGoal(body, nextId: () => _nextGoalId++, by: _byStaff(phone))),
      }),
      _ => _json(405, {'message': 'The method is not supported for this route.'}),
    };
  }

  /// The owner deletes any, a trainer those they recorded.
  ResponseBody _deleteMeasurement(String phone, String gym, int id) {
    for (final MapEntry(key: memberId, value: progress) in _progress.entries) {
      final measurement = progress.measurements.where((measurement) => measurement.id == id).firstOrNull;
      if (measurement == null) continue;
      return _onProgress(phone, gym, memberId, (progress) {
        if (phone != staffPhone && measurement.recordedBy?['id'] != _staffId(phone)) {
          return _json(403, {'message': 'This action is unauthorized.'});
        }
        progress.measurements.remove(measurement);
        return _empty();
      });
    }
    return _json(404, {'message': 'Not found.'});
  }

  ResponseBody _stopGoal(String phone, String gym, int id) {
    for (final MapEntry(key: memberId, value: progress) in _progress.entries) {
      final goal = progress.goals.where((goal) => goal.id == id).firstOrNull;
      if (goal == null) continue;
      return _onProgress(phone, gym, memberId, (progress) {
        progress.stop(goal);
        return _json(200, {'data': progress.goalJson(goal)});
      });
    }
    return _json(404, {'message': 'Not found.'});
  }

  ResponseBody _sellTraining(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final package = _packages.where((package) => package.id == body['training_package_id']).firstOrNull;
    if (package == null || !_members.any((member) => member['id'] == body['member_id'])) return _json(404, {'message': 'Not found.'});
    if (!_branches(phone, gym).any((branch) => branch['id'] == body['branch_id'])) {
      return _refuse('branch_id', 'Choose a branch you work at.');
    }
    final trainer = [
      if (body['branch_id'] == 1) _dawit,
      _sara,
    ].where((trainer) => trainer.id == body['trainer_staff_id']).firstOrNull;
    if (trainer == null) return _refuse('trainer_staff_id', 'Choose a trainer who works at this branch.');
    final startsOn = body['starts_on'] is String ? DateTime.parse(body['starts_on']! as String) : _todayDate;
    if (startsOn.isBefore(_todayDate)) return _refuse('starts_on', 'Training can start today at the earliest.');
    final sale = _salePrice(body, package.priceMinor, owner: phone == staffPhone);
    if (sale.refusal case final refusal?) return refusal;
    final training = _FakeTraining(
      id: 601 + _otherDues.whereType<_FakeTraining>().length,
      memberId: body['member_id']! as int,
      package: package,
      trainer: trainer,
      priceMinor: sale.priceMinor,
      owedMinor: sale.priceMinor,
      startsOn: startsOn,
      endsOn: DateTime(startsOn.year, startsOn.month, startsOn.day + package.days - 1),
      discountReason: sale.reason,
    );
    _otherDues.add(training);
    return _json(201, {'data': _trainingJson(training, phone)});
  }

  /// Cancels training; owners only here. Sessions booked on it stay.
  ResponseBody _cancelTraining(RequestOptions options, String phone, _FakeTraining training) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final reason = '${(options.data as Map?)?['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (training.cancelReason != null) return _refuse('training_pack', 'This training is already cancelled.');
    training.cancelReason = reason;
    _links.removeWhere((_, link) => link.due == training);
    return _json(200, {'data': _trainingJson(training, phone)});
  }

  Map<String, Object?> _sessionJson(_FakeSession session) => {
    'id': session.id,
    'training_pack_id': session.training.id,
    'package': {'id': session.training.package.id, 'name': session.training.package.name},
    'member': _memberJson(session.training.memberId),
    'trainer': {'id': session.training.trainer.id, 'name': session.training.trainer.name},
    'starts_at': _withOffset(session.startsAt),
    'minutes': session.minutes,
    'status': session.status,
    'asked_for_in_the_app': session.id == 806,
    'note': session.note,
    'can_mark': session.status == 'booked' && !session.startsAt.isAfter(_now()),
    'can_answer': session.status == 'requested' && session.startsAt.isAfter(_now()),
    'cancel_fee_now': switch (_sessionFee(session)) {
      final minor? => _money(minor),
      null => null,
    },
    'earned': null,
  };

  /// Sessions by start time, 25 a page here (50 in the API).
  ResponseBody _sessionList(RequestOptions options, String phone, String gym) {
    final query = options.queryParameters;
    final from = DateTime.tryParse('${query['from'] ?? ''}');
    final to = DateTime.tryParse('${query['to'] ?? ''}');
    final memberId = int.tryParse('${query['member_id'] ?? ''}');
    final trainerId = int.tryParse('${query['trainer_id'] ?? ''}');
    final found = [
      for (final session in _sessions)
        if (_seesTraining(phone, gym, session.training) &&
            (from == null || !session.startsAt.isBefore(from)) &&
            (to == null || session.startsAt.isBefore(DateTime(to.year, to.month, to.day + 1))) &&
            (memberId == null || session.training.memberId == memberId) &&
            (trainerId == null || session.training.trainer.id == trainerId) &&
            (query['status'] == null || session.status == query['status']))
          session,
    ]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return _paged(options, [for (final session in found) _sessionJson(session)]);
  }

  static DateTime _onDay(DateTime day, String time) {
    final [hour, minute] = time.split(':').map(int.parse).toList();
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  bool _isOff(int trainerId, DateTime at) {
    final day = DateTime(at.year, at.month, at.day);
    return _timeOff.any((off) => off.trainerId == trainerId && !day.isBefore(off.startsOn) && !day.isAfter(off.endsOn));
  }

  /// Why the trainer can't take a session then, in the API's words.
  String? _trainerRefusal(int trainerId, DateTime startsAt, int minutes) {
    final endsAt = startsAt.add(Duration(minutes: minutes));
    if (_isOff(trainerId, startsAt)) return 'The trainer is off that day.';
    final week = _trainerHours[trainerId] ?? const <_FakeWindow>[];
    final windows = week.isEmpty
        ? [('06:00', '21:00')]
        : [
            for (final window in week)
              if (window.weekday == startsAt.weekday && window.branchId == 1) (window.startsAt, window.endsAt),
          ];
    final works = windows.any(
      (window) => !startsAt.isBefore(_onDay(startsAt, window.$1)) && !endsAt.isAfter(_onDay(startsAt, window.$2)),
    );
    if (!works) return "The trainer doesn't work at this branch then. Choose one of the free times.";
    bool clashes(DateTime from, DateTime to) => from.isBefore(endsAt) && to.isAfter(startsAt);
    if (_sessions.any((each) => each.holds && each.training.trainer.id == trainerId && clashes(each.startsAt, each.endsAt))) {
      return 'The trainer already has a session then.';
    }
    if (_classes.any((each) => each.trainer?.id == trainerId && each.cancelReason == null && clashes(each.startsAt, each.endsAt))) {
      return 'The trainer is teaching a class then.';
    }
    return null;
  }

  ResponseBody _freeTimes(RequestOptions options, _FakeTraining training) {
    final day = DateTime.parse('${options.queryParameters['date']}');
    final minutes = int.parse('${options.queryParameters['minutes']}');
    return _json(200, {
      'data': [
        if (!day.isBefore(training.startsOn) && !day.isAfter(training.endsOn!))
          for (var slot = 0; slot < 48; slot++)
            if (DateTime(day.year, day.month, day.day, slot ~/ 2, slot.isOdd ? 30 : 0) case final at
                when at.isAfter(_now()) && _trainerRefusal(training.trainer.id, at, minutes) == null)
              _withOffset(at),
      ],
    });
  }

  ResponseBody _bookSession(RequestOptions options, String phone, _FakeTraining training) {
    if (phone == accountantPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data as Map<String, dynamic>;
    final minutes = body['minutes'];
    if (!const {'active', 'upcoming'}.contains(_trainingStatus(training))) {
      return _refuse('training_pack', 'No more sessions can be booked on this training: it is cancelled, ended or used up.');
    }
    if (_sessionsLeft(training) < 1) {
      return _refuse('training_pack', 'Every session of this training is used or already booked.');
    }
    if (!const [30, 45, 60, 90, 120].contains(minutes)) return _refuse('minutes', 'Choose a session length from the list.');
    final startsAt = DateTime.parse('${body['starts_at']}').toLocal();
    if (startsAt.isBefore(training.startsOn) || !startsAt.isBefore(training.endsOn!.add(const Duration(days: 1)))) {
      return _refuse('starts_at', 'Book a session between ${_longDate(training.startsOn)} and ${_longDate(training.endsOn!)}, while the training runs.');
    }
    if (_trainerRefusal(training.trainer.id, startsAt, minutes as int) case final refusal?) return _refuse('starts_at', refusal);
    final session = _FakeSession(
      id: 801 + _sessions.length,
      training: training,
      startsAt: startsAt,
      minutes: minutes,
      status: 'booked',
      note: body['note'] as String?,
    );
    _sessions.add(session);
    return _json(201, {'data': _sessionJson(session)});
  }

  /// Marks, answers or cancels a session. Accountants only look.
  ResponseBody _changeSession(RequestOptions options, String phone, String gym, int id, String action) {
    final session = _sessions.where((session) => session.id == id).firstOrNull;
    if (session == null) return _json(404, {'message': 'Not found.'});
    if (phone == accountantPhone || !_seesTraining(phone, gym, session.training)) {
      return _json(403, {'message': 'This action is unauthorized.'});
    }
    ResponseBody refuse(String message) => _refuse('training_session', message);
    final started = !session.startsAt.isAfter(_now());
    switch (action) {
      case 'done' || 'no-show':
        if (session.status != 'booked') return refuse("This session isn't booked.");
        if (!started) return refuse('A session can be marked once it has started.');
        session.status = action == 'done' ? 'done' : 'no_show';
      case 'confirm' || 'decline':
        if (session.status != 'requested') return refuse("This session isn't waiting for an answer.");
        if (action == 'confirm' && started) return refuse("Choose a time that hasn't passed.");
        session.status = action == 'confirm' ? 'booked' : 'declined';
      default:
        if (!session.holds) return refuse("This session isn't booked.");
        if (_sessionFee(session) case final fee?) {
          _chargeLateCancel(options, session.training.memberId, 'Training with ${session.training.trainer.name}', fee);
        }
        session.status = 'cancelled';
    }
    return _json(200, {'data': _sessionJson(session)});
  }

  ResponseBody _hours(int trainerId) {
    final week = _trainerHours[trainerId];
    if (week == null) return _json(404, {'message': 'Not found.'});
    return _json(200, {
      'data': [
        for (final window in week)
          {
            'weekday': window.weekday,
            'branch_id': window.branchId,
            'starts_at': window.startsAt,
            'ends_at': window.endsAt,
          },
      ],
    });
  }

  ResponseBody _setHours(RequestOptions options, String phone, int trainerId) {
    if (!_trainerHours.containsKey(trainerId)) return _json(404, {'message': 'Not found.'});
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final week = <_FakeWindow>[
      for (final window in ((options.data as Map)['hours'] as List<dynamic>).cast<Map<String, dynamic>>())
        (
          weekday: window['weekday'] as int,
          branchId: window['branch_id'] as int,
          startsAt: window['starts_at'] as String,
          endsAt: window['ends_at'] as String,
        ),
    ];
    // Times written alike sort and compare as text.
    for (final (index, window) in week.indexed) {
      if (window.endsAt.compareTo(window.startsAt) <= 0) {
        return _refuse('hours', 'Each window must end after it starts, on a weekday.');
      }
      if (trainerId == _dawit.id && window.branchId != 1) return _refuse('hours', 'Choose branches the trainer works at.');
      final overlaps = week.skip(index + 1).any(
        (other) =>
            other.weekday == window.weekday &&
            other.startsAt.compareTo(window.endsAt) < 0 &&
            window.startsAt.compareTo(other.endsAt) < 0,
      );
      if (overlaps) return _refuse('hours', 'Two windows on the same day overlap.');
    }
    week.sort((a, b) => a.weekday != b.weekday ? a.weekday - b.weekday : a.startsAt.compareTo(b.startsAt));
    // Make the past from the hours until now first.
    _shifts.length;
    _trainerHours[trainerId] = week;
    _makeShifts(trainerId);
    return _hours(trainerId);
  }

  Map<String, Object?> _timeOffJson(_FakeTimeOff off) => {
    'id': off.id,
    'trainer_staff_id': off.trainerId,
    'starts_on': _iso(off.startsOn),
    'ends_on': _iso(off.endsOn),
    'reason': off.reason,
  };

  /// Time off from today on; a trainer sees only their own.
  ResponseBody _timeOffList(RequestOptions options, String phone) {
    final trainerId = int.tryParse('${options.queryParameters['trainer_id'] ?? ''}');
    return _json(200, {
      'data': [
        for (final off in _timeOff.toList()..sort((a, b) => a.startsOn.compareTo(b.startsOn)))
          if (_trainerHours.containsKey(off.trainerId) &&
              !off.endsOn.isBefore(_todayDate) &&
              (trainerId == null || off.trainerId == trainerId) &&
              (phone != trainerPhone || off.trainerId == _staffId(phone)))
            _timeOffJson(off),
      ],
    });
  }

  /// Owners and managers manage everyone's time off, a trainer their own.
  /// Where shifts are planned, trainers ask for theirs instead (ADR 0085).
  bool _managesTimeOff(String phone, int trainerId) =>
      phone == staffPhone || (trainerId == _staffId(phone) && _features['shifts'] != 'included');

  ResponseBody _addTimeOff(RequestOptions options, String phone) {
    final body = options.data as Map<String, dynamic>;
    final trainerId = body['trainer_staff_id'];
    if (trainerId is! int || !_trainerHours.containsKey(trainerId)) return _json(404, {'message': 'Not found.'});
    if (!_managesTimeOff(phone, trainerId)) return _json(403, {'message': 'This action is unauthorized.'});
    final startsOn = DateTime.parse('${body['starts_on']}');
    final endsOn = DateTime.parse('${body['ends_on']}');
    if (endsOn.isBefore(startsOn)) return _refuse('ends_on', "Time off can't end before it starts.");
    if (startsOn.isBefore(_todayDate)) return _refuse('starts_on', 'Time off can start today at the earliest.');
    final off = (id: 71 + _timeOffIds++, trainerId: trainerId, startsOn: startsOn, endsOn: endsOn, reason: body['reason'] as String?, kind: null);
    _giveTimeOff(off);
    return _json(201, {
      'data': {..._timeOffJson(off), 'cancelled_sessions': _cancelSessionsOff(trainerId)},
    });
  }

  /// Cancels what a trainer has booked or was asked for on their days off,
  /// and says how many.
  int _cancelSessionsOff(int trainerId) {
    final cancelled = _sessions
        .where((session) => session.holds && session.training.trainer.id == trainerId && _isOff(trainerId, session.startsAt))
        .toList();
    for (final session in cancelled) {
      session.status = 'cancelled';
    }
    return cancelled.length;
  }

  var _timeOffIds = 1;

  ResponseBody _removeTimeOff(String phone, int id) {
    final off = _timeOff.where((off) => off.id == id).firstOrNull;
    if (off == null) return _json(404, {'message': 'Not found.'});
    if (!_managesTimeOff(phone, off.trainerId)) return _json(403, {'message': 'This action is unauthorized.'});
    _endTimeOff(off);
    return _empty();
  }

  // Shifts and clocking in (ADR 0079)

  /// The 4 digits every screen of Demo Gym shows. Real ones change every
  /// minute.
  static const clockInCode = '4821';

  /// Branches with a screen that shows the code; tests change them.
  List<int> clockInScreens = [1, 2];

  static int _shiftId(int staffId, DateTime day, int index) =>
      staffId * 1000000 + DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(2026)).inDays * 10 + index;

  /// The hours those with no trainer's hours usually work: the receptionist
  /// 08:00 to 16:00 but Sundays, Liya three evenings and Sundays. The owner
  /// and the accountant have none.
  final _usualWeeks = <int, List<_FakeWindow>>{
    2: [for (var weekday = 1; weekday <= 6; weekday++) (weekday: weekday, branchId: 1, startsAt: '08:00', endsAt: '16:00')],
    6: [
      for (final weekday in const [1, 3, 5]) (weekday: weekday, branchId: 1, startsAt: '16:00', endsAt: '22:00'),
      (weekday: 7, branchId: 1, startsAt: '08:00', endsAt: '16:00'),
    ],
  };

  List<_FakeWindow> _weekOf(int staffId) => _trainerHours[staffId] ?? _usualWeeks[staffId] ?? const [];

  /// Everyone's shifts, two months back and four weeks ahead: those of their
  /// week, but for the changes the owner made. The receptionist covers the
  /// evening the day after tomorrow, and swapped with Liya in five days.
  late final _shifts = () {
    final shifts = <_FakeShift>[
      for (final staffId in _names.keys)
        for (var day = _inDays(-62); !day.isAfter(_inDays(27)); day = _dayAfter(day)) ..._plannedOn(staffId, day),
    ];
    void change(int staffId, DateTime day, String startsAt, String endsAt, String? note) {
      for (final shift in shifts.where((shift) => shift.staffId == staffId && shift.day == day)) {
        shift
          ..isOff = true
          ..changed = true
          ..note = note;
      }
      final window = (weekday: day.weekday, branchId: 1, startsAt: startsAt, endsAt: endsAt);
      shifts.add(_shiftIn(window, staffId, day, 1)
        ..changed = true
        ..note = note);
    }

    change(2, _inDays(2), '12:00', '20:00', 'Covering the evening');
    if (!_isOff(6, _inDays(5))) {
      if (!shifts.any((shift) => shift.staffId == 2 && shift.day == _inDays(5))) {
        change(2, _inDays(5), '08:00', '16:00', null);
      }
      change(6, _inDays(5), '13:00', '21:00', null);
      _FakeShift on(int staffId) =>
          shifts.firstWhere((shift) => shift.staffId == staffId && shift.day == _inDays(5) && !shift.isOff);
      final (theirs, liyas) = (on(2), on(6));
      shifts.addAll([_giveShift(theirs, 6), _giveShift(liyas, 2)]);
    }
    return shifts;
  }();

  static DateTime _dayAfter(DateTime day) => DateTime(day.year, day.month, day.day + 1);

  /// What their week has on a day; nobody works on their time off. The ids
  /// leave room for the shifts there [after] all.
  List<_FakeShift> _plannedOn(int staffId, DateTime day, {int after = 0}) => [
    if (!_isOff(staffId, day))
      for (final (index, window) in _weekOf(staffId).where((window) => window.weekday == day.weekday).indexed)
        _shiftIn(window, staffId, day, after + index),
  ];

  _FakeShift _shiftIn(_FakeWindow window, int staffId, DateTime day, int index) {
    final startsAt = _onDay(day, window.startsAt);
    final endsAt = _onDay(day, window.endsAt);
    return _FakeShift(
      id: _shiftId(staffId, day, index),
      staffId: staffId,
      branchId: window.branchId,
      day: day,
      startsAt: startsAt,
      // Ending earlier than it starts, it runs into the next morning.
      endsAt: endsAt.isAfter(startsAt) ? endsAt : _onDay(_dayAfter(day), window.endsAt),
    );
  }

  var _changedShiftIds = 900000000;

  /// Takes [shift] off its owner's rota, and answers the one [toStaffId] has
  /// instead.
  _FakeShift _giveShift(_FakeShift shift, int toStaffId) {
    shift
      ..isOff = true
      ..changed = true
      ..note = null
      ..swappedWith = toStaffId;
    return _FakeShift(
      id: _changedShiftIds++,
      staffId: toStaffId,
      branchId: shift.branchId,
      day: shift.day,
      startsAt: shift.startsAt,
      endsAt: shift.endsAt,
    )
      ..changed = true
      ..swappedWith = shift.staffId;
  }

  /// The shifts of one of the staff on the days from [from] to [to], soonest
  /// first, without those taken off the rota.
  List<_FakeShift> _shiftsOf(int staffId, DateTime from, DateTime to) =>
      _onRota(from, to).where((shift) => shift.staffId == staffId && !shift.isOff).toList();

  /// Everyone's, those taken off the rota too.
  List<_FakeShift> _onRota(DateTime from, DateTime to) =>
      _shifts.where((shift) => !shift.day.isBefore(from) && !shift.day.isAfter(to)).toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));

  /// Makes their shifts to come again from their week, but on days changed
  /// by hand, as the API does after every change to it.
  void _makeShifts(int staffId) {
    bool isToCome(_FakeShift shift) => shift.staffId == staffId && shift.startsAt.isAfter(_now());
    final changedDays = {for (final shift in _shifts) if (isToCome(shift) && shift.changed) shift.day};
    _shifts.removeWhere((shift) => isToCome(shift) && !changedDays.contains(shift.day));
    for (var day = _todayDate; !day.isAfter(_inDays(27)); day = _dayAfter(day)) {
      if (changedDays.contains(day)) continue;
      final started = _shifts.where((shift) => shift.staffId == staffId && shift.day == day).toList();
      for (final shift in _plannedOn(staffId, day, after: started.length)) {
        if (isToCome(shift) && !started.any((other) => !other.isOff && _meet(shift, other))) _shifts.add(shift);
      }
    }
  }

  /// Adds time off: their shifts to come on it go, and those that started
  /// are taken off the rota.
  void _giveTimeOff(_FakeTimeOff off) {
    // Make everyone's shifts first, as they were without it.
    final shifts = _shifts;
    _timeOff.add(off);
    bool isDuring(_FakeShift shift) =>
        shift.staffId == off.trainerId && !shift.day.isBefore(off.startsOn) && !shift.day.isAfter(off.endsOn);
    shifts.removeWhere((shift) => isDuring(shift) && shift.startsAt.isAfter(_now()));
    for (final shift in shifts.where((shift) => isDuring(shift) && !shift.isOff)) {
      shift
        ..isOff = true
        ..timeOffId = off.id;
    }
    _makeShifts(off.trainerId);
  }

  void _endTimeOff(_FakeTimeOff off) {
    final shifts = _shifts;
    _timeOff.remove(off);
    for (final shift in shifts.where((shift) => shift.timeOffId == off.id)) {
      shift.putBack();
    }
    _makeShifts(off.trainerId);
  }

  /// When staff came and went, the last two months: on time but for the
  /// receptionist now and then, who was late yesterday, left early 4 days ago,
  /// missed a shift 6 days ago and forgot to clock out 8 days ago. Dawit is in
  /// for the shift going on, as Liya is in the evening, the receptionist isn't
  /// yet, and Sara came to Bole Branch two hours ago, for no shift, where nobody
  /// knows when they went 3 days ago.
  /// The owner corrected some of the receptionist's, recorded some by hand,
  /// and removed one of Dawit's.
  late final _clockIns = <_FakeClockIn>[
    for (final staffId in const [2, 4, 6])
      for (final shift in _shiftsOf(staffId, _inDays(-62), _todayDate))
        if (shift.startsAt.isBefore(_now()))
          ...switch ((_todayDate.difference(shift.day).inHours / 24).round() % 11) {
            _ when shift.endsAt.isAfter(_now()) => [
              if (staffId != 2) _FakeClockIn(staffId, 1, shift.startsAt.subtract(const Duration(minutes: 4))),
            ],
            1 when staffId == 2 => [
              _FakeClockIn(staffId, 1, shift.startsAt.add(const Duration(minutes: 22)), shift.endsAt),
            ],
            4 when staffId == 2 => [
              _FakeClockIn(staffId, 1, shift.startsAt, shift.endsAt.subtract(const Duration(minutes: 40))),
            ],
            6 when staffId == 2 => const <_FakeClockIn>[],
            8 when staffId == 2 => [_FakeClockIn(staffId, 1, shift.startsAt, shift.endsAt)..toCheck = true],
            9 when staffId == 2 => [
              _FakeClockIn(
                  staffId,
                  1,
                  shift.startsAt.subtract(const Duration(minutes: 5)),
                  shift.endsAt.add(const Duration(minutes: 3)),
                )
                ..changes.add((
                  by: 1,
                  at: shift.endsAt.add(const Duration(hours: 1)),
                  reason: 'Clocked in late, but opened the branch',
                  was: (
                    inAt: shift.startsAt.add(const Duration(minutes: 35)),
                    outAt: shift.endsAt.add(const Duration(minutes: 3)),
                  ),
                  now: (
                    inAt: shift.startsAt.subtract(const Duration(minutes: 5)),
                    outAt: shift.endsAt.add(const Duration(minutes: 3)),
                  ),
                )),
            ],
            7 when staffId == 2 => [
              _FakeClockIn(
                  staffId,
                  1,
                  shift.startsAt.subtract(const Duration(minutes: 5)),
                  shift.endsAt.add(const Duration(minutes: 3)),
                )
                ..recordedBy = 1
                ..changes.add((
                  by: 1,
                  at: shift.endsAt.add(const Duration(hours: 1)),
                  reason: 'Their phone was off',
                  was: null,
                  now: (
                    inAt: shift.startsAt.subtract(const Duration(minutes: 5)),
                    outAt: shift.endsAt.add(const Duration(minutes: 3)),
                  ),
                )),
            ],
            _ => [
              _FakeClockIn(
                staffId,
                1,
                shift.startsAt.subtract(const Duration(minutes: 5)),
                shift.endsAt.add(const Duration(minutes: 3)),
              ),
            ],
          },
    _FakeClockIn(5, 2, _now().subtract(const Duration(hours: 2))),
    _FakeClockIn(5, 2, _at(-3, 10), _at(-3, 10))..toCheck = true,
    _FakeClockIn(4, 1, _at(-3, 13), _at(-3, 14))
      ..isRemoved = true
      ..changes.add((by: 1, at: _at(-3, 18), reason: 'Tried the screen', was: (inAt: _at(-3, 13), outAt: _at(-3, 14)), now: null)),
  ];

  /// Those that count: all but the removed.
  Iterable<_FakeClockIn> get _counted => _clockIns.where((clockIn) => !clockIn.isRemoved);

  /// Wrong codes in a row, by staff id, and when the first was typed.
  final _wrongCodes = <int, ({int count, DateTime since})>{};

  static const _graceMinutes = 10;

  /// How many minutes one moment is past the other, or 0 when the gym lets
  /// that many pass.
  static int _minutesPast(DateTime expected, DateTime moment) {
    final minutes = moment.difference(expected).inMinutes;
    return minutes > _graceMinutes ? minutes : 0;
  }

  /// Whether the clock-in is for the shift: in during it, or come for it up
  /// to two hours before it starts.
  bool _isFor(_FakeClockIn clockIn, _FakeShift shift) {
    if (clockIn.staffId != shift.staffId || clockIn.branchId != shift.branchId) return false;
    if (shift.startsAt.isAfter(_now())) {
      return clockIn.outAt == null && !clockIn.inAt.isBefore(shift.startsAt.subtract(const Duration(hours: 2)));
    }
    return clockIn.inAt.isBefore(shift.endsAt) && (clockIn.outAt?.isAfter(shift.startsAt) ?? true);
  }

  _FakeStanding _standing(_FakeShift shift) {
    if (shift.isOff) return (state: 'off', cameAt: null, wentAt: null, late: 0, early: 0);
    final theirs = _counted.where((clockIn) => _isFor(clockIn, shift)).toList()
      ..sort((a, b) => a.inAt.compareTo(b.inAt));
    final isOver = !shift.endsAt.isAfter(_now());
    final hasScreen = clockInScreens.contains(shift.branchId);
    if (theirs.isEmpty) {
      final late = _minutesPast(shift.startsAt, _now());
      final state = late == 0 && !isOver
          ? 'to_come'
          : !hasScreen
          ? 'not_checked'
          : isOver
          ? 'missed'
          : 'late';
      return (state: state, cameAt: null, wentAt: null, late: state == 'late' ? late : 0, early: 0);
    }
    final wentAt = theirs.last.outAt;
    return (
      state: isOver
          ? 'worked'
          : wentAt == null
          ? 'in'
          : 'out',
      cameAt: theirs.first.inAt,
      wentAt: wentAt,
      late: hasScreen ? _minutesPast(shift.startsAt, theirs.first.inAt) : 0,
      early: hasScreen && isOver && wentAt != null ? _minutesPast(wentAt, shift.endsAt) : 0,
    );
  }

  Map<String, Object?> _branchName(int id) => {'id': id, 'name': id == 2 ? 'Bole Branch' : 'Main Branch'};

  static String? _withOffsetOr(DateTime? at) => at == null ? null : _withOffset(at);

  Map<String, Object?> _shiftJson(_FakeShift shift) {
    final standing = _standing(shift);
    return {
      'id': shift.id,
      'day': _iso(shift.day),
      'starts_at': _withOffset(shift.startsAt),
      'ends_at': _withOffset(shift.endsAt),
      'minutes': shift.endsAt.difference(shift.startsAt).inMinutes,
      'branch': _branchName(shift.branchId),
      'state': standing.state,
      'came_at': _withOffsetOr(standing.cameAt),
      'went_at': _withOffsetOr(standing.wentAt),
      'minutes_late': standing.late,
      'minutes_early': standing.early,
      'changed': shift.changed,
      'swapped_with': _names[shift.swappedWith],
      'note': shift.note,
    };
  }

  ResponseBody _myShifts(RequestOptions options, String phone, String gym) {
    final from = DateTime.tryParse('${options.queryParameters['from'] ?? ''}') ?? _todayDate;
    final to = DateTime.tryParse('${options.queryParameters['to'] ?? ''}');
    if (from.isBefore(_inDays(-62))) {
      return _refuse('from', 'The from field must be a date after or equal to ${_iso(_inDays(-62))}.');
    }
    // Shifts are made four weeks ahead.
    final last = to == null || to.isAfter(_inDays(27)) ? _inDays(27) : to;
    return _json(200, {
      'data': [
        if (gym == 'demo-gym')
          for (final shift in _shiftsOf(_staffId(phone), from, last)) _shiftJson(shift),
      ],
    });
  }

  ResponseBody _myHours(RequestOptions options, String phone, String gym) {
    final month = _monthIn(options);
    return _json(200, {
      'month': _iso(month).substring(0, 7),
      'data': _hoursOf(_staffId(phone), month, {if (gym == 'demo-gym') ...const [1, 2]}),
    });
  }

  DateTime _monthIn(RequestOptions options) {
    final asked = DateTime.tryParse('${options.queryParameters['month'] ?? ''}-01') ?? _todayDate;
    return DateTime(asked.year, asked.month);
  }

  Map<String, Object?> _hoursOf(int staffId, DateTime first, Set<Object?> branchIds) {
    final last = DateTime(first.year, first.month + 1, 0);
    // The fake remembers two months.
    final from = first.isBefore(_inDays(-62)) ? _inDays(-62) : first;
    final shifts = [
      for (final shift in _shiftsOf(staffId, from, last))
        if (!shift.endsAt.isAfter(_now()) && branchIds.contains(shift.branchId)) shift,
    ];
    final standings = [for (final shift in shifts) _standing(shift)];
    final times = [
      for (final clockIn in _counted)
        if (clockIn.staffId == staffId && clockIn.outAt != null && branchIds.contains(clockIn.branchId))
          if (!clockIn.inAt.isBefore(first) && clockIn.inAt.isBefore(_dayAfter(last))) clockIn,
    ];
    int sum(Iterable<int> minutes) => minutes.fold(0, (total, each) => total + each);
    return {
      'shifts': shifts.length,
      'planned_minutes': sum(shifts.map(_minutesOf)),
      'worked_minutes': sum(times.map((time) => time.minutes)),
      'extra_minutes': sum(times.where((time) => _shiftFor(time) == null).map((time) => time.minutes)),
      'times_late': standings.where((standing) => standing.late > 0).length,
      'late_minutes': sum(standings.map((standing) => standing.late)),
      'times_left_early': standings.where((standing) => standing.early > 0).length,
      'early_minutes': sum(standings.map((standing) => standing.early)),
      'missed': standings.where((standing) => standing.state == 'missed').length,
      'to_check': times.where((time) => time.toCheck).length,
    };
  }

  _FakeShift? _shiftFor(_FakeClockIn clockIn) {
    final day = DateTime(clockIn.inAt.year, clockIn.inAt.month, clockIn.inAt.day);
    return _shiftsOf(clockIn.staffId, day.subtract(const Duration(days: 1)), day.add(const Duration(days: 1)))
        .where((shift) => _isFor(clockIn, shift))
        .firstOrNull;
  }

  _FakeClockIn? _openOf(int staffId) =>
      _counted.where((clockIn) => clockIn.staffId == staffId && clockIn.outAt == null).firstOrNull;

  Map<String, Object?> _clockInJson(_FakeClockIn clockIn) => {
    'id': _clockIns.indexOf(clockIn) + 1,
    'branch': _branchName(clockIn.branchId),
    'clocked_in_at': _withOffset(clockIn.inAt),
    'clocked_out_at': _withOffsetOr(clockIn.outAt),
    'minutes': clockIn.outAt == null ? null : clockIn.minutes,
  };

  ResponseBody _clockStatus(String phone, String gym) {
    final isDemo = gym == 'demo-gym';
    final open = isDemo ? _openOf(_staffId(phone)) : null;
    final shift = [
      if (isDemo)
        for (final shift in _shiftsOf(_staffId(phone), _todayDate, _inDays(1)))
          if (shift.endsAt.isAfter(_now()) && !shift.startsAt.isAfter(_now().add(const Duration(hours: 2)))) shift,
    ].firstOrNull;
    return _json(200, {
      'data': {
        'clocked_in': open == null ? null : _clockInJson(open),
        'branches': [
          // A gym that no longer has shifts shows no code.
          if (isDemo && _features['shifts'] == 'included')
            for (final branch in _branches(phone, gym))
              if (clockInScreens.contains(branch['id'])) {'id': branch['id'], 'name': branch['name']},
        ],
        'shift': shift == null
            ? null
            : {
                'id': shift.id,
                'branch': _branchName(shift.branchId),
                'starts_at': _withOffset(shift.startsAt),
                'ends_at': _withOffset(shift.endsAt),
              },
      },
    });
  }

  /// The API's refusal of the code: five wrong ones in a row and they wait
  /// ten minutes, and no screen shows one everywhere.
  ResponseBody? _codeRefusal(int staffId, int branchId, Object? code) {
    if (code is! String || !RegExp(r'^\d{4}$').hasMatch(code)) return _refuse('code', 'The code field must be 4 digits.');
    final branch = _branchName(branchId)['name'];
    final since = _wrongCodes[staffId]?.since;
    final waited = since == null ? 0 : _now().difference(since).inMinutes;
    if (waited >= 10) _wrongCodes.remove(staffId);
    final wrong = _wrongCodes[staffId];
    if (wrong != null && wrong.count >= 5) {
      final left = 10 - waited;
      return _refuse('code', 'Too many wrong codes. Try again in $left ${left == 1 ? 'minute' : 'minutes'}.');
    }
    if (!clockInScreens.contains(branchId)) {
      return _refuse('code', 'No screen shows the clock-in code at $branch. Ask a manager to record your time.');
    }
    if (code != clockInCode) {
      _wrongCodes[staffId] = (count: (wrong?.count ?? 0) + 1, since: wrong?.since ?? _now());
      return _refuse('code', "That isn't the code on the screen at $branch now. It changes every minute.");
    }
    _wrongCodes.remove(staffId);
    return null;
  }

  ResponseBody _clockIn(RequestOptions options, String phone, String gym) {
    final body = options.data as Map<String, dynamic>;
    final branchId = body['branch_id'];
    if (branchId is! int || !_branches(phone, gym).any((branch) => branch['id'] == branchId)) {
      return _refuse('branch_id', 'The selected branch id is invalid.');
    }
    final staffId = _staffId(phone);
    if (_codeRefusal(staffId, branchId, body['code']) case final refusal?) return refusal;
    if (_openOf(staffId) != null) return _refuse('code', 'You are clocked in already. Clock out first.');
    final clockIn = _FakeClockIn(staffId, branchId, _now());
    _clockIns.add(clockIn);
    return _json(201, {'data': _clockInJson(clockIn)});
  }

  ResponseBody _clockOut(RequestOptions options, String phone) {
    final staffId = _staffId(phone);
    final open = _openOf(staffId);
    if (open == null) return _refuse('code', "You aren't clocked in.");
    if (_codeRefusal(staffId, open.branchId, (options.data as Map)['code']) case final refusal?) return refusal;
    open.outAt = _now();
    return _json(200, {'data': _clockInJson(open)});
  }

  /// Who is in; who is late too, for those who see the rota.
  ResponseBody _staffInNow(String phone, String gym) {
    final branchIds = {for (final branch in _branches(phone, gym)) branch['id']};
    final open = _counted.where((clockIn) => clockIn.outAt == null && branchIds.contains(clockIn.branchId)).toList()
      ..sort((a, b) => a.inAt.compareTo(b.inAt));
    return _json(200, {
      'data': [
        for (final clockIn in open)
          {
            'staff': _person(clockIn.staffId),
            'branch': _branchName(clockIn.branchId),
            'clocked_in_at': _withOffset(clockIn.inAt),
          },
      ],
      'late': phone == staffPhone || phone == accountantPhone
          ? [
              for (final staffId in const [2, 4, 5, 6])
                for (final shift in _shiftsOf(staffId, _todayDate, _todayDate))
                  if (branchIds.contains(shift.branchId) && _standing(shift).state == 'late')
                    {
                      'shift_id': shift.id,
                      'staff': _person(staffId),
                      'branch': _branchName(shift.branchId),
                      'starts_at': _withOffset(shift.startsAt),
                      'ends_at': _withOffset(shift.endsAt),
                    },
            ]
          : null,
    });
  }

  // Time off, days of leave and swapping shifts (ADR 0085)

  static const _names = {
    1: 'Demo Owner',
    2: 'Demo Receptionist',
    3: 'Demo Accountant',
    4: 'Dawit Tesfaye',
    5: 'Sara Alemu',
    6: 'Liya Mekonnen',
  };

  static String _roleOf(int staffId) => switch (staffId) {
    1 => 'owner',
    3 => 'accountant',
    4 || 5 => 'trainer',
    _ => 'receptionist',
  };

  static Map<String, Object?> _person(int id) => {'id': id, 'name': _names[id], 'role': _roleOf(id)};
  static Map<String, Object?> _colleague(int id) => {'id': id, 'name': _names[id]};

  /// What everyone at the gym has a year. The leave year starts on 1 January.
  static const annualDays = 16;

  /// Sara's own number, and two extra days for Dawit this year.
  final _ownDays = <int, int>{5: 20};
  late final _extraDays = <(int, int), int>{(4, _todayDate.year): 2};

  /// Days taken by staff id, leave year and kind. The accountant took one
  /// more than they have, and Dawit has one left.
  late final _leaveTaken = <(int, int), Map<String, int>>{
    (2, _todayDate.year): {'annual': 5, 'sick': 1},
    (3, _todayDate.year): {'annual': 17},
    (4, _todayDate.year): {'annual': 17, 'unpaid': 2},
    (5, _todayDate.year): {'annual': 4},
    (6, _todayDate.year): {'annual': 3, 'sick': 2},
  };

  DateTime _dayIn(RequestOptions options) =>
      DateTime.tryParse('${options.queryParameters['day'] ?? (options.data is Map ? (options.data as Map)['day'] : null) ?? ''}') ??
      _todayDate;

  static Map<String, Object?> _leaveYear(DateTime day) => {
    'starts_on': '${day.year}-01-01',
    'ends_on': '${day.year}-12-31',
  };

  Map<String, int?> _leaveOf(int staffId, int year) {
    final taken = _leaveTaken[(staffId, year)] ?? const {};
    final extra = _extraDays[(staffId, year)] ?? 0;
    final allowed = (_ownDays[staffId] ?? annualDays) + extra;
    return {
      'allowed': allowed,
      'days_a_year': _ownDays[staffId],
      'extra_days': extra,
      'annual': taken['annual'] ?? 0,
      'left': allowed - (taken['annual'] ?? 0),
      for (final kind in const ['sick', 'unpaid', 'other']) kind: taken[kind] ?? 0,
    };
  }

  ResponseBody _everyonesLeave(RequestOptions options, String phone) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final day = _dayIn(options);
    final people = _names.keys.toList()..sort((a, b) => _names[a]!.compareTo(_names[b]!));
    return _json(200, {
      ..._leaveYear(day),
      'data': [
        for (final id in people) {'staff': _person(id), ..._leaveOf(id, day.year)},
      ],
    });
  }

  ResponseBody _setLeave(RequestOptions options, String phone, int staffId) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    if (!_names.containsKey(staffId)) return _json(404, {'message': 'Not found.'});
    final body = options.data as Map<String, dynamic>;
    final own = body['days_a_year'] as int?;
    final extra = body['extra_days'] as int;
    if (own != null && own > 60) return _refuse('days_a_year', 'The days a year field must be between 0 and 60.');
    if (extra > 60) return _refuse('extra_days', 'The extra days field must be between 0 and 60.');
    final day = _dayIn(options);
    own == null ? _ownDays.remove(staffId) : _ownDays[staffId] = own;
    _extraDays[(staffId, day.year)] = extra;
    return _json(200, {..._leaveYear(day), 'data': _leaveOf(staffId, day.year)});
  }

  /// Dawit's waits for the owner; the others are answered.
  late final _leaveRequests = <_FakeLeaveRequest>[
    _FakeLeaveRequest(id: 1, staffId: 2, kind: 'annual', startsOn: _inDays(-20), endsOn: _inDays(-19), reason: 'Travelling')
      ..status = 'approved'
      ..answeredBy = 1,
    _FakeLeaveRequest(id: 2, staffId: 2, kind: 'other', startsOn: _inDays(-9), endsOn: _inDays(-9))
      ..status = 'refused'
      ..answeredBy = 1
      ..answerNote = 'Liya is away that day too.',
    _FakeLeaveRequest(id: 3, staffId: 6, kind: 'annual', startsOn: _inDays(3), endsOn: _inDays(4))
      ..status = 'approved'
      ..answeredBy = 1,
    _FakeLeaveRequest(id: 4, staffId: 4, kind: 'annual', startsOn: _inDays(2), endsOn: _inDays(3), reason: "My sister's wedding"),
  ];

  /// The days one of the staff would work and the minutes on them. Without a
  /// week set, that is every day but Sunday.
  Map<DateTime, int> _workedDays(int staffId, DateTime from, DateTime to) {
    final hasWeek = _weekOf(staffId).isNotEmpty;
    final days = <DateTime, int>{};
    if (!hasWeek) {
      for (var day = from; !day.isAfter(to); day = DateTime(day.year, day.month, day.day + 1)) {
        if (day.weekday != DateTime.sunday) days[day] = 0;
      }
    }
    for (final shift in _shiftsOf(staffId, from, to)) {
      days.update(shift.day, (minutes) => minutes + _minutesOf(shift), ifAbsent: () => _minutesOf(shift));
    }
    return days;
  }

  /// Adds [each] to the days of leave taken for every one of [days].
  void _countLeave(int staffId, String kind, Iterable<DateTime> days, int each) {
    for (final day in days) {
      _leaveTaken
          .putIfAbsent((staffId, day.year), () => {})
          .update(kind, (taken) => taken + each < 0 ? 0 : taken + each, ifAbsent: () => each < 0 ? 0 : each);
    }
  }

  static int _minutesOf(_FakeShift shift) => shift.endsAt.difference(shift.startsAt).inMinutes;

  static const _answered = 'This was answered or taken back already.';

  Map<String, Object?> _leaveRequestJson(_FakeLeaveRequest request, String phone) => {
    'id': request.id,
    'staff': _colleague(request.staffId),
    'kind': request.kind,
    'starts_on': _iso(request.startsOn),
    'ends_on': _iso(request.endsOn),
    'reason': request.reason,
    'status': request.status,
    'answered_by': _names[request.answeredBy],
    'answered_at': request.answeredBy == null ? null : _withOffset(_now()),
    'answer_note': request.answerNote,
    'can_answer': request.status == 'waiting' && phone == staffPhone && request.staffId != 1,
    'can_withdraw': request.status == 'waiting' && request.staffId == _staffId(phone),
  };

  Map<String, Object?> _leaveRequestInFull(_FakeLeaveRequest request, String phone) {
    final staffId = request.staffId;
    final days = _workedDays(staffId, request.startsOn, request.endsOn);
    bool isDuring(DateTime at) => !at.isBefore(request.startsOn) && at.isBefore(request.endsOn.add(const Duration(days: 1)));
    bool isAway(_FakeTimeOff off) => !off.startsOn.isAfter(request.endsOn) && !off.endsOn.isBefore(request.startsOn);
    return {
      ..._leaveRequestJson(request, phone),
      'days': days.length,
      'minutes': days.values.fold<int>(0, (total, minutes) => total + minutes),
      'left_after': [
        if (request.kind == 'annual')
          for (final year in {for (final day in days.keys) day.year})
            {
              'ends_on': '$year-12-31',
              'left': _leaveOf(staffId, year)['left']! - days.keys.where((day) => day.year == year).length,
            },
      ],
      'sessions': _sessions
          .where((session) => session.holds && session.training.trainer.id == staffId && isDuring(session.startsAt))
          .length,
      'classes': _classes
          .where((each) => each.cancelReason == null && each.trainer?.id == staffId && isDuring(each.startsAt))
          .length,
      'others_off': phone == staffPhone
          ? ({
              for (final off in _timeOff)
                if (off.trainerId != staffId && isAway(off)) _names[off.trainerId],
            }.toList()..sort((a, b) => a!.compareTo(b!)))
          : null,
    };
  }

  /// Their own and, for the owner, everyone's: the ones waiting first, then
  /// the newest.
  ResponseBody _leaveRequestList(RequestOptions options, String phone, String gym) {
    final status = options.queryParameters['status'];
    final shown = [
      for (final request in _leaveRequests.reversed)
        if (gym == 'demo-gym' && (phone == staffPhone || request.staffId == _staffId(phone)))
          if (status == null || request.status == status) request,
    ];
    return _pagesOf50(options, [
      for (final waits in const [true, false])
        for (final request in shown)
          if ((request.status == 'waiting') == waits) _leaveRequestJson(request, phone),
    ]);
  }

  /// A page of [all] as the API pages requests and swaps: with no links.
  ResponseBody _pagesOf50(RequestOptions options, List<Map<String, Object?>> all) {
    final page = int.tryParse('${options.queryParameters['page'] ?? ''}') ?? 1;
    return _json(200, {
      'data': all.skip((page - 1) * 50).take(50).toList(),
      'meta': {'current_page': page, 'last_page': all.isEmpty ? 1 : (all.length / 50).ceil(), 'total': all.length},
    });
  }

  ResponseBody _askForLeave(RequestOptions options, String phone) {
    if (phone == staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data as Map<String, dynamic>;
    final startsOn = DateTime.parse('${body['starts_on']}');
    final endsOn = DateTime.parse('${body['ends_on']}');
    final staffId = _staffId(phone);
    if (!const {'annual', 'sick', 'unpaid', 'other'}.contains(body['kind'])) return _refuse('kind', 'The selected kind is invalid.');
    if (endsOn.isBefore(startsOn)) return _refuse('ends_on', "The last day can't be before the first.");
    if (_roleOf(staffId) == 'trainer' && startsOn.isBefore(_todayDate)) {
      return _refuse('starts_on', 'Time off can start today at the earliest.');
    }
    if (startsOn.isBefore(_inDays(-31))) return _refuse('starts_on', 'Time off can be recorded up to 31 days back.');
    final asksAlready = _leaveRequests.any(
      (other) =>
          other.staffId == staffId &&
          other.status == 'waiting' &&
          !other.startsOn.isAfter(endsOn) &&
          !other.endsOn.isBefore(startsOn),
    );
    if (asksAlready) {
      return _refuse('starts_on', 'You asked for time off on some of these days already. Take that back first.');
    }
    final request = _FakeLeaveRequest(
      id: _leaveRequests.length + 1,
      staffId: staffId,
      kind: '${body['kind']}',
      startsOn: startsOn,
      endsOn: endsOn,
      reason: body['reason'] as String?,
    );
    _leaveRequests.add(request);
    return _json(201, {'data': _leaveRequestJson(request, phone)});
  }

  ResponseBody _onLeaveRequest(
    String phone,
    String gym,
    int id,
    ResponseBody Function(_FakeLeaveRequest request) respond,
  ) {
    final request = _leaveRequests
        .where((request) => request.id == id && (phone == staffPhone || request.staffId == _staffId(phone)))
        .firstOrNull;
    return request == null || gym != 'demo-gym' ? _json(404, {'message': 'Not found.'}) : respond(request);
  }

  /// Approved, the days become their time off: their shifts go, and a
  /// trainer's sessions are cancelled.
  ResponseBody _answerLeave(RequestOptions options, String phone, _FakeLeaveRequest request, String answer) {
    final isTheirs = request.staffId == _staffId(phone);
    if (answer == 'withdraw' ? !isTheirs : phone != staffPhone) {
      return _json(403, {'message': 'This action is unauthorized.'});
    }
    if (request.status != 'waiting') return _refuse('request', _answered);
    final staffId = request.staffId;
    if (answer == 'approve') {
      if (_roleOf(staffId) == 'trainer' && request.startsOn.isBefore(_todayDate)) {
        return _refuse('starts_on', 'Time off can start today at the earliest.');
      }
      _countLeave(staffId, request.kind, _workedDays(staffId, request.startsOn, request.endsOn).keys, 1);
      _giveTimeOff((
        id: 71 + _timeOffIds++,
        trainerId: staffId,
        startsOn: request.startsOn,
        endsOn: request.endsOn,
        reason: request.reason,
        kind: request.kind,
      ));
      _cancelSessionsOff(staffId);
    }
    request.status = switch (answer) {
      'approve' => 'approved',
      'refuse' => 'refused',
      _ => 'withdrawn',
    };
    if (!isTheirs) request.answeredBy = _staffId(phone);
    if (answer == 'refuse') request.answerNote = (options.data as Map?)?['note'] as String?;
    return _json(200, {'data': _leaveRequestJson(request, phone)});
  }

  /// The exchange of the shifts in five days is approved. One the
  /// receptionist and Liya agreed on waits for the owner; Liya asks for
  /// another exchange, and offers an evening to everyone.
  late final _swaps = () {
    final used = <int>{};
    _FakeShift? next(int staffId, int takerId, DateTime from) {
      final shift = _shiftsOf(staffId, from, _inDays(27))
          .where((shift) => !used.contains(shift.id) && _refusalToTake(shift, takerId, null) == null)
          .firstOrNull;
      if (shift != null) used.add(shift.id);
      return shift;
    }

    final agreed = next(2, 6, _inDays(10));
    final asked = next(6, 2, _inDays(6));
    final back = asked == null ? null : next(2, 6, DateTime(asked.day.year, asked.day.month, asked.day.day + 1));
    final offered = next(6, 2, _inDays(12));
    return <_FakeSwap>[
      _FakeSwap(
          id: 1,
          staffId: 2,
          colleagueId: 6,
          shift: _shiftIn((weekday: 1, branchId: 1, startsAt: '08:00', endsAt: '16:00'), 2, _inDays(5), 0),
          back: _shiftIn((weekday: 1, branchId: 1, startsAt: '13:00', endsAt: '21:00'), 6, _inDays(5), 0),
        )
        ..status = 'approved'
        ..wasAccepted = true
        ..answeredBy = 1,
      if (agreed != null)
        _FakeSwap(id: 2, staffId: 2, colleagueId: 6, shift: agreed, note: 'My cousin graduates that day.')
          ..status = 'accepted'
          ..wasAccepted = true,
      if (asked != null) _FakeSwap(id: 3, staffId: 6, colleagueId: 2, shift: asked, back: back, note: 'I have an exam that evening.'),
      if (offered != null) _FakeSwap(id: 4, staffId: 6, shift: offered),
    ];
  }();

  bool _overlaps(_FakeShift one, _FakeShift other) =>
      one.id != other.id && one.startsAt.isBefore(other.endsAt) && other.startsAt.isBefore(one.endsAt);

  /// Why someone can't work [shift] on top of their own, but for the one they
  /// would give away.
  String? _refusalToTake(_FakeShift shift, int takerId, _FakeShift? givenAway) {
    if (_isOff(takerId, shift.day)) return '${_names[takerId]} has time off that day.';
    final around = _shiftsOf(takerId, shift.day.subtract(const Duration(days: 1)), shift.day.add(const Duration(days: 1)));
    return around.any((theirs) => theirs.id != givenAway?.id && _overlaps(theirs, shift))
        ? '${_names[takerId]} already works at that time.'
        : null;
  }

  /// The shift as the rota has it now, or null once it started, moved to
  /// someone else or went.
  _FakeShift? _toCome(_FakeShift shift) => _shiftsOf(
    shift.staffId,
    shift.day,
    shift.day,
  ).where((now) => now.id == shift.id && now.startsAt.isAfter(_now())).firstOrNull;

  String _swapStatus(_FakeSwap swap) =>
      swap.isOpen && (_toCome(swap.shift) == null || (swap.back != null && _toCome(swap.back!) == null))
      ? 'lapsed'
      : swap.status;

  static const _swapShiftGone = "One of these shifts has started, moved or gone, so it can't be swapped.";

  /// The API's refusal of the two swapping as the rota is now.
  ResponseBody? _refusalToSwap(_FakeShift shift, int colleagueId, _FakeShift? back) {
    if (_toCome(shift) == null || (back != null && _toCome(back) == null)) return _refuse('shift_id', _swapShiftGone);
    if (colleagueId == shift.staffId || _roleOf(colleagueId) != _roleOf(shift.staffId)) {
      return _refuse('colleague_staff_id', 'Shifts are swapped between colleagues with the same role.');
    }
    final refusal =
        _refusalToTake(shift, colleagueId, back) ?? (back == null ? null : _refusalToTake(back, shift.staffId, shift));
    return refusal == null ? null : _refuse('colleague_staff_id', refusal);
  }

  Iterable<int> _colleaguesOf(int staffId) =>
      _names.keys.where((id) => id != staffId && _roleOf(id) == _roleOf(staffId) && _roleOf(id) != 'trainer');

  Map<String, Object?> _swapShiftJson(_FakeShift shift) => {
    'day': _iso(shift.day),
    'starts_at': _withOffset(shift.startsAt),
    'ends_at': _withOffset(shift.endsAt),
    'branch': _branchName(shift.branchId),
  };

  _FakeShift? _ownShift(String phone, Object? id) => _shiftsOf(
    _staffId(phone),
    _todayDate,
    _inDays(27),
  ).where((shift) => shift.id == id).firstOrNull;

  /// The colleague's shifts to come that [shift] could be exchanged for.
  List<_FakeShift> _exchangesFor(_FakeShift shift, int colleagueId) => [
    for (final back in _shiftsOf(colleagueId, _todayDate, _inDays(27)))
      if (back.startsAt.isAfter(_now()))
        if (_refusalToTake(shift, colleagueId, back) == null && _refusalToTake(back, shift.staffId, shift) == null) back,
  ];

  ResponseBody _swapColleagues(String phone, int shiftId) {
    final shift = _ownShift(phone, shiftId);
    if (shift == null) return _json(404, {'message': 'Not found.'});
    if (phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    return _json(200, {
      'data': [
        for (final id in _colleaguesOf(shift.staffId))
          {
            ..._colleague(id),
            'can_take': _refusalToTake(shift, id, null) == null && _toCome(shift) != null,
            'exchanges': [
              if (_toCome(shift) != null)
                for (final back in _exchangesFor(shift, id)) {'id': back.id, ..._swapShiftJson(back)},
            ],
          },
      ],
    });
  }

  /// Whether the swap is offered to them, and they could take it.
  bool _isOfferedTo(_FakeSwap swap, int staffId) =>
      swap.colleagueId == null &&
      swap.staffId != staffId &&
      _swapStatus(swap) == 'asked' &&
      _roleOf(swap.staffId) == _roleOf(staffId) &&
      _refusalToTake(swap.shift, staffId, null) == null;

  Map<String, Object?> _swapJson(_FakeSwap swap, String phone) {
    final me = _staffId(phone);
    final status = _swapStatus(swap);
    final isOpen = status == 'asked' || status == 'accepted';
    return {
      'id': swap.id,
      'status': status,
      'staff': _colleague(swap.staffId),
      'is_for_everyone': swap.isForEveryone,
      'colleague': swap.colleagueId == null ? null : _colleague(swap.colleagueId!),
      'shift': _swapShiftJson(swap.shift),
      'in_return': swap.back == null ? null : _swapShiftJson(swap.back!),
      'note': swap.note,
      'answered_by': _names[swap.answeredBy],
      'answered_at': swap.answeredBy == null ? null : _withOffset(_now()),
      'answer_note': swap.answerNote,
      'can_accept': status == 'asked' && _mayAccept(swap, me),
      'can_decline': isOpen && swap.colleagueId == me,
      'can_withdraw': isOpen && swap.staffId == me,
      'can_approve': status == 'accepted' && phone == staffPhone,
    };
  }

  /// Someone else at the gym takes a shift offered to everyone; for tests.
  void takeSwapFor(int id, int staffId) => _swaps.firstWhere((swap) => swap.id == id)
    ..colleagueId = staffId
    ..status = 'accepted';

  bool _mayAccept(_FakeSwap swap, int staffId) => swap.colleagueId != null
      ? swap.colleagueId == staffId
      : swap.isForEveryone && swap.staffId != staffId && _roleOf(swap.staffId) == _roleOf(staffId);

  /// Those they asked for, are asked or could take and, for the owner, those
  /// two agreed on; the newest first.
  ResponseBody _swapList(RequestOptions options, String phone, String gym) {
    final me = _staffId(phone);
    return _pagesOf50(options, [
      for (final swap in _swaps.reversed)
        if (gym == 'demo-gym')
          if (swap.staffId == me ||
              swap.colleagueId == me ||
              _isOfferedTo(swap, me) ||
              (phone == staffPhone && swap.wasAccepted))
            _swapJson(swap, phone),
    ]);
  }

  ResponseBody _askToSwap(RequestOptions options, String phone) {
    final body = options.data as Map<String, dynamic>;
    final shift = _ownShift(phone, body['shift_id']);
    if (shift == null) return _json(404, {'message': 'Not found.'});
    if (phone == staffPhone || phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final isForEveryone = body['for_everyone'] == true;
    final colleagueId = body['colleague_staff_id'];
    if (!isForEveryone && !_names.containsKey(colleagueId)) return _json(404, {'message': 'Not found.'});
    final back = body['back_shift_id'] == null
        ? null
        : _shiftsOf(colleagueId as int, _todayDate, _inDays(27))
              .where((shift) => shift.id == body['back_shift_id'])
              .firstOrNull;
    if (body['back_shift_id'] != null && back == null) return _refuse('shift_id', _swapShiftGone);
    if (_toCome(shift) == null) return _refuse('shift_id', _swapShiftGone);
    final isTaken = _swaps.any(
      (swap) =>
          const {'asked', 'accepted'}.contains(_swapStatus(swap)) &&
          {swap.shift.id, swap.back?.id}.any((id) => id != null && (id == shift.id || id == back?.id)),
    );
    if (!isForEveryone) {
      if (_refusalToSwap(shift, colleagueId as int, back) case final refusal?) return refusal;
    }
    if (isTaken) {
      return _refuse(
        'shift_id',
        'One of these shifts is in another swap already. That one is answered or taken back first.',
      );
    }
    if (isForEveryone && !_colleaguesOf(shift.staffId).any((id) => _refusalToTake(shift, id, null) == null)) {
      return _refuse('shift_id', 'No colleague could take this shift: they are off or work then.');
    }
    final swap = _FakeSwap(
      id: _swaps.length + 1,
      staffId: shift.staffId,
      colleagueId: isForEveryone ? null : colleagueId as int,
      shift: shift,
      back: back,
      note: body['note'] as String?,
    );
    _swaps.add(swap);
    return _json(201, {'data': _swapJson(swap, phone)});
  }

  ResponseBody _answerSwap(RequestOptions options, String phone, String gym, int id, String answer) {
    final swap = _swaps.where((swap) => swap.id == id).firstOrNull;
    if (swap == null || gym != 'demo-gym') return _json(404, {'message': 'Not found.'});
    final me = _staffId(phone);
    final isAllowed = switch (answer) {
      'accept' => _mayAccept(swap, me),
      'decline' => swap.colleagueId == me,
      'withdraw' => swap.staffId == me,
      _ => phone == staffPhone,
    };
    if (!isAllowed) return _json(403, {'message': 'This action is unauthorized.'});
    final from = switch (answer) {
      'accept' => const {'asked'},
      'approve' || 'refuse' => const {'accepted'},
      _ => const {'asked', 'accepted'},
    };
    if (!from.contains(swap.status)) return _refuse('request', _answered);
    if (answer == 'accept' || answer == 'approve') {
      final colleagueId = swap.colleagueId ?? me;
      if (_refusalToSwap(swap.shift, colleagueId, swap.back) case final refusal?) return refusal;
      if (answer == 'accept') {
        swap
          ..colleagueId = me
          ..wasAccepted = true;
      } else {
        _shifts.addAll([
          _giveShift(_toCome(swap.shift)!, colleagueId),
          if (swap.back case final back?) _giveShift(_toCome(back)!, swap.staffId),
        ]);
      }
    }
    swap.status = switch (answer) {
      'accept' => 'accepted',
      'decline' => 'declined',
      'withdraw' => 'withdrawn',
      'approve' => 'approved',
      _ => 'refused',
    };
    if (answer == 'approve' || answer == 'refuse') swap.answeredBy = me;
    if (answer == 'refuse') swap.answerNote = (options.data as Map?)?['note'] as String?;
    return _json(200, {'data': _swapJson(swap, phone)});
  }

  // Staff pay and the bank accounts it goes to (ADR 0080 and 0086)

  /// The first day of the month [back] months ago.
  DateTime _payMonth(int back) => DateTime(_todayDate.year, _todayDate.month - back);
  static String _monthName(DateTime month) => '${_months[month.month - 1]} ${month.year}';

  /// The advance the receptionist was given, taken back over two months.
  static const _advances = {2: 200000};

  /// What is left of someone's advances after the months approved so far.
  int _advanceLeft(int staffId) =>
      (_advances[staffId] ?? 0) +
      _pays
          .where((pay) => pay.staffId == staffId && pay.isApproved)
          .expand((pay) => pay.lines)
          .where((line) => line.kind == 'advance')
          .fold(0, (sum, line) => sum + line.minor);

  /// Everyone paid here but the owner and Sara, whose pay isn't set, three
  /// months back to this one.
  late final _pays = () {
    final pays = <_FakePay>[];
    void add(int back, int staffId, int rateMinor, String status, List<_FakePayLine> others, {
      List<_FakeSuggestion> suggestions = const [],
      int toCheck = 0,
      String? method,
      String? reference,
    }) {
      final month = _payMonth(back);
      final days = DateTime(month.year, month.month + 1, 0).day;
      pays.add(
        _FakePay(
          id: pays.length + 1,
          staffId: staffId,
          month: month,
          rateMinor: rateMinor,
          status: status,
          lines: [_payLine('salary', rateMinor, details: {'days': days, 'of_days': days}), ...others],
          suggestions: suggestions,
          toCheck: toCheck,
          paidOn: status == 'paid' ? DateTime(month.year, month.month + 1) : null,
          method: method,
          reference: reference,
        )
          ..approvedAt = status == 'paid' || status == 'approved' ? _at(-1, 16) : null
          ..paidBy = status == 'paid' ? 1 : null,
      );
    }

    final transport = _payLine('allowance', 60000, note: 'Transport', details: {'days': 30, 'of_days': 30, 'untaxed_minor': 60000, 'repeating_amount_id': 1});
    final uniform = _payLine('repeating_deduction', -20000, note: 'Uniform', details: {'repeating_amount_id': 2});
    final byLaw = [
      _payLine('income_tax', -140000, details: {'on_minor': 900000}),
      _payLine('pension', -63000, details: {'on_minor': 900000, 'percent': 7, 'gym_minor': 99000, 'gym_percent': 11}),
    ];
    // Paid, the month before last.
    add(2, 2, 800000, 'paid', [transport, uniform], method: 'telebirr', reference: 'CJ12ABC34D');
    add(2, 3, 900000, 'paid', byLaw, method: 'bank_transfer', reference: 'FT26244QWE');
    add(2, 4, 500000, 'paid', [_payLine('sessions', 120000, details: {'sessions': 6})], method: 'cash');
    add(2, 6, 700000, 'paid', const [], method: 'bank_transfer', reference: 'FT26244RTY');
    // Last month.
    add(1, 2, 800000, 'waiting', [
      transport,
      _payLine('late', -10000, note: 'Agreed on the phone', details: {'times': 3, 'minutes': 45, 'rota_minutes': 12480}),
      uniform,
      _payLine('advance', -100000, details: {'left_minor': 200000}),
    ], suggestions: [
      (kind: 'late', minor: -12000, decided: -10000, details: {'times': 3, 'minutes': 45}),
      (kind: 'advance', minor: -100000, decided: -100000, details: {'left_minor': 200000}),
    ]);
    add(1, 3, 900000, 'paid', byLaw, method: 'bank_transfer', reference: 'FT26274ASD');
    add(1, 4, 500000, 'waiting', [_payLine('sessions', 160000, details: {'sessions': 8})], suggestions: [
      (kind: 'missed', minor: -25000, decided: null, details: {'shifts': 1, 'minutes': 480}),
      (kind: 'late', minor: -5000, decided: 0, details: {'times': 1, 'minutes': 20}),
    ]);
    add(1, 6, 700000, 'approved', [
      _payLine('carried', 20000, details: {'month': _iso(_payMonth(2)), 'sessions': 0, 'missed_minutes': -480}),
    ]);
    // This one.
    add(0, 2, 800000, 'preparing', [transport, uniform], suggestions: [
      (kind: 'advance', minor: -100000, decided: null, details: {'left_minor': 200000}),
    ]);
    add(0, 3, 900000, 'preparing', byLaw);
    add(0, 4, 500000, 'preparing', [_payLine('sessions', 0, details: {'sessions': 0})], toCheck: 1);
    add(0, 6, 700000, 'preparing', [_payLine('deduction', -250000, note: 'Broken mirror')]);
    return pays;
  }();

  static _FakePayLine _payLine(String kind, int minor, {String? note, Map<String, Object?> details = const {}}) =>
      (kind: kind, minor: minor, note: note, details: details);

  _FakePay? _payOf(int staffId, DateTime month) =>
      _pays.where((pay) => pay.staffId == staffId && pay.month == month).firstOrNull;

  /// An accountant sees the pay of those whose branches are all theirs.
  static bool _seesPayOf(String phone, int staffId) =>
      phone == staffPhone || (phone == accountantPhone && !_worksAt(staffId, 2));

  Map<String, Object?> _paySums(Iterable<_FakePay> pays) => {
    'earned': _money(pays.fold(0, (sum, pay) => sum + pay.earned)),
    'taken_off': _money(pays.fold(0, (sum, pay) => sum + pay.takenOff)),
    'net': _money(pays.fold(0, (sum, pay) => sum + pay.net)),
  };

  Map<String, Object?> _payInShort(_FakePay pay) => {
    'staff': {..._person(pay.staffId), 'archived': false},
    'status': pay.status,
    'basis': 'monthly',
    'rate': _money(pay.rateMinor),
    ..._paySums([pay]),
    'to_decide': pay.isApproved ? 0 : pay.suggestions.where((each) => each.decided == null).length,
    'clock_outs_to_check': pay.toCheck,
    'needs_agreement_in_writing': pay.needsAgreement,
    'salary_expenses': null,
  };

  List<Map<String, Object?>> _payLines(_FakePay pay) => [
    for (final line in pay.lines)
      {'kind': line.kind, 'amount': _money(line.minor), 'note': line.note, 'details': line.details},
  ];

  Map<String, Object?> _payInFull(_FakePay pay) => {
    ..._payInShort(pay),
    'lines': _payLines(pay),
    'suggestions': [
      if (!pay.isApproved)
        for (final each in pay.suggestions)
          {
            'kind': each.kind,
            'amount': _money(each.minor),
            'decided': each.decided == null ? null : _money(each.decided!),
            'changed_since_decided': false,
            'details': each.details,
          },
    ],
    'agreed_in_writing': pay.agreed,
    'sent_at': pay.status == 'preparing' ? null : _withOffset(_at(-1, 15)),
    'sent_by': pay.status == 'preparing' ? null : _colleague(3),
    'approved_at': _withOffsetOr(pay.approvedAt),
    'approved_by': pay.approvedAt == null ? null : _colleague(1),
    'paid_on': pay.paidOn == null ? null : _iso(pay.paidOn!),
    'method': pay.method,
    'reference': pay.reference,
    'paid_by': pay.paidBy == null ? null : _colleague(pay.paidBy!),
  };

  ResponseBody _myPay(String phone, String gym) {
    final staffId = _staffId(phone);
    final isDemo = gym == 'demo-gym';
    return _json(200, {
      'advance_left': _money(isDemo ? _advanceLeft(staffId) : 0),
      'data': [
        if (isDemo)
          for (final pay in _pays.reversed)
            if (pay.staffId == staffId && pay.status == 'paid')
              {
                'id': pay.id,
                'month': _iso(pay.month).substring(0, 7),
                'basis': 'monthly',
                'rate': _money(pay.rateMinor),
                ..._paySums([pay]),
                'paid_on': _iso(pay.paidOn!),
                'method': pay.net > 0 ? pay.method : null,
                'reference': pay.reference,
                'lines': _payLines(pay),
              },
      ],
    });
  }

  ResponseBody _monthOfPay(RequestOptions options, String phone, String gym) {
    if (phone != staffPhone && phone != accountantPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final month = _monthIn(options);
    if (month.isAfter(_payMonth(0))) return _refuse('month', "This month hasn't started yet.");
    final people = [
      for (final id in _staffAt(_branchesAsked(options, phone, gym)))
        if (_seesPayOf(phone, id)) id,
    ];
    final status = options.queryParameters['status'];
    final pays = [
      for (final id in people)
        if (_payOf(id, month) case final pay? when status == null || pay.status == status) pay,
    ];
    int sum(String kind, [String? detail]) => pays
        .expand((pay) => pay.lines)
        .where((line) => line.kind == kind)
        .fold(0, (total, line) => total + (detail == null ? -line.minor : (line.details[detail] as int? ?? 0)));
    return _json(200, {
      'month': _iso(month).substring(0, 7),
      'totals': {
        ..._paySums(pays),
        'income_tax': _money(sum('income_tax')),
        'pension': _money(sum('pension')),
        'gym_pension': _money(sum('pension', 'gym_minor')),
      },
      'data': [for (final pay in pays) _payInShort(pay)],
      'not_set': [
        for (final id in people)
          if (_payOf(id, month) == null) _person(id),
      ],
    });
  }

  /// One person's month, after approving it or marking it paid when [change]
  /// says so.
  ResponseBody _onPay(RequestOptions options, String phone, int staffId, String? change) {
    if (!_names.containsKey(staffId)) return _json(404, {'message': 'Not found.'});
    if (!_seesPayOf(phone, staffId) || (change == 'approve' && phone != staffPhone)) {
      return _json(403, {'message': 'This action is unauthorized.'});
    }
    final body = _fields(options);
    final asked = DateTime.tryParse('${body['month'] ?? ''}-01');
    if (change != null && asked == null) return _refuse('month', 'The month field is required.');
    final month = asked == null ? _monthIn(options) : DateTime(asked.year, asked.month);
    if (month.isAfter(_payMonth(0))) return _refuse('month', "This month hasn't started yet.");
    final pay = _payOf(staffId, month);
    if (pay == null) return _json(404, {'message': 'Not found.'});
    final refusal = switch (change) {
      'approve' => _approvePay(body, pay),
      'mark-paid' => _markPaid(body, pay, phone),
      _ => null,
    };
    return refusal ?? _json(200, {'month': _iso(month).substring(0, 7), 'data': _payInFull(pay)});
  }

  ResponseBody? _approvePay(Map<String, Object?> body, _FakePay pay) {
    final net = _minorOf(body['net']);
    if (net == null) return _refuse('net', 'The net field is required.');
    if (pay.isApproved) return _refuse('month', "This pay is approved, so it can't change. An owner can send it back.");
    if (pay.net < 0) {
      return _refuse('net', 'More is taken off than the pay comes to. Leave some of it for next month.');
    }
    if (pay.needsAgreement && body['agreed_in_writing'] != true) {
      return _refuse(
        'agreed_in_writing',
        "The gym takes more than a third of the pay off. That needs the person's agreement in writing.",
      );
    }
    if (net != pay.net) {
      return _refuse('net', 'The pay changed while you looked at it: it is now ${_money(pay.net)['formatted']}. Check it again.');
    }
    pay
      ..status = 'approved'
      ..agreed = pay.needsAgreement
      ..approvedAt = _now();
    return null;
  }

  ResponseBody? _markPaid(Map<String, Object?> body, _FakePay pay, String phone) {
    if (!pay.isApproved) return _refuse('month', "This pay isn't approved yet. An owner approves it first.");
    var paidOn = _todayDate;
    if (pay.net > 0) {
      final asked = DateTime.tryParse('${body['paid_on'] ?? ''}');
      if (asked == null) return _refuse('paid_on', 'The paid on field is required.');
      if (asked.isAfter(_todayDate)) return _refuse('paid_on', "The day it was paid can't be after today.");
      if (!const ['cash', 'telebirr', 'cbe_birr', 'bank_transfer'].contains(body['method'])) {
        return _refuse('method', 'Choose cash, Telebirr, CBE Birr or a bank transfer.');
      }
      paidOn = asked;
    }
    if (pay.status == 'paid') return _refuse('month', 'This pay is already marked paid.');
    pay
      ..status = 'paid'
      ..paidBy = _staffId(phone)
      ..paidOn = paidOn
      ..method = body['method'] as String? ?? 'cash'
      ..reference = body['reference'] as String?;
    // The desk lists the gym's cash expenses only.
    if (pay.net > 0 && pay.method == 'cash') {
      _expenses.add(
        _FakeExpense(
          id: 501 + _expenses.length,
          categoryId: 2,
          amountMinor: pay.net,
          paidOn: paidOn,
          phone: phone,
          branchId: null,
          fromDrawer: false,
          payMonth: pay.month,
        ),
      );
    }
    return null;
  }

  static const _banks = {
    'cbe': 'Commercial Bank of Ethiopia', 'abay': 'Abay Bank', 'abyssinia': 'Bank of Abyssinia', //
    'addis': 'Addis International Bank', 'ahadu': 'Ahadu Bank', 'amhara': 'Amhara Bank', 'awash': 'Awash Bank',
    'berhan': 'Berhan Bank', 'bunna': 'Bunna Bank', 'coop': 'Cooperative Bank of Oromia', 'dashen': 'Dashen Bank',
    'enat': 'Enat Bank', 'gadaa': 'Gadaa Bank', 'global': 'Global Bank Ethiopia', 'goh': 'Goh Betoch Bank',
    'hibret': 'Hibret Bank', 'hijra': 'Hijra Bank', 'lion': 'Lion International Bank', 'nib': 'Nib International Bank',
    'oromia': 'Oromia Bank', 'rammis': 'Rammis Bank', 'shabelle': 'Shabelle Bank', 'sidama': 'Sidama Bank',
    'siinqee': 'Siinqee Bank', 'tsehay': 'Tsehay Bank', 'wegagen': 'Wegagen Bank', 'zamzam': 'ZamZam Bank',
    'zemen': 'Zemen Bank', 'other': 'Another bank',
  };

  static final _bankList = [
    for (final MapEntry(key: value, value: name) in _banks.entries) {'value': value, 'name': name},
  ];

  late final _payAccounts = <_FakePayAccount>[
    _FakePayAccount(id: 1, staffId: 2, status: 'in_use', bank: 'cbe', holder: 'Demo Receptionist', number: '1000123456789', at: _at(-40, 10)),
    _FakePayAccount(id: 2, staffId: 6, status: 'in_use', bank: 'awash', holder: 'Liya Mekonnen', number: '01320567890100', at: _at(-40, 11)),
    _FakePayAccount(id: 3, staffId: 4, status: 'refused', bank: 'abyssinia', holder: 'Tesfaye Alemu', number: '88123456', at: _at(-3, 9), reason: "The name isn't theirs"),
    _FakePayAccount(id: 4, staffId: 6, status: 'waiting', bank: 'dashen', holder: 'Liya Mekonnen', number: '5012345678011', at: _at(-1, 18)),
  ];
  var _payAccountIds = 4;

  _FakePayAccount? _accountOf(int staffId, String status) =>
      _payAccounts.where((account) => account.staffId == staffId && account.status == status).firstOrNull;

  Map<String, Object?>? _accountJson(_FakePayAccount? account) => account == null
      ? null
      : {
          'id': account.id,
          'status': account.status,
          'bank': account.bank,
          'bank_name': account.otherBank ?? _banks[account.bank],
          'holder_name': account.holder,
          'number': account.number,
          'entered_by': _names[account.staffId],
          'entered_at': account.at.toUtc().toIso8601String(),
          'refuse_reason': account.reason,
        };

  Map<String, Object?> _accountsJson(String phone, String gym) => {
    for (final status in const ['in_use', 'waiting', 'refused'])
      status: gym == 'demo-gym' ? _accountJson(_accountOf(_staffId(phone), status)) : null,
  };

  /// Enters their own: an owner's is in use at once, anyone else's waits.
  ResponseBody _enterAccount(RequestOptions options, String phone, String gym) {
    final body = _fields(options);
    final (bank, holder) = (body['bank'], '${body['holder_name'] ?? ''}'.trim());
    final number = '${body['number'] ?? ''}'.replaceAll(RegExp(r'[\s-]+'), '');
    final otherBank = bank == 'other' ? '${body['other_bank'] ?? ''}'.trim() : null;
    if (!_banks.containsKey(bank)) return _refuse('bank', 'The selected bank is invalid.');
    if (body['number'] != body['number_confirmation']) {
      return _refuse('number', 'The number field confirmation does not match.');
    }
    if (otherBank == '') return _refuse('other_bank', "Type the bank's name.");
    if (holder.isEmpty) return _refuse('holder_name', 'Type the name on the account.');
    if (!RegExp(r'^\d{6,24}$').hasMatch(number)) {
      return _refuse('number', 'An account number has 6 to 24 digits and nothing else.');
    }
    if (_features['staff_pay'] != 'included') {
      return _refuse('month', "The gym's platform plan no longer includes staff pay. Months from before can still be approved and paid.");
    }
    final staffId = _staffId(phone);
    final inUse = _accountOf(staffId, 'in_use');
    if (inUse != null && inUse.bank == bank && inUse.number == number && inUse.holder == holder) {
      return _refuse('number', 'Their pay goes to this account already.');
    }
    final isOwner = phone == staffPhone;
    _payAccounts
      ..removeWhere((account) => account.staffId == staffId && (isOwner || account.status != 'in_use'))
      ..add(
        _FakePayAccount(
          id: ++_payAccountIds,
          staffId: staffId,
          status: isOwner ? 'in_use' : 'waiting',
          bank: '$bank',
          otherBank: otherBank,
          holder: holder,
          number: number,
          at: _now(),
        ),
      );
    return _json(200, {'data': _accountsJson(phone, gym)});
  }

  ResponseBody _removeAccount(String phone, String gym) {
    final staffId = _staffId(phone);
    final account = gym == 'demo-gym' ? _accountOf(staffId, 'in_use') ?? _accountOf(staffId, 'waiting') : null;
    if (account == null) return _json(404, {'message': 'Not found.'});
    _payAccounts.remove(account);
    return _empty();
  }

  ResponseBody _accountsToConfirm(String phone) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    return _json(200, {
      'data': [
        for (final account in _payAccounts)
          if (account.status == 'waiting')
            {
              ..._accountJson(account)!,
              'staff': _person(account.staffId),
              'in_use': _accountJson(_accountOf(account.staffId, 'in_use')),
            },
      ],
    });
  }

  ResponseBody _answerAccount(RequestOptions options, String phone, int id, {required bool confirms}) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final account = _payAccounts.where((account) => account.id == id).firstOrNull;
    if (account == null) return _json(404, {'message': 'Not found.'});
    final reason = '${_fields(options)['reason'] ?? ''}'.trim();
    if (!confirms && reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (account.status != 'waiting') {
      return _refuse('account', 'This account no longer waits: it was changed or answered since. Look again.');
    }
    if (confirms) _payAccounts.removeWhere((other) => other.staffId == account.staffId && other.status == 'in_use');
    account
      ..status = confirms ? 'in_use' : 'refused'
      ..reason = confirms ? null : reason;
    return _json(200, {'data': _accountJson(account)});
  }

  // The rota, hours worked and correcting times (ADR 0079)

  bool _seesRota(String phone) => phone == staffPhone || phone == accountantPhone;

  /// The branches asked about: one of theirs, or all.
  Set<Object?> _branchesAsked(RequestOptions options, String phone, String gym) {
    final asked = int.tryParse('${options.queryParameters['branch_id'] ?? ''}');
    final theirs = {for (final branch in _branches(phone, gym)) branch['id']};
    return asked == null ? theirs : theirs.intersection({asked});
  }

  /// Staff by name; everyone works at Main Branch, only the owner and Sara
  /// at the other.
  List<int> _staffAt(Set<Object?> branchIds) => [
    for (final id in _names.keys)
      if (branchIds.contains(1) || (branchIds.contains(2) && _worksAt(id, 2))) id,
  ]..sort((a, b) => _names[a]!.compareTo(_names[b]!));

  static bool _worksAt(int staffId, Object? branchId) =>
      branchId == 1 || (branchId == 2 && (staffId == 1 || staffId == 5));

  ResponseBody _rota(RequestOptions options, String phone, String gym) {
    if (!_seesRota(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final day = DateTime.tryParse('${options.queryParameters['day'] ?? ''}') ?? _todayDate;
    final monday = DateTime(day.year, day.month, day.day + 1 - day.weekday);
    final sunday = DateTime(monday.year, monday.month, monday.day + 6);
    final branchIds = _branchesAsked(options, phone, gym);
    final shifts = _onRota(monday, sunday).where((shift) => branchIds.contains(shift.branchId)).toList();
    return _json(200, {
      'starts_on': _iso(monday),
      'ends_on': _iso(sunday),
      'last_day': _iso(_inDays(27)),
      'data': [
        for (final id in _staffAt(branchIds))
          {
            'staff': _person(id),
            'minutes': shifts
                .where((shift) => shift.staffId == id && !shift.isOff)
                .fold<int>(0, (total, shift) => total + _minutesOf(shift)),
            'shifts': [for (final shift in shifts) if (shift.staffId == id) _shiftJson(shift)],
            'time_off': [
              for (final off in _timeOff)
                if (off.trainerId == id && !off.startsOn.isAfter(sunday) && !off.endsOn.isBefore(monday))
                  _staffTimeOffJson(off, isManaged: phone == staffPhone),
            ],
          },
      ],
    });
  }

  Map<String, Object?> _staffTimeOffJson(_FakeTimeOff off, {bool isManaged = true}) => {
    'id': off.id,
    'starts_on': _iso(off.startsOn),
    'ends_on': _iso(off.endsOn),
    'reason': isManaged ? off.reason : null,
    'kind': isManaged ? off.kind ?? 'annual' : null,
  };

  static const _trainersKeepTheirs = "A trainer's shifts follow their Trainer hours and time off. Change them there.";

  /// Their week, a day of it, or time off, which only the owner sets.
  ResponseBody _onStaffRota(RequestOptions options, String phone, int staffId, String part) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    if (!_names.containsKey(staffId)) return _json(404, {'message': 'Not found.'});
    if (part == 'week' && options.method == 'GET') return _json(200, {'data': _weekJson(staffId)});
    if (_roleOf(staffId) == 'trainer') return _refuse('staff_id', _trainersKeepTheirs);
    final body = options.data as Map<String, dynamic>;
    return switch (part) {
      'week' => _setUsualWeek(staffId, _windowsIn(body['hours'])),
      'shifts' => _setDay(staffId, DateTime.parse('${body['day']}'), body),
      _ => _addStaffTimeOff(staffId, body),
    };
  }

  List<Map<String, Object?>> _weekJson(int staffId) => [
    for (final window in _weekOf(staffId))
      {
        'weekday': window.weekday,
        'branch_id': window.branchId,
        'starts_at': window.startsAt,
        'ends_at': window.endsAt,
      },
  ];

  static List<_FakeWindow> _windowsIn(Object? hours, [int? weekday]) => [
    for (final window in (hours as List<dynamic>).cast<Map<String, dynamic>>())
      (
        weekday: weekday ?? window['weekday'] as int,
        branchId: window['branch_id'] as int,
        startsAt: '${window['starts_at']}',
        endsAt: '${window['ends_at']}',
      ),
  ];

  /// The API's refusal of hours alike for a week and a day.
  ResponseBody? _refusalOfHours(String field, int staffId, List<_FakeShift> shifts) {
    for (final (index, shift) in shifts.indexed) {
      if (_minutesOf(shift) == const Duration(days: 1).inMinutes) {
        return _refuse(field, "A shift can't end at the time it starts.");
      }
      if (!_worksAt(staffId, shift.branchId)) return _refuse(field, 'Choose a branch this person works at.');
      if (shifts.skip(index + 1).any((other) => _meet(shift, other))) return _refuse(field, 'Two of these hours overlap.');
    }
    return null;
  }

  static bool _meet(_FakeShift one, _FakeShift other) =>
      one.startsAt.isBefore(other.endsAt) && other.startsAt.isBefore(one.endsAt);

  ResponseBody _setUsualWeek(int staffId, List<_FakeWindow> week) {
    // Laid out on a week, so that nights meet the next morning.
    final monday = DateTime(2026, 1, 5);
    final asShifts = [
      for (final window in week) _shiftIn(window, staffId, DateTime(2026, 1, monday.day - 1 + window.weekday), 0),
    ];
    if (_refusalOfHours('hours', staffId, asShifts) case final refusal?) return refusal;
    _shifts.length;
    _usualWeeks[staffId] = week
      ..sort((a, b) => a.weekday != b.weekday ? a.weekday - b.weekday : a.startsAt.compareTo(b.startsAt));
    _makeShifts(staffId);
    return _json(200, {'data': _weekJson(staffId)});
  }

  /// Replaces what they work on [day] and hasn't started yet.
  ResponseBody _setDay(int staffId, DateTime day, Map<String, dynamic> body) {
    if (day.isBefore(_todayDate)) return _refuse('day', 'A shift can start now at the earliest.');
    if (day.isAfter(_inDays(27))) {
      return _refuse('day', 'Days can be changed up to 4 weeks ahead. Use time off for days further on.');
    }
    if (_isOff(staffId, day)) return _refuse('day', 'This person has time off that day. Remove it first.');
    final wanted = [
      for (final window in _windowsIn(body['shifts'], day.weekday)) _shiftIn(window, staffId, day, 0),
    ];
    if (_refusalOfHours('shifts', staffId, wanted) case final refusal?) return refusal;
    final toCome = _shiftsOf(staffId, day, day).where((shift) => shift.startsAt.isAfter(_now())).toList();
    final others = _shiftsOf(
      staffId,
      day.subtract(const Duration(days: 1)),
      _dayAfter(day),
    ).where((shift) => !toCome.contains(shift));
    for (final shift in wanted) {
      if (shift.startsAt.isBefore(_now())) return _refuse('shifts', 'A shift can start now at the earliest.');
      if (others.any((other) => _meet(shift, other))) {
        return _refuse('shifts', 'This person already has a shift at that time.');
      }
    }
    bool isSame(_FakeShift one, _FakeShift other) =>
        one.branchId == other.branchId && one.startsAt == other.startsAt && one.endsAt == other.endsAt;
    final note = body['note'] as String?;
    for (final shift in toCome.where((shift) => !wanted.any((other) => isSame(shift, other)))) {
      shift
        ..isOff = true
        ..changed = true
        ..note = note
        ..swappedWith = null;
    }
    for (final shift in wanted.where((shift) => !toCome.any((other) => isSame(shift, other)))) {
      _shifts.add(
        _FakeShift(
            id: _changedShiftIds++,
            staffId: staffId,
            branchId: shift.branchId,
            day: day,
            startsAt: shift.startsAt,
            endsAt: shift.endsAt,
          )
          ..changed = true
          ..note = note,
      );
    }
    return _json(200, {
      'data': [for (final shift in _shiftsOf(staffId, day, day)) _shiftJson(shift)],
    });
  }

  /// Taking one shift off the rota, or undoing a change to it.
  ResponseBody _onShift(RequestOptions options, String phone, int id, String action) {
    final shift = _shifts.where((shift) => shift.id == id).firstOrNull;
    if (shift == null) return _json(404, {'message': 'Not found.'});
    final hasStarted = !shift.startsAt.isAfter(_now());
    if (phone != staffPhone || (!hasStarted && _features['shifts'] != 'included')) {
      return _json(403, {'message': 'This action is unauthorized.'});
    }
    if (action == 'take-off') {
      if (shift.isOff) return _refuse('shift', 'This shift is already off the rota.');
      if (!hasStarted && _roleOf(shift.staffId) == 'trainer') return _refuse('staff_id', _trainersKeepTheirs);
      shift
        ..isOff = true
        ..changed = true
        ..swappedWith = null
        ..note = (options.data as Map?)?['note'] as String?;
      return _json(200, {'data': _shiftJson(shift)});
    }
    if (!shift.changed) return _refuse('shift', 'This day follows the week already.');
    if (!hasStarted) {
      _shifts.removeWhere(
        (other) =>
            other.staffId == shift.staffId && other.day == shift.day && other.changed && other.startsAt.isAfter(_now()),
      );
      _makeShifts(shift.staffId);
      return _empty();
    }
    if (!shift.isOff) return _refuse('shift', "This shift has started, so it can't change.");
    if (_shiftsOf(shift.staffId, shift.day, _dayAfter(shift.day)).any((other) => _meet(shift, other))) {
      return _refuse('shift', 'This person already has a shift at that time.');
    }
    shift.putBack();
    return _empty();
  }

  ResponseBody _addStaffTimeOff(int staffId, Map<String, dynamic> body) {
    final startsOn = DateTime.parse('${body['starts_on']}');
    final endsOn = DateTime.parse('${body['ends_on']}');
    final kind = '${body['kind'] ?? 'annual'}';
    if (endsOn.isBefore(startsOn)) return _refuse('ends_on', "The last day can't be before the first.");
    if (startsOn.isBefore(_inDays(-31))) return _refuse('starts_on', 'Time off can be recorded up to 31 days back.');
    _countLeave(staffId, kind, _workedDays(staffId, startsOn, endsOn).keys, 1);
    final off = (
      id: 71 + _timeOffIds++,
      trainerId: staffId,
      startsOn: startsOn,
      endsOn: endsOn,
      reason: body['reason'] as String?,
      kind: kind,
    );
    _giveTimeOff(off);
    return _json(201, {'data': _staffTimeOffJson(off)});
  }

  ResponseBody _removeStaffTimeOff(String phone, int id) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final off = _timeOff.where((off) => off.id == id && _roleOf(off.trainerId) != 'trainer').firstOrNull;
    if (off == null) return _json(404, {'message': 'Not found.'});
    _endTimeOff(off);
    _countLeave(off.trainerId, off.kind ?? 'annual', [
      for (var day = off.startsOn; !day.isAfter(off.endsOn); day = _dayAfter(day))
        if (_weekOf(off.trainerId).isEmpty ? day.weekday != DateTime.sunday : _plannedOn(off.trainerId, day).isNotEmpty)
          day,
    ], -1);
    return _empty();
  }

  ResponseBody _everyonesHours(RequestOptions options, String phone, String gym) {
    if (!_seesRota(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final month = _monthIn(options);
    final branchIds = _branchesAsked(options, phone, gym);
    return _json(200, {
      'month': _iso(month).substring(0, 7),
      'data': [
        for (final id in _staffAt(branchIds))
          {
            'staff': {..._person(id), 'archived': false},
            ..._hoursOf(id, month, branchIds),
          },
      ],
    });
  }

  Map<String, Object?> _clockInInFull(_FakeClockIn clockIn) {
    final shift = clockIn.isRemoved ? null : _shiftFor(clockIn);
    return {
      ..._clockInJson(clockIn),
      'staff': _colleague(clockIn.staffId),
      'shift': shift == null
          ? null
          : {'id': shift.id, 'starts_at': _withOffset(shift.startsAt), 'ends_at': _withOffset(shift.endsAt)},
      'to_check': clockIn.toCheck,
      'recorded_by': clockIn.recordedBy == null ? null : _colleague(clockIn.recordedBy!),
      'removed': clockIn.isRemoved,
      'changes': [
        for (final change in clockIn.changes)
          {
            'by': _names[change.by],
            'at': _withOffset(change.at),
            'reason': change.reason,
            'was_in_at': _withOffsetOr(change.was?.inAt),
            'was_out_at': _withOffsetOr(change.was?.outAt),
            'in_at': _withOffsetOr(change.now?.inAt),
            'out_at': _withOffsetOr(change.now?.outAt),
          },
      ],
    };
  }

  ResponseBody _clockInList(RequestOptions options, String phone, String gym) {
    if (!_seesRota(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final query = options.queryParameters;
    final branchIds = _branchesAsked(options, phone, gym);
    final staffId = int.tryParse('${query['staff_id'] ?? ''}');
    final from = DateTime.tryParse('${query['from'] ?? ''}');
    final to = DateTime.tryParse('${query['to'] ?? ''}');
    final shown = switch (query['status']) {
      'to_check' => _counted.where((clockIn) => clockIn.toCheck),
      'in' => _counted.where((clockIn) => clockIn.outAt == null),
      'by_hand' => _counted.where((clockIn) => clockIn.changes.isNotEmpty),
      'removed' => _clockIns.where((clockIn) => clockIn.isRemoved),
      _ => _counted,
    }.where((clockIn) => branchIds.contains(clockIn.branchId) && (staffId == null || clockIn.staffId == staffId));
    return _pagesOf50(options, [
      for (final clockIn in shown.toList()..sort((a, b) => b.inAt.compareTo(a.inAt)))
        if ((from == null || !clockIn.inAt.isBefore(from)) && (to == null || clockIn.inAt.isBefore(_dayAfter(to))))
          _clockInInFull(clockIn),
    ]);
  }

  /// A time as the API takes it: no fractions, and an offset instead of `Z`.
  static DateTime? _momentIn(Object? moment) =>
      moment is String && RegExp(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d[+-]\d\d:\d\d$').hasMatch(moment)
      ? DateTime.parse(moment).toLocal()
      : null;

  ResponseBody? _refusalOfTimes(Map<String, dynamic> body, int staffId, [_FakeClockIn? except]) {
    final inAt = _momentIn(body['clocked_in_at']);
    final outAt = _momentIn(body['clocked_out_at']);
    if (inAt == null) return _refuse('clocked_in_at', 'The clocked in at field must match the format Y-m-d\\TH:i:sP.');
    if (outAt == null && body['clocked_out_at'] != null) {
      return _refuse('clocked_out_at', 'The clocked out at field must match the format Y-m-d\\TH:i:sP.');
    }
    if ('${body['reason'] ?? ''}'.trim().isEmpty) return _refuse('reason', 'The reason field is required.');
    if (inAt.isAfter(_now())) return _refuse('clocked_in_at', "This time hasn't come yet.");
    if (outAt != null && outAt.isAfter(_now())) return _refuse('clocked_out_at', "This time hasn't come yet.");
    if (outAt != null && !outAt.isAfter(inAt)) {
      return _refuse('clocked_out_at', "They can't have gone before they came.");
    }
    if ((outAt ?? _now()).isAfter(inAt.add(const Duration(days: 1)))) {
      return _refuse('clocked_out_at', 'That is more than 24 hours. Enter when they went.');
    }
    if (inAt.isBefore(_now().subtract(const Duration(days: 62)))) {
      return _refuse('clocked_in_at', 'Times can be recorded or corrected up to 62 days back.');
    }
    final overlaps = _counted.any(
      (other) =>
          other != except &&
          other.staffId == staffId &&
          (other.outAt?.isAfter(inAt) ?? true) &&
          (outAt == null || other.inAt.isBefore(outAt)),
    );
    return overlaps ? _refuse('clocked_in_at', 'This person is already clocked in for part of that time.') : null;
  }

  ResponseBody _recordTime(RequestOptions options, String phone) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data as Map<String, dynamic>;
    final staffId = body['staff_id'];
    if (staffId is! int || !_names.containsKey(staffId)) return _json(404, {'message': 'Not found.'});
    if (!_worksAt(staffId, body['branch_id'])) return _refuse('branch_id', 'Choose a branch this person works at.');
    if (_refusalOfTimes(body, staffId) case final refusal?) return refusal;
    final times = (inAt: _momentIn(body['clocked_in_at'])!, outAt: _momentIn(body['clocked_out_at']));
    final clockIn = _FakeClockIn(staffId, body['branch_id'] as int, times.inAt, times.outAt)
      ..recordedBy = 1
      ..changes.add((by: 1, at: _now(), reason: '${body['reason']}', was: null, now: times));
    _clockIns.add(clockIn);
    return _json(201, {'data': _clockInInFull(clockIn)});
  }

  /// Correcting a time, or removing it.
  ResponseBody _onClockIn(RequestOptions options, String phone, int id, {required bool removes}) {
    if (id < 1 || id > _clockIns.length) return _json(404, {'message': 'Not found.'});
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final clockIn = _clockIns[id - 1];
    final body = options.data as Map<String, dynamic>;
    if (clockIn.isRemoved) return _refuse('clock_in', 'This clock-in was removed.');
    final was = (inAt: clockIn.inAt, outAt: clockIn.outAt);
    if (removes) {
      if ('${body['reason'] ?? ''}'.trim().isEmpty) return _refuse('reason', 'The reason field is required.');
      clockIn
        ..isRemoved = true
        ..changes.add((by: 1, at: _now(), reason: '${body['reason']}', was: was, now: null));
      return _json(200, {'data': _clockInInFull(clockIn)});
    }
    if (_refusalOfTimes(body, clockIn.staffId, clockIn) case final refusal?) return refusal;
    final now = (inAt: _momentIn(body['clocked_in_at'])!, outAt: _momentIn(body['clocked_out_at']));
    clockIn
      ..inAt = now.inAt
      ..outAt = now.outAt
      ..toCheck = false
      ..changes.add((by: 1, at: _now(), reason: '${body['reason']}', was: was, now: now));
    return _json(200, {'data': _clockInInFull(clockIn)});
  }

  // The desk shop

  /// What the desk sells, by name (ADR 0073).
  static const _products = <_FakeProduct>[
    (id: 4, name: 'Gym towel', priceMinor: 35000, lowAt: 2),
    (id: 2, name: 'Protein bar', priceMinor: 12000, lowAt: 3),
    (id: 3, name: 'Sports drink', priceMinor: 6000, lowAt: 6),
    (id: 1, name: 'Water 500 ml', priceMinor: 2500, lowAt: 5),
  ];

  /// How many of each product, by its id, each branch has. Bole Branch only
  /// stocks water.
  final _stock = <int, Map<int, int>>{
    1: {4: 1, 2: 9, 3: 12, 1: 22},
    2: {1: 10},
  };

  /// Yesterday's sales to walk-ins, oldest first: waters paid in cash and
  /// counted since, and a sports drink brought back.
  late final _sales = <_FakeSale>[
    _FakeSale(
      id: 951,
      number: 1,
      branchId: 1,
      phone: twoGymsPhone,
      soldOn: _inDays(-1),
      lines: [(product: _products[3], quantity: 2)],
      payment: (method: 'cash', receipt: 'R-2026-0098'),
    )..counted = true,
    _FakeSale(
      id: 952,
      number: 2,
      branchId: 1,
      phone: staffPhone,
      soldOn: _inDays(-1),
      lines: [(product: _products[2], quantity: 1)],
      payment: (method: 'telebirr', receipt: 'R-2026-0099'),
    )..voidReason = 'Brought back unopened',
  ];

  int _leftOf(int productId, int branchId) => _stock[branchId]?[productId] ?? 0;

  void _move(int productId, int branchId, int change) =>
      _stock.putIfAbsent(branchId, () => {}).update(productId, (left) => left + change, ifAbsent: () => change);

  /// At or under its level at a branch that stocks it, or stocked at none.
  bool _isLow(_FakeProduct product, List<int> branchIds) {
    final levels = [for (final id in branchIds) ?_stock[id]?[product.id]];
    return levels.isEmpty || levels.any((left) => left <= product.lowAt);
  }

  ResponseBody _stockList(String phone, String gym) {
    final branches = _branches(phone, gym);
    final ids = [for (final branch in branches) branch['id']! as int];
    return _json(200, {
      'data': [
        if (gym == 'demo-gym')
          for (final product in _products)
            {
              'product': {'id': product.id, 'name': product.name, 'price': _money(product.priceMinor), 'low_stock_at': product.lowAt},
              'branches': [
                for (final branch in branches)
                  {'id': branch['id'], 'name': branch['name'], 'in_stock': _leftOf(product.id, branch['id']! as int)},
              ],
              'running_low': _isLow(product, ids),
            },
      ],
    });
  }

  /// The products and quantities of a sale or a delivery, or why not.
  ({List<_FakeSaleLine> lines, ResponseBody? refusal}) _productLines(Map<String, Object?> body) {
    final lines = <_FakeSaleLine>[];
    for (final (index, line) in (body['lines'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>().indexed) {
      final product = _products.where((product) => product.id == line['product_id']).firstOrNull;
      if (product == null) return (lines: const [], refusal: _refuse('lines.$index.product_id', 'The selected product is invalid.'));
      final quantity = line['quantity'];
      if (quantity is! int || quantity < 1 || quantity > 9999) {
        return (lines: const [], refusal: _refuse('lines', 'Each quantity is from 1 to 9,999.'));
      }
      lines.add((product: product, quantity: quantity));
    }
    return (lines: lines, refusal: lines.isEmpty ? _refuse('lines', 'Add at least one product.') : null);
  }

  ResponseBody _receiveDelivery(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = _fields(options);
    final branchId = body['branch_id'];
    if (branchId is! int || !_branches(phone, gym).any((branch) => branch['id'] == branchId)) {
      return _refuse('branch_id', 'Choose a branch you work at.');
    }
    final (:lines, :refusal) = _productLines(body);
    if (refusal != null) return refusal;
    for (final line in lines) {
      _move(line.product.id, branchId, line.quantity);
    }
    return _json(201, {
      'data': [
        for (final line in lines)
          {'product_id': line.product.id, 'received': line.quantity, 'in_stock': _leftOf(line.product.id, branchId)},
      ],
    });
  }

  ResponseBody _countStock(RequestOptions options, String phone, String gym) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = _fields(options);
    final (branchId, productId, counted) = (body['branch_id']! as int, body['product_id']! as int, body['counted']! as int);
    final difference = counted - _leftOf(productId, branchId);
    _move(productId, branchId, difference);
    return _json(201, {
      'data': {'product_id': productId, 'branch_id': branchId, 'counted': counted, 'difference': difference},
    });
  }

  Map<String, Object?> _saleJson(_FakeSale sale) => {
    'id': sale.id,
    'number': sale.label,
    'member': sale.memberId == null ? null : _memberJson(sale.memberId!),
    'branch': _branch(sale.branchId, sale.branchId == 1 ? 'MAIN' : 'BOLE', _branchNames[sale.branchId]!),
    'sold_on': _iso(sale.soldOn),
    'lines': [
      for (final (index, line) in sale.lines.indexed)
        {
          'id': sale.id * 10 + index,
          'product_id': line.product.id,
          'description': line.product.name,
          'quantity': line.quantity,
          'unit_price': _money(line.product.priceMinor),
          'amount': _money(line.product.priceMinor * line.quantity),
        },
    ],
    'total': _money(sale.totalMinor),
    'invoice': switch (sale.invoice) {
      final invoice? => {'id': invoice.id, 'number': invoice.name},
      null => null,
    },
    'payments': [
      if (sale.payment case final payment?)
        {
          'id': 5000 + sale.id,
          'receipt_number': payment.receipt,
          'method': payment.method,
          'amount': _money(sale.totalMinor),
          'voided': sale.voidReason != null,
        },
    ],
    'sold_by': {'id': _staffId(sale.phone), 'name': _staffName(sale.phone)},
    'voided': sale.voidReason == null ? null : {'at': _now().toUtc().toIso8601String(), 'reason': sale.voidReason},
  };

  bool _seesSale(String phone, String gym, _FakeSale sale) =>
      gym == 'demo-gym' && _branches(phone, gym).any((branch) => branch['id'] == sale.branchId);

  ResponseBody _saleList(RequestOptions options, String phone, String gym) {
    final query = options.queryParameters;
    return _paged(options, [
      for (final sale in _sales.reversed)
        if (_seesSale(phone, gym, sale) &&
            ('${query['walk_in'] ?? ''}' != '1' || sale.memberId == null) &&
            (query['voided'] == null || (sale.voidReason != null) == ('${query['voided']}' == '1')))
          _saleJson(sale),
    ]);
  }

  ResponseBody _onSale(String phone, String gym, int id, ResponseBody Function(_FakeSale sale) respond) {
    final sale = _sales.where((sale) => sale.id == id).firstOrNull;
    if (sale == null) return _json(404, {'message': 'Not found.'});
    if (!_seesSale(phone, gym, sale)) return _json(403, {'message': 'This action is unauthorized.'});
    return respond(sale);
  }

  /// Sells products to a member or a walk-in, with the API's rules: paid at
  /// once, or for a member on an invoice.
  ResponseBody _sellProducts(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = _fields(options);
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    if (branch == null) return _refuse('branch_id', 'Choose a branch you work at.');
    final branchId = branch['id']! as int;
    final memberId = body['member_id'] as int?;
    final how = '${body['how']}';
    if (how == 'invoice' && memberId == null) {
      return _refuse('member_id', 'Only a member can pay later on an invoice. Choose the member, or take the payment now.');
    }
    final reference = '${body['reference'] ?? ''}'.trim();
    if (!const {'cash', 'invoice'}.contains(how)) {
      if (reference.isEmpty) return _refuse('reference', 'Enter the transaction number from the payment confirmation.');
      if (_paid.where((payment) => payment['reference'] == reference).firstOrNull case final payment?) {
        return _refuse('reference', 'This transaction number is already recorded, on receipt ${payment['receipt_number']}.');
      }
    }
    final (:lines, :refusal) = _productLines(body);
    if (refusal != null) return refusal;
    for (final line in lines) {
      final left = _leftOf(line.product.id, branchId);
      if (left < line.quantity) {
        return _refuse('lines', '${left == 0 ? 'No' : 'Only $left'} ${line.product.name} left at ${branch['name']}.');
      }
    }
    final receipt = how == 'invoice' ? null : 'R-${(++_receipts).toString().padLeft(6, '0')}';
    final number = _sales.last.number + 1;
    final sale = _FakeSale(
      id: 950 + number,
      number: number,
      branchId: branchId,
      phone: phone,
      soldOn: _todayDate,
      lines: lines,
      memberId: memberId,
      payment: receipt == null ? null : (method: how, receipt: receipt),
    );
    if (receipt == null) {
      final dueOn = body['due_on'] is String ? DateTime.parse(body['due_on']! as String) : null;
      if (dueOn != null && dueOn.isBefore(_todayDate)) return _refuse('due_on', "The due date can't be before today.");
      final invoiceNumber = _invoices.map((invoice) => invoice.number).fold(0, (most, each) => each > most ? each : most) + 1;
      sale.invoice = _FakeInvoice(
        id: 300 + invoiceNumber,
        number: invoiceNumber,
        memberId: memberId!,
        lines: [for (final line in lines) _line(null, line.product.name, line.quantity, line.product.priceMinor)],
        owedMinor: sale.totalMinor,
        startsOn: _todayDate,
        dueOn: dueOn,
        issuedBy: _staffName(phone),
      );
      _otherDues.add(sale.invoice!);
    } else {
      _paid.add({
        'id': 900 + _receipts,
        'receipt_number': receipt,
        'type': 'payment',
        'amount': _money(sale.totalMinor),
        'method': how,
        'reference': reference.isEmpty ? null : reference,
        'paid_on': _iso(_todayDate),
        'branch': branch,
        'member': memberId == null ? null : _memberJson(memberId),
        'membership': null,
        'training_pack': null,
        'class_pass': null,
        'invoice': null,
        'shop_sale': {'id': sale.id, 'number': sale.label},
        'void': null,
      });
      if (how == 'cash') _addCash(phone, branchId, sale.totalMinor);
    }
    for (final line in lines) {
      _move(line.product.id, branchId, -line.quantity);
    }
    _sales.add(sale);
    return _json(201, {'data': _saleJson(sale)});
  }

  /// Voids a sale, for owners: its payment or invoice goes, and its products
  /// come back.
  ResponseBody _voidSale(RequestOptions options, String phone, _FakeSale sale) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final reason = '${_fields(options)['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (sale.voidReason != null) return _refuse('sale', 'This sale is already voided.');
    if (sale.invoice case final invoice?) {
      if (invoice.owedMinor < invoice.priceMinor) {
        return _refuse('sale', 'Something is paid on its invoice ${invoice.name}. Void those payments first.');
      }
      invoice.cancelReason = reason;
    }
    sale.voidReason = reason;
    if (sale.payment case final payment?) {
      _paid.where((each) => each['receipt_number'] == payment.receipt).firstOrNull?['void'] = {
        'voided_at': _now().toUtc().toIso8601String(),
        'reason': reason,
      };
      if (payment.method == 'cash' && !sale.counted) _addCash(sale.phone, sale.branchId, -sale.totalMinor);
    }
    for (final line in sale.lines) {
      _move(line.product.id, sale.branchId, line.quantity);
    }
    return _json(200, {'data': _saleJson(sale)});
  }

  // Refer a friend

  bool get _refersFriends => reward != null || welcome != null;

  /// Who sent each member, by member id, as `GET members/{id}` shows it.
  late final _sentBy = <int, Map<String, Object?>>{
    5: {'id': 4, 'name': 'Meron Bekele', 'recorded_at': _at(-1, 8).toUtc().toIso8601String()},
  };

  static String _inviteCodeOf(int memberId) => switch (memberId) {
    1 => 'ABK4T9',
    2 => 'TGH8W3',
    3 => 'HNG5P6',
    4 => 'MRN7K2',
    5 => 'RHA9C4',
    _ => 'NEW${(memberId % 1000).toString().padLeft(3, '2').replaceAll('0', 'X').replaceAll('1', 'Y')}',
  };

  /// Whether anyone with the phone bought a plan that isn't free or a trial.
  bool _boughtAPlan(Object? phone) => _members.any(
    (member) => member['phone'] == phone && _firstRealPlanOf(member['id']! as int) != null,
  );

  _FakeMembership? _firstRealPlanOf(int memberId) => _sold
      .where((each) => each.memberId == memberId && each.cancelReason == null && each.priceMinor > 0 && each.plan != _trialDay)
      .firstOrNull;

  /// The friends they sent, as leads or members, each phone once; those who
  /// bought a plan; and those who paid for it in full, which earned a code.
  Map<String, Object?> _friendsOf(int memberId) {
    final members = [
      for (final member in _members)
        if (_sentBy[member['id']]?['id'] == memberId) member,
    ];
    final joined = [for (final member in members) ?_firstRealPlanOf(member['id']! as int)];
    return {
      'sent': {
        for (final member in members) member['phone'],
        for (final lead in _leads)
          if (lead.referredBy?.id == memberId) lead.phone,
      }.length,
      'joined': joined.length,
      'rewarded': reward == null ? 0 : joined.where((plan) => plan.owedMinor == 0).length,
    };
  }

  /// The member [body] says sent the person with [phone], or why they can't
  /// have, with the API's words on the field that was sent. Both null when
  /// it names nobody.
  ({({int id, String name})? sender, ResponseBody? refusal}) _senderIn(Map<String, dynamic> body, Object? phone) {
    final code = '${body['referral_code'] ?? ''}'.replaceAll(RegExp(r'\s'), '').toUpperCase();
    final id = body['referred_by_member_id'];
    if (code.isEmpty && id == null) return (sender: null, refusal: null);
    final field = code.isEmpty ? 'referred_by_member_id' : 'referral_code';
    final member = _members
        .where((member) => code.isEmpty ? member['id'] == id : _inviteCodeOf(member['id']! as int) == code)
        .firstOrNull;
    final refusal = switch (member) {
      null => code.isEmpty ? 'The selected referred by member id is invalid.' : 'No member has this invite code.',
      _ when member['phone'] == phone => "Someone can't be sent by themselves.",
      _ when _boughtAPlan(phone) => 'Only someone new can be sent by a member: this phone number already had a plan here.',
      _ => null,
    };
    if (refusal != null) return (sender: null, refusal: _refuse(field, refusal));
    return (sender: (id: member!['id']! as int, name: '${member['full_name']}'), refusal: null);
  }

  /// Who sent the lead with [phone]: they stay when the lead is registered.
  ({int id, String name})? _whoSentTheLeadOf(Object? phone) =>
      _leads.reversed.where((lead) => lead.phone == phone && lead.referredBy != null).firstOrNull?.referredBy;

  void _sent(int memberId, ({int id, String name}) sender) => _sentBy[memberId] = {
    'id': sender.id,
    'name': sender.name,
    'recorded_at': _now().toUtc().toIso8601String(),
  };

  /// Records who sent a member already registered (`PATCH members/{id}`),
  /// until their first plan. The first one recorded stays.
  ResponseBody _recordSender(RequestOptions options, String phone, int memberId) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final member = _members.where((member) => member['id'] == memberId).firstOrNull;
    if (member == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final field = body['referral_code'] == null ? 'referred_by_member_id' : 'referral_code';
    final (:sender, :refusal) = _senderIn(body, member['phone']);
    if (refusal != null) return refusal;
    final first = _sentBy[memberId] ?? switch (_whoSentTheLeadOf(member['phone'])) {
      final first? => {'id': first.id, 'name': first.name},
      null => null,
    };
    if (sender != null && first != null && first['id'] != sender.id) {
      return _refuse(field, '${first['name']} already sent them.');
    }
    if (sender != null && _sentBy[memberId] == null) _sent(memberId, sender);
    return _member(memberId);
  }

  // Leads and free trials

  static const _reception = (id: 2, name: 'Demo Receptionist');

  /// People who asked about joining, oldest first (ADR 0075): one from the
  /// sign-up page and one whose trial was yesterday to follow up today, one
  /// to call tomorrow, one who joined, one lost, and one at Bole Branch.
  late final _leads = <_FakeLead>[
    _FakeLead(id: 905, name: 'Kaleb Worku', phone: '+251955000005', source: 'desk', branchId: 1, addedBy: _reception, addedAt: _at(-9, 10))
      ..status = 'lost'
      ..lostAt = _at(-8, 11)
      ..lostReason = 'Too far from home'
      ..notes.add((id: 9501, kind: 'lost', body: 'Too far from home', by: _reception, at: _at(-8, 11))),
    _FakeLead(id: 904, name: 'Hana Girma', phone: '+251933456789', source: 'social_media', branchId: 1, addedBy: _reception, addedAt: _at(-14, 12))
      ..status = 'joined'
      ..memberId = 3
      ..joinedAt = _at(-12, 9)
      ..notes.add((id: 9401, kind: 'joined', body: 'Bought Monthly.', by: _reception, at: _at(-12, 9))),
    _FakeLead(id: 906, name: 'Lidya Tesfaye', phone: '+251955000006', source: 'other', branchId: 2, addedBy: (id: 1, name: 'Demo Owner'), addedAt: _at(-3, 15), interest: 'Zumba at the weekend'),
    _FakeLead(id: 903, name: 'Rahel Assefa', phone: '+251955000003', source: 'referral', branchId: 1, addedBy: _reception, addedAt: _at(-2, 16), interest: 'Heard of us from Meron, who trains here')
      ..status = 'trial'
      ..memberId = 5
      ..referredBy = (id: 4, name: 'Meron Bekele')
      ..trialStartedAt = _at(-1, 8)
      ..followUpOn = _todayDate
      ..notes.add((id: 9301, kind: 'trial', body: 'Trial day at Main Branch.', by: _reception, at: _at(-1, 8))),
    _FakeLead(id: 902, name: 'Yared Mekonnen', phone: '+251955000002', source: 'phone_call', branchId: 1, addedBy: _reception, addedAt: _at(-1, 11), interest: 'A monthly plan, mornings')
      ..status = 'contacted'
      ..assignedTo = _reception
      ..followUpOn = _inDays(1)
      ..notes.add((id: 9201, kind: 'call', body: 'Asked about prices; will decide with his brother.', by: _reception, at: _at(-1, 12))),
    _FakeLead(id: 901, name: 'Selamawit Girma', phone: '+251955000001', source: 'online_form', branchId: 1, addedAt: _now().subtract(const Duration(minutes: 3)), interest: 'Group classes in the evening')
      ..followUpOn = _todayDate
      ..notes.add((id: 9101, kind: 'signed_up', body: 'Group classes in the evening', by: null, at: _now().subtract(const Duration(minutes: 3)))),
  ];
  var _leadIds = 910;
  var _leadNoteIds = 9900;

  /// Owners see every lead; the receptionist those at Main Branch and those
  /// who named none. Bole Fitness has none until one is added.
  bool _seesLead(String phone, String gym, _FakeLead lead) =>
      lead.gym == gym && (phone == staffPhone || gym != 'demo-gym' || lead.branchId == null || lead.branchId == 1);

  static const _branchNames = {1: 'Main Branch', 2: 'Bole Branch', 3: 'Bole Fitness'};

  Map<String, Object?> _leadJson(_FakeLead lead, {bool withHistory = false}) {
    Map<String, Object?>? someone(({int id, String name})? who) => who == null ? null : {'id': who.id, 'name': who.name};
    return {
      'id': lead.id,
      'full_name': lead.name,
      'phone': lead.phone,
      'email': lead.email,
      'source': lead.source,
      'interest': lead.interest,
      'status': lead.status,
      'branch': lead.branchId == null ? null : {'id': lead.branchId, 'name': _branchNames[lead.branchId]},
      'assigned_to': someone(lead.assignedTo),
      'next_follow_up_on': lead.followUpOn == null ? null : _iso(lead.followUpOn!),
      'member_id': lead.memberId,
      'referred_by': someone(lead.referredBy),
      'added_at': lead.addedAt.toUtc().toIso8601String(),
      'added_by': someone(lead.addedBy),
      'trial_started_at': lead.trialStartedAt?.toUtc().toIso8601String(),
      'joined_at': lead.joinedAt?.toUtc().toIso8601String(),
      'lost': lead.lostAt == null ? null : {'at': lead.lostAt!.toUtc().toIso8601String(), 'reason': lead.lostReason},
      if (withHistory)
        'history': [
          for (final note in lead.notes.reversed)
            {'id': note.id, 'kind': note.kind, 'body': note.body, 'by': someone(note.by), 'at': note.at.toUtc().toIso8601String()},
        ],
    };
  }

  ResponseBody _oneLead(_FakeLead lead, {int status = 200}) => _json(status, {'data': _leadJson(lead, withHistory: true)});

  void _note(_FakeLead lead, String kind, String body, String? phone) => lead.notes.add((
    id: _leadNoteIds++,
    kind: kind,
    body: body.trim(),
    by: phone == null ? null : (id: _staffId(phone), name: _staffName(phone)),
    at: _now(),
  ));

  ResponseBody _onLead(String phone, String gym, int id, ResponseBody Function(_FakeLead lead) respond) {
    final lead = _leads.where((lead) => lead.id == id && lead.gym == gym).firstOrNull;
    if (lead == null) return _json(404, {'message': 'Not found.'});
    if (!_isAtTheDesk(phone) || !_seesLead(phone, gym, lead)) return _json(403, {'message': 'This action is unauthorized.'});
    return respond(lead);
  }

  ResponseBody _leadList(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final query = options.queryParameters;
    final search = '${query['search'] ?? ''}'.trim().toLowerCase();
    final digits = search.replaceAll(RegExp(r'\D'), '').replaceFirst(RegExp('^0+'), '');
    final due = '${query['due'] ?? ''}' == '1';
    final leads = [
      for (final lead in _leads.reversed)
        if (_seesLead(phone, gym, lead) &&
            (query['status'] == null || lead.status == query['status']) &&
            ('${query['open'] ?? ''}' != '1' || lead.isOpen) &&
            (!due || (lead.isOpen && lead.followUpOn != null && !lead.followUpOn!.isAfter(_todayDate))) &&
            (search.isEmpty || lead.name.toLowerCase().contains(search) || (digits.isNotEmpty && lead.phone.contains(digits))))
          lead,
    ]..sort((a, b) {
        final byDay = due ? a.followUpOn!.compareTo(b.followUpOn!) : 0;
        return byDay != 0 ? byDay : b.addedAt.compareTo(a.addedAt);
      });
    return _paged(options, [for (final lead in leads) _leadJson(lead)]);
  }

  /// What is wrong with a lead's details, by field; those left out are fine.
  Map<String, List<String>> _leadErrors(Map<String, dynamic> body, String phone, String gym, {_FakeLead? lead}) {
    final errors = <String, List<String>>{};
    if ((lead == null || body.containsKey('full_name')) && '${body['full_name'] ?? ''}'.trim().isEmpty) {
      errors['full_name'] = ['The full name field is required.'];
    }
    if (lead == null && '${body['phone'] ?? ''}'.isEmpty) {
      errors['phone'] = ['The phone field is required.'];
    } else if (lead == null && !RegExp(r'^\+251[79]\d{8}$').hasMatch('${body['phone']}')) {
      errors['phone'] = ['The phone must be a phone number like 0911 234 567, or an international number starting with +.'];
    }
    if (body['email'] case final String email when !email.contains('@')) {
      errors['email'] = ['The email field must be a valid email address.'];
    }
    if (body['branch_id'] case final int branchId
        when branchId != lead?.branchId && !_branches(phone, gym).any((branch) => branch['id'] == branchId)) {
      errors['branch_id'] = ['Choose a branch you work at.'];
    }
    if (_hasPassed(body['next_follow_up_on'])) errors['next_follow_up_on'] = ["The follow-up day can't be before today."];
    return errors;
  }

  bool _hasPassed(Object? day) => day is String && DateTime.parse(day).isBefore(_todayDate);

  static const _sourceNames = {
    'desk': 'At the desk',
    'phone_call': 'Phone call',
    'social_media': 'Social media',
    'referral': 'Referred by someone',
    'other': 'Other',
  };

  String? _textIn(Map<String, dynamic> body, String field) {
    final text = '${body[field] ?? ''}'.trim();
    return text.isEmpty ? null : text;
  }

  bool _hasMembershipNow(Map<String, Object?> member) =>
      _sold.any((each) => each.memberId == member['id'] && each.cancelReason == null && each.covers(_todayDate));

  /// Adds a lead, or adds to the one their phone has: a lost one is
  /// reopened, and one at another branch comes back without its history.
  ResponseBody _addLead(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final errors = _leadErrors(body, phone, gym);
    if (errors.isNotEmpty) return _json(422, {'message': errors.values.first.first, 'errors': errors});
    final member = _members.where((member) => member['phone'] == body['phone']).firstOrNull;
    if (member != null && _hasMembershipNow(member)) {
      return _refuse('phone', '${member['full_name']} is already a member with a membership now.');
    }
    final (:sender, :refusal) = _senderIn(body, body['phone']);
    if (refusal != null) return refusal;
    final followUpOn = body['next_follow_up_on'] is String ? DateTime.parse(body['next_follow_up_on'] as String) : null;
    final interest = _textIn(body, 'interest');
    final theirs = _leads.where((lead) => lead.gym == gym && lead.phone == body['phone'] && lead.status != 'joined');
    final existing = theirs.where((lead) => lead.isOpen).firstOrNull ?? theirs.lastOrNull;
    if (existing != null) {
      if (!existing.isOpen) _reopen(existing, phone);
      existing
        ..followUpOn = followUpOn ?? existing.followUpOn
        ..branchId ??= body['branch_id'] as int?
        ..referredBy ??= sender
        ..email ??= _textIn(body, 'email');
      _note(existing, 'note', 'Asked again: ${_sourceNames[body['source']]}${interest == null ? '' : '. $interest'}', phone);
      return _seesLead(phone, gym, existing) ? _oneLead(existing) : _json(200, {'data': _leadJson(existing)});
    }
    final lead = _FakeLead(
      id: _leadIds++,
      gym: gym,
      name: '${body['full_name']}'.trim(),
      phone: '${body['phone']}',
      email: _textIn(body, 'email'),
      source: '${body['source']}',
      interest: interest,
      branchId: body['branch_id'] as int?,
      addedBy: (id: _staffId(phone), name: _staffName(phone)),
      addedAt: _now(),
    )
      ..followUpOn = followUpOn
      ..referredBy = sender;
    _leads.add(lead);
    return _oneLead(lead, status: 201);
  }

  ResponseBody _leadClosed() => _refuse('lead', 'This lead has joined or is lost. Reopen it first.');

  ResponseBody _changeLead(RequestOptions options, String phone, String gym, _FakeLead lead) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final errors = _leadErrors(body, phone, gym, lead: lead);
    if (errors.isNotEmpty) return _json(422, {'message': errors.values.first.first, 'errors': errors});
    final followsUp = body.containsKey('assigned_staff_id') || body.containsKey('next_follow_up_on');
    if (followsUp && !lead.isOpen) return _leadClosed();
    final staffId = body['assigned_staff_id'];
    // The owner everywhere, the receptionist at Main Branch.
    if (staffId != null && staffId != 1 && (staffId != 2 || (lead.branchId ?? 1) != 1)) {
      return _refuse('assigned_staff_id', "Choose a staff member who works with leads at the lead's branch.");
    }
    if (body.containsKey('full_name')) lead.name = '${body['full_name']}'.trim();
    if (body.containsKey('email')) lead.email = _textIn(body, 'email');
    if (body.containsKey('source')) lead.source = '${body['source']}';
    if (body.containsKey('interest')) lead.interest = _textIn(body, 'interest');
    if (body.containsKey('branch_id')) lead.branchId = body['branch_id'] as int?;
    if (body.containsKey('assigned_staff_id')) {
      lead.assignedTo = switch (staffId) {
        1 => (id: 1, name: 'Demo Owner'),
        2 => _reception,
        _ => null,
      };
    }
    if (body.containsKey('next_follow_up_on')) {
      lead.followUpOn = body['next_follow_up_on'] is String ? DateTime.parse(body['next_follow_up_on'] as String) : null;
    }
    return _oneLead(lead);
  }

  ResponseBody _logLead(RequestOptions options, String phone, _FakeLead lead) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final text = _textIn(body, 'body');
    if (text == null) return _refuse('body', 'The body field is required.');
    if (!lead.isOpen) return _leadClosed();
    if (_hasPassed(body['next_follow_up_on'])) return _refuse('next_follow_up_on', "The follow-up day can't be before today.");
    if (lead.status == 'new' && body['kind'] != 'note') lead.status = 'contacted';
    if (body['next_follow_up_on'] case final String day) lead.followUpOn = DateTime.parse(day);
    _note(lead, '${body['kind']}', text, phone);
    return _oneLead(lead, status: 201);
  }

  /// One trial a phone, ever. The lead becomes a member with the free plan
  /// from today.
  ResponseBody _startTrial(RequestOptions options, String phone, String gym, _FakeLead lead) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    if (branch == null) return _refuse('branch_id', 'Choose a branch you work at.');
    if (!lead.isOpen) return _leadClosed();
    if (body['plan_id'] != _trialDay.id) return _refuse('plan_id', 'Choose a plan for trials. Owners mark one in Plans.');
    var member = _members.where((member) => member['phone'] == lead.phone).firstOrNull;
    if (_leads.any((each) => each.gym == gym && each.phone == lead.phone && each.trialStartedAt != null) ||
        (member != null && _sold.any((each) => each.memberId == member!['id'] && each.plan == _trialDay))) {
      return _refuse('lead', 'This phone number already had a free trial.');
    }
    if (member != null && _hasMembershipNow(member)) {
      return _refuse('phone', '${member['full_name']} is already a member with a membership now.');
    }
    if (member == null) {
      member = {'id': 10 + _members.length, 'full_name': lead.name, 'phone': lead.phone};
      _members.add(member);
      _details[member['id']! as int] = _detailsFrom({'email': lead.email}, branch);
      if (_whoSentTheLeadOf(lead.phone) case final sender?) _sent(member['id']! as int, sender);
    }
    _sold.add(
      _FakeMembership(
        id: 200 + _sold.length,
        memberId: member['id']! as int,
        plan: _trialDay,
        startsOn: _todayDate,
        endsOn: _todayDate,
        priceMinor: 0,
      ),
    );
    lead
      ..memberId = member['id']! as int
      ..status = 'trial'
      ..trialStartedAt = _now()
      ..branchId ??= branch['id']! as int;
    _note(lead, 'trial', '${_trialDay.name} at ${branch['name']}.', phone);
    return _oneLead(lead, status: 201);
  }

  ResponseBody _loseLead(RequestOptions options, String phone, _FakeLead lead) {
    final reason = _textIn(options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const {}, 'reason');
    if (reason == null) return _refuse('reason', 'The reason field is required.');
    if (!lead.isOpen) return _leadClosed();
    lead
      ..status = 'lost'
      ..lostAt = _now()
      ..lostReason = reason
      ..followUpOn = null;
    _note(lead, 'lost', reason, phone);
    return _oneLead(lead);
  }

  ResponseBody _reopenLead(String phone, _FakeLead lead) {
    if (lead.status != 'lost') return _refuse('lead', 'Only a lost lead can be reopened.');
    if (_leads.any((each) => each != lead && each.gym == lead.gym && each.phone == lead.phone && each.isOpen)) {
      return _refuse('phone', 'Another open lead has this phone number.');
    }
    _reopen(lead, phone);
    return _oneLead(lead);
  }

  /// Back to where they stood before they were lost.
  void _reopen(_FakeLead lead, String phone) {
    lead
      ..status = lead.trialStartedAt != null
          ? 'trial'
          : lead.notes.any((note) => const {'call', 'sms', 'visit'}.contains(note.kind))
          ? 'contacted'
          : 'new'
      ..lostAt = null
      ..lostReason = null;
    _note(lead, 'reopened', 'Reopened.', phone);
  }

  /// The [member] bought a plan that isn't a trial: their lead has joined.
  void _leadJoined(Map<String, Object?> member, _FakePlan plan, String phone) {
    final theirs = _leads.where(
      (lead) => lead.status != 'joined' && (lead.memberId == member['id'] || lead.phone == member['phone']),
    );
    final lead = theirs.where((lead) => lead.isOpen).firstOrNull ?? theirs.lastOrNull;
    if (lead == null) return;
    lead
      ..status = 'joined'
      ..joinedAt = _now()
      ..memberId = member['id']! as int
      ..lostAt = null
      ..lostReason = null
      ..followUpOn = null;
    _note(lead, 'joined', 'Bought ${plan.name}.', phone);
  }

  // Offline: the door list

  /// The seed of the fake's Ed25519 signing key; dev builds fetch its public
  /// key and keep it, as with a gym platform that has no key built in.
  static final _signingSeed = List<int>.generate(32, (index) => index + 1);

  /// Each member's QR credential: an id as in the code, and a secret only
  /// the fake and tests know. Hana's pack has one visit left, at Main.
  static const doorCredentials = {
    1: '01K7Z3M6Q8V2N4R5T9W1X0YAB1',
    2: '01K7Z3M6Q8V2N4R5T9W1X0YAB2',
    3: '01K7Z3M6Q8V2N4R5T9W1X0YAB3',
  };

  static List<int> doorSecret(int memberId) => List<int>.filled(32, memberId * 7);

  /// The code member [memberId] shows at [now], as the member app makes it.
  static String doorCode(int memberId, DateTime now) =>
      Gq1.payload(doorSecret(memberId), doorCredentials[memberId]!, Gq1.stepAt(now));

  final _offlineIds = <String>{};

  /// Records scans the desk decided offline, at the time they were made, as
  /// the door decided; refuses a code that doesn't match its time or isn't
  /// one of the fake's, one over 3 days old or in the future, or at a branch
  /// the staff member doesn't work at. Tigist's ended plan is where the fake
  /// would disagree with a door that let her in.
  ResponseBody _offline(RequestOptions options, String phone, String gym) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final scans = [for (final scan in (body['scans'] as List<dynamic>? ?? const [])) if (scan is Map<String, dynamic>) scan];
    Map<String, Object?> answer(String id, String status, {int? checkInId, bool disagrees = false, String? reason, String? message}) => {
      'id': id,
      'status': status,
      'check_in_id': checkInId,
      'server_disagrees': disagrees,
      'server_reason_code': reason,
      'message': message,
    };
    return _json(200, {
      'data': [
        for (final scan in scans)
          () {
            final id = '${scan['id']}';
            if (!_offlineIds.add(id)) return answer(id, 'already_recorded');
            final at = DateTime.tryParse('${scan['scanned_at']}')?.toUtc();
            final branch = _branches(phone, gym).where((branch) => branch['id'] == scan['branch_id']).firstOrNull;
            final match = RegExp(r'^GQ1:([0-9A-Z]{26}):(\d+):([0-9A-F]{16})$').firstMatch('${scan['payload']}');
            final memberId = doorCredentials.entries.where((entry) => entry.value == match?.group(1)).firstOrNull?.key;
            if (branch == null) return answer(id, 'refused', message: "You don't work at this branch.");
            if (at == null || at.isAfter(_now().toUtc().add(const Duration(minutes: 2))) || _now().toUtc().difference(at) > const Duration(days: 3)) {
              return answer(id, 'refused', message: 'The scan is dated too far from now.');
            }
            if (match == null || memberId == null || (int.parse(match.group(2)!) - Gq1.stepAt(at)).abs() > 1 ||
                Gq1.code(doorSecret(memberId), match.group(1)!, int.parse(match.group(2)!)) != match.group(3)) {
              return answer(id, 'refused', message: "The code doesn't match the time it was scanned.");
            }
            final serverDeny = memberId == 2 ? 'MEMBERSHIP_EXPIRED' : null;
            final doorDeny = scan['decision'] == 'deny' ? '${scan['reason_code']}' : null;
            final disagrees = serverDeny != doorDeny;
            final member = {1: _abebe, 2: _tigist, 3: _hana}[memberId];
            final checkIn = _checkIn(
              branch,
              deny: doorDeny,
              member: member,
              owedMinor: 0,
              endsOn: _iso(_inDays(18)),
              scannedAt: at,
              serverDisagrees: disagrees,
              serverReasonCode: disagrees ? serverDeny : null,
            );
            _history.add(checkIn);
            return answer(id, 'recorded', checkInId: checkIn['id'] as int?, disagrees: disagrees, reason: disagrees ? serverDeny : null);
          }(),
      ],
    });
  }

  Future<SimpleKeyPair> _keyPair() => Ed25519().newKeyPairFromSeed(_signingSeed);

  Future<String> _keyId() async {
    final publicKey = await (await _keyPair()).extractPublicKey();
    return base64.encode(publicKey.bytes).substring(0, 16);
  }

  Future<ResponseBody> _publicKey() async {
    final publicKey = await (await _keyPair()).extractPublicKey();
    return _json(200, {
      'data': {'algorithm': 'Ed25519', 'public_key': base64.encode(publicKey.bytes), 'key_id': await _keyId()},
    });
  }

  /// Today's and tomorrow's list, signed: the three members' credentials
  /// with their day keys, Abebe's Monthly plan, Tigist's ended one and Hana's
  /// pack, and Main Branch open 05:00 to 23:00, Bole Branch 06:00 to 22:00.
  Future<ResponseBody> _doorList(String phone, String gym, int? branchId) async {
    final now = _now();
    String date(int days) => DateTime(now.year, now.month, now.day + days).toIso8601String().substring(0, 10);
    final dates = [date(0), date(1)];
    final firstUtcDay = now.toUtc().millisecondsSinceEpoch ~/ 86400000;
    final utcDays = [firstUtcDay, firstUtcDay + 1];
    final branches = [
      for (final branch in _branches(phone, gym))
        if (branchId == null || branch['id'] == branchId) branch,
    ];
    final members = {1: _abebe, 2: _tigist, 3: _hana};
    Map<String, Object?> day(int memberId) => switch (memberId) {
      1 => {'allowed': true, 'reason_code': null, 'membership': {'id': 101, 'plan': 'Monthly'}, 'branch_ids': null, 'visits_left': null},
      2 => {'allowed': false, 'reason_code': 'MEMBERSHIP_EXPIRED', 'membership': {'id': 102, 'plan': 'Monthly'}, 'branch_ids': null, 'visits_left': null},
      _ => {'allowed': true, 'reason_code': null, 'membership': {'id': 103, 'plan': '10 Visits'}, 'branch_ids': [1], 'visits_left': 1},
    };
    final list = jsonEncode({
      'gym': {'id': 1, 'slug': gym, 'name': gym == 'bole-fitness' ? 'Bole Fitness' : 'Demo Gym', 'timezone': 'Africa/Addis_Ababa'},
      'generated_at': now.toUtc().toIso8601String(),
      'valid_until': DateTime.fromMillisecondsSinceEpoch((firstUtcDay + 2) * 86400000, isUtc: true).toIso8601String(),
      'utc_days': utcDays,
      'dates': dates,
      'check_in_again_minutes': checkInAgainMinutes,
      'branches': [
        for (final branch in branches)
          {
            'id': branch['id'],
            'name': branch['name'],
            'check_in_again_minutes': checkInAgainMinutes,
            'hours': {
              for (final each in dates)
                each: branch['id'] == 1 ? {'opens_at': '05:00', 'closes_at': '23:00'} : {'opens_at': '06:00', 'closes_at': '22:00'},
            },
          },
      ],
      'credentials': [
        for (final MapEntry(key: memberId, value: id) in doorCredentials.entries)
          {
            'id': id,
            'last_used_step': null,
            'day_keys': {for (final utcDay in utcDays) '$utcDay': base64.encode(Gq1.dayKey(doorSecret(memberId), utcDay))},
            'member': {'id': memberId, 'full_name': members[memberId]!['full_name'], 'photo_url': _photos[memberId]},
            'days': {for (final each in dates) each: day(memberId)},
          },
      ],
    });
    final signature = await Ed25519().sign(utf8.encode(list), keyPair: await _keyPair());
    return _json(200, {
      'data': {'list': list, 'signature': base64.encode(signature.bytes), 'key_id': await _keyId()},
    });
  }

  // Cash counts

  /// Cash each staff member took at each branch since their last count, in
  /// santim: at Main Branch the owner starts with 2,000 ETB and the
  /// receptionist with 1,500.
  final _uncountedCash = <String, int>{'$staffPhone|1': 200000, '$twoGymsPhone|1': 150000};

  /// The change each branch's drawer starts with (ADR 0067).
  static const _floats = {1: 50000};

  static final _expenseCategories = [
    {'id': 6, 'name': 'Cleaning and supplies', 'built_in': true},
    {'id': 3, 'name': 'Electricity, water and internet', 'built_in': true},
    {'id': 9, 'name': 'Other', 'built_in': true},
    {'id': 5, 'name': 'Repairs and maintenance', 'built_in': true},
  ];

  /// Cash the gym spent, oldest first: a repair the owner paid from their
  /// own pocket, and soap the receptionist paid from the drawer, counted.
  late final _expenses = <_FakeExpense>[
    _FakeExpense(id: 501, categoryId: 5, amountMinor: 80000, paidOn: _inDays(-2), phone: staffPhone, branchId: 1, fromDrawer: false, payee: 'Tesfa Plumbing', note: 'The shower tap'),
    _FakeExpense(id: 502, categoryId: 6, amountMinor: 12000, paidOn: _inDays(-1), phone: twoGymsPhone, branchId: 1, fromDrawer: true, payee: 'Selam Supermarket', note: 'Soap', hasReceipt: true)
      ..counted = true,
  ];

  /// Cash handed over or banked, oldest first (ADR 0070).
  late final _handovers = <_FakeHandover>[
    _FakeHandover(id: 701, amountMinor: 200000, fromPhone: twoGymsPhone, toPhone: staffPhone, branchId: 1, at: _at(-1, 11))
      ..confirmedAt = _at(-1, 12)
      ..counted = true,
    _FakeHandover(id: 702, amountMinor: 300000, fromPhone: staffPhone, bankReference: 'FT26285XKQ1', branchId: 1, at: _at(-1, 13), hasSlip: true)
      ..counted = true,
    _FakeHandover(id: 703, amountMinor: 100000, fromPhone: twoGymsPhone, toPhone: staffPhone, branchId: 1, at: _now().subtract(const Duration(hours: 1)), note: 'From the morning'),
  ];

  /// A request's fields, sent as JSON or, with a photo, as a form.
  static Map<String, Object?> _fields(RequestOptions options) => switch (options.data) {
    final Map<String, dynamic> map => map,
    final FormData form => {for (final field in form.fields) field.key: field.value},
    _ => const {},
  };

  static bool _hasFile(RequestOptions options, String name) =>
      options.data is FormData && (options.data as FormData).files.any((file) => file.key == name);

  Iterable<_FakeExpense> _toCountPaidOut(String phone, int branchId) => _expenses.where(
    (expense) => expense.phone == phone && expense.branchId == branchId && expense.fromDrawer && !expense.counted && expense.voidReason == null,
  );

  Iterable<_FakeHandover> _toCountHandedOver(String phone, int branchId) => _handovers.where(
    (handover) => handover.fromPhone == phone && handover.branchId == branchId && !handover.counted && handover.cancelReason == null,
  );

  /// What the drawer of the staff member should hold at the branch, in parts.
  ({int float, int taken, int paidOut, int handedOver, int expected}) _drawerOf(String phone, int branchId) {
    final float = _floats[branchId] ?? 0;
    final taken = _uncountedCash['$phone|$branchId'] ?? 0;
    final paidOut = _toCountPaidOut(phone, branchId).fold(0, (sum, expense) => sum + expense.amountMinor);
    final handedOver = _toCountHandedOver(phone, branchId).fold(0, (sum, handover) => sum + handover.amountMinor);
    return (float: float, taken: taken, paidOut: paidOut, handedOver: handedOver, expected: float + taken - paidOut - handedOver);
  }

  Map<String, Object?> _expenseJson(_FakeExpense expense) => {
    'id': expense.id,
    'category': {
      'id': expense.categoryId,
      'name': expense.payMonth != null
          ? 'Salaries'
          : _expenseCategories.firstWhere((category) => category['id'] == expense.categoryId)['name'],
    },
    'amount': _money(expense.amountMinor),
    'paid_on': _iso(expense.paidOn),
    'method': 'cash',
    'from_drawer': expense.fromDrawer,
    'branch': expense.branchId == null ? null : {'id': expense.branchId, 'name': _branchNames[expense.branchId]},
    'payee': expense.payee,
    'reference': null,
    'note': expense.note,
    'receipt_url': expense.hasReceipt ? 'https://demo-gym.test/receipts/${expense.id}.jpg' : null,
    'recorded_by': {'id': _staffId(expense.phone), 'name': _staffName(expense.phone)},
    'repeating_expense_id': null,
    'staff_pay': expense.payMonth == null ? null : {'kind': 'pay', 'month': _iso(expense.payMonth!).substring(0, 7)},
    'voided': expense.voidReason != null,
    'voided_at': expense.voidReason == null ? null : _now().toUtc().toIso8601String(),
    'void_reason': expense.voidReason,
  };

  /// Receptionists see what they paid from their own drawer.
  bool _seesExpense(String phone, String gym, _FakeExpense expense) =>
      gym == 'demo-gym' && (!_isReceptionist(phone) || (expense.phone == phone && expense.fromDrawer));

  ResponseBody _expenseList(RequestOptions options, String phone, String gym) {
    if (phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    return _paged(options, [
      for (final expense in _expenses.reversed)
        if (_seesExpense(phone, gym, expense)) _expenseJson(expense),
    ]);
  }

  ResponseBody _recordExpense(RequestOptions options, String phone, String gym) {
    if (phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = _fields(options);
    final categoryId = int.tryParse('${body['expense_category_id'] ?? ''}');
    if (!_expenseCategories.any((category) => category['id'] == categoryId)) {
      return _refuse('expense_category_id', 'The selected expense category id is invalid.');
    }
    final amount = _minorOf(body['amount']);
    if (amount == null || amount == 0) return _refuse('amount', 'Enter how much was spent.');
    final branchId = int.tryParse('${body['branch_id'] ?? ''}');
    if (!_branches(phone, gym).any((branch) => branch['id'] == branchId)) return _refuse('branch_id', 'Choose a branch you work at.');
    final expense = _FakeExpense(
      id: 501 + _expenses.length,
      categoryId: categoryId!,
      amountMinor: amount,
      paidOn: _todayDate,
      phone: phone,
      branchId: branchId!,
      fromDrawer: '${body['from_drawer'] ?? 1}' == '1',
      payee: body['payee'] as String?,
      note: body['note'] as String?,
      hasReceipt: _hasFile(options, 'receipt'),
    );
    _expenses.add(expense);
    return _json(201, {'data': _expenseJson(expense)});
  }

  ResponseBody _voidExpense(RequestOptions options, String phone, String gym, int id) {
    final expense = _expenses.where((expense) => expense.id == id).firstOrNull;
    if (expense == null) return _json(404, {'message': 'Not found.'});
    if (phone == trainerPhone || !_seesExpense(phone, gym, expense)) return _json(403, {'message': 'This action is unauthorized.'});
    final reason = '${_fields(options)['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (expense.voidReason != null) return _refuse('expense', 'This expense is already voided.');
    if (expense.payMonth != null) {
      return _refuse('expense', 'This expense is part of staff pay. Undo it there, and it is voided too.');
    }
    if (_isReceptionist(phone) && expense.counted) {
      return _refuse('expense', 'This expense is in a closed cash count. Ask an owner or manager to void it.');
    }
    expense.voidReason = reason;
    return _json(200, {'data': _expenseJson(expense)});
  }

  Map<String, Object?> _handoverJson(_FakeHandover handover) {
    Map<String, Object?> person(String phone) => {'id': _staffId(phone), 'name': _staffName(phone)};
    return {
      'id': handover.id,
      'kind': handover.toPhone == null ? 'banked' : 'to_staff',
      'status': handover.status,
      'amount': _money(handover.amountMinor),
      'branch': {'id': handover.branchId, 'name': _branchNames[handover.branchId]},
      'from': person(handover.fromPhone),
      'to': handover.toPhone == null ? null : person(handover.toPhone!),
      'bank_reference': handover.bankReference,
      'slip_url': handover.hasSlip ? 'https://demo-gym.test/slips/${handover.id}.jpg' : null,
      'note': handover.note,
      'handed_at': handover.at.toUtc().toIso8601String(),
      'confirmed_at': handover.confirmedAt?.toUtc().toIso8601String(),
      'cancelled_at': handover.cancelReason == null ? null : _now().toUtc().toIso8601String(),
      'cancel_reason': handover.cancelReason,
      'flagged_unconfirmed': handover.status == 'waiting' && _now().difference(handover.at).inHours >= 24,
      'counted': handover.counted,
    };
  }

  /// Owners and accountants see every one, receptionists those they gave.
  bool _seesHandover(String phone, String gym, _FakeHandover handover) =>
      gym == 'demo-gym' && (!_isReceptionist(phone) || handover.fromPhone == phone || handover.toPhone == phone);

  ResponseBody _handoverList(RequestOptions options, String phone, String gym) {
    if (phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final status = options.queryParameters['status'];
    return _paged(options, [
      for (final handover in _handovers.reversed)
        if (_seesHandover(phone, gym, handover) && (status == null || handover.status == status)) _handoverJson(handover),
    ]);
  }

  ResponseBody _onHandover(String phone, String gym, int id, ResponseBody Function(_FakeHandover handover) respond) {
    final handover = _handovers.where((handover) => handover.id == id).firstOrNull;
    if (handover == null) return _json(404, {'message': 'Not found.'});
    if (phone == trainerPhone || !_seesHandover(phone, gym, handover)) return _json(403, {'message': 'This action is unauthorized.'});
    return respond(handover);
  }

  /// Hands cash to the owner or the accountant, or banks it.
  ResponseBody _handOver(RequestOptions options, String phone, String gym) {
    if (phone == trainerPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final body = _fields(options);
    final banked = body['kind'] == 'banked';
    final reference = '${body['bank_reference'] ?? ''}'.trim();
    if (banked && reference.isEmpty) return _refuse('bank_reference', 'The bank reference field is required when kind is banked.');
    final amount = _minorOf(body['amount']);
    if (amount == null || amount == 0) return _refuse('amount', 'Enter how much cash you handed over.');
    final branchId = int.tryParse('${body['branch_id'] ?? ''}');
    if (!_branches(phone, gym).any((branch) => branch['id'] == branchId)) return _refuse('branch_id', 'Choose a branch you work at.');
    final toPhone = switch (int.tryParse('${body['to_staff_id'] ?? ''}')) {
      1 => staffPhone,
      3 => accountantPhone,
      _ => null,
    };
    if (!banked && (toPhone == null || toPhone == phone)) {
      return _refuse('to_staff_id', 'Cash is handed to an owner, a manager or an accountant of the gym, not to yourself.');
    }
    final handover = _FakeHandover(
      id: 701 + _handovers.length,
      amountMinor: amount,
      fromPhone: phone,
      toPhone: banked ? null : toPhone,
      bankReference: banked ? reference : null,
      branchId: branchId!,
      at: _now(),
      note: body['note'] as String?,
      hasSlip: _hasFile(options, 'slip'),
    );
    _handovers.add(handover);
    return _json(201, {'data': _handoverJson(handover)});
  }

  ResponseBody _confirmHandover(String phone, _FakeHandover handover) {
    if (handover.toPhone != phone) return _json(403, {'message': 'This action is unauthorized.'});
    if (handover.status != 'waiting') {
      return _refuse('cash_handover', 'This handover is already confirmed, cancelled or counted.');
    }
    handover.confirmedAt = _now();
    return _json(200, {'data': _handoverJson(handover)});
  }

  ResponseBody _cancelHandover(RequestOptions options, String phone, _FakeHandover handover) {
    if (phone != staffPhone && handover.fromPhone != phone) return _json(403, {'message': 'This action is unauthorized.'});
    final reason = '${_fields(options)['reason'] ?? ''}'.trim();
    if (reason.isEmpty) return _refuse('reason', 'The reason field is required.');
    if (handover.counted || !const {'waiting', 'banked'}.contains(handover.status)) {
      return _refuse('cash_handover', 'This handover is already confirmed, cancelled or counted.');
    }
    handover.cancelReason = reason;
    return _json(200, {'data': _handoverJson(handover)});
  }

  void _addCash(String phone, int branchId, int amountMinor) =>
      _uncountedCash.update('$phone|$branchId', (cash) => cash + amountMinor, ifAbsent: () => amountMinor);

  String _staffName(String phone) => '${_user(phone)['name']}';
  int _staffId(String phone) => _user(phone)['id']! as int;

  /// Two counts from yesterday: the receptionist's 50 ETB short, not
  /// checked; the owner's, checked.
  late final _counts = <Map<String, Object?>>[
    _countJson(
      id: 1,
      phone: twoGymsPhone,
      branch: _branch(1, 'MAIN', 'Main Branch'),
      expectedMinor: 300000,
      countedMinor: 295000,
      floatMinor: 50000,
      paidOutMinor: 12000,
      handedOverMinor: 200000,
      note: 'Gave too much change to one member.',
      closedAt: _now().subtract(const Duration(hours: 20)),
    ),
    _countJson(
      id: 2,
      phone: staffPhone,
      branch: _branch(1, 'MAIN', 'Main Branch'),
      expectedMinor: 450000,
      countedMinor: 450000,
      floatMinor: 50000,
      handedOverMinor: 300000,
      closedAt: _now().subtract(const Duration(hours: 19)),
    )..addAll({'checked': true, 'checked_at': _now().subtract(const Duration(hours: 18)).toUtc().toIso8601String()}),
  ];

  Map<String, Object?> _countJson({
    required int id,
    required String phone,
    required Map<String, Object?> branch,
    required int expectedMinor,
    required int countedMinor,
    required DateTime closedAt,
    int floatMinor = 0,
    int paidOutMinor = 0,
    int handedOverMinor = 0,
    String? note,
  }) => {
    'id': id,
    'branch': {'id': branch['id'], 'name': branch['name']},
    'staff': {'id': _staffId(phone), 'name': _staffName(phone)},
    'expected': _signedMoney(expectedMinor),
    'float': _money(floatMinor),
    'paid_out': _money(paidOutMinor),
    'handed_over': _money(handedOverMinor),
    'counted': _money(countedMinor),
    'difference': _signedMoney(countedMinor - expectedMinor),
    'note': note,
    'closed_at': closedAt.toUtc().toIso8601String(),
    'checked': false,
    'checked_at': null,
    'check_note': null,
  };

  /// `_money` for any sign, as differences can be short.
  static Map<String, Object?> _signedMoney(int minor) {
    final plain = _money(minor.abs());
    return {...plain, 'amount_minor': minor, 'formatted': minor < 0 ? '-${plain['formatted']}' : plain['formatted']};
  }

  ResponseBody _expectedCash(String phone, String gym) {
    if (phone == twoGymsPhone && gym != 'demo-gym') return _json(200, {'data': <Object?>[]});
    return _json(200, {
      'data': [
        for (final branch in _branches(phone, gym))
          if (_drawerOf(phone, branch['id']! as int) case final drawer)
            {
              'branch': {'id': branch['id'], 'name': branch['name']},
              'expected': _signedMoney(drawer.expected),
              'float': _money(drawer.float),
              'taken': _money(drawer.taken),
              'paid_out': _money(drawer.paidOut),
              'handed_over': _money(drawer.handedOver),
            },
      ],
    });
  }

  ResponseBody _cashCounts(RequestOptions options, String phone) {
    final everyone = phone == staffPhone || phone == accountantPhone;
    final checked = '${options.queryParameters['checked'] ?? ''}';
    return _json(200, {
      'data': [
        for (final count in _counts.reversed)
          if (everyone || (count['staff']! as Map)['id'] == _staffId(phone))
            if (checked.isEmpty || (count['checked'] == true) == (checked == '1')) count,
      ],
    });
  }

  ResponseBody _closeCash(RequestOptions options, String phone, String gym) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    if (branch == null) return _refuse('branch_id', 'Choose a branch you work at.');
    final counted = _minorOf(body['counted']);
    if (counted == null) return _refuse('counted', 'The counted must be an amount written as text, like "2,500" or "2500.50".');
    final branchId = branch['id']! as int;
    final drawer = _drawerOf(phone, branchId);
    final expected = drawer.expected;
    if (drawer.taken == 0 && drawer.paidOut == 0 && drawer.handedOver == 0) return _refuse('counted', 'There is no cash to count: none was taken at this branch since your last count.');
    final note = '${body['note'] ?? ''}'.trim();
    if (counted != expected && note.isEmpty) {
      return _refuse('note', 'The cash counted is ${_signedMoney(counted - expected)['formatted']} off. Say why in a note.');
    }
    final count = _countJson(
      id: _counts.length + 1,
      phone: phone,
      branch: branch,
      expectedMinor: expected,
      countedMinor: counted,
      floatMinor: drawer.float,
      paidOutMinor: drawer.paidOut,
      handedOverMinor: drawer.handedOver,
      note: note.isEmpty ? null : note,
      closedAt: _now(),
    );
    _counts.add(count);
    for (final expense in _toCountPaidOut(phone, branchId).toList()) {
      expense.counted = true;
    }
    for (final handover in _toCountHandedOver(phone, branchId).toList()) {
      handover.counted = true;
    }
    for (final sale in _sales) {
      if (sale.phone == phone && sale.branchId == branchId) sale.counted = true;
    }
    _uncountedCash.remove('$phone|$branchId');
    return _json(201, {'data': count});
  }

  ResponseBody _checkCash(RequestOptions options, String phone, int id) {
    if (phone != staffPhone) return _json(403, {'message': 'This action is unauthorized.'});
    final count = _counts.where((count) => count['id'] == id).firstOrNull;
    if (count == null) return _json(404, {'message': 'Not found.'});
    if (count['checked'] == true) return _refuse('count', 'This count is already checked.');
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final note = '${body['note'] ?? ''}'.trim();
    count
      ..['checked'] = true
      ..['checked_at'] = _now().toUtc().toIso8601String()
      ..['check_note'] = note.isEmpty ? null : note;
    return _json(200, {'data': count});
  }

  // Insights

  /// The gym month by month (ADR 0040), from fixed figures that grow a
  /// little each month. Revenue is for the roles that see money; the rest
  /// for the owner only here. One branch gets about half of everything.
  ResponseBody _insight(RequestOptions options, String phone, String insight) {
    const forOwnersOnly = {'renewals', 'busy-hours', 'members'};
    if (!{'revenue', ...forOwnersOnly}.contains(insight)) return _json(404, {'message': 'Not found.'});
    final allowed = phone == staffPhone || (phone == accountantPhone && insight == 'revenue');
    if (!allowed) return _json(403, {'message': 'This action is unauthorized.'});
    final count = switch ('${options.queryParameters['months'] ?? '12'}') {
      '3' => 3,
      '6' => 6,
      _ => 12,
    };
    final share = options.queryParameters['branch_id'] == null ? 2 : 1;
    final now = _now();
    final months = [for (var back = count - 1; back >= 0; back--) DateTime(now.year, now.month - back)];
    String key(DateTime month) => '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final data = <String, Object?>{'insight': insight, 'months': count};
    switch (insight) {
      case 'revenue':
        data['months'] = [
          for (final (index, month) in months.indexed)
            () {
              final monthly = (40 + index * 3) * 150000 * share ~/ 2;
              final quarterly = (6 + index) * 400000 * share ~/ 2;
              return {
                'month': key(month),
                'net': _money(monthly + quarterly),
                'by_plan': {'Monthly': _money(monthly), '3 months': _money(quarterly)},
                'by_method': {
                  'cash': _money((monthly + quarterly) ~/ 2),
                  'telebirr': _money((monthly + quarterly) - (monthly + quarterly) ~/ 2 - (index == 0 ? 150000 : 0)),
                  if (index == 0) 'brought_in': _money(150000),
                },
              };
            }(),
        ];
      case 'renewals':
        data['months'] = [
          for (final (index, month) in months.indexed)
            () {
              final last = index == months.length - 1;
              final renewed = last ? 0 : (14 + index) * share ~/ 2;
              final lapsed = last ? 0 : (6 - index % 3) * share ~/ 2;
              final waiting = last ? 9 * share ~/ 2 : 0;
              return {
                'month': key(month),
                'ended': renewed + lapsed + waiting,
                'renewed': renewed,
                'lapsed': lapsed,
                'waiting': waiting,
                'rate': renewed + lapsed == 0 ? null : double.parse((renewed / (renewed + lapsed)).toStringAsFixed(3)),
                'by_plan': {
                  'Monthly': {'renewed': renewed - renewed ~/ 3, 'lapsed': lapsed, 'waiting': waiting},
                  '3 months': {'renewed': renewed ~/ 3, 'lapsed': 0, 'waiting': 0},
                },
              };
            }(),
        ];
      case 'busy-hours':
        final grid = <String, List<int>>{
          for (var weekday = 1; weekday <= 7; weekday++)
            '$weekday': [
              for (var hour = 0; hour < 24; hour++)
                hour < 5 || hour > 22
                    ? 0
                    : ((hour == 6 || hour == 18 ? 40 : (hour == 7 || hour == 17 || hour == 19 ? 25 : 8)) *
                              (weekday == 7 ? 1 : 2) *
                              count ~/
                              12 *
                              share ~/
                              2)
                          .clamp(1, 999),
            ],
        };
        data['grid'] = grid;
        data['total'] = grid.values.fold<int>(0, (sum, hours) => sum + hours.fold<int>(0, (a, b) => a + b));
      case 'members':
        data['months'] = [
          for (final (index, month) in months.indexed)
            {
              'month': key(month),
              'active': (120 + index * 6) * share ~/ 2,
              'new': (10 + index % 4) * share ~/ 2,
              'packs_ended': 6 * share ~/ 2,
              'visits_bought': 60 * share ~/ 2,
              'visits_used': (44 + index) * share ~/ 2,
              'packs_with_visits_left': 2 * share ~/ 2,
            },
        ];
    }
    return _json(200, {'data': data});
  }

  // Numbers

  /// The staff dashboard: check-ins counted from those made here, in the
  /// period and at the branch asked for; money and what is owed only for
  /// the owner, as the API leaves them out for roles that don't see money.
  ResponseBody _dashboard(RequestOptions options, String phone) {
    final query = options.queryParameters;
    final today = DateTime(_now().year, _now().month, _now().day);
    DateTime day(Object? iso, DateTime fallback) => DateTime.tryParse('${iso ?? ''}') ?? fallback;
    final from = day(query['from'], today);
    final to = day(query['to'], today);
    final branchId = int.tryParse('${query['branch_id'] ?? ''}');
    final inPeriod = [
      for (final checkIn in _history)
        if (branchId == null || (checkIn['branch']! as Map)['id'] == branchId)
          if (DateTime.parse(checkIn['checked_in_at']! as String).toLocal() case final at
              when !DateTime(at.year, at.month, at.day).isBefore(from) && !DateTime(at.year, at.month, at.day).isAfter(to))
            (checkIn, at),
    ];
    final denied = <String, int>{};
    final byHour = List<int>.filled(24, 0);
    var allowed = 0;
    for (final (checkIn, at) in inPeriod) {
      if (checkIn['decision'] == 'allow') {
        allowed++;
        byHour[at.hour]++;
      } else {
        denied.update(checkIn['reason_code']! as String, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final seesMoney = phone == staffPhone;
    String iso(DateTime day) => day.toIso8601String().substring(0, 10);
    return _json(200, {
      'data': {
        'period': {'from': iso(from), 'to': iso(to)},
        'money': seesMoney
            ? {
                'received': _money(450000),
                'refunded': _money(0),
                'net': _money(450000),
                'by_method': {'telebirr': _money(300000), 'cash': _money(150000)},
                'open_payment_links': {'count': 1, 'amount': _money(100000)},
                'refunds_needed': {'count': 1, 'amount': _money(150000)},
                'overdue_invoices': {
                  'count': _invoices.where(_isOverdue).length,
                  'amount': _money(_invoices.where(_isOverdue).fold(0, (sum, invoice) => sum + invoice.owedMinor)),
                },
                'late_parts': {
                  'count': _agreements.keys.where((due) => _lateOn(due) > 0).length,
                  'amount': _money(_agreements.keys.fold(0, (sum, due) => sum + _lateOn(due))),
                },
                'shop_net': _money(
                  _sales
                      .where(
                        (sale) =>
                            sale.payment != null &&
                            sale.voidReason == null &&
                            (branchId == null || sale.branchId == branchId) &&
                            !sale.soldOn.isBefore(from) &&
                            !sale.soldOn.isAfter(to),
                      )
                      .fold(0, (sum, sale) => sum + sale.totalMinor),
                ),
                'products_running_low': _products.where((product) => _isLow(product, branchId == null ? [1, 2] : [branchId])).length,
              }
            : null,
        'owed': seesMoney
            ? {
                'total': _money(_members.fold(0, (sum, member) => sum + _owed(member))),
                'members': _members.where((member) => _owed(member) > 0).length,
              }
            : null,
        'check_ins': {'allowed': allowed, 'denied': denied.values.fold(0, (a, b) => a + b), 'denied_by_reason': denied},
        'members': {
          'active': 3,
          'new': 1,
          'memberships_sold': {'at_the_desk': 2, 'in_the_app': 1},
        },
        // Left out for those who don't work with leads, as the API does.
        if (_isAtTheDesk(phone))
          'leads': () {
            bool during(DateTime? at) =>
                at != null && !DateTime(at.year, at.month, at.day).isBefore(from) && !DateTime(at.year, at.month, at.day).isAfter(to);
            final leads = [
              for (final lead in _leads)
                if (_seesLead(phone, 'demo-gym', lead) && (branchId == null || lead.branchId == null || lead.branchId == branchId)) lead,
            ];
            final added = leads.where((lead) => during(lead.addedAt)).toList();
            return {
              'new': added.length,
              'trials': leads.where((lead) => during(lead.trialStartedAt)).length,
              'joined': leads.where((lead) => during(lead.joinedAt)).length,
              'share_joined': added.isEmpty ? null : (added.where((lead) => lead.status == 'joined').length * 100 / added.length).round(),
            };
          }(),
        'expiring': [
          {
            'membership_id': 101,
            'member': _abebe,
            'plan': {'id': 2, 'name': 'Monthly'},
            'ends_on': iso(today.add(const Duration(days: 3))),
            if (seesMoney) 'balance_due': _money(100000),
          },
          {
            'membership_id': 103,
            'member': _hana,
            'plan': {'id': 4, 'name': '10 Visits'},
            'ends_on': iso(today.add(const Duration(days: 40))),
            'visits_remaining': 1,
            if (seesMoney) 'balance_due': _money(0),
          },
        ],
        // About who came in during the last 90 minutes (ADR 0050).
        'inside_now': () {
          final since = _now().subtract(Duration(minutes: insideMinutes));
          final branches = [
            for (final branch in _branches(phone, 'demo-gym'))
              if (branchId == null || branch['id'] == branchId)
                {
                  'branch_id': branch['id'],
                  'name': branch['name'],
                  'inside': _history.where((checkIn) {
                    final at = DateTime.parse(checkIn['checked_in_at']! as String);
                    return checkIn['decision'] == 'allow' && (checkIn['branch']! as Map)['id'] == branch['id'] && at.isAfter(since);
                  }).length,
                },
          ];
          return {'total': branches.fold<int>(0, (sum, branch) => sum + (branch['inside']! as int)), 'branches': branches};
        }(),
        'trends': {
          'check_ins_by_hour': [for (var hour = 0; hour < 24; hour++) {'hour': hour, 'allowed': byHour[hour]}],
        },
      },
    });
  }

  // Staff messages

  final _messages = <String, List<Map<String, Object?>>>{};
  final _preferences = <String, Map<String, Map<String, bool>>>{};

  List<Map<String, Object?>> _messagesAt(String phone, String gym) => _messages.putIfAbsent('$phone|$gym', () {
    Map<String, Object?> message(String id, String type, String title, String body, Map<String, Object?> data, int minutesAgo) => {
      'id': id,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'read_at': null,
      'created_at': _now().subtract(Duration(minutes: minutesAgo)).toUtc().toIso8601String(),
    };
    return [
      if (phone == trainerPhone)
        message('9b1d4c6e-0000-4000-8000-000000000007', 'staff_session_asked', 'Session asked for',
            'Meron Bekele asked for a session in two days at 16:00. Confirm or decline it in Sessions.',
            {'training_pack_id': '601', 'training_session_id': '806'}, 2),
      if (gym == 'demo-gym' && _isAtTheDesk(phone))
        message('9b1d4c6e-0000-4000-8000-000000000008', 'staff_new_lead', 'New online sign-up',
            'Someone signed up online for Main Branch. Open the lead to call them.', {'lead_id': '901'}, 3),
      if (gym == 'demo-gym' && phone == staffPhone)
        message('9b1d4c6e-0000-4000-8000-000000000009', 'staff_cash_handed_over', 'Cash handed to you: 1,000.00 ETB',
            'Demo Receptionist handed you 1,000.00 ETB at Main Branch. Confirm you got it under Money > Handovers.',
            {'cash_handover_id': '703'}, 60),
      message('9b1d4c6e-0000-4000-8000-000000000001', 'staff_online_payment', 'Online payment',
          'Abebe Kebede paid 1,500.00 ETB for Monthly with Chapa.', {'payment_id': '41', 'membership_id': '101'}, 5),
      message('9b1d4c6e-0000-4000-8000-000000000002', 'staff_member_froze', 'Membership frozen in the app',
          'Hana Girma froze Monthly from Oct 16 to Oct 22.', {'membership_id': '103'}, 40),
      message('9b1d4c6e-0000-4000-8000-000000000003', 'staff_refund_needed', 'A refund to make',
          'Chapa took 1,500.00 ETB from Tigist Haile that wasn\'t due. Refund it.', {'payment_link_id': '7', 'member_id': '2'}, 90),
      message('9b1d4c6e-0000-4000-8000-000000000004', 'staff_members_to_call', 'Members to call today',
          '3 members have a plan ending soon or money owed.', <String, Object?>{}, 120),
      message('9b1d4c6e-0000-4000-8000-000000000005', 'staff_turned_away', 'Turned away at the door',
          'Tigist Haile was turned away at Main Branch: the membership has ended.', {'member_id': '2'}, 150),
      message('9b1d4c6e-0000-4000-8000-000000000006', 'staff_classes_need_a_trainer', 'A class needs a trainer',
          'Zumba today at 19:30 at Main Branch has no trainer.', {'group_class_id': '${2000 + 14 * 10 + 4}'}, 180),
      if (gym == 'demo-gym' && phone == staffPhone)
        message('9b1d4c6e-0000-4000-8000-000000000010', 'staff_late', 'Demo Receptionist is late',
            "Demo Receptionist hasn't clocked in at Main Branch. The shift started at 08:00.",
            {'shift_id': '${_shiftId(2, _todayDate, 0)}'}, 190),
      if (gym == 'demo-gym' && phone == staffPhone) ...[
        message('9b1d4c6e-0000-4000-8000-000000000012', 'staff_time_off_asked', 'Time off asked for',
            'Dawit Tesfaye asks for time off from ${_longDate(_inDays(2))} to ${_longDate(_inDays(3))}.', {'leave_request_id': '4'}, 195),
        if (_swaps.where((swap) => swap.id == 2).firstOrNull case final swap?)
          message('9b1d4c6e-0000-4000-8000-000000000013', 'staff_swap_to_approve', 'A swap to approve',
              'Demo Receptionist and Liya Mekonnen agreed to swap ${_longDate(swap.shift.day)}, 08:00–16:00 at Main Branch. It waits for your approval.',
              {'shift_swap_id': '2'}, 198),
      ],
      if (gym == 'demo-gym' && phone == twoGymsPhone)
        if (_swaps.where((swap) => swap.id == 3).firstOrNull case final swap?)
          message('9b1d4c6e-0000-4000-8000-000000000014', 'staff_exchange_asked', 'Exchange shifts?',
              'Liya Mekonnen asks to exchange shifts: you work ${_longDate(swap.shift.day)}, 16:00–22:00 at Main Branch, and they work ${_longDate(swap.back?.day ?? swap.shift.day)}, 08:00–16:00 at Main Branch.',
              {'shift_swap_id': '3'}, 199),
      if (gym == 'demo-gym' && phone == twoGymsPhone)
        message('9b1d4c6e-0000-4000-8000-000000000011', 'staff_day_changed', 'Your shift changed',
            'Demo Owner changed your day on ${_longDate(_inDays(2))}. You work 12:00 to 20:00 at Main Branch.',
            {'shifts_from': _iso(_inDays(2))}, 200),
      if (gym == 'demo-gym' && phone == staffPhone) ...[
        message('9b1d4c6e-0000-4000-8000-000000000015', 'staff_pay_to_approve', 'Staff pay to approve',
            'Demo Accountant sent staff pay for ${_monthName(_payMonth(1))} for you to approve.', {'pay_to_approve': _iso(_payMonth(1)).substring(0, 7)}, 205),
        message('9b1d4c6e-0000-4000-8000-000000000016', 'staff_pay_account_to_confirm', 'Bank account to confirm',
            "Liya Mekonnen's bank account ending 8011 waits for you to confirm it, before pay goes to it.", {'pay_account_to_confirm': '6'}, 210),
      ],
      if (gym == 'demo-gym' && phone == twoGymsPhone)
        message('9b1d4c6e-0000-4000-8000-000000000017', 'staff_paid', 'Your pay for ${_monthName(_payMonth(2))}',
            'You were paid for ${_monthName(_payMonth(2))}. Your payslip is under My pay.', {'month_pay_id': '1'}, 215),
      if (phone == trainerPhone)
        message('9b1d4c6e-0000-4000-8000-000000000018', 'staff_pay_account_refused', 'Bank account refused',
            'Demo Owner refused your account ending 3456. See why under My pay, and enter it again.', {'my_pay_account': '1'}, 220),
    ];
  });

  ResponseBody _inbox(String phone, String gym) {
    final messages = _messagesAt(phone, gym);
    return _json(200, {
      'data': messages,
      'links': {'next': null},
      'meta': {'current_page': 1, 'unread_count': messages.where((message) => message['read_at'] == null).length},
    });
  }

  ResponseBody _read(String phone, String gym, String id) {
    final message = _messagesAt(phone, gym).where((message) => message['id'] == id).firstOrNull;
    if (message == null) return _json(404, {'message': 'Not found.'});
    message['read_at'] ??= _now().toUtc().toIso8601String();
    return _empty();
  }

  ResponseBody _readAll(String phone, String gym) {
    for (final message in _messagesAt(phone, gym)) {
      message['read_at'] ??= _now().toUtc().toIso8601String();
    }
    return _empty();
  }

  static const _topics = ['online_payments', 'refunds', 'app_freezes', 'members_to_call', 'turned_away', 'training', 'classes', 'offers', 'cash', 'leads', 'shifts', 'pay'];

  Map<String, Map<String, bool>> _choices(String phone, String gym) => _preferences.putIfAbsent(
    '$phone|$gym',
    () => {
      for (final topic in _topics) topic: {'push': true, 'sms': false},
    },
  );

  ResponseBody _choose(RequestOptions options, String phone, String gym) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final choices = _choices(phone, gym);
    for (final MapEntry(key: topic, value: channels) in body.entries) {
      if (!_topics.contains(topic) || channels is! Map || channels.values.any((value) => value is! bool)) {
        return _json(422, {
          'message': 'Choose push or SMS, on or off, for a known topic.',
          'errors': {
            topic: ['Choose push or SMS, on or off, for a known topic.'],
          },
        });
      }
    }
    for (final MapEntry(key: topic, value: channels) in body.entries) {
      for (final MapEntry(key: channel, value: on) in (channels as Map).entries) {
        if (channel == 'push' || channel == 'sms') choices[topic]![channel as String] = on as bool;
      }
    }
    return _json(200, {'data': choices});
  }

  List<Map<String, Object?>> _branches(String phone, String gym) => switch (gym) {
    'bole-fitness' => [_branch(3, 'BOLE', 'Bole Fitness')],
    _ when phone != staffPhone => [_branch(1, 'MAIN', 'Main Branch')],
    _ => [_branch(2, 'BOLE', 'Bole Branch'), _branch(1, 'MAIN', 'Main Branch')],
  };

  ResponseBody _scan(RequestOptions options, String phone, String gym) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final payload = '${body['payload'] ?? ''}';
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    if (branch == null) {
      return _json(422, {
        'message': 'Choose a branch of this gym that you work at.',
        'errors': {
          'branch_id': ['Choose a branch of this gym that you work at.'],
        },
      });
    }
    Map<String, Object?> checkIn(String? deny, {Map<String, Object?>? member, int owedMinor = 0, String? endsOn}) =>
        _checkIn(branch, deny: deny, member: member, owedMinor: owedMinor, endsOn: endsOn);
    if (!payload.startsWith('GQ1:')) return _record(checkIn('CREDENTIAL_INVALID'), phone);
    if (!_scanned.add(payload)) return _record(checkIn('CODE_ALREADY_USED'), phone);
    if (payload.contains('EXPIRED')) {
      return _record(checkIn('MEMBERSHIP_EXPIRED', member: _tigist, endsOn: _iso(_inDays(-6))), phone);
    }
    if (payload.contains('OWES')) {
      return _record(checkIn(null, member: _abebe, owedMinor: _owed(_abebe), endsOn: _iso(_inDays(18))), phone);
    }
    return _record(checkIn(null, member: _hana, endsOn: _iso(_inDays(18))), phone);
  }

  /// Keeps a check-in made by [phone], and answers with it and what the
  /// member is late with.
  ResponseBody _record(Map<String, Object?> checkIn, String phone) {
    _history.add(checkIn);
    final memberId = (checkIn['member'] as Map<String, Object?>?)?['id'] as int?;
    return _json(200, {
      'data': {...checkIn, 'late': _lateOf(memberId, phone)},
    });
  }

  /// Members whose name contains, or whose phone has the digits of, [typed].
  List<Map<String, Object?>> _search(String typed) {
    final text = typed.trim().toLowerCase();
    final digits = text.replaceAll(RegExp(r'\D'), '');
    return [
      for (final member in _members)
        if ((member['full_name']! as String).toLowerCase().contains(text) ||
            (digits.length >= 3 && (member['phone']! as String).replaceAll('+251', '0').contains(digits)))
          {
            ...member,
            'photo_url': _photos[member['id']],
            'membership': switch (_currentOf(member)) {
              final membership? => _membershipJson(membership),
              null => null,
            },
            'balance_due': _money(_owed(member)),
          },
    ];
  }

  ResponseBody _atDesk(RequestOptions options, String phone, String gym, int memberId) {
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['branch_id']).firstOrNull;
    final member = _members.where((member) => member['id'] == memberId).firstOrNull;
    if (branch == null || member == null) return _json(404, {'message': 'Not found.'});
    final membership = _currentOf(member);
    final endsOn = membership == null ? null : _iso(membership.endsOn);
    if (membership == null || !membership.covers(_todayDate) || membership.statusOn(_todayDate) != 'active') {
      final reason = switch (membership?.statusOn(_todayDate)) {
        null => 'MEMBERSHIP_NONE',
        'frozen' => 'MEMBERSHIP_FROZEN',
        'cancelled' => 'MEMBERSHIP_NONE',
        _ => 'MEMBERSHIP_EXPIRED',
      };
      return _record(
        _checkIn(branch, deny: reason, member: member, owedMinor: _owed(member), endsOn: endsOn, method: 'desk'),
        phone,
      );
    }
    return _record(_checkIn(branch, member: member, owedMinor: _owed(member), endsOn: endsOn, method: 'desk'), phone);
  }

  /// Today's check-ins at a branch, newest first, 25 a page.
  ResponseBody _today(RequestOptions options) {
    final branchId = int.tryParse('${options.queryParameters['branch_id'] ?? ''}');
    final memberId = int.tryParse('${options.queryParameters['member_id'] ?? ''}');
    // Newest first by when they happened: a scan sent late lands at its time.
    final all = [
      for (final checkIn in _history.reversed)
        if ((branchId == null || (checkIn['branch']! as Map)['id'] == branchId) &&
            (memberId == null || (checkIn['member'] as Map?)?['id'] == memberId))
          checkIn,
    ]..sort((a, b) => (b['checked_in_at']! as String).compareTo(a['checked_in_at']! as String));
    final page = int.tryParse('${options.queryParameters['page'] ?? ''}') ?? 1;
    final from = ((page - 1) * 25).clamp(0, all.length);
    final to = (from + 25).clamp(0, all.length);
    return _json(200, {
      'data': all.sublist(from, to),
      'links': {'next': to < all.length ? '?page=${page + 1}' : null},
      'meta': {'current_page': page},
    });
  }

  /// Everyone at the gym: the four demo members, then any added here.
  final _members = <Map<String, Object?>>[{..._abebe}, {..._tigist}, {..._hana}, {..._meron}, {..._rahel}];

  /// Adds a member at the desk's branch, with the API's rules: a name, a
  /// phone no other member of the gym has, both halves of an emergency
  /// contact, a birthday in the past. Accountants may not.
  /// Each member's details beyond name and phone, as kept here.
  final _details = <int, Map<String, Object?>>{};

  /// Checks a member's fields as the API does; [self] is the member being
  /// edited, whose own phone isn't taken.
  ({Map<String, List<String>> errors, Map<String, Object?>? branch}) _checkMember(
    Map<String, dynamic> body,
    String phone,
    String gym, {
    int? self,
  }) {
    String text(String field) => '${body[field] ?? ''}'.trim();
    bool isPhone(String value) => RegExp(r'^\+251[79]\d{8}$').hasMatch(value);
    const phoneFormat = 'must be a phone number like 0911 234 567, or an international number starting with +.';
    final errors = <String, List<String>>{};
    void refuse(String field, String message) => errors[field] = [message];
    if (text('full_name').isEmpty) refuse('full_name', 'The full name field is required.');
    if (text('phone').isEmpty) {
      refuse('phone', 'The phone field is required.');
    } else if (!isPhone(text('phone'))) {
      refuse('phone', 'The phone $phoneFormat');
    } else if (_members.any((member) => member['phone'] == text('phone') && member['id'] != self)) {
      refuse('phone', 'The phone has already been taken.');
    }
    if (text('email').isNotEmpty && !text('email').contains('@')) refuse('email', 'The email field must be a valid email address.');
    if (text('date_of_birth').isNotEmpty && !DateTime.parse(text('date_of_birth')).isBefore(_todayDate)) {
      refuse('date_of_birth', 'The date of birth field must be a date before today.');
    }
    if (text('emergency_contact_name').isNotEmpty && text('emergency_contact_phone').isEmpty) {
      refuse('emergency_contact_phone', 'The emergency contact phone field is required when emergency contact name is present.');
    }
    if (text('emergency_contact_phone').isNotEmpty) {
      if (!isPhone(text('emergency_contact_phone'))) refuse('emergency_contact_phone', 'The emergency contact phone $phoneFormat');
      if (text('emergency_contact_name').isEmpty) {
        refuse('emergency_contact_name', 'The emergency contact name field is required when emergency contact phone is present.');
      }
    }
    final branch = _branches(phone, gym).where((branch) => branch['id'] == body['home_branch_id']).firstOrNull;
    if (branch == null) refuse('home_branch_id', 'Choose a branch of this gym that you work at.');
    return (errors: errors, branch: branch);
  }

  /// The details [body] gives, as `GET members/{id}` shows them.
  Map<String, Object?> _detailsFrom(Map<String, dynamic> body, Map<String, Object?> branch) {
    String text(String field) => '${body[field] ?? ''}'.trim();
    return {
      'email': text('email').isEmpty ? null : text('email'),
      'gender': body['gender'],
      'date_of_birth': body['date_of_birth'],
      'emergency_contact': text('emergency_contact_name').isEmpty
          ? null
          : {'name': text('emergency_contact_name'), 'phone': text('emergency_contact_phone')},
      'message_language': body['message_language'] ?? 'en',
      'home_branch': branch,
    };
  }

  /// Adds a member at the desk's branch, with the API's rules: a name, a
  /// phone no other member of the gym has, both halves of an emergency
  /// contact, a birthday in the past. Accountants may not.
  ResponseBody _addMember(RequestOptions options, String phone, String gym) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    if (mostMembers case final most?) {
      return _json(403, {
        'message':
            "The gym's platform plan allows $most members with a running membership. No more can be added. An owner can ask for a bigger plan.",
        'code': 'PACKAGE_LIMIT',
      });
    }
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final check = _checkMember(body, phone, gym);
    if (check.errors.isNotEmpty) return _json(422, {'message': check.errors.values.first.first, 'errors': check.errors});
    final memberPhone = '${body['phone']}'.trim();
    final (:sender, :refusal) = _senderIn(body, memberPhone);
    if (refusal != null) return refusal;
    final first = _whoSentTheLeadOf(memberPhone);
    if (sender != null && first != null && first.id != sender.id) {
      return _refuse(
        body['referral_code'] == null ? 'referred_by_member_id' : 'referral_code',
        '${first.name} already sent them.',
      );
    }
    final id = 10 + _members.length;
    final member = <String, Object?>{'id': id, 'full_name': '${body['full_name']}'.trim(), 'phone': '${body['phone']}'.trim()};
    _members.add(member);
    _details[id] = _detailsFrom(body, check.branch!);
    if (sender ?? first case final sentBy?) _sent(id, sentBy);
    return _member(id, status: 201);
  }

  /// Changes a member's details, with the same rules as adding one.
  ResponseBody _updateMember(RequestOptions options, String phone, String gym, int memberId) {
    if (!_isAtTheDesk(phone)) return _json(403, {'message': 'This action is unauthorized.'});
    final member = _members.where((member) => member['id'] == memberId).firstOrNull;
    if (member == null) return _json(404, {'message': 'Not found.'});
    final body = options.data is Map<String, dynamic> ? options.data as Map<String, dynamic> : const <String, dynamic>{};
    final check = _checkMember(body, phone, gym, self: memberId);
    if (check.errors.isNotEmpty) return _json(422, {'message': check.errors.values.first.first, 'errors': check.errors});
    member
      ..['full_name'] = '${body['full_name']}'.trim()
      ..['phone'] = '${body['phone']}'.trim();
    _details[memberId] = _detailsFrom(body, check.branch!);
    return _member(memberId);
  }

  static const _rahel = {'id': 5, 'full_name': 'Rahel Assefa', 'phone': '+251955000003'};
  static const _meron = {'id': 4, 'full_name': 'Meron Bekele', 'phone': '+251944567890'};
  static const _hana = {'id': 3, 'full_name': 'Hana Girma', 'phone': '+251933456789'};
  static const _tigist = {'id': 2, 'full_name': 'Tigist Haile', 'phone': '+251922345678'};
  static const _abebe = {'id': 1, 'full_name': 'Abebe Kebede', 'phone': '+251911234567'};

  Map<String, Object?> _checkIn(
    Map<String, Object?> branch, {
    String? deny,
    Map<String, Object?>? member,
    int? owedMinor,
    String? endsOn,
    String method = 'qr',
    int minutesAgo = 0,
    DateTime? scannedAt,
    bool serverDisagrees = false,
    String? serverReasonCode,
  }) => {
    'id': 800 + _checkIns++,
    'decision': deny == null ? 'allow' : 'deny',
    'reason_code': deny,
    'method': method,
    'checked_in_at': (scannedAt ?? _now().subtract(Duration(minutes: minutesAgo))).toUtc().toIso8601String(),
    'offline': scannedAt != null,
    'server_disagrees': serverDisagrees,
    'server_reason_code': serverReasonCode,
    'branch': branch,
    'member': member == null ? null : {...member, 'photo_url': _photos[member['id']]},
    'membership': member == null
        ? null
        : {
            'id': 100 + (member['id']! as int),
            'plan': {'id': 2, 'name': 'Monthly'},
            'starts_on': _iso(_inDays(-12)),
            'ends_on': endsOn,
            'balance_due': _money(owedMinor ?? 0),
          },
    'checked_in_by': {'id': 1, 'name': 'Demo Owner'},
  };

  static Map<String, Object?> _money(int minor) {
    final whole = '${minor ~/ 100}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
    return {'amount_minor': minor, 'currency': 'ETB', 'formatted': '$whole.${(minor % 100).toString().padLeft(2, '0')} ETB'};
  }

  static Map<String, Object?> _branch(int id, String code, String name) => {
    'id': id,
    'code': code,
    'name': name,
    'address': null,
  };

  ResponseBody _signedIn(RequestOptions options, ResponseBody Function(String phone) respond) {
    final authorization = options.headers[ApiHeaders.authorization];
    final token = authorization is String && authorization.startsWith('Bearer ') ? authorization.substring(7) : null;
    if (token == null || !token.startsWith(_tokenPrefix)) return _json(401, {'message': 'Unauthenticated.'});
    return respond(token.substring(_tokenPrefix.length));
  }

  ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      'date': [HttpDate.format(_now().toUtc())],
    },
  );

  ResponseBody _empty() => ResponseBody.fromString('', 204, headers: {
    'date': [HttpDate.format(_now().toUtc())],
  });

  @override
  void close({bool force = false}) {}
}

/// A plan of the fake gym.
final class _FakePlan {
  const _FakePlan({
    required this.id,
    required this.name,
    required this.priceMinor,
    required this.months,
    this.days,
    this.visitLimit,
    this.branchIds,
  });

  final int id;
  final String name;
  final int priceMinor;
  final int months;

  /// How many days it runs, instead of months.
  final int? days;
  final int? visitLimit;
  final List<int>? branchIds;
}

/// Something a member of the fake gym owes on or has paid for.
abstract interface class _Payable {
  int get id;
  int get memberId;

  /// Its path in the API: `memberships`, `training-packs`, `class-passes` or
  /// `invoices`.
  String get kind;

  /// What the API's refusals call it, and the field they are on.
  String get noun;
  String get field;
  String? get cancelReason;
  abstract int owedMinor;

  /// How a payment or link for it names it.
  Map<String, Object?> get asPaidFor;
}

typedef _FakeLine = ({int? chargeId, String description, int quantity, int unitMinor});

/// Parts agreed in the fake: the day each is due, and how much.
final class _FakeAgreement {
  _FakeAgreement({
    required this.id,
    required this.parts,
    required this.agreedOn,
    required this.agreedBy,
    DateTime? firstAgreedOn,
    this.note,
  }) : firstAgreedOn = firstAgreedOn ?? agreedOn;

  final int id;
  final List<(DateTime, int)> parts;
  final DateTime agreedOn;

  /// When parts were first agreed on it, from which the limit counts.
  final DateTime firstAgreedOn;
  final String agreedBy;
  final String? note;
}

/// Something the fake sold besides memberships, and what is still owed on it.
base class _FakeDue implements _Payable {
  _FakeDue({
    required this.kind,
    required this.id,
    required this.memberId,
    required this.name,
    required this.priceMinor,
    required this.owedMinor,
    required this.startsOn,
    this.endsOn,
  });

  @override
  final String kind;
  @override
  final int id;
  @override
  final int memberId;
  final String name;
  final int priceMinor;
  final DateTime startsOn;
  final DateTime? endsOn;
  @override
  int owedMinor;
  @override
  String? cancelReason;

  @override
  String get noun => switch (kind) {
    'training-packs' => 'training',
    'class-passes' => 'class pass',
    _ => 'invoice',
  };

  @override
  String get field => switch (kind) {
    'training-packs' => 'training_pack',
    'class-passes' => 'class_pass',
    _ => 'invoice',
  };

  @override
  Map<String, Object?> get asPaidFor => {
    field: switch (kind) {
      'training-packs' => {
        'id': id,
        'package': {'id': 1, 'name': name},
      },
      'class-passes' => {'id': id, 'name': name},
      _ => {'id': id, 'number': name},
    },
  };
}

typedef _FakeClassType = ({int id, String name});

/// A class pass of the fake gym; it covers every class when [covers] is
/// empty.
final class _FakePassType {
  const _FakePassType({
    required this.id,
    required this.name,
    required this.classes,
    required this.days,
    required this.priceMinor,
    this.covers = const [],
  });

  final int id;
  final String name;
  final int classes;
  final int days;
  final int priceMinor;
  final List<_FakeClassType> covers;
}

/// A class pass the fake sold, with [usedBefore] classes used on it by then.
final class _FakeClassPass extends _FakeDue {
  _FakeClassPass({
    required super.id,
    required super.memberId,
    required this.type,
    required super.priceMinor,
    required super.owedMinor,
    required super.startsOn,
    required super.endsOn,
    this.usedBefore = 0,
    this.discountReason,
  }) : super(kind: 'class-passes', name: type.name);

  final _FakePassType type;
  final int usedBefore;
  final String? discountReason;
}

/// Personal training of the fake gym, on sale at both branches.
final class _FakePackage {
  const _FakePackage({
    required this.id,
    required this.name,
    required this.sessions,
    required this.days,
    required this.priceMinor,
  });

  final int id;
  final String name;
  final int sessions;
  final int days;
  final int priceMinor;
}

/// Training the fake sold with [trainer].
final class _FakeTraining extends _FakeDue {
  _FakeTraining({
    required super.id,
    required super.memberId,
    required this.package,
    required this.trainer,
    required super.owedMinor,
    required super.startsOn,
    required super.endsOn,
    int? priceMinor,
    this.discountReason,
  }) : super(kind: 'training-packs', name: package.name, priceMinor: priceMinor ?? package.priceMinor);

  final _FakePackage package;
  final ({int id, String name}) trainer;
  final String? discountReason;
}

/// A session of training, by the API's session statuses.
final class _FakeSession {
  _FakeSession({
    required this.id,
    required this.training,
    required this.startsAt,
    required this.minutes,
    required this.status,
    this.note,
  });

  final int id;
  final _FakeTraining training;
  final DateTime startsAt;
  final int minutes;
  final String? note;
  String status;

  DateTime get endsAt => startsAt.add(Duration(minutes: minutes));

  /// Whether it takes up a session and the trainer's time.
  bool get holds => status == 'booked' || status == 'requested';
}

typedef _FakeWindow = ({int weekday, int branchId, String startsAt, String endsAt});

/// One line of someone's pay, or an amount suggested for it, in minor units
/// and below zero when it is taken off.
typedef _FakePayLine = ({String kind, int minor, String? note, Map<String, Object?> details});

/// An amount suggested, and what was decided about it: null while nobody
/// has, and zero when it was left out.
typedef _FakeSuggestion = ({String kind, int minor, int? decided, Map<String, Object?> details});

/// Someone's pay for a month.
final class _FakePay {
  _FakePay({
    required this.id,
    required this.staffId,
    required this.month,
    required this.rateMinor,
    required this.status,
    required this.lines,
    this.suggestions = const [],
    this.toCheck = 0,
    this.paidOn,
    this.method,
    this.reference,
  });

  final int id;
  final int staffId;

  /// Its first day.
  final DateTime month;
  final int rateMinor;
  String status;
  final List<_FakePayLine> lines;
  final List<_FakeSuggestion> suggestions;
  final int toCheck;
  var agreed = false;
  DateTime? approvedAt;
  int? paidBy;
  DateTime? paidOn;
  String? method;
  String? reference;

  bool get isApproved => status == 'approved' || status == 'paid';
  int _sum(bool Function(_FakePayLine line) counts) =>
      lines.where(counts).fold(0, (total, line) => total + line.minor);
  int get earned => _sum((line) => line.minor > 0);
  int get takenOff => -_sum((line) => line.minor < 0);
  int get net => earned - takenOff;

  /// The gym takes more than a third off, income tax and pension aside.
  bool get needsAgreement =>
      -_sum((line) => line.minor < 0 && line.kind != 'income_tax' && line.kind != 'pension') * 3 > earned;
}

/// A bank account someone's pay goes to, or would.
final class _FakePayAccount {
  _FakePayAccount({
    required this.id,
    required this.staffId,
    required this.status,
    required this.bank,
    required this.holder,
    required this.number,
    required this.at,
    this.otherBank,
    this.reason,
  });

  final int id;
  final int staffId;
  String status;
  final String bank;
  final String? otherBank;
  final String holder;
  final String number;
  final DateTime at;
  String? reason;
}

/// One person's shift, kept when it is taken off the rota.
final class _FakeShift {
  _FakeShift({
    required this.id,
    required this.staffId,
    required this.branchId,
    required this.day,
    required this.startsAt,
    required this.endsAt,
  });

  final int id;
  final int staffId;
  final int branchId;
  final DateTime day;
  final DateTime startsAt;
  final DateTime endsAt;
  bool isOff = false;

  /// Changed by hand, so it no longer follows their week.
  bool changed = false;

  /// A staff id.
  int? swappedWith;
  String? note;

  /// The time off it was taken off for.
  int? timeOffId;

  void putBack() {
    isOff = false;
    changed = false;
    swappedWith = null;
    note = null;
    timeOffId = null;
  }
}

typedef _FakeStanding = ({String state, DateTime? cameAt, DateTime? wentAt, int late, int early});

/// Time off one of the staff asked for.
final class _FakeLeaveRequest {
  _FakeLeaveRequest({
    required this.id,
    required this.staffId,
    required this.kind,
    required this.startsOn,
    required this.endsOn,
    this.reason,
  });

  final int id;
  final int staffId;
  final String kind;
  final DateTime startsOn;
  final DateTime endsOn;
  final String? reason;
  String status = 'waiting';

  /// A staff id.
  int? answeredBy;
  String? answerNote;
}

/// A shift someone asks a colleague to take, or to exchange for [back], or
/// offers to everyone while there is no [colleagueId].
final class _FakeSwap {
  _FakeSwap({required this.id, required this.staffId, required this.shift, this.colleagueId, this.back, this.note})
    : isForEveryone = colleagueId == null;

  final int id;
  final int staffId;
  final _FakeShift shift;
  final _FakeShift? back;
  final String? note;
  final bool isForEveryone;
  int? colleagueId;
  String status = 'asked';

  /// Two agreed on it, so whoever approves sees it.
  bool wasAccepted = false;

  /// A staff id.
  int? answeredBy;
  String? answerNote;

  bool get isOpen => status == 'asked' || status == 'accepted';
}

/// When one of the staff came and went; still in while [outAt] is null.
final class _FakeClockIn {
  _FakeClockIn(this.staffId, this.branchId, this.inAt, [this.outAt]);

  final int staffId;
  final int branchId;
  DateTime inAt;
  DateTime? outAt;

  /// Closed for them, as they forgot to clock out.
  bool toCheck = false;
  bool isRemoved = false;

  /// A staff id.
  int? recordedBy;
  final changes = <_FakeTimeChange>[];

  int get minutes => outAt!.difference(inAt).inMinutes;
}

typedef _FakeTimes = ({DateTime inAt, DateTime? outAt});
typedef _FakeTimeChange = ({int by, DateTime at, String reason, _FakeTimes? was, _FakeTimes? now});
typedef _FakeTimeOff = ({int id, int trainerId, DateTime startsOn, DateTime endsOn, String? reason, String? kind});

/// A member's place in a class, by the API's booking statuses.
final class _FakePlace {
  _FakePlace({required this.id, required this.memberId, required this.status, required this.inTheApp});

  final int id;
  final int memberId;
  final bool inTheApp;
  String status;

  /// The pass it takes a class off, when not in the member's plan.
  _FakeClassPass? pass;
}

/// A class on the fake gym's timetable.
final class _FakeClass {
  _FakeClass({
    required this.id,
    required this.type,
    required this.branchId,
    required this.startsAt,
    required this.minutes,
    required this.capacity,
    this.trainer,
    this.room,
    this.cancelReason,
  });

  final int id;
  final _FakeClassType type;
  final int branchId;
  final DateTime startsAt;
  final int minutes;
  final int capacity;
  final ({int id, String name})? trainer;
  final String? room;
  final places = <_FakePlace>[];
  String? cancelReason;

  DateTime get endsAt => startsAt.add(Duration(minutes: minutes));

  int get taken => places.where((place) => const {'booked', 'attended', 'no_show'}.contains(place.status)).length;
}

/// An invoice of the fake gym, raised on [startsOn].
final class _FakeInvoice extends _FakeDue {
  _FakeInvoice({
    required super.id,
    required this.number,
    required super.memberId,
    required this.lines,
    required super.owedMinor,
    required super.startsOn,
    this.dueOn,
    this.note,
    this.repeats = false,
    this.issuedBy = 'Demo Owner',
  }) : super(
         kind: 'invoices',
         name: 'INV-$number',
         priceMinor: lines.fold(0, (sum, line) => sum + line.unitMinor * line.quantity),
       );

  final int number;
  final List<_FakeLine> lines;
  final DateTime? dueOn;
  final String? note;
  final bool repeats;
  /// Null for one raised by itself.
  final String? issuedBy;

  String get status => cancelReason != null
      ? 'cancelled'
      : owedMinor == 0
      ? 'paid'
      : owedMinor < priceMinor
      ? 'part_paid'
      : 'open';
}

/// A product of the fake shop, low at a branch with [lowAt] or fewer left.
typedef _FakeProduct = ({int id, String name, int priceMinor, int lowAt});
typedef _FakeSaleLine = ({_FakeProduct product, int quantity});

/// Products the fake shop sold, paid at once or put on an invoice.
final class _FakeSale {
  _FakeSale({
    required this.id,
    required this.number,
    required this.branchId,
    required this.phone,
    required this.soldOn,
    required this.lines,
    this.memberId,
    this.payment,
  });

  final int id;
  final int number;
  final int branchId;

  /// Who sold it.
  final String phone;
  final DateTime soldOn;
  final List<_FakeSaleLine> lines;

  /// Null for a walk-in.
  final int? memberId;

  /// Null when it is on [invoice].
  final ({String method, String receipt})? payment;
  _FakeInvoice? invoice;
  String? voidReason;

  /// Its cash is in a closed count.
  bool counted = false;

  String get label => 'SALE-$number';

  int get totalMinor => lines.fold(0, (sum, line) => sum + line.product.priceMinor * line.quantity);
}

/// Cash the fake gym spent.
final class _FakeExpense {
  _FakeExpense({
    required this.id,
    required this.categoryId,
    required this.amountMinor,
    required this.paidOn,
    required this.phone,
    required this.branchId,
    required this.fromDrawer,
    this.payee,
    this.note,
    this.hasReceipt = false,
    this.payMonth,
  });

  final int id;
  final int categoryId;
  final int amountMinor;
  final DateTime paidOn;

  /// Who recorded it.
  final String phone;

  /// Null for the whole gym.
  final int? branchId;
  final bool fromDrawer;
  final String? payee;
  final String? note;
  final bool hasReceipt;

  /// The month of staff pay it paid out, if it did.
  final DateTime? payMonth;

  /// In a closed cash count.
  bool counted = false;
  String? voidReason;
}

/// Cash out of someone's drawer at the fake gym, to a person or the bank.
final class _FakeHandover {
  _FakeHandover({
    required this.id,
    required this.amountMinor,
    required this.fromPhone,
    required this.branchId,
    required this.at,
    this.toPhone,
    this.bankReference,
    this.note,
    this.hasSlip = false,
  });

  final int id;
  final int amountMinor;
  final String fromPhone;

  /// Null when it was banked.
  final String? toPhone;
  final String? bankReference;
  final int branchId;
  final DateTime at;
  final String? note;
  final bool hasSlip;
  DateTime? confirmedAt;
  String? cancelReason;

  /// In a closed cash count.
  bool counted = false;

  String get status => cancelReason != null
      ? 'cancelled'
      : toPhone == null
      ? 'banked'
      : confirmedAt == null
      ? 'waiting'
      : 'confirmed';
}

typedef _FakeLeadNote = ({int id, String kind, String body, ({int id, String name})? by, DateTime at});

/// Someone who asked the fake gym about joining, with their history, oldest
/// first.
final class _FakeLead {
  _FakeLead({
    required this.id,
    required this.name,
    required this.phone,
    required this.source,
    required this.addedAt,
    this.gym = 'demo-gym',
    this.email,
    this.interest,
    this.branchId,
    this.addedBy,
  });

  final int id;
  final String gym;
  String name;
  final String phone;
  String? email;
  String source;
  String? interest;

  /// `new`, `contacted`, `trial`, `joined` or `lost`.
  String status = 'new';
  int? branchId;
  ({int id, String name})? assignedTo;
  DateTime? followUpOn;
  int? memberId;
  ({int id, String name})? referredBy;
  final DateTime addedAt;
  final ({int id, String name})? addedBy;
  DateTime? trialStartedAt;
  DateTime? joinedAt;
  DateTime? lostAt;
  String? lostReason;
  final notes = <_FakeLeadNote>[];

  bool get isOpen => const {'new', 'contacted', 'trial'}.contains(status);
}

/// A membership the fake sold, and what is still owed on it.
final class _FakeMembership implements _Payable {
  _FakeMembership({
    required this.id,
    required this.memberId,
    required this.plan,
    required this.startsOn,
    required this.endsOn,
    required this.priceMinor,
    this.owedMinor = 0,
    this.discountReason,
  });

  @override
  final int id;
  @override
  final int memberId;
  final _FakePlan plan;
  DateTime startsOn;
  DateTime endsOn;
  final int priceMinor;
  final String? discountReason;

  /// The one it was changed to partway through, or from (ADR 0078), what
  /// the part not used was worth, and what is left to give back of it.
  _FakeMembership? changedTo;
  _FakeMembership? changedFrom;
  int unusedMinor = 0;
  int leftToRefundMinor = 0;

  /// What was paid, less what moved to another plan or was given back.
  int get paidMinor => priceMinor - unusedMinor - owedMinor + leftToRefundMinor;
  @override
  int owedMinor;
  final freezes = <_FakeFreeze>[];
  final freezeDaysAllowed = 7;
  @override
  String? cancelReason;

  @override
  String get kind => 'memberships';

  @override
  String get noun => 'membership';

  @override
  String get field => 'membership';

  @override
  Map<String, Object?> get asPaidFor => {
    'membership': {
      'id': id,
      'plan': {'id': plan.id, 'name': plan.name},
    },
  };

  int get freezeDaysUsed => freezes.fold(0, (sum, freeze) => sum + freeze.days);

  bool covers(DateTime day) => !day.isBefore(startsOn) && !day.isAfter(endsOn);

  String statusOn(DateTime day) {
    if (cancelReason != null) return 'cancelled';
    if (day.isBefore(startsOn)) return 'upcoming';
    if (day.isAfter(endsOn)) return 'expired';
    return freezes.any((freeze) => !day.isBefore(freeze.startsOn) && !day.isAfter(freeze.endsOn)) ? 'frozen' : 'active';
  }
}

/// A freeze on a membership of the fake gym.
final class _FakeFreeze {
  _FakeFreeze({required this.id, required this.startsOn, required this.endsOn, required this.reason});

  final int id;
  final DateTime startsOn;
  DateTime endsOn;
  final String reason;

  int get days => endsOn.difference(startsOn).inDays + 1;
}
