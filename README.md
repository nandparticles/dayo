# dayo

An embeddable Suwayomi server replacement.

## Host runtime

The initial `host-runtime` module provides the Java 17 build foundation and an
isolated class loader for extension JARs. Build it with:

```sh
gradle :host-runtime:build
```

To check that a class can be loaded from an extension JAR:

```sh
gradle :host-runtime:run --args="/path/to/extension.jar fully.qualified.ExtensionClass"
```

This is the initial Milestone 1 foundation, not yet the manga API smoke test.
That test needs a compatible extension JAR and its API version.
