package com.scrapstorm.reforge.blackoutlab;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Base64;
import java.nio.charset.StandardCharsets;

/** Decode only Godot-originated messages. No logger here: the instrumentation
 * shares the game PID, and echoing rejected messages creates feedback loops. */
final class TelemetryDecoder {
    private static final String FULL = "SCRAPSTORM_QA ";
    private static final String PART = "SCRAPSTORM_QA_PART ";
    private static final int MAX_PARTS = 128, MAX_PENDING = 24;
    private final Map<Long, Pieces> pending = new LinkedHashMap<>();
    private static final class Pieces {
        final String[] chunks;
        int count;
        Pieces(int n) { chunks = new String[n]; }
    }
    String accept(String line) {
        if (!line.startsWith("I/godot")) return null;
        int prefixEnd = line.indexOf("): ");
        if (prefixEnd < 0) return null;
        String message = line.substring(prefixEnd + 3);
        if (message.startsWith(FULL)) return message.substring(FULL.length());
        if (!message.startsWith(PART)) return null;
        String[] tokens = message.substring(PART.length()).split(" ", 4);
        if (tokens.length != 4) return null;
        try {
            long id = Long.parseLong(tokens[0]);
            int index = Integer.parseInt(tokens[1]), total = Integer.parseInt(tokens[2]);
            if (id < 1 || total < 1 || total > MAX_PARTS || index < 0 || index >= total ||
                    tokens[3].length() > 240 || (index < total - 1 && tokens[3].length() != 240)) return null;
            Pieces pieces = pending.get(id);
            if (pieces == null) {
                if (pending.size() >= MAX_PENDING) pending.remove(pending.keySet().iterator().next());
                pieces = new Pieces(total);
                pending.put(id, pieces);
            }
            if (pieces.chunks.length != total) { pending.remove(id); return null; }
            if (pieces.chunks[index] != null) {
                if (!pieces.chunks[index].equals(tokens[3])) pending.remove(id);
                return null;
            }
            pieces.chunks[index] = tokens[3];
            if (++pieces.count != total) return null;
            StringBuilder complete = new StringBuilder(total * 240);
            for (String chunk: pieces.chunks) complete.append(chunk);
            pending.remove(id);
            try { return new String(Base64.getDecoder().decode(complete.toString()), StandardCharsets.UTF_8); }
            catch (IllegalArgumentException ex) { return null; }
        } catch (NumberFormatException ex) {
            return null;
        }
    }
}
