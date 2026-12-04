package org.dayo.runtime;

import java.io.IOException;
import java.net.URL;
import java.net.URLClassLoader;
import java.nio.file.Files;
import java.nio.file.Path;

public final class ExtensionClassLoader extends URLClassLoader {
    public ExtensionClassLoader(Path extensionJar, ClassLoader hostClassLoader) throws IOException {
        super(new URL[]{toJarUrl(extensionJar)}, hostClassLoader);
    }

    private static URL toJarUrl(Path extensionJar) throws IOException {
        Path jar = extensionJar.toAbsolutePath().normalize();
        if (!Files.isRegularFile(jar)) {
            throw new IOException("Extension JAR does not exist or is not a file: " + jar);
        }
        return jar.toUri().toURL();
    }
}
