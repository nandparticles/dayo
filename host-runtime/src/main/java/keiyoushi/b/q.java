package keiyoushi.b;

import kotlinx.serialization.json.Json;
import kotlinx.serialization.json.JsonKt;
import kotlinx.serialization.json.JsonBuilder;
import okhttp3.MediaType;
import kotlin.Unit;
import kotlin.jvm.functions.Function1;

public final class q {
    private static final Json json = JsonKt.Json(Json.Default, new Function1<JsonBuilder, Unit>() {
        @Override
        public Unit invoke(JsonBuilder builder) {
            builder.setIgnoreUnknownKeys(true);
            builder.setLenient(true);
            return Unit.INSTANCE;
        }
    });
    private static final MediaType mediaType = MediaType.get("application/json");

    public static Json a() {
        return json;
    }

    public static MediaType b() {
        return mediaType;
    }
}
