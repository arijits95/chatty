# Chatty

Chatty is a native SwiftUI portfolio chat application. The project is intentionally built as a learning system: every feature should demonstrate clean architecture, testable boundaries, and a practical path from prototype to a real Firebase-backed product.

## Product Goal

The first portfolio release will deliver the core experience expected from a modern chat app:

- Phone OTP authentication and profile setup.
- Real-time one-to-one messaging.
- Group chats.
- Media and file attachments.
- Message delivery/read states.
- Offline local cache.
- Push notifications.
- Search, settings, and polished empty/loading/error states.

Calls, status/stories, true end-to-end encryption, communities, and multi-device sync are planned post-v1 features.

## Architecture

Chatty follows a Clean Architecture shape:

```text
SwiftUI Presentation
        |
Domain Use Cases
        |
Repository Protocols
        |
Local Data Sources + Remote Data Sources
```

The app now has an explicit dependency root in `AppDependencies`. Development and demo builds use a demo repository, while production is reserved for Firebase. Firebase-specific SDK types must stay inside Data/Infrastructure implementations and should not leak into Domain or Presentation.

## Environments

The app supports three environment names:

- `development`
- `demo`
- `production`

If no environment is provided, Chatty defaults to `demo`. The current M0 implementation maps `development` and `demo` to the demo backend and reserves `production` for the Firebase adapter.

## Continuous Integration

GitHub Actions runs the iOS CI workflow on pull requests and pushes to `main`.

Changes that touch only docs (`*.md` files, `docs/`, `.claude/` and `.github/ISSUE_TEMPLATE/`) skip the build. The `Build and test` check then shows as skipped, which counts as passing, so docs PRs merge in seconds. Any other change, including one to the workflow itself, runs the full build and unit tests.

Local equivalent:

```sh
SIMULATOR_NAME="$(xcrun simctl list devices available | sed -n 's/.*\(iPhone [^()]*\) (.*/\1/p' | head -n 1 | xargs)"
xcodebuild test \
  -project Chatty.xcodeproj \
  -scheme Chatty \
  -destination "platform=iOS Simulator,name=$SIMULATOR_NAME" \
  -skip-testing:ChattyUITests \
  CODE_SIGNING_ALLOWED=NO
```

UI tests are intentionally excluded from the first CI pass. They will be added after the M4 CI hardening ticket stabilizes simulator destinations and smoke flows.

### Automated PR Review

Every pull request also gets an advisory review from Claude Code. The workflow is `.github/workflows/claude-pr-review.yml`.

- **When it runs:** when a PR is opened, reopened or marked ready for review. It runs again whenever someone with write access comments `@claude review`. Draft PRs and PRs from forks are skipped.
- **What it checks:** correctness, the Clean Architecture layer rules, Swift concurrency and memory, security and privacy, tests, SwiftUI and performance, accessibility, naming, and PR hygiene.
- **What it posts:** inline comments on the exact lines, tagged `[Blocker]`, `[Major]` or `[Minor]`, with suggested fixes, plus one summary review with the "Comment" status, so Claude is listed under the PR's Reviewers. It never approves, requests changes, blocks merging, or pushes code.
- **Where the review rules live:** `.claude/skills/ios-pr-review/` and `CLAUDE.md`. To see a review locally without posting it, run `/ios-pr-review <pr-number>` in Claude Code.

One-time setup for the repository (already done for `arijits95/chatty`):

1. Install the [Claude GitHub App](https://github.com/apps/claude) on the repository.
2. Run `claude setup-token`. This needs a Claude Pro, Max, Ultra, Team or Enterprise plan.
3. Save the token as a repository secret with `gh secret set CLAUDE_CODE_OAUTH_TOKEN`, pasting it when prompted. Never pass the token on the command line or commit it.

## Development Workflow

- Use GitHub issues for stories and feature tickets.
- Keep feature branches short-lived and focused.
- Open a PR for every meaningful change.
- Merge only after the CI build/test check passes.
- Update docs when setup, behavior, or architecture changes.

See:

- [Roadmap](docs/ROADMAP.md)
- [Project Board](docs/PROJECT_BOARD.md)
- [Branch Protection](docs/BRANCH_PROTECTION.md)

## Firebase Setup

Chatty uses Firebase for production authentication and later real-time messaging/storage.

1. Create a Firebase project.
2. Add an iOS app using this bundle id: `com.epam.Chatty`.
3. Download `GoogleService-Info.plist`.
4. Place it at:

   `Chatty/GoogleService-Info.plist`

5. Do not commit this file. It is ignored by `.gitignore`.

Development and production environments use Firebase and require this plist. The demo environment can run without this plist; when the file is absent, Firebase initialization is skipped and the app continues to use demo-backed dependencies.

### Phone Auth Without APNs

Firebase Phone Auth on iOS can use silent APNs notifications to verify that the sign-in request came from your app. A paid Apple Developer account is required for production APNs setup, so local portfolio development should use these alternatives:

- Configure Firebase Authentication test phone numbers with fixed OTP codes, such as `123456`.
- Use Firebase's reCAPTCHA fallback for environments where silent APNs verification is unavailable.
- Keep auth behind app-owned repository/use-case protocols so a `DemoAuthRepository` can support the demo build, tests, and screenshots without Firebase or APNs. SwiftUI previews use fakes defined in the Presentation layer instead.

Production message push notifications and silent APNs verification should be treated as a later capability that is blocked until an Apple Developer account is available.

## Current Status

M0 Foundation is in progress:

- CI workflow added.
- Issue and PR templates added.
- Roadmap and branch protection docs added.
- Demo backend boundary added.
- Chat list prototype moved toward production-ready loading, empty, and ordering behavior.

M1 Auth + Profile has started:

- The app follows the auth session: signed-out users see the phone number entry screen, and signed-in users see the chat list.
- The phone number screen has a country code picker that starts at the phone's region. It offers only India (+91) for now, so every region starts there; more countries go in `CountryCallingCode.supported`.
- Phone numbers are validated with [PhoneNumberKit](https://github.com/PhoneNumberKit/PhoneNumberKit), the Swift port of Google's libphonenumber. It accepts the number as people type it, including spaces, dashes and a leading `0`, rejects numbers that can't receive a text (landline, toll-free, VoIP), and the app sends it on in E.164 form.
- Every build uses `DemoAuthRepository` until the Firebase auth data source lands, so any valid phone number gets a code. The demo build starts signed out, and it stays on the phone number screen until the OTP verification screen is added.
