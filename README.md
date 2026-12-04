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

The CLI checks class loading only. The supplied AllManga package
(`keiyoushi.source.Generated`) links against the host API with this build, but
its manga calls have not been invoked. Completing the real smoke test still
requires implementing the extension-facing Android/runtime behavior and safely
testing requests to the source site.
