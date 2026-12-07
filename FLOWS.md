# What every flow covers

Maestro flows for each point of view. `flows/` is read only and always runs. `flows-write/` really changes data and runs only
with `check.ps1 -Writes`, only while the backend uses the test database.

- **Guest**: not signed in.
- **Customer**: `CUSTOMER_EMAIL` / `CUSTOMER_PASSWORD` (repo secrets `TEST_CUSTOMER_*`). Every customer flow is skipped, not failed, while they are empty.
- **Organizer**: `EMAIL` / `PASSWORD`, owns the live trip "Test", has the Trip Manager and the Place Manager.

**None of the new flows has run yet** (Maestro needs a Mac). Expect fixes after the first run.

In the tables: R = read, W = write. "shot" = the state is only screenshotted. "if shown" = the step runs only when the data is there,
so a pass does not prove it happened. "pos" = tapped by screen position or by "first element below", a guess until it has run.

Order: Maestro runs flows in random order. `flows-write/config.yaml` fixes the dependent ones: 11, 53, 54, 56, 57.

Coverage by table rows (one row = one action or a small group of actions):

| POV | Covered | Found | Not covered rows |
|---|---|---|---|
| Guest | 46 | 53 | 7 |
| Customer | 25 | 37 | 12 |
| Organizer | 26 | 38 | 12 |
| Place Manager | 26 | 33 | 7 |

## Guest

| Screen | Action | Flow | R/W | Asserted |
|---|---|---|---|---|
| Intro | page through, skip, allow location | 00-onboarding | R | page titles |
| Intro | replay from Account | 06-account-guest | R | first page title |
| Home | sections, scroll, back to top | 01-home | R | Near you, tabs |
| Home | Surprise me: where, mood, roll, roll again | 20-guest-home | R | rows, Your pick |
| Home | Everything to do sheet | 20-guest-home | R | sheet title (if shown) |
| Home | Near you to map | 20-guest-home | R | shot |
| Home | open a team collection, share it | 20-guest-home | R | shot (pos, if shown) |
| Home | save / unsave a team collection | 50-guest-writes | W | both toasts (if shown) |
| Badges | open from a card, read, back | 20-guest-home | R | title, What it means (if shown) |
| Search | suggestions, results, nothing found, clear, cancel | 21-guest-search | R | headings and messages |
| Search | recent searches, remove | 21-guest-search | R | Recent |
| Explore | search, Filters / Activity / City sheets, open a result | 03-explore | R | sheet texts, place page |
| Explore | sort Popular / Nearest | 22-guest-explore | R | shot |
| Explore | city then area, clear | 22-guest-explore | R | Area in Cairo |
| Explore | find an activity, Open now filter, reset | 22-guest-explore | R | sheet closed, reset gone |
| Map | load, tap pins | 04-map | R | shot (pos) |
| Map | zoom, locate, north | 23-guest-map | R | controls exist |
| Map | Activity and City pills | 23-guest-map | R | sheet titles |
| Map | search a place, its card, directions chooser | 23-guest-map | R | chooser (pos, if shown) |
| Place | open, scroll, map chooser, call sheet | 02-place | R | chooser, call choices |
| Place | share, More, copy link | 24-guest-place | R | Link copied |
| Place | route, all amenities, copy info | 24-guest-place | R | shot (if shown) |
| Place | correction: validation, photo picker cancelled | 24-guest-place | R | Pick what's not right first |
| Place | send a correction | 50-guest-writes | W | thank-you |
| Place | love / unlove, save / unsave | 50-guest-writes | W | save toasts; love is a shot |
| Market | Trips / Chat, All / Verified only, trip page | 05-marketplace-guest | R | labels |
| Market | Where, Activity, Filters, reset, clear | 25-guest-market | R | sheet texts |
| Market | search trips | 25-guest-market | R | shot |
| Market | sign in from the Chat pane | 25-guest-market | R | sign-in sheet |
| Trip | Book and Message ask to sign in | 05-marketplace-guest | R | sign-in sheet |
| Trip | share, report sheet, Open in Maps | 26-guest-trip | R | sheet titles |
| Trip | report the trip | 50-guest-writes | W | thank-you |
| Host profile | open, read reviews, back | 26-guest-trip | R | shot (pos) |
| Trip reviews | report asks to sign in, see all | 26-guest-trip | R | message (if shown) |
| Account | sign-in, sign-up, report, contact sheets | 06-account-guest | R | sheet texts |
| Account | sign up to the SMS code screen (code never entered) | keyboard-code | W (sends an SMS) | shot (pos) |
| Account | appearance Dark / Light / Auto | 27-guest-account | R | shot |
| Account | language to Arabic and back | 06-account-guest | R | Arabic labels |
| Saved | empty, tabs, Find places | 27-guest-account | R | Nothing saved yet |
| My trips | signed out | 06-account-guest | R | sign-in message |
| Report a problem | pick an issue, screenshot picker cancelled | 27-guest-account | R | shot |
| Report a problem | send | 50-guest-writes | W | no send error |
| Contact us | validation | 27-guest-account | R | both messages |
| Contact us | send | 50-guest-writes | W | Got it |
| Arabic | Account, Home, Market, trip | 10-arabic | R | Arabic labels |
| Arabic | Home, Explore, filters, Map, chat, trip, Saved, My trips | 28-guest-arabic | R | Arabic labels |

## Customer

| Screen | Action | Flow | R/W | Asserted |
|---|---|---|---|---|
| Account | sign in; no Trip Manager row | 30-customer-account | R | account, no manager |
| Account | show my ID, copy the code | 30-customer-account | R | sheet, Code copied |
| Account | invite code row, delete-account sheet (never confirmed) | 30-customer-account | R | buttons |
| Account | wrong invite code | 52-customer-saves | W | refusal (if shown) |
| Account | monetize sheet (never sent) | 30-customer-account | R | Send request (if shown) |
| My trips | Upcoming / Past | 30-customer-account | R | shot |
| Tickets | open, close | 30-customer-account | R | empty or ticket |
| Coupons | tabs, open a coupon | 30-customer-account | R | tabs; detail is a shot (pos, if any) |
| Notifications | list, settings sheet | 30-customer-account | R | Push notifications |
| Notifications | a type off and on | 52-customer-saves | W | no save error |
| Notifications | open the booking notification | 56-customer-cancel | R | shot (if shown) |
| Trip | Book sheet (not confirmed) | 30-customer-account | R | Adults, Kids, Total |
| Chat | list | 30-customer-account | R | shot |
| Place | love / unlove, save / unsave, see it in Saved | 52-customer-saves | W | save toast, rest shots |
| Collections | new, remove and add the place | 52-customer-saves | W | all three toasts |
| Collections | public / private, share | 52-customer-saves | W | toasts, share sheet |
| Collections | save / unsave a team collection | 52-customer-saves | W | shot (if shown) |
| Trip | book 1 seat | 53-customer-book | W | You're booked |
| Trip | book again | 53-customer-book | W | refused: already booked |
| Booking | message the organizer | 53-customer-book | W | message in thread |
| Chat | open from the list, send | 53-customer-book | W | message in thread |
| Chat | read the organizer's reply | 56-customer-cancel | R | reply text |
| My trips | see the booking | 53-customer-book | R | Test |
| My trips | cancel the booking | 56-customer-cancel | W | Booking cancelled |
| Arabic | Account, My trips, Notifications, chats, Book sheet | 31-customer-arabic | R | Arabic labels |

## Organizer

| Screen | Action | Flow | R/W | Asserted |
|---|---|---|---|---|
| Account | sign in, Saved, My trips, tickets, notifications, sign out | 07-account-signed-in | R | screens |
| Trip | Book sheet, no national ID step | 08-marketplace-signed-in | R | total, pay line |
| Trip | message the host on the own trip | 11-organizer-chat | W | message in thread |
| Trip | book the own trip | 11-organizer-chat | W | refused: own trip |
| Manager | open, New trip form, leave | 09-host-area | R | no Type field, cover picker |
| My trips | numbers, list | 40-organizer-manager | R | tabs |
| Edit trip | city, destination, dates, time pickers | 40-organizer-manager | R | picker texts; time is a shot |
| Edit trip | cover and video pickers cancelled | 40-organizer-manager | R | shot |
| New trip | empty form refused | 55-organizer-trip | W | Fill every required field |
| New trip | create | 55-organizer-trip | W | Saved, in the list (destination pos) |
| Edit trip | change seats | 55-organizer-trip | W | 0 of 50 seats |
| Edit trip | cancel the trip, open the cancelled fold | 55-organizer-trip | W | Trip cancelled |
| Bookings | pick a trip | 40-organizer-manager | R | shot |
| Bookings | see the customer's booking, reply | 54-organizer-bookings | W | Booked, reply in thread |
| Bookings | see it cancelled | 57-organizer-sees-cancel | R | Cancelled |
| Chat | list, open a thread | 54-organizer-bookings | R | reply in row |
| Reviews | list, report and reply sheets | 40-organizer-manager | R | shot (if shown) |
| Reviews | send a reply, report a review | 54-organizer-bookings | W | Reply sent (if shown) |
| Scan | camera / locked screen | 40-organizer-manager | R | shot |
| Scan | a wrong code | 54-organizer-bookings | W | shot (if shown) |
| Manager account | verification: picker cancelled, validation | 40-organizer-manager | R | highlighted fields (if shown) |
| Manager account | payouts | 40-organizer-manager | R | shot (if shown) |
| Manager account | back to the app | 40-organizer-manager | R | tabs |
| Account | sign out | 09-host-area | R | signed-out card |
| Notifications | organizer type off and on | 54-organizer-bookings | W | shot |
| Arabic | every Manager tab, New trip form | 41-organizer-arabic | R | Arabic labels |

54 and 57 need the customer's booking, so they are skipped with the customer secrets empty.

## Place Manager

Signed in as the organizer account. Whether it already has a place, an active subscription or scan access is not known: a flow
that lacks what it needs only takes screenshots and still passes, so read the screenshots of the first run.

| Screen | Action | Flow | R/W | Asserted |
|---|---|---|---|---|
| Account | open the Place Manager; Trip Manager and back, Place Manager and back, normal tabs return | 58-place-switch | R | tabs, no "Back to 5argny" |
| Add your place | pending state, search with no result, both ways, city and activity sheets, empty form refused | 59-place-add | R | messages (if no place) |
| Add your place | send a "not listed" request | 66-place-add | W | We're reviewing your place (if no place; pos for the activity) |
| Home | greeting, subscription, Renew to Account, setup checklist to My place | 60-place-home | R | greeting, title; buttons if shown |
| Stats | four numbers, 7 and 30 days | 60-place-home | R | each number's label |
| My place | the five rows | 61-place-mine | R | row titles |
| Details | form, bad latitude refused, use current location (not saved) | 61-place-mine | R | refusal (if subscription active) |
| Details | save a field, empty it again | 67-place-mine | W | Saved, field empty on reopen (if active) |
| Hours | days, time sheet | 61-place-mine | R | shot (if active) |
| Hours | close / reopen Sunday and save | 67-place-mine | W | Opening hours saved (if active) |
| Photos | photo and video pickers cancelled, preview, frame editor closed | 61-place-mine | R | page text; the rest if shown |
| Events | list, past fold, day sheet, cover and video pickers cancelled, empty form refused | 61-place-mine | R | Check the highlighted fields (if active) |
| Events | add, edit, cancel | 69-place-events | W | all three toasts (if active) |
| Request a change | the four kinds | 61-place-mine | R | options |
| Request a change | send | 67-place-mine | W | Your request was sent |
| Pricing | list or empty state, empty service and item forms refused, photo and video pickers cancelled | 62-place-pricing | R | refusals (item form if a service exists) |
| Pricing | add two services, rename, reorder, delete both | 68-place-pricing | W | toasts, both gone (if active) |
| Pricing | item without a photo | 68-place-pricing | W | A photo is required (if active) |
| Scan | locked, requested or typed-code screen (camera denied) | 63-place-scan | R | one of the three |
| Scan | a wrong code | 70-place-scan | W | This code can't be used (if access granted) |
| Offers | list, day sheet, empty form refused | 63-place-scan | R | Check the highlighted fields (if access granted) |
| Offers | add, edit, switch off | 70-place-scan | W | toasts, 50% off (if access granted) |
| Account | subscription cards, team contact block | 64-place-account | R | headings |
| Renew | length, payment method, proof picker cancelled, empty amount refused | 64-place-account | R | refusal (if Renew is shown) |
| Account | "Back to 5argny", sign out | 64-place-account | R | tabs, signed-out card |
| Arabic | account row, every tab (or Add your place), back | 65-place-arabic | R | Arabic labels |

There are no reviews, replies or chats in the Place Manager.

## Not covered

| POV | Action | Why |
|---|---|---|
| all | Privacy policy, terms links, Instagram, Website, event Book / Call to book | leaves the app, no chooser to cancel |
| all | pull to refresh, double-tap love, double-tap-and-hold share, drag the views chart | gesture Maestro cannot do reliably |
| all | large text sizes | Maestro cannot set them; walk.sh screenshots one |
| all | "I'm going", ticket, "I can't go", event sheet, offers, menu, photo and video viewers | needs a place with an event, offer, menu or video; no known one |
| all | push notification permission and switch | system permission dialog |
| all | long press on the version line | sends a test crash |
| guest, customer | enter the SMS code, finish sign-up, phone verification | needs the SMS |
| customer | change Adults / Kids on the Book sheet | the + and - buttons are hidden from the accessibility tree |
| customer | rate a trip, edit or delete a review | needs a booking that has ended |
| customer | send the monetize request | creates an application the account cannot withdraw |
| customer | apply a valid invite code, delete the account | one-time or destroys the test account |
| customer | redeem a coupon | the cashier's side; needs a coupon |
| organizer | Call / WhatsApp on a booking | opens the other app at once |
| organizer | confirm or cancel a booking, hide a trip | the app has no such button |
| organizer | first-run setup, send verification documents, upload a cover or video, adjust frame | needs a new account or real files |
| organizer | request scan access, scan a real QR, give the cash | no camera; needs an invitation and a real customer code |
| organizer | edit profile | the app has no such screen |
| Place Manager | send a renewal request, request scan access | one-time and the account cannot withdraw it |
| Place Manager | upload a photo or video, save a menu item (and edit, availability, delete, frame it), event or renewal pictures | needs real files |
| Place Manager | delete or withdraw an existing photo or video | removes media the flows cannot put back |
| Place Manager | check a customer in, use an offer, redeem a coupon, scan a real QR | no camera; needs a real customer code |
| Place Manager | WhatsApp / Call the team | opens the other app at once, there is no chooser to cancel |
| Place Manager | switch between places | needs an account with two places |
| Place Manager | read-only and declined states (inactive subscription, rejected request or renewal) | the account is in one state at a time |

## What writes leave in the test database

- One trip report, correction, problem report and contact message per run.
- One collection "Flow check list <n>" per run (the app cannot delete collections).
- One cancelled booking, one cancelled "Flow check trip", chat messages, and any review reply or report.
- Place Manager: one change request per run, one cancelled "Flow event <n>", one switched-off "Flow offer <n>"; one pending
  "Flow check place" request while the account has no place. A place with no opening hours keeps the form's defaults after 67.
  A run that stops halfway can leave "Flow service ..." headings, a live event or offer, "flowcheck" in TikTok or Sunday flipped.
- One SMS per run from keyboard-code (not a write flow: it already ran with every check).
