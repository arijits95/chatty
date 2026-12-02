# Chatty iOS review checklist

Go through these areas in order. Each check says what to look for in Chatty specifically. The sources are listed at the end.

## Severity

- **Blocker:** the change will crash, lose or corrupt data, leak credentials or personal data, commit a secret, or break the build or tests.
- **Major:** a real bug in an edge case, a break of the CLAUDE.md layer rules, a concurrency or memory hazard, new Domain/Data/view-model logic without tests, a screen missing its loading, empty or error state, or an unmet acceptance criterion.
- **Minor:** readability, naming, accessibility polish, strings that need preparing for localization, or small simplifications. Formatting and whitespace are never flagged, not even as Minor findings.

Every finding is posted inline on its line, tagged with its severity.

## 1. Correctness

- Every acceptance criterion in the linked issue is delivered, and nothing outside the ticket slips in.
- Errors aren't silently dropped. Watch for:
  - `try?` where the failure matters;
  - an empty `catch`, or a `catch` that only prints;
  - a `Task { try await … }` whose error goes nowhere.
- Edge cases are handled:
  - empty and very long lists;
  - pagination boundaries (duplicate items or gaps between pages);
  - offline, retry and cancellation;
  - the app being backgrounded or relaunched mid-flow;
  - a second tap while a request is still in flight.
- No force unwrap (`!`), `try!`, `as!` or `fatalError` in app code where the value can realistically be missing. Literal URLs in demo data are fine.
- Value semantics: mutating a copy of a struct, such as an entity taken from an array, when the stored value was meant to change.
- Dates and ordering:
  - Comparisons use the intended field and direction.
  - "Today/yesterday" logic takes an injectable `Calendar` or `Date` when tests depend on it.

## 2. Architecture (Clean Architecture)

Apply the layer table and rules in CLAUDE.md. Cite them in comments instead of restating them.

- Check every new or changed `import` and type reference against its layer's row in the table.
- Firebase appears only in `DataLayer/`.
  - `Application/` may only call `FirebaseApp.configure()` and forward `UIApplicationDelegate` callbacks.
  - It must not create data sources, call services or run auth flows.
- Repository protocols return entities, never DTOs, `@Model` classes or Firebase types. Data maps backend errors to app-owned errors such as `AuthError`.
- Presentation depends on use-case protocols. Concrete Domain and Data types (`*UseCaseImpl`, repositories, data sources) are created only in `AppDependencies`.
- A new repository protocol comes with a `Demo…` implementation, so the `demo` build and tests work without Firebase.
- `#Preview` blocks build their view models from fakes defined in Presentation, never from `AppDependencies` or a `Demo…` repository.
- Business rules belong in Domain, not in views or view models. Examples: validation, choosing which participant to display, and sorting policy.
- Over-engineering: abstractions, generics or options that nothing uses yet.

## 3. Swift concurrency and memory

- `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor` makes everything main-actor by default. Flag:
  - heavy work that now runs on the main actor, such as parsing, sorting large collections or disk I/O;
  - expensive synchronous work early in a main-actor `async` call chain, before anything actually waits. It blocks the UI even after a loading state is set. Suggest moving it into an actor or a `@concurrent` function, and preloading it where possible;
  - code called from another actor, such as inside a `@ModelActor`, that lacks `nonisolated`.
- `withCheckedContinuation` and `withCheckedThrowingContinuation` resume exactly once on every path, including cancellation and early returns.
- `AsyncStream`: continuations set `onTermination` to cancel the tasks that produce values, and the stream calls `finish()` when its source ends.
- Unstructured `Task {}`:
  - Is it ever cancelled?
  - Does a long-lived loop, such as `for await` in a view model, hold `self` strongly?
  - In SwiftUI, prefer `.task`; otherwise store the task and cancel it.
- Combine: a `sink` closure that captures `self` strongly while the cancellable is stored on `self`.
- Mutable state shared across actors or tasks. Also `@unchecked Sendable` or `nonisolated(unsafe)` without a written justification.

## 4. Security and privacy (OWASP MASVS)

- **Secrets:** nothing committed that should stay private: no `GoogleService-Info.plist`, API keys, tokens or private endpoints.
- **Storage (MASVS-STORAGE-1):** tokens, credentials and session data live in the Keychain. Never in `UserDefaults`, plain files or unprotected SwiftData.
- **Leakage (MASVS-STORAGE-2, MASVS-PRIVACY):** `print`, `os_log` and `Logger` never output phone numbers, OTP codes, user ids, tokens or message content.
- **Auth (MASVS-AUTH):**
  - Test-only switches such as `isAppVerificationDisabledForTesting` compile only into debug or test builds.
  - No hardcoded phone numbers, OTP codes or credentials outside tests and demo data.
- **Network and platform (MASVS-NETWORK, MASVS-PLATFORM):**
  - No new App Transport Security exceptions in `Info.plist`.
  - URL-scheme and deep-link handlers validate their input before acting on it.
- **Permissions (MASVS-PRIVACY):** new permissions (camera, photos, contacts, notifications) have usage descriptions and are requested only when the feature needs them.

## 5. Tests

- New or changed logic in Domain, Data and view models has tests, including error paths and edge cases.
- Tests follow the CLAUDE.md conventions:
  - Swift Testing (`@Test`, `#expect`);
  - `@MainActor struct` suites;
  - file-private mocks;
  - in-memory SwiftData containers.
- Tests assert behavior through the type's interface, not its implementation details. Use mocks instead of real network calls, Firebase or sleep-based timing.
- The `demo` path stays Firebase-free. CI has no `GoogleService-Info.plist`, so nothing new may need it for tests to run.
- If a PR deletes or weakens an existing test, it explains why.

## 6. SwiftUI and performance

- State ownership:
  - View models are `@Observable` and a view owns its view model with `@State` (see CLAUDE.md). Flag a new `ObservableObject` view model, or new Combine plumbing (`CurrentValueSubject`, `.onReceive`) that moves view model state into a view.
  - `@State` evaluates its initial value each time the view's init runs, so a view model's init must be cheap and start no work, such as a `Task {}`.
  - Injected objects use `@ObservedObject` or a plain property.
  - No observable object is created inside `body`.
- No side effects in `body` or in a view's `init`. Async work starts in `.task`, which is cancelled automatically, rather than in `onAppear { Task { … } }`.
- Every screen handles its loading, empty and error states, as the PR template requires. Errors reach the user instead of being swallowed.
- No heavy work in `body`, in properties `body` reads, or on the main actor while the user scrolls.
- Lists use stable, unique ids: real ids, never array indices or a `UUID()` made at render time.
- SwiftData fetches use predicates and `fetchLimit` instead of fetching everything and filtering in memory.

## 7. Accessibility and on-screen text

Apply CLAUDE.md's "Rules for every screen". A broken rule is Major.

- Every string a user sees or hears comes from `L10n`, including accessibility labels, values and announcements, and view model messages. A string literal in a view or view model breaks the rule.
- Every interactive element and status message has an identifier from `AccessibilityID`.
- VoiceOver reads each control as one element, with a label and, where it has state, a value. Image-only buttons and icons have an `accessibilityLabel`. Decorative images are hidden or sit inside their control.
- A result that appears away from the focused control is announced.
- Every screen applies `.dismissesKeyboardOnTap()` to its root, and its primary action sits in `.safeAreaInset(edge: .bottom)`.
- State isn't shown by color alone. Pair color with text, a badge or an accessibility value.
- Tap targets are at least 44×44 pt.
- Dynamic Type support isn't required yet, so don't flag fixed layouts at large text sizes.

## 8. Naming and readability

- Names follow the Swift API Design Guidelines:
  - clear at the point of use, with no needless words;
  - Booleans read as assertions (`isRead`, `hasSession`);
  - protocols describe what they are or what they can do;
  - factory methods start with `make`.
- A file is named after its main type. An extension that adds a conformance goes in `Type+Protocol.swift`.
- No dead code, commented-out code or leftover debugging `print`s.
- Every `TODO` links an issue, e.g. `// TODO(#13): …`.
- Access control is as narrow as possible: helpers are `private`, and nothing becomes `public` without a reason.
- Call out hard-to-follow code only when a clearer version is obvious, and include that version.

## 9. PR hygiene

- The PR covers one ticket and links it with `Closes #N`. The description fills in the PR template's Summary and Test Plan.
- README, `docs/` and CLAUDE.md are updated when setup, behavior, architecture or project rules change.
- `project.pbxproj`:
  - Flag unexpected changes to signing, bundle id, deployment target, build settings or target membership.
  - Adding source files needs no edits here, because the project uses synchronized folders.
- `Info.plist`: the PR explains every new key, URL scheme, ATS setting and permission.
- `Package.resolved` and new SPM dependencies: the PR justifies each new dependency, which must be pinned and come from a reputable source.
- Nothing that should be ignored is committed: `xcuserdata/`, `.DS_Store`, `GoogleService-Info*.plist`, build output.
- The PR is a reviewable size. If it mixes unrelated changes, say so (Minor) and suggest how to split it.

## Don't flag

- Formatting, whitespace, brace placement or line length.
- Personal preferences that bring no concrete benefit.
- Problems in code the PR doesn't touch. Mention them in the summary only, at most 3.
- Items in CLAUDE.md's "Existing code that breaks these rules" list, unless the PR makes them worse.

## Sources

- Google Engineering Practices, "What to look for in a code review": https://google.github.io/eng-practices/review/reviewer/looking-for.html. Design first, read every line in context, watch for over-engineering, and keep docs in sync.
- Uber Engineering, "uReview": https://www.uber.com/blog/ureview/. Favors precision over volume and suppresses comment categories with low value.
- Airbnb Swift Style Guide: https://github.com/airbnb/swift. Formatting belongs to linters; its SwiftUI, testing and performance patterns informed the checks above.
- Google Swift Style Guide: https://google.github.io/swift/. File naming, optionals and force unwraps, and access levels.
- Swift API Design Guidelines: https://www.swift.org/documentation/api-design-guidelines. Clarity at the point of use.
- OWASP Mobile Application Security (MASVS and MASTG): https://mas.owasp.org/
- OWASP Mobile Application Security Cheat Sheet: https://cheatsheetseries.owasp.org/cheatsheets/Mobile_Application_Security_Cheat_Sheet.html
- Apple Human Interface Guidelines, Accessibility: https://developer.apple.com/design/human-interface-guidelines/accessibility
