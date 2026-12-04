package org.dayo.runtime;

import java.nio.file.Path;

public final class ExtensionInspector {
    private ExtensionInspector() {
    }

    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            throw new IllegalArgumentException(
                    "Usage: host-runtime <extension.jar> <fully-qualified-class-name>");
        }

        try (ExtensionClassLoader classLoader = new ExtensionClassLoader(
                Path.of(args[0]), ExtensionInspector.class.getClassLoader())) {
            Class<?> extensionClass = Class.forName(args[1], false, classLoader);
            System.out.printf("Loaded %s using %s%n",
                    extensionClass.getName(), extensionClass.getClassLoader());
        }
    }
}
