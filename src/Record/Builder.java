    // Builder owns its intermediate maps. Optimized fresh records can also
    // arrive as immutable Map implementations, so copy those on first write.
    // Subsequent steps reuse and return the mutable map from the previous step.
    private static java.util.Map<String, Object> __builderMap(Object rec) {
        java.util.Map<String, Object> map = (java.util.Map<String, Object>) rec;
        return rec instanceof java.util.LinkedHashMap ? map : new java.util.LinkedHashMap<>(map);
    }

    // Always copy the public input, including a mutable map captured elsewhere.
    public static Object copyRecord = (java.util.function.Function<Object, Object>) (rec) ->
        new java.util.LinkedHashMap<>((java.util.Map<String, Object>) rec);

    public static Object unsafeInsert = (java.util.function.Function<Object, Object>) (l) ->
        (java.util.function.Function<Object, Object>) (a) ->
        (java.util.function.Function<Object, Object>) (rec) -> {
            java.util.Map<String, Object> map = __builderMap(rec);
            map.put((String) l, a);
            return map;
        };

    public static Object unsafeModify = (java.util.function.Function<Object, Object>) (l) ->
        (java.util.function.Function<Object, Object>) (f) ->
        (java.util.function.Function<Object, Object>) (rec) -> {
            java.util.Map<String, Object> map = __builderMap(rec);
            map.put((String) l, ((java.util.function.Function<Object, Object>) f).apply(map.get((String) l)));
            return map;
        };

    public static Object unsafeDelete = (java.util.function.Function<Object, Object>) (l) ->
        (java.util.function.Function<Object, Object>) (rec) -> {
            java.util.Map<String, Object> map = __builderMap(rec);
            map.remove((String) l);
            return map;
        };

    public static Object unsafeRename = (java.util.function.Function<Object, Object>) (l1) ->
        (java.util.function.Function<Object, Object>) (l2) ->
        (java.util.function.Function<Object, Object>) (rec) -> {
            java.util.Map<String, Object> map = __builderMap(rec);
            map.put((String) l2, map.remove((String) l1));
            return map;
        };
