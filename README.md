# Volt apps

Flutter clients for the Gym Management System, two apps from one codebase:
the **member app** (`lib/main.dart`) and the **front desk app**, Volt Desk
(`lib/main_staff.dart`), which staff use to let members in. Both share
`lib/core/`. The Laravel API
([azabla/gym-platform](https://github.com/azabla/gym-platform)) is the source
of truth for memberships, prices, payments and access; the apps present,
request, cache and sync. Android first. It follows the API's members-app
contract, `docs/api/members-app.md` in that repository: every gym call has the
gym's slug in its path (`/me/gyms/{slug}/…` for members,
`/organizations/{slug}/…` for staff).

## Run the member app

Every build needs a flavor. Each one installs as its own app, so all three can
sit on one phone side by side:

| Flavor    | App ID                | API                                  |
| --------- | --------------------- | ------------------------------------ |
| `dev`     | `com.volt.member.dev` | `http://10.0.2.2:8080/api/v1`        |
| `staging` | `com.volt.member.stg` | `https://gym-platform.onrender.com/api/v1` |
| `prod`    | `com.volt.member`     | placeholder until deployed           |

```sh
flutter run --flavor dev
```

`10.0.2.2` is your computer as the Android emulator sees it, so it reaches
the gym platform's Docker setup (`make up`, on port 8080) there. To use a
phone on the same Wi-Fi, override the URL:

```sh
flutter run --flavor dev --dart-define=API_BASE_URL=http://192.168.1.20:8080/api/v1
```

Staging is the gym platform on Render's free plan. It sleeps when nobody
uses it, so the first call after a while takes up to a minute. Its SMS go to
Render's logs: sign in as a member the gym registered (the demo gym's Tigist
is `0922 34 56 78`) and read the code there.

Android Studio and VS Code have run configurations for all three flavors. iOS
flavors aren't set up yet; an iOS build without a flavor uses dev.

In VS Code, **Volt (dev)** and **Volt Desk (dev)** run on demo data (see **Fake
backend**), and **Volt (dev, local backend)** and **Volt Desk (dev, local
backend)** on the gym platform on your computer. These first run `adb reverse
tcp:8080 tcp:8080`, so a phone on a cable reaches it at `127.0.0.1:8080`; run
that again if the phone was unplugged meanwhile. A sign-in is only good for the
one it was made on, so changing between them signs you out.

### Fake backend

Dev builds answer every call from an in-app fake
(`lib/core/network/fake_backend.dart`) that uses the same paths and JSON as
the API's members-app contract, so the app can be tried offline. Pass
`--dart-define=FAKE_BACKEND=false` to use the real API instead. Prod builds
never use the fake.

| To try                         | Phone number    | Code          |
| ------------------------------ | --------------- | ------------- |
| Monthly plan, 18 days left     | any other       | `123456`      |
| Plan ending in 3 days          | `0922 22 22 22` | `123456`      |
| Plan expired 6 days ago        | `0933 33 33 33` | `123456`      |
| Plan frozen for 8 days from today | `0944 44 44 44` | `123456`      |
| No plan                        | `0955 55 55 55` | `123456`      |
| Payments always declined       | `0966 66 66 66` | `123456`      |
| Member of two gyms             | `0911 11 11 11` | `123456`      |
| In the Student group (20% off) | `0977 77 77 77` | `123456`      |
| Owes on invoices from the gym  | `0910 10 10 10` | `123456`      |
| Has personal training, measurements and goals | `0920 20 20 20` | `123456`      |
| Books group classes            | `0930 30 30 30` | `123456`      |
| Changed plans 3 days ago       | `0940 40 40 40` | `123456`      |
| Pays in parts, one of them late | `0950 50 50 50` | `123456`      |
| Invited 3 friends and earned a code | `0960 60 60 60` | `123456`      |
| At a gym with few of the features | `0970 70 70 70` | `123456`      |
| At a gym with no sign-up page  | `0980 80 80 80` | `123456`      |
| At a gym that charges for cancelling late | `0990 90 90 90` | `123456`      |
| Number with no gym             | `0900 00 00 00` | `123456`      |
| Wrong or expired code          | any             | anything else |
| Too many wrong codes           | any             | 5 wrong codes, then 429 |

Dates in the fake are built around today, and the fake forgets everything
when the app restarts. Payments open a built-in test checkout instead of
Chapa's page; paying there settles the payment on the next check, as Chapa
would, and a bought plan really extends the fake membership. The signed-in
devices list (Profile) exists only in the fake: the API has no list of
phones yet.

Each number also starts with a few notifications that fit its plan. Profile →
Notifications → **Send a test notification** makes a new one and delivers it
two seconds later through a fake push, so the in-app banner and the deep
links can be tried without Firebase. It cycles through gym news, a plan
reminder and an invoice.

### Payments

What a member owes is the balance on their membership; they pay it through a
payment link (`POST /me/gyms/{gym}/memberships/{id}/payment-link`), and buy a
plan with `POST /me/gyms/{gym}/plans/{id}/purchase`. The API starts each
payment with Chapa and returns its checkout URL. The app opens it in a web
view and hands payment-app links (telebirr, CBE Birr) to those apps, and
closes it when Chapa sends the member to the link's `return_url`. Reaching it
proves nothing, so the result screen then has the API ask Chapa
(`POST …/payment-links/{id}/check`, ten a minute) until the payment is in.
Paid receipts come from `GET /me/gyms/{gym}/payments`. Amounts are always
`Money` in minor units.

### Invoices

Besides plans, the gym can charge a member for a locker, a towel or a lost key:
staff raise an invoice (the gym platform's ADR 0071), some repeating monthly or
weekly (ADR 0072). The Payments tab lists those still owed on first, above the
plans (`GET /me/gyms/{gym}/invoices`), marked overdue once past their due date,
and the settled ones under **Invoices** below. An invoice opens with its lines,
what was paid and what is still owed, and **Pay** opens Chapa as for a plan
(`POST …/invoices/{id}/payment-link`). `invoice_raised`, `invoice_due_soon`,
`invoice_due_today` and `invoice_overdue` notifications open the invoice; a
payment's notification opens its receipt, which names the invoice, class pass
or shop sale it paid for.

In code, `MemberInvoice` is the gym's invoice. The older `Invoice` is a
receipt, at `/payments/receipts/{id}`; invoices are at `/payments/invoices/{id}`.

In the fake, `0910 10 10 10` owes 300 ETB on a repeating locker due in five
days and 150 ETB on towels, part paid and overdue, and paid for a lost key
weeks ago.

### Personal training

The Membership tab has **Personal training**, with or without a plan: the
member's training (`GET training`, the gym platform's ADR 0052), current
first, and **Buy personal training** at a gym that sells some. A training
shows its trainer, dates, sessions used, booked and left to book, what is
still owed with **Pay now** (`POST training/{id}/payment-link`), and its
sessions, coming first. **Ask for a session** picks a length, a day and one
of the trainer's free times (`GET training/{id}/free-times`, ADR 0054), and
asks for it (`POST training/{id}/sessions`); the trainer confirms or declines
it. A session asked for can be cancelled at any time, and one booked until its
`cancel_until` (`POST training-sessions/{id}/cancel`); see **Cancelling late**
for after that.
Session times are the gym's clock as the API writes it (`+03:00`), whatever
the phone's time zone.

Buying (`GET training-packages`, then `POST training-packages/{id}/purchase`
with the branch and trainer, ADR 0053) pays through Chapa like a plan, at
the member's discount group price, and **Done** opens the new training.
`training_*` notifications open the training, and Notification settings has
a **Personal training** switch (the API's `training` preference).

In the fake, every Bole Iron Gym member can buy 5 or 10 sessions with Dawit
(Bole) or Hana (Bole or Megenagna). `0920 20 20 20` trains with Dawit: 5 of
10 sessions left to book, one booked in two days, one asked for, and 2,000
ETB owed. Trainers are free 07:00 to 10:00 and 17:00 to 20:00, never on
Sundays.

### Group classes

The Membership tab has **Group classes**, with or without a plan, as a class
pass is enough to book one: the member's places still to come (`GET
class-bookings`, the gym platform's ADR 0055), booked or waiting. A tap opens
the timetable (`GET classes`): the next two weeks, a day at a time, each class
with its trainer, branch, room, places left or how many wait, and the member's
own place. Home shows the next class they are booked into. **Book a place**
(`POST classes/{id}/book`) books it, or, when the class is full, reads **Join
the waiting list**. A class the member can't book says why, in the API's words
(`why_not`), and one a class pass would pay for says so first ("Uses your 5
classes pass", ADR 0057). **Give up** and, on the waiting list, **Leave** ask
first, then `POST class-bookings/{id}/cancel`; a booked place can be given up
free until the class's `cancel_until` (see **Cancelling late**). A visit pack
shows the visits booked classes hold beside those left (`visits_held`, ADR
0063). `class_*` notifications, class passes' included, open the timetable, and
Notification settings has a **Group classes** switch (the API's `classes`
preference).

In the fake, `0930 30 30 30` is on a visit pack at Bole Iron Gym, booked
into Yoga tomorrow at 7:00 and waiting for a place in tomorrow's full HIIT.
Zumba is full with nobody waiting, Pilates isn't in their plan, and Boxing
would use a 5 classes pass. `0970 70 70 70` and `0990 90 90 90` see classes
too; other members see none.

### Cancelling late

Each gym, or branch, sets until when a class or a session is free to cancel,
and may charge for cancelling later and for not coming (the gym platform's
ADR 0082 and 0087). The app never works out either itself: it shows what the
API sends.

- **Before booking:** each class says until when it is free to cancel
  (`cancel_until`), then what cancelling later (`late_cancel_fee`) and not
  coming (`no_show_fee`) cost. A training has the fees alone, shown when
  asking for a session, as the last moment depends on the time chosen.
- **Once booked:** the same, with the fees the booking keeps. `can_cancel` is
  true while it is free. After that, `cancel_fee_now` is what it costs; when
  it is null, the app says to call the gym.
- **Cancelling for a fee:** the member is shown the amount and agrees to it,
  and it goes with the request (`{"fee": "50.00"}`). When it got too late, or
  the gym changed the fee, while they looked, the API answers `422` on `fee`:
  the app loads the booking again and asks again with what it costs now.
- **The fee** is an ordinary invoice due in 7 days, in Payments. One for not
  coming is raised about an hour after the gym marks it.

In the fake, `0990 90 90 90`'s gym charges 50 ETB for cancelling a class less
than 2 hours before and 100 for not coming, and 150 and 250 for a session,
free until 12 hours before. They are booked into Yoga within the hour and
Yoga tomorrow, can book Zumba an hour after the first, train with Dawit in
about 5 hours and in 2 days, and owe the fee of a class missed 3 days ago.

### Class passes

Classes bought without a plan that includes them (`GET class-passes`, the
gym platform's ADR 0057) show in **Group classes** while in use or owed
on: classes left to book and booked, dates, branch, the classes covered,
and what is still owed, with **Pay now** (`POST class-passes/{id}/payment-link`)
for one sold at the desk. **Buy a class pass** (`GET class-pass-types`)
lists the passes on sale with the member's price; one picks its branch and
pays through Chapa (`POST class-pass-types/{id}/purchase`), and **Done**
opens the timetable to book with it. A class the plan doesn't include
offers **Buy a class pass** under its reason. A pass running low, used up
or ending (`class_pass_*`) opens that pass's sheet to buy it again.

In the fake, `0930 30 30 30` has a 5 classes pass for Boxing and Spinning
at Bole, 3 classes left and 600 ETB owed, and a used-up drop-in. Bole Iron
Gym sells a drop-in, 5 classes (Bole, Boxing and Spinning only) and 10
classes.

### Progress

Home has a **Progress** row: the member's latest weight, how it went, and how
far they are from a goal. It opens the page (`GET progress`, the gym
platform's ADR 0074) with one measure large and its chart over time (`GET
measurements?measure=`), the others under it, a tap away from taking its
place, the BMI, the goals (`GET goals`) and the newest 50 measurements (`GET
measurements`).

**Record measurements** (`POST measurements`) takes a day up to today, any of
the measures and a note. The measures, their units and limits come from the
API, which refuses a value out of range under its field. Members can delete
what they recorded (`DELETE measurements/{id}`); what the gym's staff
recorded is the staff's to delete. **Set a goal** (`POST goals`) starts from
a measure's latest value, with an optional day to reach it by, one open goal
a measure, and **Stop the goal** (`POST goals/{id}/stop`) works whoever set
it. A goal whose day passed shows as missed but stays open: a later
measurement can still reach it, and it has to be stopped before another is set
for that measure. `progress_goal_reached` notifications open the page; they come under the
**Personal training** switch.

In the fake, `0920 20 20 20` has been measured three times, once by Dawit,
and weighs 79.1 kg on the way from 82 to a goal of 76; recording 76 or less
reaches it. Their waist goal is reached already, and their body fat goal is
missed. Other members start with nothing measured.

### My photo

Profile's avatar opens **Take a photo**, **Choose from gallery** and
**Remove photo** (`PUT` and `DELETE /me/photo`, the gym platform's ADR 0036).
The picture comes from the phone's camera app or gallery through
image_picker, so the member app still asks for no camera permission of its
own. The photo is kept at every gym where the member's number is
registered and shows on the QR screen, so the desk can see it's them. Its
link (`photo_url` in `GET /me/gyms`) works for 10 minutes, so the app reads
it when a screen shows it and never stores it. The fake keeps the picture
as a data link.

### A paused gym

When the platform pauses a gym (the gym platform's ADR 0043), `GET
/me/gyms` marks it `paused` and its routes answer `403 GYM_PAUSED`. Home
then says "This gym is paused for now. Ask at the gym." instead of an error,
the gym list marks it **Paused**, and other screens show the API's own
message. In the fake, `0988 88 88 88` is a member of a paused gym.

A gym that left the platform for good (ADR 0048) answers `403 GYM_CLOSED`
and is marked `closed`: Home says it has left the app and the gym list marks
it **Closed** (the fake's `0999 99 99 99`).

**Signed-in phones** in Profile lists every phone signed in as the member,
in this app or the staff app (`GET /me/devices`), and signs one out
(`DELETE /me/devices/{id}`), say a lost one. **Download my data** saves
everything the gym holds about the member as a ZIP (`GET my-data`, ADR 0049)
and opens the share sheet; the API allows three an hour.

Receipts name the way the member paid in their language; `brought_in`, money
paid before the gym joined the platform and recorded when it imported its
members, shows as **Paid before** (the fake's `0933 33 33 33`).

### What a gym doesn't have

A gym may do without parts of the platform, because its platform plan
leaves them out or its owners switched them off (the gym platform's ADR
0081 and 0082). `GET /me/gyms` lists as `features` which of `classes`,
`training`, `progress`, `invoices`, `online_payments` and `offers` to show,
and the app leaves out the rest: the sections on Home, Membership and
Payments, promo codes, and their message choices. One stays listed while the
member still has something in it. Without `online_payments` the prices show
with "Please pay at the front desk." in place of the button.

Where progress is only there to look at (`can_record` is false), there is no
recording and no new goal. When the API answers `403 NOT_IN_PACKAGE` the app
shows its message and asks for the features again. A gym that hasn't said
what it has, as before the first refresh, shows everything.

In the fake, `0970 70 70 70`'s gym has classes, with no pass on sale, and
measurements to look at.

### Branches, past plans and language

Profile, then **Branches and hours** lists the gym's branches
(`GET branches`) with each one's week and whether it is open now, by the
same rule as the door: a closure (a holiday, or other hours) decides its
dates; otherwise no hours means always open, and a weekday without hours is
closed. Hours that close before they open run past midnight ("18:00 – 02:00
(next day)"). Coming closures show with their Ethiopian date, and
`branch_closed`, `branch_hours_changed` and `branch_reopened` messages open
the page. The Membership tab lists the member's other plans, coming
and past (`GET memberships`). The app tells the API the member's language
(`PUT /me/language`) after sign-in and when it changes, so texts from the
gym come in Amharic or English to match.

In the fake, Bole opens Monday to Saturday 06:00 to 22:00 and Sunday 08:00
to 14:00, closes tomorrow for Timket and keeps short hours in five days,
Megenagna is always open, and every member has last month's plan
behind the current one.

### Discounts and promo codes

Plans show what the member pays (`your_price`, the gym platform's ADR
0032): their discount group's price, such as Student, or a promo code's,
whichever is lower, with the list price struck through and a tag naming
why. **Have a promo code?** on the Payments tab applies a code to every
plan (`GET plans?promo_code=`); the API's reason shows when it can't be
used. Buying a plan the code covers sends it (`{"promo_code": …}`) and is
charged its price. The code is forgotten when the member changes gym, and
once a purchase is paid.

The same code prices training and class passes (ADR 0058): **Have a promo
code?** is on **Buy personal training** and **Buy a class pass** too, their
lists ask with `?promo_code=`, and buying one the code covers sends it.
Codes the gym gave the member alone (`GET promo-codes`, ADR 0061) show as
**Your codes** above the field, on the screens each covers, with what it
takes off and when it ends; a tap applies one. Anyone else typing one is
told it is for another member.

In the fake, `NEWYEAR` takes 10% off Monthly and Quarterly (not Annual,
nor training or passes), `USED` has already been used, and any other code
doesn't exist. `0930 30 30 30` has `ABEBE15`, 15% off anything for 20
days, and `PASS200`, 200 ETB off a class pass for 5 days; each is used
once.

### Changing plans

The desk changes a member's plan partway through (the gym platform's ADR
0078), and the app shows both sides of it. The new plan says **Changed
from** the old one. The old one, under the member's other plans, says
**Changed to** the new one rather than expired or cancelled, what the part
not used was worth, and what the gym still has to give back, if anything.

What was paid and not used moves to the new plan as two receipts with the
method `plan_change`, off one plan and onto the other. They say so instead
of reading as a refund and a payment, since no money changed hands. A
`plan_changed` notification opens the Membership tab.

In the fake, `0940 40 40 40` changed from Monthly to Quarterly 3 days ago,
with 900 ETB of Monthly not used.

### Paying in parts

A member can agree with the desk to pay what they owe on a membership,
training or a class pass in parts (the gym platform's ADR 0077). Each then
lists its parts, with the day each is due and whether it is paid, late, due
today or not due yet, and asks for what is due now: everything late or due
today or, with neither, the next part. **Pay … now** pays that, and **Pay all
of it** the rest too (`{"pay": "due_now"}` or `{"pay": "all"}` on the
`payment-link` call; a link the member left unpaid for the other amount is
replaced). On the last part there is one button.

The home screen shows the first part to pay over everything, from the
dashboard's `next_part`, with **Pay** for what is due now on it. The messages
about parts agreed, due soon, due today and late open what they are for.

In the fake, `0950 50 50 50` pays three things in parts: Quarterly, with
1,300 ETB 3 days late and as much in 27 days; training, 1,000 ETB in 4 days
and 1,000 in 34; and the last 600 ETB of a class pass in 11 days.

### Refer a friend

A member can invite friends (`GET referrals`, the gym platform's ADR 0076).
Profile has **Refer a friend**, only while the gym gives something for it
(`on`). It opens a page with:

- what each side gets, and when. The member's code comes once the friend's
  first plan is paid in full, and is for memberships, training and class
  passes. The friend's comes when the gym registers them, and is for a
  membership.
- the member's invite code, to say at the front desk, and **Share your
  link**, which opens the phone's share sheet with the gym's sign-up page.
  Both can be copied. A gym without a sign-up page has no link (`link` is
  null), so **Share your code** shares the code alone.
- how many friends were invited, how many joined, and the codes earned. The
  API never says which friends.

**See your codes** and the message about a friend who joined open Payments,
where the member's own codes are.

In the fake, Bole Iron Gym gives 300 ETB off and the friend 10% off, and
Kazanchis Fit Club gives nothing. `0960 60 60 60` invited 3 friends: 2
joined, and one of them earned `GIFT-7K2QXM`, 300 ETB off anything.

### Freezing

Members freeze their own membership from the Membership tab, within the freeze
days their plan allows: `POST /me/gyms/{gym}/memberships/{id}/freezes` with the
first and last day (from today, never in the past) and an optional reason. The
plan's end date moves later by as many days. A freeze covering today or coming
shows under the plan with **I'm back** (or **Cancel freeze** before it starts),
and one going on has **I'm back early** on Home. Both call
`…/freezes/{freeze}/end`; the unused days come back. The API checks every rule
and its refusal shows under the day it is about.

Each freeze says whether the member made it in the app or the gym did
(`frozen_in_app`).

In the fake, every Monthly plan allows 7 freeze days. The frozen number has
used 8 of its 10, so it can end its freeze or add a two-day one after it.

### Notifications

The API keeps each member's inbox and pushes through Firebase Cloud
Messaging. A push only carries a type and IDs; tapping it opens that screen,
which loads fresh data, switching gym first when the push is for another of
the member's gyms. One arriving while the app is open shows as a banner.
`PushService` (`lib/core/push/`) is the only code that touches the push
provider: dev builds use `FakePushService`, and real builds get
`NoPushService` until the Firebase projects exist (dev, staging and prod,
one per flavor). The push token goes to the API after sign-in, when it
changes and when the language changes; signing out deletes it.

## Run the front desk app

The front desk app has its own flavors, so it installs next to the member
app. It talks to the same API per flavor:

| Flavor         | App ID               | Name              |
| -------------- | -------------------- | ----------------- |
| `staffDev`     | `com.volt.staff.dev` | Volt Desk Dev     |
| `staffStaging` | `com.volt.staff.stg` | Volt Desk Staging |
| `staffProd`    | `com.volt.staff`     | Volt Desk         |

```sh
flutter run --flavor staffDev -t lib/main_staff.dart
```

Without `-t` the member app is built into the staff flavor, so always pass
both. VS Code has run configurations for all six, and one for the local
backend.

Staff sign in with their phone and password (`POST /auth/tokens`). The app
picks the gym and branch when there is only one and asks otherwise, then
opens on the scanner. Four tabs:

- **Scan** reads a member's QR code (only `GQ1:` codes; others are ignored)
  and sends it once to `check-ins/scan` with a new `Idempotency-Key`. The
  answer fills the screen, green to let in and red with the reason to turn
  away, with what the member owes either way, and goes back to the camera
  after five seconds or a tap.
- **Desk** finds a member who came without their phone by name or phone
  number and checks them in at the branch, with the same answer. A tap on one
  of several shows what else the desk may do for them, and another opens
  their page.
- **Today** lists the branch's check-ins for the day, newest first.
- **Menu** opens the rest, such as **Numbers** and **Notifications**, changes
  the branch and the language, and signs out.

**Numbers.** The gym's figures from the staff dashboard
(`GET /organizations/{gym}/dashboard`), for today or the last 7 or 30 days,
at this branch or every branch: check-ins with the top reasons for turning
away, money and what is owed with the overdue invoices, members and plans sold, leads, the busy hours, and
the members to call, with a button to call each. The API leaves money out
for roles that don't see it, so a receptionist sees no amounts, and
leads for those who don't work with them.

**Cash.** Staff who take cash keep their drawer, and close their count, from
the menu's **Cash** (the gym platform's ADR 0046, 0067, 0068 and 0070):

- **Close my cash:** each branch shows the cash they should have since their
  last count (`GET cash-counts/expected`): the branch's opening float and the
  cash taken, less what was paid out and handed over. They type what they
  counted and see whether it matches, is short or over; a difference needs a
  note, and **Close my cash** sends it (`POST cash-counts`).
- **Pay from the drawer** records cash paid today for the gym (`POST
  expenses`): what it was for, how much, who was paid, a note and a photo of
  the receipt. It comes off the drawer, with a warning when the drawer
  should hold less. **Cash spent** lists the gym's cash expenses (`GET
  expenses?method=cash`), for receptionists only their own from the drawer.
  One recorded by mistake is voided with a reason, by a receptionist only
  until it is counted.
- **Hand over cash** gives cash to an owner, a manager or an accountant, or
  banks it with the bank's reference and a photo of the slip (`POST
  cash-handovers`). Whoever is handed cash gets a message and confirms it,
  once; the giver, an owner or a manager can cancel one until it is confirmed
  or counted. **Handovers** lists them.
- **Counts:** receptionists see their own; owners, managers and accountants
  see everyone's, with a **To check** filter. Owners and managers tap one to
  mark it checked with a note (`POST cash-counts/{id}/check`). Telebirr, CBE
  Birr and transfers aren't counted.

The API lists the staff only to owners and managers, so receptionists and
accountants hand cash to people handed it before, and make the first
handover to someone new in the staff panel. It doesn't give the staff
member's own id either, so the desk tells the handovers to them by their
name (`GET /me`). Other expenses, the opening float and the money log stay
in the panel.

**Month by month.** Owners, managers and accountants open **Month by
month** from Numbers: the gym's insights (`GET insights/{insight}`, the gym
platform's ADR 0040) for the last 3, 6 or 12 months, at this branch or all.

- **Money:** net taken each month, with totals by plan and by how members
  paid. Accountants see only this tab.
- **Renewals:** each month's ended plans, split into renewed (a new plan
  within 14 days), not renewed and not decided yet, with the rate.
- **Busy hours:** a weekday-by-hour grid shaded by check-ins, with the
  busiest hour.
- **Members:** members at each month's end, new members, and how fully the
  visit packs that ended were used.

The charts are plain widgets, with no chart package. To download the figures
as CSV, staff use the panel.

**Staff messages.** The bell in the top bar counts unread messages and
opens the inbox (`GET /organizations/{gym}/notifications`): online
payments, refunds to make, freezes members made in the app, and the
morning's members to call. Opening one shows it in full and marks it read;
the members to call link to the gym's staff panel. The desk checks every
two minutes and when it comes back to the front. **Notifications** in the
menu sets push and SMS for each topic (`notification-preferences`).
While signed in, the desk registers the phone's push token with
`"app": "staff"`, so it gets staff pushes and never members' ones (the gym
platform's ADR 0035); signing out removes it first, for shared desk
phones. A push arriving shows a banner; a tapped one opens its message.
Real builds have no Firebase yet, so for now they only see the inbox.

**Without internet.** The desk keeps a door list from the gym platform
(`GET door-list`, its ADR 0038): today's and tomorrow's day keys for every
member's QR credential, what each membership allows each date, and each
branch's hours. The app checks the list's Ed25519 signature before using
it and keeps it in secure storage; it downloads a new one when it opens a
branch and every 15 minutes. When a scan can't reach the API, the desk
decides it from the list exactly as the server would (the code, its time,
the day key, a fresh step, the hours, the membership, and how soon a member
may be let in again: the branch's `check_in_again_minutes` in the list)
and shows the usual green or red screen, marked **Decided offline**.
Without a list it says it can't check. The decisions are kept on the phone
and sent to `POST check-ins/offline` once online; Today marks offline
check-ins and those the server would have decided otherwise, to review in
the panel. Desk check-in by search needs the internet. Signing out wipes
the list and the queue.

Staging and prod builds need the gym platform's door list key, so they
refuse a list signed with any other:

```sh
flutter run --flavor staffStaging -t lib/main_staff.dart \
  --dart-define=DOOR_LIST_PUBLIC_KEY=<public_key> --dart-define=DOOR_LIST_KEY_ID=<key_id>
```

Both come from `GET /organizations/{gym}/door-list/public-key` once the
server has `DOOR_LIST_SIGNING_KEY`. Without them (dev builds) the app
fetches the key once and keeps it.

**Taking payments.** A member who owes shows **Take payment** in Desk
search and on their check-in result. The sheet lists everything they owe
on, as their balance counts it: memberships, personal training
(`GET training-packs`), class passes (`GET class-passes`) and invoices
(`GET invoices`), an overdue invoice first. It fills in the amount due and
records it as cash, telebirr, CBE Birr or a bank transfer (`POST
memberships/{id}/payments`, and the same on `training-packs`,
`class-passes` and `invoices`, at the desk's branch; transfers need the
transaction number). Owners, managers and accountants
can also date it earlier. The receipt number shows once recorded. **Text a
pay link instead** opens a Chapa link for the amount and texts it to the
member (`payment-links`, then `sms`), or texts the open one again (`GET
payment-links?status=pending` finds it). The
API's refusals (more than is due, no Chapa account, texted a moment ago)
show where they belong.

**Invoices.** What the gym charges for besides plans, such as a locker or a
lost key (the gym platform's ADR 0071). Owners, managers and receptionists
have **Raise invoice** on the member page: tap charges from the gym's price
list (`GET charges`), or **Something else** for a line with its own price,
with quantities, an optional due date and a note. `POST invoices` raises it
at the desk's branch, the member is told, and the payment sheet opens on it.

The member page lists the member's invoices. Tapping one shows its lines,
what is paid and owed, and who raised it, with **Take payment**; owners and
managers get **Cancel invoice** while nothing is paid on it (`POST
invoices/{id}/cancel`, with a reason). **Invoices** in the menu, and **See
invoices** on Numbers, list everyone's at the branches the staff member
works at, opening on the overdue ones. Repeating invoices (ADR 0072) are set
up in the staff panel; those they raise are marked.

**Group classes.** **Group classes** in the menu lists a day's classes at
the desk's branch, today first (`GET group-classes`, the gym platform's ADR
0055), with their trainer, places taken and waiting list. Opening one shows
its members (`GET group-classes/{id}`):

- **Before it starts:** **Book a member** finds one by name or phone (`POST
  …/bookings`); on a full class they join the waiting list. The ✕ by a
  member gives up their place (`POST class-bookings/{id}/cancel`), and the
  desk is told who on the waiting list got it. Too late to be free, it asks
  whether to charge the fee (see **Late fees**).
- **Once it has started:** **Came** or **No-show** for each member (`POST
  class-bookings/{id}/mark`), which can be changed, and **Mark the rest
  no-show**. The buttons show by themselves when the class starts.
- **Cancel class**, for owners and managers, asks why and tells the members.

A trainer sees and runs only the classes they teach; accountants look
without changing anything. Adding classes, changing them and the weekly
timetable stay in the staff panel. A message about a class left without a
trainer opens that class, and its topic is in the notification choices.

**Late fees.** A gym may charge for cancelling late and for not coming, at
classes and training sessions (the gym platform's ADR 0087). When the desk
gives up a place or cancels a session, the app first loads it again, as it
may have got too late with the page open. If it has a `cancel_fee_now`, the
question has a switch, **Charge the late cancel fee**, on to start with. The
answer goes along as `charge_fee`; leaving the fee off is written in the money
log. A charged one is an invoice raised by itself, which its sheet says.

Members marked as not coming are charged about an hour later, unless marked as
having come by then. The API doesn't tell staff what each place or session
costs, so a started class says "up to" its branch's fee (`GET
branches/{id}/rules`), and marking a session a no-show says there may be one.

**Class passes.** For classes a member's plan doesn't include (ADR 0057).
**Sell class pass** is on the member page, and on a booking refused because
of the member; there, the class is booked as soon as the pass is sold. The
sheet lists the passes on sale at the branch (`GET class-pass-types`), one
that covers the class chosen first, with a promo code or an owner's or
manager's discount as for plans, and the payment sheet follows (`POST
class-passes`). The member page lists the member's passes with the classes
left to book (`GET class-passes?member_id=`, not for trainers); one can be
paid, and owners and managers can cancel it with a reason.

**Personal training.** **Personal training** in the menu (the gym platform's
ADR 0052) has two tabs. **Sessions** shows a day's sessions, today first
(`GET training-sessions`), under those members asked for in the app and
above those of the last two weeks nobody marked:

- **Asked for in the app:** **Confirm**, or **Decline**, which tells the
  member to ask for another time.
- **Once it has started:** **Mark done** or **Mark no-show**. Either uses a
  session and can't be taken back, so the desk asks first. The buttons show
  by themselves when the session starts.
- The ✕ cancels a session, which goes back to the training, and asks about
  the fee when it is too late to be free (see **Late fees**).

**Members' training** lists the training running or still to start (`GET
training-packs`). A training opens from there, from a session, from the
member page or from a message. It shows the sessions used, booked and left,
what is paid and owed, and every session. **Book a session** takes a length,
a day and one of the trainer's free times (`GET
training-packs/{id}/free-times`, ADR 0054), and books it straight away; the
member is told. What is owed can be paid there, and owners and managers can
cancel the training with a reason.

**Sell training** is on the member page: a package on sale at the branch, a
trainer, the first day and the price, as for class passes, and then the
payment sheet (`POST training-packs`). Owners and managers choose from every
trainer at the branch (`GET staff`). The API lists the staff to nobody else,
so receptionists choose from the trainers with training, or a class in the
next week, at the branch.

The clock at the top of that page opens **Trainer hours**: the week a trainer works,
which owners and managers set (`PUT trainers/{id}/hours`), and their time
off ahead. Adding time off says first how many sessions it cancels. A
trainer sees **My hours**, and adds their own time off, except where the gym
plans shifts: there they ask for it, and an owner or manager answers (see
Time off and swaps below).

Trainers see only their own training, without its money, and book, mark and
answer its sessions; accountants look without changing anything. The API
doesn't say which branch a session is at, so staff of several branches see
the sessions of all of them. Messages about a session asked for or cancelled
in the app, and about a new client, open the training, and **Personal
training** is in the notification choices. The packages, trainers' pay and
refunds stay in the staff panel.

**Members' progress.** Trainers, owners and managers see the same progress as
the member does in their app (the gym platform's ADR 0074), from the member
page or **See their progress** on a training: the latest of each measure, the
BMI, goals, a chart and every day measured, with who recorded it (`GET
members/{id}/progress`, `…/measurements` and `…/goals`). They record
measurements (`POST members/{id}/measurements`), set goals (`POST
members/{id}/goals`) and stop them (`POST progress-goals/{id}/stop`); a
measurement that reaches a goal marks it, and the API tells the member.

This is health data, so the API gives it to owners, to managers for members
of their branches, and to trainers only for members they have training with
that isn't cancelled. For anyone else, and for receptionists and accountants
always, the member page leaves it out. Owners and managers can delete any
measurement (`DELETE measurements/{id}`), trainers those they recorded: `GET
/me` doesn't tell a trainer's staff id, so the app takes it from their own
training with the member. The page, its sheets and the demo's rules are in
`core/progress/` and `core/network/fake_progress.dart`, shared with the
member app.

**Shifts and clocking in.** At a gym that plans shifts (the gym platform's ADR
0079), all staff have **My shifts** and **Staff in now** in the menu:

- **Clock in and out:** the clock in the top bar, or the button on My shifts,
  asks for the 4 digits the screen at the branch shows (`POST clock-in` and
  `POST clock-out`). The clock is there only while a screen at one of their
  branches shows the code, or they are in, and is green while they are (`GET
  clock-in`). The branch is their shift's, or else the one the desk is at,
  and they can choose another. Without a shift their time counts as extra.
  The code changes every minute, so it is never kept or sent later: clocking
  in needs the internet. After five wrong codes the API makes them wait ten
  minutes. When the answer gets lost, the desk asks whether they are in, and
  says so if they are.
- **My shifts** lists the next four weeks, or the last two months with how
  each went: late, left early, missed, when they came and went, and who they
  swapped with (`GET my-shifts`). Under them is what they worked each month
  (`GET staff-hours/mine`), with the times they forgot to clock out, which an
  owner or manager corrects.
- **Staff in now** lists who is clocked in at their branches (`GET
  staff-in-now`). Owners, managers and accountants also see who hasn't come
  for a shift going on.

A message that someone changed their shifts opens My shifts from that day.
One that somebody is late, for owners and managers, opens Staff in now, where
a tap on them opens their week on the rota. **Shifts** is in the notification
choices. Setting up the screens stays in the staff panel.

**The rota and hours worked.** Owners, managers and accountants also have
**Rota** and **Hours worked** in the menu (the gym platform's ADR 0079).
Accountants only look:

- **Rota** shows a week at a time who works on each day, who has time off and
  who isn't working, at one branch or all of theirs (`GET rota`). Shifts are
  made four weeks ahead.
- **A person's week** is a tap away, and changed there. **Set week** sets the
  hours they usually work, the weekdays that are alike together (`PUT
  staff/{id}/week`). A single day can differ (`PUT staff/{id}/shifts`), and
  the change be undone (`POST shifts/{id}/undo`). Hours that end earlier than
  they start run into the next morning. **Add time off** takes their shifts on
  those days away, and removing it brings them back (`POST
  staff/{id}/time-off`, `DELETE staff-time-off/{id}`).
- **What has passed:** a shift they weren't needed for is taken off the rota,
  so it no longer counts as missed or late (`POST shifts/{id}/take-off`), and
  one they worked without clocking in gets a time by hand.
- **Trainers'** shifts follow their Trainer hours and time off, so their week
  has a button to those instead.
- **Hours worked** adds up a month for each person: worked, shifts, extra
  time, times late and left early, shifts missed, and how many times are to be
  checked (`GET staff-hours`).
- **When staff came and went** lists every time, the latest first (`GET
  clock-ins`): all, to check, still in, by hand or removed, for one person,
  branch or month. Owners and managers correct one, remove one made by
  mistake, or record one for somebody who couldn't clock in (`PATCH
  clock-ins/{id}`, `POST clock-ins/{id}/remove`, `POST clock-ins`), always
  with a reason. What it was before stays with it, and who changed it.

Managers change the staff they manage and themselves, but nothing of their own
that has passed. The API doesn't say whom they manage, so the desk takes it
from the days of leave, which it gives a manager for just those (`GET
leave`). At a gym finishing with shifts, what has passed can still be
corrected, but nothing is planned or recorded. A file of the hours, and after
how many minutes someone counts as late, stay in the staff panel.

**Staff pay.** At a gym with staff pay (the gym platform's ADR 0080), all
staff have **My pay** in the menu, and owners and accountants **Staff pay**:

- **My pay** lists the months they were paid for, each with its payslip line
  by line, and says how much of an advance is left to give back (`GET
  my-pay`).
- **Their bank account** (ADR 0086) is on the same page: the one pay goes to,
  one that waits for an owner, or why the last was refused (`GET
  my-pay/account`). They choose the bank and type the number twice (`PUT
  my-pay/account`). The account before it stays in use until an owner
  confirms the new one; an owner's own is used at once. Removing it asks
  first (`DELETE my-pay/account`).
- **Staff pay** shows a month at a time, at one branch or all of theirs: the
  totals, whose pay is being prepared, waits, is approved or paid, what to
  look at first, and whose pay isn't set (`GET staff-pay`).
- **A person's month** is a tap away: what counts, what is only suggested and
  so doesn't, and who sent and approved it (`GET staff-pay/{id}`). An owner
  approves just the amount they were shown (`POST staff-pay/{id}/approve`):
  if it changed meanwhile, nothing is approved and the page loads again. When
  the gym takes more than a third off, they first tick that the person agreed
  in writing.
- **Mark paid**, for owners and accountants once it is approved, records how
  and when it was paid (`POST staff-pay/{id}/mark-paid`). The API adds an
  expense that names nobody; it shows among the cash spent when it was paid in
  cash, and can't be voided there. No money is sent from the desk.
- **Bank accounts to confirm**, for owners, shows each new account beside the
  one it replaces, to confirm or to refuse with a reason (`GET pay-accounts`,
  `POST pay-accounts/{id}/confirm` and `/refuse`).

Managers see only their own pay. A gym finishing with staff pay still approves
and pays, but takes no new bank account. Messages open the month to approve,
the accounts to confirm, the payslip or My pay, and **Pay** is in the
notification settings. Nothing of pay is kept on the phone. Setting what
someone is paid, preparing a month, deciding on suggestions, advances, sending
back, undoing a payment, bank files and printing stay in the staff panel.

**Time off and swaps.** At those gyms the menu also has **Time off and
swaps** (the gym platform's ADR 0085), and My shifts says how much annual
leave they have left (`GET leave/mine`):

- **Asking for time off:** annual, sick, unpaid or other leave, for a day or
  more (`POST leave-requests`), from My shifts, a trainer's My hours or the
  list. The request then says what it takes: the working days, the shifts and
  the annual days left after it. Until it is answered they can take it back.
  Their shifts stay as they are until it is approved. When the answer to
  asking gets lost, the list loads again, so they see whether they asked.
- **Answering:** owners and managers open a request to see also what it does
  to the gym: annual days beyond what there is, training sessions that are
  cancelled, classes that need another trainer, and who else is off then.
  They approve it, or refuse it with a note the person sees. None of it stops
  them approving.
- **Swapping:** **Swap** on a shift to come asks a colleague with the same
  role to take it, exchanges it for one of theirs, or offers it to everyone,
  and the first to agree gets it (`GET shifts/{id}/colleagues`, `POST
  shift-swaps`). The colleague agrees or declines, and then an owner or
  manager approves it, which changes the rota. A shift in a swap says who it
  waits for. Trainers don't swap shifts: theirs follow their hours.
- **Days of leave**, for owners and managers, lists what everyone they manage
  took and has left in a leave year (`GET leave`), and sets
  someone's days for every year, or extra days for that one (`PUT
  staff/{id}/leave`).

The API decides who may do what: the desk only leaves out what a role never
does, and shows a refusal in the API's words. Messages about time off open
the request, and those about swaps open the list with that swap first. At a
gym finishing with shifts, what was asked can still be answered or taken
back, but nothing new can be asked.

**The desk shop.** **Shop** in the menu (the gym platform's ADR 0073) sells
water, protein bars, towels and the like, for everyone but trainers.

- **Sales** lists them, the newest first (`GET shop-sales`), with
  **Walk-ins** and **Voided** beside it.
- **Sell products**, there and on the member page, takes products from the
  desk's branch, each with how many are left (`GET stock`), and who buys: a
  walk-in, or a member found by name or phone. It is paid now in cash or by
  transfer, or put on an invoice for a member to pay later, with a due date
  if there is one (`POST shop-sales`). Cash goes in the seller's drawer.
- A sale opens with what was sold and its receipt or invoice. Owners and
  managers void one with a reason (`POST shop-sales/{id}/void`), which voids
  its payment or cancels its invoice, and puts the products back.
- **Stock** shows how many of each product are left at each branch, and which
  are **Running low**. **Receive delivery** adds what came in at the desk's
  branch (`POST stock/deliveries`). Owners and managers **Count** a product
  (`POST stock/counts`), and see how many are missing.

Accountants look without changing anything. Numbers shows what the shop took,
of the money taken, and how many products run low. The products themselves,
with their prices, the stock ledger and the reports stay in the staff panel.

**Leads and free trials.** **Leads** in the menu (the gym platform's ADR
0075) are people who asked about joining, for owners, managers and
receptionists: those at their branches and those who named none. It opens
on those **To follow up today** (`GET leads?due=1`), the longest waiting
first, with **Open**, **On trial**, **Joined** and **Lost** beside it; a
name or phone looks through all of them. A lead opens from there or from a
message about an online sign-up.

- **Add lead** is at the top, and under Desk search, with what was typed (`POST
  leads`). It takes a name, a phone, what they want, where they came from, the
  member who sent them, a branch or **Not sure yet**, and the day to follow up.
  A phone that already has a lead is added to that lead's history, and a lost
  lead is reopened.
- **Log a call or note** keeps what they said and the next day to follow up
  (`POST leads/{id}/notes`). A call or visit makes a new lead **Contacted**.
- **Start trial** gives them a plan for trials from today at the desk's
  branch (`POST leads/{id}/trial`): they become a member, whom the desk and
  the door let in. It shows when the gym has such a plan, and a phone gets
  one trial, ever. **Sell a plan** leaves those plans out.
- **Register and sell a plan** opens the member with their phone, or the
  form for a new member filled in with the lead's details. Once a plan is
  sold, the API marks the lead **Joined** by itself.
- **Follow-up** changes the day (`PATCH leads/{id}`). Owners and managers
  also choose who follows the lead up; the API lists the staff to nobody
  else. **Change details** changes the rest, but not the phone: another
  number is another lead.
- **Mark lost** asks why, and **Reopen** takes it back.

Numbers shows the period's new leads, trials and joined, and **Online
sign-ups** is in the notification choices. The API has no route to text or
erase a lead, so those stay in the staff panel, with the CSV and the link of
the gym's sign-up page.

**Selling plans.** Every member in Desk search has **Sell a plan**, and a
member turned away for an ended plan, no plan or used-up visits gets
**Renew** on the result. The sheet lists the gym's plans (`GET plans`) with
their price, length and branches, marks the current one, and starts the new
plan on the member's first free day unless staff pick another (owners and
managers may pick a past day). A promo code applies, or owners and managers
type a discount ("500" or "10%") with a reason. Selling calls `POST
members/{id}/memberships`; the member pays the lowest of the plan's price,
their discount group's and the promo code's, which the payment sheet then
shows as due. A clashing start day, an unknown code and the other refusals
show under their field.

**New members.** Owners, managers and receptionists see **Add member** under
Desk search. The form starts from what was typed (digits go in the phone,
anything else in the name) and asks for the full name and phone, with optional
gender, date of birth, message language, email and an emergency contact (both
halves or neither). It sends `POST members` with the desk's branch as home
branch; Ethiopian mobiles go as E.164. A phone another member has comes back
with **Find them instead**. Once added, the desk takes their photo, sells a
plan and takes the payment in one go, or does it later.

**The member page.** Tapping a member found in Desk search, or **Member
page** on a check-in result, opens everything about them in one place:

- **Header:** their photo (tap to take or remove), phone (tap to call),
  status and plan, discount group, what they owe, and when they joined.
- **Actions:** **Check in**, **Take payment**, **Sell a plan**, **Sell
  training**, **Sell class pass**, **Sell products**, **Raise invoice** and
  **Membership**, as their role allows.
- **Lists:** every membership with its freezes, their personal training,
  their latest progress (for those who may see it), their class passes, their invoices, their payments and what each was for
  (`GET payments?member_id=`, not for trainers) and their visits (`GET
  check-ins?member_id=`), each 25 at a time with **Load more**.
- **Details:** gender, birthday, email, emergency contact and message
  language.

Each part loads on its own, and the page reloads after every action.
**Edit**, for owners, managers and receptionists, opens the add-member form
filled in, plus their home branch (`PUT members/{id}`, every field sent, so
an emptied one is cleared). Changing the phone warns that the member signs
in with it, and another member's number comes back with **Find them
instead**.

**Changing plans.** **Change plan**, in a member's **Membership** sheet (the
gym platform's ADR 0078), is for owners, managers and receptionists. They
choose a plan and its price, as for a sale, and see what it comes to before
making it (`GET memberships/{id}/plan-change`): the part of the old plan not
used and what it is worth, the new plan's days, what comes off its price,
what is left to pay or to give back, and any booked classes the new plan
leaves out. The sum is asked for again whenever the plan or the price
changes, and the change can't be made without one. Making it (`POST`) goes
on to the payment.

A cheaper plan can leave money to give back. Only owners and managers make
such a change; they or an accountant then record the money given (`POST
memberships/{id}/refunds`), there or later from the old plan on the member
page. Cash comes off their drawer. Refunds on a cancelled membership are
still made in the staff panel.

**Paying in parts.** What a member owes on a membership, training or a class
pass can be paid in parts (the gym platform's ADR 0077). It is agreed in
**Take payment**, so also right after a sale: **Agree parts** asks how many,
fills in equal parts, and lets each day and amount be changed until they add
up to what is owed (`POST …/{id}/agreement`), with a note for the staff. One
part will do once something is paid. The API tells the member, and reminds
them around each date. From then on the payment sheet lists the parts and
asks for what is due now first.

Owners, managers and receptionists agree parts. Receptionists keep to the
gym's limits (`GET settings`), 3 parts within 30 days unless the gym set
others in the staff panel, and leave new dates to an owner or manager once a
part is late. Only owners and managers end an agreement, with a reason
(`…/agreement/end`); the money stays owed, with no dates.

What is late shows on the answer to a check-in, which still lets the member
in, with **Take payment** for it; on the member's page; and under **Owed** in
Numbers for the roles that see money.

**Refer a friend.** Every member has an invite code to give friends (the gym
platform's ADR 0076). **Sent by**, on the form for a lead and the one for a
new member, says which member sent them: found by name or phone, or by the
code itself (`referred_by_member_id` or `referral_code`). A lead's sender
stays with them when they are registered. What the API refuses shows under
the field: a code nobody has, someone naming themselves, or a friend who
already had a plan.

A member's page has their invite code to copy, who sent them, how many
friends they sent and how many joined, and the codes they earned. It shows
while the gym gives something for a friend (`GET settings`), or once there is
a friend or a sender to show. **Set who sent them** is there for owners,
managers and receptionists until the member's first plan (`PATCH
members/{id}`); the first one recorded stays. What the gym gives, and the
report of who sent whom, are in the staff panel.

**Freezing and cancelling.** Owners, managers and receptionists see
**Membership** on each member in Desk search. It lists the memberships that
run or are still to come, with their freeze days used and any freeze now or
coming. **Freeze** asks for the first and last day (from today; a past day
only for owners and managers) and a reason, shows the new end date, and
keeps receptionists within the plan's freeze days (`POST
memberships/{id}/freezes`). **End freeze** stops one that started, and
**Remove freeze** drops one still to come (`…/freezes/{freeze}/end`).
Owners and managers can also **Cancel membership** with a reason (`…/
cancellation`); any refund is made in the staff panel. A member turned away
as frozen gets **End freeze** on the result. Accountants see none of these,
nor Sell a plan or Renew, as the API allows them none.

**A gym that left.** A gym closed for good answers `403 GYM_CLOSED`: the
banner says it has left the platform, and its offline scans are dropped, as
the API allows (ADR 0048).

**What a gym doesn't have.** `GET settings` says for each part of the
platform whether the gym's `package` has it (the gym platform's ADR 0081 and
0082): `included`, `finishing` or `not_included`. What isn't included is left
out of the menu, the member page, Numbers and the message choices. What is
finishing shows what is there, without the buttons that sell, add or record
something new: training sold is still booked, open invoices are still paid
and leads still followed up. The app asks when it opens a gym, and again when
the API refuses something with `403 NOT_IN_PACKAGE`, whose message it shows.
Adding a member past what the plan allows shows the API's message too (`403
PACKAGE_LIMIT`). In dev builds the menu's **Fewer features (demo)** switch
tries it.

**Inside now** on Numbers is about how many members came in lately (ADR
0050): during the branch's own `inside_minutes`, from `GET
branches/{id}/rules`, which the card says. For all branches it lists each,
without the minutes, which may differ. A **Turned away at the
door** message opens that member's page, and its topic is in the
notification choices. On a member's page owners and managers get **Member's
data**, the ZIP of everything the gym holds about them, to hand over.

**A paused gym.** `GET /me` marks a gym the platform paused, and its routes
then answer `403 GYM_PAUSED`. The gym chooser marks it **Paused**, every tab
shows a banner to contact the platform, and failed calls show the API's
message. The banner follows the inbox and Today, which reload every few
minutes, so it goes once the gym is back. Scans decided offline stay on the
phone and are sent then. In dev builds the menu's **Pause the gym (demo)**
switch tries it.

**Members' photos.** The scan and desk results show the member's photo
large, so the desk can see the person is the member; desk search and Today
show it small (`photo_url`, the gym platform's ADR 0036). At the desk,
tapping a member's photo or initials in search opens **Take a photo**
(`PUT members/{id}/photo`, from the camera) and **Remove photo**
(`DELETE`); a photo the API refuses shows its reason. The photo is kept at
every gym where the member's number is registered. Its link works for 10
minutes, so the app shows it when it loads and never stores it; offline,
the door list's photos are shown.

**The camera.** Scanning needs a phone or tablet with a back camera; the
app asks for the camera permission the first time and says so if it was
refused (allow it in the phone's settings). An emulator's virtual camera
works for trying it. Only the staff flavors ask for the camera: the member
flavors' manifests remove the permission, and CI checks both APKs for it.
On iOS, `Info.plist` has the camera description.

### Fake front desk

Dev builds answer the staff calls from `lib/staff/fake_front_desk.dart`, in
the API's shapes, as the member app's fake does
(`--dart-define=FAKE_BACKEND=false` uses the real API).

| To try                          | Phone           | Password   |
| ------------------------------- | --------------- | ---------- |
| Demo Gym, both branches         | `0911 00 00 01` | `password` |
| Two gyms (Demo Gym, Bole Fitness) | `0911 00 00 02` | `password` |
| Accountant at Demo Gym (can't add members) | `0911 00 00 03` | `password` |
| Trainer at Demo Gym (Dawit, who trains Meron and teaches Spinning) | `0911 00 00 04` | `password` |
| Evening receptionist at Demo Gym (Liya, to swap shifts with) | `0911 00 00 06` | `password` |
| Wrong password                  | any of these    | anything else |

| Scanned code                    | Answer                                  |
| ------------------------------- | --------------------------------------- |
| any `GQ1:` code                 | Hana Girma let in                       |
| a `GQ1:` code containing `EXPIRED` | Tigist Haile turned away, plan ended |
| a `GQ1:` code containing `OWES` | Abebe Kebede let in, owing 1,000 ETB    |
| the same code twice             | turned away, code already used          |

The menu's **No internet (demo)** switch makes every call fail, so the
desk decides from the fake's signed door list (Abebe let in, Tigist's plan
ended, Hana with one visit left at Main Branch); turn it off and the scans
are sent.

Each gym's inbox starts with one unread message of each kind (Dawit's also
has a session asked for, but no online sign-up, which only those who work
with leads get; the owner's has cash to confirm, a receptionist who is late,
time off to answer, a swap and staff pay to approve and a bank account to
confirm, the receptionist's a changed shift, an exchange to answer and a
payslip, and Dawit's a refused bank account), and the choices start with push
on and SMS off.

Every screen of Demo Gym shows the clock-in code `4821`. The receptionist
works 08:00 to 16:00 but Sundays and hasn't clocked in today; they were late
yesterday, and the owner changed the day after tomorrow. Dawit's shifts
follow their hours, and Sara is in at Bole Branch. The owner and the
accountant have no shifts. On the rota, the receptionist missed a shift 6
days ago. Among the times, one of theirs from 8 days ago is to be checked, as
is one of Sara's from 3 days ago that nobody knows the end of; one was
corrected and another recorded by hand, and one of Dawit's was removed. With **Fewer features (demo)** on, the gym has
none, and Dawit adds their own time off. Liya works 16:00 to 22:00 on
Mondays, Wednesdays and Fridays and 08:00 to 16:00 on Sundays.

Pay for last month waits for the owner: the receptionist's, with an advance
taken back, and Dawit's, with a suggestion nobody decided on. Liya's is
approved, to be marked paid, and the accountant's is paid, as is everyone's
for the month before. This month is being prepared, with more than a third of
Liya's taken off. Pay isn't set for the owner and Sara. Pay goes to an account
of the receptionist's and one of Liya's, who entered another for the owner to
confirm; Dawit's was refused.

Dawit has asked for 2 days off from the day after tomorrow, with 1 annual day
left: it cancels a session and leaves two classes without a trainer, and Liya
is off on the second of them. Everyone has 16 annual days a year, but Sara 20,
and Dawit 2 extra this year; the accountant took one too many. Four swaps are
there: one approved, one the owner is to approve, an exchange Liya asked the
receptionist for, and a shift Liya offers to everyone.

Numbers counts the check-ins made in the fake; the owner sees money, the
two-gyms receptionist doesn't.

At the desk, search finds Abebe (owes 1,000 ETB), Tigist (turned away, plan
ended), Hana, and Meron, whose plan is paid but who owes 3,050 ETB on
training, a class pass and two invoices, INV-9 overdue. The price list has a
locker, a towel and a day guest. Every day at Main Branch has Yoga at 07:00
(Abebe and Hana), Spinning at 18:00 (Meron) and Zumba at 19:30, full with
Meron waiting; tomorrow's Yoga is cancelled. Cancelling a class less than 2
hours before costs 50 ETB and a session less than 12 hours before 150; marking
a no-show charges nothing here. Spinning is only in the 3 months
plan, so anyone else needs a class pass: a drop-in (250 ETB), 5 classes
(1,000 ETB) or 10 Spinning (1,800 ETB, Main Branch only). Meron has 3 of 5
classes left. Meron also trains with Dawit, 4 of 10 sessions left to book:
yesterday's session and today's at 08:00 are to be marked, one is booked for
tomorrow at 16:00, and one the day after was asked for in the app. Hana has 5
sessions with Sara, one of them today at 17:00. Dawit has measured Meron
twice and the owner once, and Meron weighed 81.5 kg at home, on the way from
84 to a goal of 78: recording 78 or less reaches it. Signed in as Dawit,
Meron's progress shows and Hana's doesn't. Dawit works weekdays 07:00
to 11:00 and 15:00 to 19:00 and Saturday mornings, with three days off in
three weeks; Sara has no set hours. The packages are 5 sessions (3,000 ETB)
and 10 (5,000 ETB). Nobody has a photo until one is taken; the fake keeps it
until the app restarts and refuses one over 5 MB. Abebe's 1,000 ETB can be
paid a bit at a time, with receipts from 100. Meron pays the 600 ETB
left of the class pass in two parts, as agreed with the owner 10 days ago:
300 ETB was due 3 days ago, and 300 is due in 11 days. Demo Gym has Chapa connected, so
pay links work and a second text within 5 minutes is refused; Bole Fitness
doesn't. The plans are Monthly (1,500 ETB), 3 months (4,000 ETB) and 10
visits (1,200 ETB, Main Branch only); `VOLT10` takes 10% off. Trial day, a
free day, is only for leads. Two leads are to follow up today: Selamawit,
who signed up online, and Rahel, sent by Meron (invite code `MRN7K2`), whose
trial day was yesterday. Yared is to be called tomorrow, Hana joined, Kaleb is lost (too
far from home), and Lidya asked at Bole Branch, so the receptionist doesn't
see them. Selling
Tigist a plan lets her in again. For Cash, the drawer at Main Branch starts with a float of 500 ETB. The owner
took 2,000 ETB since their last count and the receptionist 1,500, of which
they handed the owner 1,000 this morning, for the owner to confirm. Cash
taken at the desk adds to it, and yesterday's two counts are there: the
receptionist's 50 ETB short and not checked, and the owner's, checked. The
links to receipts and slips lead nowhere in the fake. The shop at Main Branch
has 22 waters (25 ETB), 9 protein bars (120 ETB), 12 sports drinks (60 ETB)
and one gym towel (350 ETB), which runs low; Bole Branch has 10 waters.
Yesterday a walk-in bought two waters, and a sports drink was brought back.
Month by month comes from fixed figures that grow each month, about half
of them at one branch; the receptionist gets none and the accountant only
money. Every plan has 7 freeze days; Hana has a
3-day freeze next week. The demo members' plans run from days counted from
today, and changing one has the API's sums: 919 ETB of Hana's Monthly isn't
used, and Meron, who paid 4,000 ETB for 3 months, gets 609 ETB back when
changed to Monthly. Members added at the
desk are kept until the app restarts; Abebe's number (0911 234 567) is taken. Today starts with two earlier check-ins at Main Branch and
lists every one made since; the fake forgets them when the app restarts.

To scan for real, run a staging build of each app and point the desk at the
member app's QR, signed in as a staff member of the demo gym.

## Test

```sh
flutter analyze
flutter test
```

**In Amharic.** `test/app/amharic_tour_test.dart` and
`test/staff/amharic_tour_test.dart` walk every screen and sheet of each app in
Amharic on a 360 × 780 phone, at normal and at 1.3× text, and fail on any text
that overflows (`test/support/layout_errors.dart` collects them, naming each
screen). A new screen joins its app's tour. A tap that misses fails the test,
so a tour can't skip a screen without saying so. `startApp` and `startDesk`
take `language: 'am'` and `textScale:` for any test that needs them.
`test/core/localization/amharic_messages_test.dart` checks that both languages
have the same messages and placeholders, and that none is left in English. One
Amharic word per idea: ዕቅድ plan, አባልነት membership, ክፍያ payment, ማቆም (የማቆሚያ ቀናት)
freeze, ቅርንጫፍ branch.

## Structure

```
lib/
  main.dart     the member app
  main_staff.dart the front desk app
  app/          the member app's widget, router, startup
  core/         shared by all features; never imports from features/
    auth/         session token, profile and session state
    config/       environment per flavor
    design/       theme, brand colours and shared widgets
    device/       app version, install ID, device name
    errors/       Failure types and their messages
    fees/         until when a booking is free to cancel, and what it costs later
    localization/ language choice
    money/        amounts in minor units and their formatting
    network/      ApiClient, interceptors, error mapping, fake backend
    progress/     body measurements and goals, for the member and the desk
    push/         push provider, permission and token sync
    storage/      secure storage (secrets) and preferences (settings)
    tenant/       selected gym
    time/         clocks, server time, dates and the Ethiopian calendar
  features/     one folder per business feature: presentation/, domain/, data/
    access/       the rotating QR (GQ1) and its credential
    attendance/   visit history
    auth/         phone and SMS code sign-in
    gyms/         choosing a gym
    home/         the plan's dial, what is next and this week's visits
    membership/   the plan
    notifications/ inbox, push handling and notification settings
    onboarding/   welcome pages
    payments/     plans, invoices, receipts and Chapa checkout
    profile/      account, settings, signed-in devices
    progress/     the member's own progress page and its row on Home
    referrals/    refer a friend
    shell/        tabs and navigation bar
  staff/        the front desk app, laid out the same way
    app/          app widget, router, tabs
    core/         the desk's session: who is signed in, at which gym and branch,
                  what the gym has of the platform, and its branches' numbers
    features/     auth, gym (gym and branch), scan, desk (search), today, menu
                  and the rest it opens
    fake_front_desk.dart
  l10n/         English and Amharic strings (ARB) and generated code
```

## Conventions

These follow the team's mobile architecture doc, with three deliberate changes:

- **Two apps, one package.** The front desk app lives in `lib/staff/` with its
  own entry point and flavors, and shares `core/` with the member app. Keep
  `core/` free of feature and staff imports, so it can move into a shared
  package later without changes.
- **No use-case class per action.** Controllers call repositories directly.
  Add a use case only when an action coordinates several repositories.
- **No Drift yet.** SQLite arrives with the scanner's offline outbox
  (Phase 7). The member app caches recent responses as JSON until then.
- **No code generation yet.** DTOs are parsed by hand with Dart 3 patterns
  (see `core/auth/profile_json.dart`). Freezed and json_serializable can come
  in when the number of models makes hand-written parsing a burden.

Other rules:

- **Material comes from `material_ui`.** Import
  `package:material_ui/material_ui.dart`, never `package:flutter/material.dart`.
  go_router uses `material_ui`, and two Material libraries in one app don't
  share themes or localizations.
- **API calls go through `ApiClient`.** It adds the agreed headers and turns
  errors into `Failure`s. The API contract (headers, error shape, QR
  algorithm) is in the backend doc shared with the API developer.
- **Secrets go in `SecureStore`**: tokens and QR secrets. Everything else goes
  in `PreferencesStore`. Never log tokens, OTP codes or QR payloads.
- **Per-member data uses keys starting with `user.`** (`userDataPrefix`), in
  either store. Signing out deletes every such key, so a new feature's cache
  or secret is cleaned up without touching the sign-out code.
- **Business dates are `LocalDate`**, never `DateTime`: a membership's end date
  is a calendar day in the gym's timezone. Show dates through `DateText`, which
  follows the member's calendar setting (Gregorian, Ethiopian or both).
- **Time-dependent code reads `clockProvider`** (or `serverClockProvider` for
  QR codes), so tests can fix the date.
- **User-facing text goes in `lib/l10n/*.arb`**, in English and Amharic.

## Design

Both apps look the same: white pages without cards or shadows, where a thin
line parts one row from the next, large numbers, fully round buttons, and one
sign, the dial. Light mode only for V1.

- **The dial** (`Dial`) is a ring of marks that empty as something runs out:
  the days of a plan, the sessions of a training, the places of a class, the
  seconds of a QR code. The marks left are in the brand's colour, or ink at
  the desk.
- **Brand colours come from the gym.** Before sign-in the app is Volt red
  (`#C3203A`) with the Volt logo. After sign-in, `brandProvider` switches to
  the selected gym's `primary_color` and logo. Read colours from
  `context.brand` or the theme, never hard-code a gym's colour.
- **The rest is shared** (`core/design/tokens.dart`): ink, greys and lines,
  green for what went well and brown for what needs a look. There is no red
  for errors, as a gym's own colour may be red.
- **Sizes:** 20 at the sides of a page, 28 between its sections, and at least
  44 for anything to tap. The main button is 54 high, one in a row 44.
- **Reuse the building blocks** in `core/design/widgets/`: `LineRow`,
  `SettingRow`, `OpenRow` and `DetailRow` for rows, `PrimaryButton` and
  `RoundButton`, `SegmentBar` and `PillChoice` to choose, `BigAmount` and
  `StatusText`, `NoticeBlock`, `Paper` for receipts, `DayStrip` for days, and
  `showAppSheet` with `SheetFrame` for sheets.
- **Texts are long in Amharic.** Something at the left and its value at the
  right go in an `EndRow`, which wraps the value instead of cutting it.
- **Navigation:** five tabs with the QR in the middle, since members open it
  at the gym door on every visit; the desk has four.
- **Fonts:** Montserrat for Latin text, Noto Sans Ethiopic for Amharic. The
  icons are a font too, `VoltIcons`, drawn by `tool/volt_icons.py`: add an
  icon there, run it, and commit the font and `core/design/volt_icons.dart`.

### Photos

`assets/photos/` holds stock photos from Pexels, under the Pexels License
(free to use, attribution not required). They are placeholders: Volt's own
photos of its gyms and members should replace them before launch. Each was
cropped and compressed to about 100 KB.

| File | Source |
| --- | --- |
| `onboarding_train.jpg` | [Black man training with dumbbells in gym](https://www.pexels.com/photo/black-man-training-with-dumbbells-in-gym-6455963/) |
| `onboarding_check_in.jpg` | [Person with headphones holding a smartphone](https://www.pexels.com/photo/person-with-headphones-holding-a-smartphone-4162581/), with the app's QR screen drawn on the phone |
| `onboarding_renew.jpg` | [Woman in black hijab lifting dumbbells](https://www.pexels.com/photo/woman-in-black-hijab-lifting-a-dumbbells-7690849/) |
