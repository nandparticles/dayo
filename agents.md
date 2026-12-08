# Project Specification: Unified Manga & Anime Extension Runtime (Tachimanga-Style + Aniyomi/Animiru + libmpv)

## 1. Objective
Build a lightweight, memory-safe, unified extension execution engine that loads and runs compiled Keiyoushi/Tachiyomi **manga** `.jar` extensions and Aniyomi/Animiru **anime** `.jar` extensions across **iOS (ARM64)**, **Windows (x64)**, and **Linux (x64)** using an **interpreter-only OpenJDK Zero runtime**, an **Android compatibility shim layer (`AndroidCompat`)**, and **`libmpv`** playback handoff.

---

## 2. Layer 1: Grounding, `AGENTS.md` Sanity Check & RAG Rules
Do **not** guess APIs, bytecode signatures, OpenJDK build flags, or `libmpv` options from memory when ground-truth sources exist in the workspace or reference repositories.

1. **Mandatory `AGENTS.md` & Workspace Sanity Check:**
   - Read `AGENTS.md` (and any repository/directory instruction files in the workspace) at the start of work and before making changes to confirm project conventions, directory structure, build rules, and active constraints.
   - If `AGENTS.md` is missing or conflicts with a request, flag the discrepancy explicitly before proceeding.
2. **Mandatory Ground-Truth Retrieval Before Coding:**
   - **Extension Bytecode & Signatures:** Inspect the actual decompiled/disassembled `.class` files (`javap -c -p`) of the target Keiyoushi and Aniyomi/Animiru `.jar` extensions in the workspace before writing `AndroidCompat` stubs or RPC models.
   - **Reference Implementations:** Retrieve exact class names, method signatures, and interceptor patterns from local/indexed reference sources (`Suwayomi-Server` / `AndroidCompat`, `keiyoushi/extensions-source`, `aniyomi` extension-lib, and `libmpv` C headers `mpv/client.h`) rather than inventing method signatures.
   - **Build Toolchains:** Inspect the local OS compiler, Xcode SDK paths, `libffi` headers, and OpenJDK `configure --help` output directly before generating build scripts.
3. **Evidence Tagging & Relevance Thresholding:**
   - Cite the exact inspected `.jar` class (`[JAR: <ClassName>]`), reference file (`[REF: <path:line>]`), or toolchain output (`[ENV: <command>]`) when implementing compatibility shims or native bindings.
   - If a required method signature, struct layout, or compiler flag cannot be verified from workspace files or tool outputs, **halt and retrieve/inspect it first** instead of guessing.

---

## 3. Layer 2: Strict Execution Constraints & Behavioral Guardrails
1. **Do Not Lean Heavily on Java (Embeddable-First Bias):**
   - Treat this runtime as an **embeddable native library/component** first, not a Java application with a thin wrapper.
   - Keep Java/Kotlin code strictly minimal and scoped to thin compatibility/dispatch shims needed to load and invoke extension `.jar`s.
   - Prioritize **C/C++ native host code, JNI lifecycle & memory safety, `jlink` runtime trimming, OpenJDK Zero build/integration, WebView challenge handoff, and `libmpv` native integration**. Do not default to writing large Java/Kotlin modules when native C/C++ or build/runtime work is needed.
2. **Zero Hallucinated Stubs or Flags:**
   - Never invent `android.*` methods, OpenJDK `./configure` flags, or `mpv_set_option` keys. If a signature is unverified, output `"UNVERIFIED_SIGNATURE: <symbol> — inspect target .jar or header before implementing"` and request/run inspection.
3. **Non-Negotiable Architectural Constraints:**
   - **No JIT Compilation:** All platforms must run OpenJDK in **Zero interpreter-only mode** (`--with-jvm-variants=zero`) for iOS App Store compliance and cross-OS parity.
   - **Minimal Runtime Footprint (`jlink`):** Trim the JDK image via `jlink` to only verified required modules (`java.base`, `java.net.http`, `java.xml`, `jdk.crypto.ec`, `java.logging`). Do **not** include `java.desktop` or `java.awt`—implement lightweight pure-Java/native stubs in `AndroidCompat` for `Bitmap`/`Canvas` tile descrambling.
   - **Strict Memory & Process Guards:** Boot the JVM with bounded memory (`-Xmx64m` to `-Xmx96m`, `-Xss256k`, `-XX:+UseSerialGC`) and cap `libmpv` demuxer cache (`demuxer-max-bytes=32MiB`–`64MiB` on mobile) to stay under iOS Jetsam limits. Block `System.exit()` so extensions cannot kill the host process.
   - **Coarse-Grained Host Bridge:** Never pass raw Java pointers or fine-grained DOM/video objects across C/FFI. Use strictly typed JSON/Protobuf RPC commands:
     - *Catalog:* `listSources`, `fetchPopular`, `fetchLatest`, `searchEntries`, `getEntryDetails`
     - *Manga:* `getChapterList`, `getPageList`
     - *Anime:* `getEpisodeList`, `getVideoList` (stream URLs, quality labels, per-video headers/cookies, subtitle tracks, audio tracks)
   - **Isolated Extension ClassLoaders:** Load each `.jar` in a child `URLClassLoader` delegating to the shared host compatibility classloader (`AndroidCompat` + manga API + anime API + `kotlin-stdlib`, `OkHttp`, `Jsoup`, `RxJava` 1/2/3, `Gson`, `kotlinx.serialization`).
   - **WebView & `libmpv` Header/Cookie Sync:** Sync `User-Agent` and `CookieJar` between platform WebViews (`WKWebView`, `WebView2`, `WebKitGTK`), `OkHttp`, and `libmpv` (`user-agent`, `http-header-fields`, `sub-add`, `audio-add`).

---

## 4. Layer 3: Automated Validation Gates (Post-Generation Verification)
No milestone is complete until its automated verification checks pass with zero fabricated or unverified behavior.

### Milestone 1: Host Runtime JAR & Manga Smoke Test
- **Build:** Scaffold minimal `host-runtime` using signatures verified via `javap` on a sample Keiyoushi `.jar`.
- **Automated Gate:** Run a headless CLI test executing `fetchPopular`, `getEntryDetails`, `getChapterList`, and `getPageList`, validating output against a strict JSON schema.
- **Pass Criteria:** Exit code `0`, valid non-empty JSON schema match, zero `ClassNotFoundException`, `NoSuchMethodError`, or `UnsatisfiedLinkError`.

### Milestone 2: Anime Extension API & `libmpv` Header Mapping
- **Build:** Add verified anime source interfaces (`AnimeHttpSource`, `SEpisode`, `Video`) and native C/C++ `libmpv` header/track mapper.
- **Automated Gate:** Run CLI test against a sample Aniyomi/Animiru `.jar` (`fetchPopular`, `getEpisodeList`, `getVideoList`) and validate generated `libmpv` option strings (`http-header-fields`, `user-agent`, `sub-add`) with a unit test suite.
- **Pass Criteria:** Valid JSON video payload + verified `libmpv` header formatting with escaping tests passing.

### Milestone 3: `jlink` Trimming & OpenJDK Zero Verification
- **Build:** Generate the custom `jlink` image and boot both test harnesses under Zero VM (`-Xmx64m -Xss256k -XX:+UseSerialGC`).
- **Automated Gate:** Assert `java -version` / JVM properties contain `Zero VM` and `interpreted mode`, assert image size < 60 MB, and re-run Milestone 1 & 2 test suites.
- **Pass Criteria:** Both suites pass under Zero interpreter mode with peak RSS within budget.

### Milestone 4: Leak-Free C/JNI Embedded Host Wrapper
- **Build:** Implement the C/C++ `JNI_CreateJavaVM` embeddable wrapper with explicit `PushLocalFrame`/`PopLocalFrame` reference management and `System.exit()` protection.
- **Automated Gate:** Run a multi-threaded C stress test compiled with AddressSanitizer (`-fsanitize=address,undefined`) / Valgrind and JNI `-Xcheck:jni`.
- **Pass Criteria:** Zero JNI warnings (`-Xcheck:jni`), zero ASan/Valgrind leaks, and clean shutdown.

### Milestone 5: WebView Challenge/JS Bridge & Live `libmpv` Playback Check
- **Build:** Wire the native/JNI `CompletableFuture` WebView handoff (`WKWebView` / `WebView2` / `WebKitGTK`) and live `libmpv` playback initialization.
- **Automated Gate:** Run integration test simulating a Cloudflare/JS cookie challenge -> `OkHttp` `CookieJar` injection -> `libmpv` stream open (`FILE_LOADED` event).
- **Pass Criteria:** `libmpv` reaches `FILE_LOADED` without HTTP 403/401 errors.

### Milestone 6: Cross-Platform Packaging (Linux x64, Windows x64, iOS ARM64)
- **Build:** Automate static/bundled builds for Linux, Windows, and iOS (`libjvm.a` + `libffi.a` + `libmpv` `.xcframework`).
- **Automated Gate:** Verify symbol resolution (`nm` / `otool -L` / `dumpbin`) to confirm zero missing dynamic symbols or forbidden JIT entitlements on iOS, and run smoke queries on each target.
- **Pass Criteria:** Clean linker verification and passing end-to-end smoke test on all three OSes.

---

## 5. Self-Critique Loop Before Delivering Any Code
Before outputting code or build commands, perform a 4-point check:
1. **Sanity & Conventions Check:** Did I read `AGENTS.md` and follow workspace rules and conventions?
2. **Embeddability & Grounding Check:** Am I prioritizing the embeddable native layer instead of over-writing Java code, and is every external class, JNI function, `mpv` property, and compiler flag backed by an inspected file/header in this workspace?
3. **Scope Check:** Does this change avoid `java.desktop`, JIT assumptions, and fine-grained JNI object leaks?
4. **Verification Check:** Did I include the exact test command and expected assertion to prove this step works?