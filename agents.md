# Project Specification: Dayo — Unified Manga & Anime Extension Runtime (`OpenJDK Zero` + `libmpv` + `Dart` + `Go` + `C`)

## 1. Objective
Build **Dayo**, a lightweight, memory-safe, unified extension execution engine and cross-platform reader/player across **iOS (ARM64)**, **Windows (x64)**, and **Linux (x64)**:
- **Extension Runner (`C` + minimal `Java` on `OpenJDK Zero` + `jlink`):** Loads and runs compiled Keiyoushi/Tachiyomi **manga** `.jar` extensions and Aniyomi/Animiru **anime** `.jar` extensions in-process via `JNI_CreateJavaVM` and an `AndroidCompat` shim layer.
- **Playback (`C` + `libmpv`):** Maps stream URLs, HTTP headers/cookies, and external subtitle/audio tracks directly into `libmpv`.
- **Client App & Test Frontend (`Dart` / Flutter):** UI, reader/player screens, platform WebView challenge modal, local persistence, and sync client (`dart:ffi` to C bridge), reusing UI/domain patterns from Sorayomi/Tsumiru donor code.
- **Standalone Backend (`Go`):** Single-binary server for reading/watching history, library/progress sync, settings/preferences sync, and backup snapshots.

---

## 2. Workspace Ground-Truth Map (`dayo/`)
Always read `agents.md` at the start of work. Quote paths containing spaces (such as `"reference data/mihon/..."`). Do **not** guess APIs, bytecode signatures, OpenJDK build flags, `libmpv` options, or sync schemas from memory when ground-truth sources exist in the workspace or reference repositories.

```text
dayo/
├── agents.md                                     # Active project rules and milestones
├── app/                                          # Minimal Flutter/Dart frontend & test harness (dart:ffi + WebView)
├── host-runtime/                                 # Minimal Java/Kotlin extension runner & AndroidCompat shims
│   ├── build.gradle
│   └── src/
│       ├── main/java/
│       │   ├── android/                          # Minimal Android shims (app, content, net, os, text, util, webkit)
│       │   ├── eu/kanade/tachiyomi/              # NetworkHelper, interceptors, SManga/SChapter/HttpSource contracts
│       │   └── org/dayo/runtime/                 # ExtensionClassLoader, ExtensionInspector, anime source shims
│       └── test/                                 # JUnit/Kotlin shim & mpv mapper tests
├── keiyoushi/
│   └── tachiyomi-en.allanime-v1.6.32.jar         # Local ground-truth extension .jar fixture
├── native/
│   ├── CMakeLists.txt                            # C build configuration
│   ├── mpv_option_mapper.c                       # Native libmpv header/track option builder
│   ├── mpv_option_mapper.h
│   └── mpv_option_mapper_test.c
├── server/                                       # Standalone Go backend (history, progress, settings, backups)
├── tests/
│   └── e2e/                                      # Playwright & WebView challenge/cookie test fixtures
├── third_party/mpv/client.h                      # Ground-truth libmpv C API header
└── reference data/                               # Read-only reference & donor checkouts
    ├── mihon/                                    # Mihon reference checkout (95 entries)
    │   ├── app/src/main/java/eu/kanade/tachiyomi/
    │   │   ├── data/backup/{create,restore}/     # Backup serialization & merge rules (for Go backend)
    │   │   └── extension/util/ExtensionLoader.kt # Injekt & SourceFactory reference
    │   ├── core/common/src/main/kotlin/eu/kanade/tachiyomi/
    │   │   ├── network/                          # AndroidCookieJar, NetworkHelper, Cloudflare/RateLimit/UA interceptors
    │   │   └── util/lang/                        # Hash & string helpers
    │   ├── domain/src/main/java/tachiyomi/domain/
    │   │   ├── history/model/                    # History shapes (for Dart/Go alignment)
    │   │   ├── manga/model/                      # Manga/Chapter domain shapes
    │   │   └── track/model/                      # Tracker sync shapes
    │   └── source-api/src/main/kotlin/eu/kanade/tachiyomi/source/
    │       ├── model/                            # SManga, SChapter, Page, FilterList, MangasPage
    │       ├── online/                           # HttpSource, ParsedHttpSource
    │       └── [CatalogueSource, ConfigurableSource, Source, SourceFactory]
    └── [sorayomi/ or tsumiru/]                   # Read-only Flutter donor UI/reader/player reference (when added)

```

**Workspace Hygiene Rules:**

* Treat `"reference data/"` and `third_party/mpv/client.h` as **read-only** ground truth.
* When adapting UI/reader/player code from `"reference data/sorayomi/"` or `"reference data/tsumiru/"`, extract only Flutter widgets, local domain models, and reader/player screens into `app/`—strip out Suwayomi-Server REST/GraphQL client glue and route data through `ExtensionEngineBridge` (`dart:ffi`).
* Ensure only **one** `libmpv` instance is linked across `app/` and `native/` (avoid duplicate `media_kit` + native `libmpv` symbol collisions on iOS/Windows/Linux).
* Keep temporary decompiled classes (e.g., `keiyoushi/b/`) and compiled `bin/` outputs out of production source commits unless explicitly requested.

---

## 3. Layer 1: Grounding & RAG Rules

1. **Mandatory `AGENTS.md` & Workspace Sanity Check:**
* Read `agents.md` (and any repository/directory instruction files in the workspace) at the start of work and before making changes to confirm project conventions, directory structure, build rules, and active constraints.
* If `agents.md` is missing or conflicts with a request, flag the discrepancy explicitly before proceeding.


2. **Mandatory Ground-Truth Retrieval Before Coding:**
* **Extension Bytecode & Signatures:** Inspect actual `.class` files (`javap -c -p`) of target `.jar` extensions (starting with `keiyoushi/tachiyomi-en.allanime-v1.6.32.jar`) before writing `AndroidCompat` stubs or RPC models.
* **Reference Implementations:** Retrieve exact class names, method signatures, and interceptor patterns from `"reference data/mihon/"` and `third_party/mpv/client.h` rather than inventing signatures. Note that `schema.proto` and `extension/model/` are not present in this `"reference data/mihon/"` checkout.
* **Donor Flutter UI:** When `"reference data/sorayomi/"` or `"reference data/tsumiru/"` is present, inspect its widget/repository layout before building `app/` screens.
* **Build Toolchains:** Inspect the local OS compiler, Xcode SDK paths, `libffi` headers, OpenJDK `configure --help`, Flutter SDK, Playwright runner, and `go version` directly before generating build scripts.


3. **Evidence Tagging & Relevance Thresholding:**
* Cite the inspected `.jar` class (`[JAR: <ClassName>]`), reference file (`[REF: <path:line>]`), or toolchain output (`[ENV: <command>]`) when implementing shims, C bindings, Flutter widgets, or backend endpoints.
* If a required method signature, struct layout, compiler flag, or schema field cannot be verified from workspace files or tool outputs, **halt and inspect first**—output `"UNVERIFIED_SIGNATURE: <symbol> — inspect target .jar, header, or repo file before implementing"` instead of guessing.



---

## 4. Layer 2: Strict Execution Constraints & Behavioral Guardrails

1. **Minimal Java — Embeddable Native First (`C` + `Dart` + `Go`):**
* Remove or avoid Java wherever possible. Keep Java/Kotlin strictly minimal and scoped to thin compatibility/dispatch shims in `host-runtime/` needed to load and invoke extension `.jar` bytecode.
* Prioritize **C** native host code (`native/`), JNI lifecycle & memory safety, `jlink` runtime trimming, OpenJDK Zero integration, WebView challenge handoff, and `libmpv` integration.
* Keep **Go** (`server/`) as a standalone single-binary backend for history, progress, settings sync, and backups—never link Go (`cgo`) into the client app binary.
* Keep **Dart** (`app/`) focused on Flutter UI, local state/database, reader/player screens, platform WebView modal, and HTTP sync with the Go backend.


2. **Zero Hallucinated Stubs or Flags:**
* Never invent `android.*` methods, OpenJDK `./configure` flags, `mpv_set_option` keys, or Go routes/schemas without inspecting local files/headers first.


3. **Non-Negotiable Architectural Constraints:**
* **No JIT Compilation:** All platforms must run OpenJDK in **Zero interpreter-only mode** (`--with-jvm-variants=zero`) for iOS App Store compliance and cross-OS parity.
* **Minimal Runtime Footprint (`jlink`):** Trim the JDK image via `jlink` to only verified required modules (`java.base`, `java.net.http`, `java.xml`, `jdk.crypto.ec`, `java.logging`). Do **not** include `java.desktop` or `java.awt`—implement lightweight pure-Java/native stubs in `AndroidCompat` for `Bitmap`/`Canvas` tile descrambling.
* **Bounded Memory & Process Safety:** Boot the JVM with bounded memory (`-Xmx64m` to `-Xmx96m`, `-Xss256k`, `-XX:+UseSerialGC`) and cap `libmpv` demuxer cache (`demuxer-max-bytes=32MiB`–`64MiB` on mobile) to stay under iOS Jetsam limits. Block `System.exit()` inside the host runtime so extensions cannot kill the host process.
* **Coarse-Grained C/FFI Boundary:** Never pass raw Java pointers or fine-grained DOM/video objects across C/FFI. Expose strictly typed JSON/Protobuf RPC commands:
* *Catalog:* `listSources`, `fetchPopular`, `fetchLatest`, `searchEntries`, `getEntryDetails`
* *Manga:* `getChapterList`, `getPageList`
* *Anime:* `getEpisodeList`, `getVideoList` (stream URLs, quality labels, per-video headers/cookies, subtitle tracks, audio tracks)


* **Isolated Extension ClassLoaders:** Load each `.jar` in a child `ExtensionClassLoader` (`URLClassLoader`) delegating to the shared host compatibility classloader (`AndroidCompat` + manga API + anime API + bare-minimum runtime dependencies).
* **WebView & `libmpv` Header/Cookie Sync:** Sync `User-Agent` and `CookieJar` between platform WebViews (`WKWebView`, `WebView2`, `WebKitGTK`), `OkHttp` (`AndroidCookieJar`), and `libmpv` (`user-agent`, `http-header-fields`, `sub-add`, `audio-add`).



---

## 5. Layer 3: Automated Validation Gates (Milestones)

No milestone is complete until its automated checks pass with zero fabricated or unverified behavior.

### Milestone 1: Host Runtime JAR & Manga Smoke Test

* **Build:** Scaffold minimal `host-runtime` using signatures verified via `javap` on target `.jar` fixtures.
* **Automated Gate:** Run a headless CLI test executing `fetchPopular`, `getEntryDetails`, `getChapterList`, and `getPageList`, validating output against a strict JSON schema.
* **Pass Criteria:** Exit code `0`, valid non-empty JSON schema match, zero `ClassNotFoundException`, `NoSuchMethodError`, or `UnsatisfiedLinkError`.

### Milestone 2: Anime Extension API & `libmpv` Header Mapping

* **Build:** Add verified anime source interfaces (`AnimeHttpSource`, `SEpisode`, `Video`) and C `libmpv` header/track mapper (`native/mpv_option_mapper.{c,h}` against `third_party/mpv/client.h`).
* **Automated Gate:** Run CLI test against `keiyoushi/tachiyomi-en.allanime-v1.6.32.jar` (`fetchPopular`, `getEpisodeList`, `getVideoList`) and run `native/mpv_option_mapper_test.c`.
* **Pass Criteria:** Valid JSON video payload + all C header/track escaping unit tests passing.

### Milestone 3: `jlink` Trimming & OpenJDK Zero Verification

* **Build:** Generate the custom `jlink` image and boot both test harnesses under Zero VM (`-Xmx64m -Xss256k -XX:+UseSerialGC`).
* **Automated Gate:** Assert `java -version` / JVM properties contain `Zero VM` and `interpreted mode`, assert image size < 60 MB, and re-run Milestone 1 & 2 test suites.
* **Pass Criteria:** Both suites pass under Zero interpreter mode with peak RSS within budget.

### Milestone 4: Leak-Free C/JNI Embedded Host Wrapper

* **Build:** Implement the C `JNI_CreateJavaVM` embeddable wrapper in `native/` with explicit `PushLocalFrame`/`PopLocalFrame` reference management and `System.exit()` protection.
* **Automated Gate:** Run a multi-threaded C stress test compiled with AddressSanitizer (`-fsanitize=address,undefined`) / Valgrind and JNI `-Xcheck:jni`.
* **Pass Criteria:** Zero JNI warnings (`-Xcheck:jni`), zero ASan/Valgrind leaks, and clean JVM shutdown.

### Milestone 5: WebView Challenge/JS Bridge, Playwright Harness & Live `libmpv` Playback Check

* **Build:** Wire the native/JNI `CompletableFuture` WebView handoff (`WKWebView` / `WebView2` / `WebKitGTK`), live `libmpv` playback initialization, and a Playwright test harness in `tests/e2e/` serving deterministic JS/cookie challenge fixtures.
* **Automated Gate:** Run Playwright + WebView integration tests simulating a Cloudflare/JS cookie & `User-Agent` challenge -> `AndroidCookieJar` injection -> `OkHttp` fetch + `libmpv` stream open (`MPV_EVENT_FILE_LOADED` from `third_party/mpv/client.h`).
* **Pass Criteria:** Cookies and `User-Agent` sync identically across WebView, `OkHttp`, and `libmpv`, and `libmpv` reaches `MPV_EVENT_FILE_LOADED` without HTTP 403/401 errors.

### Milestone 6: Minimal Flutter/Dart Frontend Harness (`dart:ffi` + Reader/Player + WebView)

* **Build:** Build a lightweight Dart/Flutter frontend in `app/` (adapting UI/reader/player widgets from `"reference data/sorayomi/"` or `"reference data/tsumiru/"`) exposing source browsing, search/filters, manga page reader, `libmpv` video player, and an interactive WebView challenge modal over the C `dart:ffi` bridge.
* **Automated Gate:** Run `flutter test` widget/integration tests + headless Playwright/desktop UI smoke flow against local mock challenge fixtures and `keiyoushi/tachiyomi-en.allanime-v1.6.32.jar`.
* **Pass Criteria:** UI renders catalog, chapters/episodes, reader images, and `libmpv` playback controls via `dart:ffi` with zero UI-thread blocking or native memory leaks.

### Milestone 7: Cross-Platform Packaging (Linux x64, Windows x64, iOS ARM64)

* **Build:** Automate static/bundled builds in CMake/Flutter for Linux, Windows, and iOS (`libjvm.a` + `libffi.a` + `libmpv` `.xcframework`).
* **Automated Gate:** Verify symbol resolution (`nm` / `otool -L` / `dumpbin`) to confirm zero missing dynamic symbols or forbidden JIT entitlements on iOS, and run smoke queries on each target.
* **Pass Criteria:** Clean linker verification and passing end-to-end smoke test on all three OSes.

### Milestone 8: Standalone Go Backend — History, Progress & Settings Sync API

* **Build:** Scaffold the standalone Go server in `server/` (`net/http` + SQLite/Postgres store) aligned with `"reference data/mihon/domain/src/main/java/tachiyomi/domain/{history,manga,track}/model/"` for reading/watching history, library/progress updates, user settings snapshots, and timestamped delta sync (`updatedAt` / device conflict rules).
* **Automated Gate:** Run `go test -race ./...` covering upsert, delta pull/push, conflict resolution, and invalid payload rejection.
* **Pass Criteria:** All `go test` suites pass with clean migrations and zero race conditions.

### Milestone 9: Backup Snapshots & Dart Client End-to-End Sync

* **Build:** Add backup export/import endpoints in `server/` (guided by `"reference data/mihon/app/src/main/java/eu/kanade/tachiyomi/data/backup/{create,restore}/"`) and wire the Dart sync client in `app/` with offline-first fallback.
* **Automated Gate:** Run end-to-end tests in offline mode first, then sync against the Go server across two simulated devices/sessions and verify backup restore round-trips.
* **Pass Criteria:** Offline actions queue cleanly without blocking UI, sync converges deterministically with no duplicate or dropped history/settings entries, and backup import/export round-trips cleanly.

---

## 6. Self-Critique Loop Before Delivering Any Code

Before outputting code or build commands, verify:

1. **Workspace & `agents.md` Check:** Did I read `agents.md` and use exact `dayo/` paths (quoting `"reference data/..."`)?
2. **Minimal-Java & Grounding Check:** Did I keep new logic in `C` / `Dart` / `Go` wherever possible, keep Go out of client binaries, and back every Java signature, JNI call, `mpv` property, Flutter donor widget, and Go/Dart schema field with an inspected file/header/output in `dayo/`?
3. **Scope Check:** Does this avoid `java.desktop`, JIT assumptions, fine-grained JNI object leaks, duplicate `libmpv` linkage, and unnecessary multi-FFI hops?
4. **Verification Check:** Did I include the exact test command and pass assertion for the active milestone?
5. not that you have full permission to edit .devcontainer/devcontainer.json & .vscode/settings.json to add autoallow for commands needed to make the process faster
```

```