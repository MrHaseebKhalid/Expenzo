# Google Play listing

Everything the Play Console asks for, ready to paste. Graphics are in this
folder (see [Graphics](#graphics)). Character limits are Play's.

## Store listing

**App name** (30 max)

> Expenzo: Expense Tracker

**Short description** (80 max)

> Track every expense, set budgets by category, and get reminded before bills.

**Full description** (4000 max)

> Expenzo shows you where your money goes, so you can spend on purpose.
>
> Log an expense in a few seconds, see your month at a glance, and stay inside the budget you set. Your data is saved on your phone and backed up to your account, so a new phone picks up where you left off.
>
> **See your spending clearly**
> • Your budget, what you've spent and what's left, on one screen
> • A breakdown by category: food, transport, bills, shopping, health, entertainment and more
> • Charts of six months of spending against your budget
>
> **Budgets that keep you honest**
> • Set a monthly total and limits for each category
> • Progress bars that turn red as you near a limit
> • Optional alerts when you've used 75%, 90% or all of a budget
> • Each new month starts with last month's budget, so you never set it up twice
>
> **Never miss a bill**
> • Reminders for rent, subscriptions and other payments
> • A notification before each due date, at the time you choose
>
> **Made for everyday use**
> • Works offline and syncs when you're back online
> • Your currency (USD, EUR, GBP, PKR, INR, AED) and date format
> • Export your expenses to a spreadsheet (CSV)
> • Large-text and small-screen friendly
>
> **Private by design**
> • No ads, and no access to your bank, contacts, location or photos
> • Only your signed-in account can read your backup
> • Delete your account and all its data from the app at any time
>
> Expenzo is free. Start with your next coffee.

**App category:** Finance
**Tags (pick up to 5 in the Console):** Budget, Expense tracker, Personal finance, Money manager, Bill reminder

**Contact details:** your developer email (required) and, optionally, a
website such as your portfolio.

## Links

| Field | URL |
| --- | --- |
| Privacy policy | https://github.com/MrHaseebKhalid/Expenzo/blob/main/docs/privacy-policy.md |
| Account deletion | https://github.com/MrHaseebKhalid/Expenzo/blob/main/docs/delete-account.md |

Both pages are public while the repository is. If you'd rather use your own
domain, publish the same two pages on mrhaseebkhalid.com and paste those
links instead.

## App content answers

**Privacy policy:** the link above.

**Ads:** No, the app doesn't contain ads.

**App access:** All functionality needs an account. Give reviewers a test
login. Create one in the app (any email you can open, verify it once), then
enter that email and password under *App access → All or some functionality
is restricted → Add instructions*.

**Content rating questionnaire:** Category *Utility, Productivity,
Communication, or Other*. Answer No to every content question (violence,
sexual content, profanity, drugs, gambling, user interaction/sharing, location
sharing, purchases). Expected rating: Everyone / PEGI 3.

**Target audience:** 18 and over. This keeps the app out of the Families
program, which has extra rules, and matches the privacy policy.

**News app:** No.

**Government app:** No.

**Financial features:** declare *Personal finance: budgeting / expense
tracking*. Expenzo offers no loans, banking, payments, crypto or trading.

**Health apps:** No.

**Advertising ID:** No. The manifest removes the AD_ID permission and turns
off advertising ID collection in Firebase Analytics.

## Data safety form

Answers match the code and [the privacy policy](../privacy-policy.md).

**Does your app collect or share any of the required user data types?** Yes.
**Is all of the user data collected by your app encrypted in transit?** Yes
(Firebase uses TLS).
**Do you provide a way for users to request that their data is deleted?**
Yes, in the app, and through the account deletion link above.

| Data type | Collected | Shared | Optional? | Purposes |
| --- | --- | --- | --- | --- |
| Personal info → Email address | Yes | No | Required | Account management |
| Personal info → Name | Yes | No | Optional | Account management, App functionality |
| Financial info → Other financial info (expenses, budgets, reminders you enter) | Yes | No | Required | App functionality |
| App activity → App interactions | Yes | No | Required | Analytics |
| App info and performance → Crash logs | Yes | No | Required | App functionality (fixing crashes) |
| App info and performance → Diagnostics | Yes | No | Required | Analytics, App functionality |
| Device or other IDs (Firebase app instance ID) | Yes | No | Required | Analytics |

"Shared" is No for all: Google processes the data for us as a service
provider (Firebase), which Play doesn't count as sharing. Data isn't
processed ephemerally. Nothing else is collected: no location, contacts,
photos, files, messages, calendar or web history.

## Release

**Track:** start with *Internal testing* (instant, up to 100 testers), then
*Closed testing*. New personal developer accounts must run a closed test with
at least 12 testers for 14 days before *Production* opens.

**App bundle:** the signed `app-release.aab` from the latest `main` build in
GitHub Actions (artifact `expenzo-aab`). Enroll in Play App Signing when asked
and keep your upload key; CI already checks every build is signed with it.

**Release name:** 1.0.1 (2)

**Release notes** (500 max)

> First release of Expenzo: track expenses, set monthly and per-category budgets, get reminders before bills are due, and see your spending in charts. Works offline and backs up to your account.

## Graphics

| Asset | File | Play's rule |
| --- | --- | --- |
| App icon | `icon-512.png` | 512×512 PNG |
| Feature graphic | `feature-graphic.png` | 1024×500 PNG or JPG |
| Phone screenshots | `screenshots/01…06` | 2 to 8, 1080×1920, ratio ≤ 2:1 |

Regenerate after a redesign with `python3 tool/make_store_graphics.py`
(raw screens live in `raw/`).
