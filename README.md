# dayo

An embeddable Suwayomi replacement runtime for Tachiyomi manga extensions,
with groundwork for Aniyomi/Animiru anime extensions and native `libmpv`
playback handoff.

The project specification and milestone requirements are in [agents.md](agents.md).

## Implementation progress

| Area | Status | Notes |
| --- | --- | --- |
| Host runtime foundation | In progress | Java 17 module, JAR loading, extension classloader, Android-compatible shims, and JSON manga RPC dispatch are implemented. |
| Manga Milestone 1 | Partial; gate unverified | Dispatch and JSON serialization scaffolding plus a synthetic test exist. The supplied JAR's `keiyoushi.source.Generated` class has been inspected for metadata, but live operations and strict-schema output have not been verified in this workspace. |
| Anime Milestone 2 | Groundwork only; gate unverified | Kotlin `Track`, `Episode`, and `Video` models and Kotlin/native formatting helpers exist. A native mapper test passes; there is no anime API implementation, anime JAR, live smoke test, or libmpv initialization. |
| Milestone 3: Zero/runtime trimming | Not started | There is no `jlink` image, Zero VM verification, memory-flag harness, or RSS gate. |
| Milestone 4: embeddable JNI host | Not started | There is no `JNI_CreateJavaVM` wrapper or JNI leak/sanitizer test. |
| Milestone 5: challenge/`libmpv` integration | Not started | The native mapper does not create or initialize `libmpv`, and no platform WebView challenge bridge exists. |
| Milestone 6: cross-platform packaging | Not started | Linux, Windows, and iOS packaging and symbol/link verification are not implemented. |

## What is implemented

### Extension loading

- `host-runtime` is a Gradle Java/Kotlin application module.
- `ExtensionClassLoader` loads extension JARs in a child `URLClassLoader`.
- `ExtensionInspector` loads a named class, constructs it, reads basic source
  metadata, and dispatches manga operations.
- The published Keiyoushi v1.6 Tachiyomi API is extracted from the upstream AAR
  for compilation and runtime use.

### Android compatibility

Starter shims are present for `Application`, `Context`/file-backed
`SharedPreferences`, `Uri`, `Build`, handlers and loops, `SystemClock`,
`Base64`, text/HTML helpers, logging, and WebKit types.

The WebView hook requires a platform host. `android.webkit.WebView.evaluateJavascript`
and `loadUrl` fail clearly in the headless CLI until `WebViewHost` is attached.

### Manga RPC

`MangaSourceBridge` wraps the v1.6 suspend API operations:

- `getPopularManga`
- `getMangaUpdate`
- `getPageList`

`MangaRpc` serializes manga, chapter, and page results as JSON with
`mangas`/`hasNextPage`, `chapters`, and `pages` payloads.

The supplied
[AllManga JAR](keiyoushi/tachiyomi-en.allanime-v1.6.32.jar) contains the
`keiyoushi.source.Generated` entry class, whose bytecode exposes source
metadata. A live end-to-end run of popular, detail, chapter, and page operations
has not been verified during this progress review. The headless WebView hooks
explicitly require an attached platform host.

### Network groundwork

The host contains OkHttp-backed network helpers, Java `CookieManager`/cookie-jar
support, user-agent and Cloudflare interceptors, and a starter `HttpSource`
implementation. This is not yet a complete production network/bootstrap shim.

The published API AAR is a compile-time API surface and its `HttpSource`
constructor contains a published stub. A complete host implementation must be
verified against the target extension bytecode before a real extension can run
without compatibility failures.

### Anime and MPV option mapping

Kotlin models describe tracks, episodes, videos, headers, and MPV arguments.
Both Kotlin and native C formatters:

- reject CR/LF in header values; the Kotlin mapper also rejects null bytes
  (the native API accepts NUL-terminated C strings);
- require HTTP token characters in header names;
- escape backslashes and single quotes in track URLs.

The native component is in [native/](native/) and
[third_party/mpv/client.h](third_party/mpv/client.h) provides the local libmpv
C API reference. It does not yet link to or initialize libmpv. The client
header documents API calls, not command-line option semantics; option mapping
is therefore groundwork rather than a verified playback integration.

## Validation

The repository contains synthetic manga dispatch and anime MPV-mapping tests,
but their current pass status is unverified. In the progress review, the
standalone native C mapper test passed with `-Wall -Wextra -Werror`:

- 1 manga dispatcher test;
- 3 anime mapper tests;
- Android `SharedPreferences`, `Uri`, `Base64`, and WebView tests.

Run the Java/Kotlin suite when Gradle is available (a JDK is installed in the
current environment):

```sh
gradle :host-runtime:test
gradle :host-runtime:build
```

Load and inspect an extension JAR:

```sh
gradle :host-runtime:run --args="keiyoushi/tachiyomi-en.allanime-v1.6.32.jar keiyoushi.source.Generated"
```

Build and run the native mapper test with CMake:

```sh
cmake -S native -B build/native -DCMAKE_BUILD_TYPE=Release
cmake --build build/native
ctest --test-dir build/native --output-on-failure
```

## Current blockers and next work

1. Make Gradle available to run the JVM test suite and live JAR smoke test.
2. Inspect the AllManga superclass and call paths with `javap -c -p` before
   changing compatibility or network behavior; complete the JAR-driven
   operations and strict JSON schema gate.
3. Add a real Aniyomi/Animiru JAR and verify its API before adding anime source
   interfaces or RPC models.
4. Implement native JNI embedding, bounded JVM startup, jlink/Zero packaging,
   platform WebView handoff, and live libmpv initialization.
5. Add cross-platform packaging and symbol/smoke gates. No milestone should be
   marked complete until its specified automated gate passes.
