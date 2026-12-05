package android.net;

import java.net.URI;
import java.net.URISyntaxException;
import java.net.URLDecoder;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;

public final class Uri {
    private final URI value;

    private Uri(URI value) {
        this.value = value;
    }

    public static Uri parse(String value) {
        return new Uri(URI.create(value));
    }

    public static String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8).replace("+", "%20");
    }

    public static String decode(String value) {
        return URLDecoder.decode(value.replace("+", "%2B"), StandardCharsets.UTF_8);
    }

    public static Uri withAppendedPath(Uri baseUri, String pathSegment) {
        Builder builder = baseUri.buildUpon();
        String path = baseUri.value.getRawPath();
        builder.path = path == null || path.isEmpty()
                ? "/" + encode(pathSegment)
                : (path.endsWith("/") ? path : path + "/") + encode(pathSegment);
        return builder.build();
    }

    public String getScheme() {
        return value.getScheme();
    }

    public String getHost() {
        return value.getHost();
    }

    public int getPort() {
        return value.getPort();
    }

    public String getPath() {
        return value.getPath();
    }

    public String getLastPathSegment() {
        String path = value.getRawPath();
        if (path == null || path.isEmpty()) {
            return null;
        }
        int end = path.endsWith("/") ? path.length() - 1 : path.length();
        int start = path.lastIndexOf('/', end - 1) + 1;
        return decode(path.substring(start, end));
    }

    public String getQuery() {
        return value.getQuery();
    }

    public String getQueryParameter(String key) {
        String query = value.getRawQuery();
        if (query == null) {
            return null;
        }
        for (String pair : query.split("&")) {
            int separator = pair.indexOf('=');
            String name = separator < 0 ? pair : pair.substring(0, separator);
            if (decode(name).equals(key)) {
                return separator < 0 ? "" : decode(pair.substring(separator + 1));
            }
        }
        return null;
    }

    public Builder buildUpon() {
        return new Builder(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }

    public static final class Builder {
        private String scheme;
        private String authority;
        private String path;
        private String query;
        private String fragment;

        private Builder(URI uri) {
            scheme = uri.getScheme();
            authority = uri.getRawAuthority();
            path = uri.getRawPath();
            query = uri.getRawQuery();
            fragment = uri.getRawFragment();
        }

        public Builder scheme(String scheme) {
            this.scheme = scheme;
            return this;
        }

        public Builder authority(String authority) {
            this.authority = authority;
            return this;
        }

        public Builder appendPath(String segment) {
            path = (path == null ? "" : path);
            path = (path.endsWith("/") ? path : path + "/") + encode(segment);
            return this;
        }

        public Builder path(String path) {
            try {
                this.path = new URI(null, null, path, null).getRawPath();
            } catch (URISyntaxException exception) {
                throw new IllegalArgumentException("Invalid URI path", exception);
            }
            return this;
        }

        public Builder appendQueryParameter(String key, String value) {
            String pair = encode(key) + "=" + encode(value);
            query = query == null || query.isEmpty() ? pair : query + "&" + pair;
            return this;
        }

        public Builder fragment(String fragment) {
            try {
                this.fragment = fragment == null ? null : new URI(null, null, fragment).getRawFragment();
            } catch (URISyntaxException exception) {
                throw new IllegalArgumentException("Invalid URI fragment", exception);
            }
            return this;
        }

        public Uri build() {
            StringBuilder result = new StringBuilder();
            if (scheme != null) {
                result.append(scheme).append(':');
            }
            if (authority != null) {
                result.append("//").append(authority);
            }
            if (path != null) {
                result.append(path);
            }
            if (query != null) {
                result.append('?').append(query);
            }
            if (fragment != null) {
                result.append('#').append(fragment);
            }
            return new Uri(URI.create(result.toString()));
        }
    }
}
