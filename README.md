# dayo

An embeddable Suwayomi server replacement.

## Host runtime

The initial `host-runtime` module provides the Java 17 build foundation and an
isolated class loader for extension packages. It extracts the v1.6
Tachiyomi API classes from the upstream Android AAR and includes starter shims for
`Application`, `Context`/file-backed `SharedPreferences`, `Uri`, `Base64`,
`Html`, and a `WebView` host hook. The WebView hook requires a platform host;
it does not emulate a browser in the CLI runtime. Build it with:

```sh
gradle :host-runtime:build
```

To check that a class can be loaded from an extension JAR:

```sh
gradle :host-runtime:run --args="/path/to/extension.jar fully.qualified.ExtensionClass"
```

The manga dispatcher wraps the v1.6 suspend API (`getPopularManga`,
`getMangaUpdate`, and `getPageList`) for the requested host operations. Its
dispatch behavior and JSON payloads (`mangas`/`hasNextPage`, `chapters`, and
`pages`) are covered by a synthetic source test. The supplied AllManga package
(`keiyoushi.source.Generated`) links against the API classes, but its entry
class can now be instantiated and queried from the CLI.

Live smoke status: `fetchPopular` and entry/chapter details have run against
the supplied AllManga package and returned non-empty JSON. Page resolution
progresses into the extension WebView/JavaScript bridge and requires a platform
WebView host to complete in the headless CLI.

## Anime and libmpv groundwork

The official Aniyomi API shape is represented for `SEpisode`, `Track`, and
`Video`, including `mpvArgs`. Header and track formatting are implemented in
both Kotlin and native C, with unit tests for CRLF rejection and MPV track URL
escaping.

No Aniyomi/Animiru extension JAR is currently present, so live
`fetchPopular`, `getEpisodeList`, and `getVideoList` smoke tests cannot run yet.
The native mapper does not link or initialize `libmpv`; it is only a tested
option-formatting component until `MPV_EVENT_FILE_LOADED` integration is added.

The published API AAR contains compile-time stubs: its `HttpSource` constructor
throws `Exception("Stub!")`. A working host implementation of the extension API
and its network/bootstrap dependencies is therefore still needed before the
real extension smoke test can run.
