import java.io.*;
import java.nio.*;
import java.nio.charset.*;
import java.nio.file.*;
import java.util.*;

// Probe every table-like OpenJDK charset in both directions and write
// .sources/openjdk-probed/<stem>.json (consumed by
// parse_all.parse_openjdk_probed).  Run via scripts/probe_openjdk.py,
// which extracts the pinned Temurin JDK first; this program itself only
// needs a java binary of that version (single-file source launch).
//
// Method (mirrors scripts/ruby_probe.rb):
//   encode: every Unicode scalar value, chunked with a U+0000 separator
//           and an undef-replacement sentinel byte sequence; chunks
//           whose field count does not match fall back to
//           per-character probing with REPORT.
//   decode: breadth-first over byte prefixes; a prefix is extended
//           only when the decoder reports underflow with input left
//           over (incomplete), so invalid bytes are pruned.
//           Encoder-emitted words are also decoded as a whole.
//           GB18030 four-byte ranges are pattern-enumerated in chunks.
//   EBCDIC mixed SBCS/DBCS charsets (x-IBM930 family): the encoder
//           wraps DBCS words in SO (0x0E) .. SI (0x0F).  Those words
//           are stored unwrapped (1-byte SBCS words + 2-byte DBCS
//           words) with uconv_class EBCDIC_STATEFUL, matching the
//           ICU UCM representation analyze_all.py models; decode
//           probing wraps DBCS candidates in SO..SI.
// Flags follow the UCM convention used across this project:
//   |0 word decodes to the code points and re-encodes to the same word
//   |3 word decodes but re-encodes differently (decode-only)
//   |1 encoder emits the word for a code point it does not decode to
//
// Excluded charsets are listed in EXCLUDE with reasons: algorithmic
// UTF/CESU-8 and stateful ISO-2022 duplicate the std:* models, and
// x-JISAutoDetect is a detector, not a mapping table.
public class OpenJdkProbe {
    static final Map<String, String> EXCLUDE = Map.ofEntries(
        Map.entry("UTF-8", "algorithmic, std:utf-8 model"),
        Map.entry("UTF-16", "algorithmic BOM-generic, std model"),
        Map.entry("UTF-16BE", "algorithmic, std model"),
        Map.entry("UTF-16LE", "algorithmic, std model"),
        Map.entry("UTF-32", "algorithmic BOM-generic, std model"),
        Map.entry("UTF-32BE", "algorithmic, std model"),
        Map.entry("UTF-32LE", "algorithmic, std model"),
        Map.entry("CESU-8", "algorithmic, std:cesu-8 model"),
        Map.entry("x-UTF-16LE-BOM", "algorithmic BOM variant, std model"),
        Map.entry("X-UTF-32BE-BOM", "algorithmic BOM variant, std model"),
        Map.entry("X-UTF-32LE-BOM", "algorithmic BOM variant, std model"),
        Map.entry("ISO-2022-CN", "stateful, decode-only in OpenJDK"),
        Map.entry("ISO-2022-JP", "stateful, std:iso-2022-jp model"),
        Map.entry("ISO-2022-JP-2", "stateful, std:iso-2022-jp-2 model"),
        Map.entry("ISO-2022-KR", "stateful, std:iso-2022-kr model"),
        Map.entry("x-ISO-2022-CN-CNS", "stateful ISO-2022-CN variant"),
        Map.entry("x-ISO-2022-CN-GB", "stateful ISO-2022-CN variant"),
        Map.entry("x-windows-50220", "stateful, std:cp50220 model"),
        Map.entry("x-windows-50221", "stateful, std:cp50221 model"),
        Map.entry("x-windows-iso2022jp", "stateful ISO-2022-JP variant"),
        Map.entry("x-JISAutoDetect", "detector charset, not a mapping table"));

    // EBCDIC-family charsets whose SBCS table is not ASCII-based.
    // (Mixed SBCS/DBCS ones are detected from SO/SI wrapping instead.)
    static boolean isEbcdicName(String name) {
        return name.startsWith("IBM") || name.startsWith("x-IBM");
    }

    static final int MAX_WORD = 8;
    // Replacement sentinel: 0xFF repeated to the encoder's maximum
    // word length (replaceWith rejects longer).  A field equal to the
    // sentinel is re-probed individually, since a code point may
    // genuinely encode to those bytes.

    static String hex(byte[] b) {
        StringBuilder s = new StringBuilder();
        for (byte x : b) s.append(String.format("%02x", x));
        return s.toString();
    }

    static byte[] encodeOne(Charset cs, int cp) {
        try {
            ByteBuffer bb = cs.newEncoder()
                .onUnmappableCharacter(CodingErrorAction.REPORT)
                .onMalformedInput(CodingErrorAction.REPORT)
                .encode(CharBuffer.wrap(Character.toChars(cp)));
            byte[] b = new byte[bb.remaining()];
            bb.get(b);
            return b;
        } catch (CharacterCodingException e) {
            return null;
        }
    }

    // cp -> word (raw encoder output, SO/SI wrapping still present)
    static Map<Integer, byte[]> encodeMap(Charset cs) {
        Map<Integer, byte[]> map = new TreeMap<>();
        // Separator code point: U+0000 normally; charset-table
        // charsets (x-JIS0208, JIS_X0212-1990) have no NUL, so fall
        // back to space / ideographic space.  A separator word that
        // occurs inside other words only breaks the field count,
        // which falls back to per-character probing.
        int sepCp = -1;
        byte[] sep = null;
        for (int cand : new int[]{0, 0x20, 0x3000, 0x3042, 0x4E2D}) {
            sep = encodeOne(cs, cand);
            if (sep != null) { sepCp = cand; break; }
        }
        if (sep == null) {
            // Last resort: first encodable BMP code point
            // (JIS_X0212-1990 repertoire starts at U+00A1).
            for (int cp = 0xA1; cp < 0x10000 && sep == null; cp++) {
                if (cp >= 0xD800 && cp <= 0xDFFF) continue;
                sep = encodeOne(cs, cp);
                if (sep != null) sepCp = cp;
            }
        }
        if (sep == null)
            throw new IllegalStateException(cs + ": no separator");
        List<Integer> scalars = new ArrayList<>();
        for (int cp = 0; cp <= 0x10FFFF; cp++)
            if (cp != sepCp && (cp < 0xD800 || cp > 0xDFFF)) scalars.add(cp);
        map.put(sepCp, sep);
        // replaceWith requires a legal byte sequence for the
        // charset; use the encoding of U+FFFD, else '?', else any
        // encodable BMP code point other than the separator
        // (JIS_X0212-1990 has neither U+FFFD nor '?').
        byte[] sentinel = encodeOne(cs, 0xFFFD);
        if (sentinel == null) sentinel = encodeOne(cs, '?');
        for (int cp = 0xA1; cp < 0x10000 && sentinel == null; cp++) {
            if (cp == sepCp || (cp >= 0xD800 && cp <= 0xDFFF)) continue;
            sentinel = encodeOne(cs, cp);
        }
        if (sentinel == null)
            throw new IllegalStateException(cs + ": no sentinel");
        int chunk = 8192;
        for (int i = 0; i < scalars.size(); i += chunk) {
            List<Integer> slice = scalars.subList(i, Math.min(i + chunk, scalars.size()));
            StringBuilder sb = new StringBuilder();
            for (int j = 0; j < slice.size(); j++) {
                if (j > 0) sb.appendCodePoint(sepCp);
                sb.appendCodePoint(slice.get(j));
            }
            List<byte[]> fields = null;
            try {
                ByteBuffer bb = cs.newEncoder()
                    .onUnmappableCharacter(CodingErrorAction.REPLACE)
                    .replaceWith(sentinel)
                    .onMalformedInput(CodingErrorAction.REPORT)
                    .encode(CharBuffer.wrap(sb));
                byte[] all = new byte[bb.remaining()];
                bb.get(all);
                fields = split(all, sep);
                if (fields.size() != slice.size()) fields = null;
            } catch (CharacterCodingException e) {
                fields = null;
            }
            if (fields != null) {
                for (int j = 0; j < slice.size(); j++) {
                    byte[] f = fields.get(j);
                    if (!Arrays.equals(f, sentinel)) {
                        map.put(slice.get(j), f);
                    } else {
                        byte[] b = encodeOne(cs, slice.get(j));
                        if (b != null) map.put(slice.get(j), b);
                    }
                }
            } else {
                for (int cp : slice) {
                    byte[] b = encodeOne(cs, cp);
                    if (b != null) map.put(cp, b);
                }
            }
        }
        return map;
    }

    static List<byte[]> split(byte[] all, byte[] sep) {
        List<byte[]> out = new ArrayList<>();
        int start = 0;
        outer:
        for (int i = 0; i + sep.length <= all.length; i++) {
            for (int k = 0; k < sep.length; k++)
                if (all[i + k] != sep[k]) continue outer;
            out.add(Arrays.copyOfRange(all, start, i));
            start = i + sep.length;
            i += sep.length - 1;
        }
        out.add(Arrays.copyOfRange(all, start, all.length));
        return out;
    }

    // Decode one word with REPORT.  Returns code points, or null for
    // invalid/unmappable, or INCOMPLETE marker via exception-free code:
    // we return a one-element array {-1} for incomplete prefixes.
    static final int[] INCOMPLETE = {-1};

    static int[] tryDecode(Charset cs, byte[] word) {
        // Fresh decoder per word: some stateful decoders (ISCII91)
        // do not clear pending state on reset().
        CharsetDecoder dec = newDecoder(cs);
        ByteBuffer in = ByteBuffer.wrap(word);
        CharBuffer out = CharBuffer.allocate(16);
        CoderResult r = dec.decode(in, out, false);
        if (r.isError()) return null;
        if (out.position() == 0 && in.hasRemaining()) return INCOMPLETE;
        if (in.hasRemaining()) return null; // partial consumption: not a word
        out.flip();
        return out.toString().codePoints().toArray();
    }

    static void decodeCandidates(Charset cs, Map<String, int[]> map,
                                 List<byte[]> candidates) {
        // Chunked decode joined by 0x0A, replacement U+FFFD.
        int chunk = 8192;
        for (int i = 0; i < candidates.size(); i += chunk) {
            List<byte[]> slice = candidates.subList(
                i, Math.min(i + chunk, candidates.size()));
            ByteArrayOutputStream bos = new ByteArrayOutputStream();
            for (byte[] w : slice) { bos.write(w, 0, w.length); bos.write(0x0A); }
            String s = new String(bos.toByteArray(), cs);
            // Note: default REPLACE uses U+FFFD; a candidate genuinely
            // decoding to U+FFFD would be lost here and recovered by
            // the encoder-word pass / per-word fallback below.
            String[] fields = s.split("\n", -1);
            if (fields.length == slice.size() + 1) {
                for (int j = 0; j < slice.size(); j++) {
                    if (!fields[j].equals("\uFFFD") && !fields[j].isEmpty())
                        map.put(hex(slice.get(j)),
                                fields[j].codePoints().toArray());
                }
            } else {
                for (byte[] w : slice) {
                    int[] r = tryDecode(cs, w);
                    if (r != null && r != INCOMPLETE) map.put(hex(w), r);
                }
            }
        }
    }

    static CharsetDecoder newDecoder(Charset cs) {
        return cs.newDecoder()
            .onMalformedInput(CodingErrorAction.REPORT)
            .onUnmappableCharacter(CodingErrorAction.REPORT);
    }

    // word hex -> code points.  For EBCDIC-stateful charsets the keys
    // are unwrapped (SBCS 1-byte and DBCS 2-byte words).
    static Map<String, int[]> decodeMap(Charset cs, boolean ebcdicStateful,
                                        Collection<byte[]> encWords) {
        Map<String, int[]> map = new TreeMap<>();
        if (ebcdicStateful) {
            for (int b = 0; b < 256; b++) {
                if (b == 0x0E || b == 0x0F) continue;
                int[] r = tryDecode(cs, new byte[]{(byte) b});
                if (r != null && r != INCOMPLETE)
                    map.put(hex(new byte[]{(byte) b}), r);
            }
            for (int b1 = 0; b1 < 256; b1++)
                for (int b2 = 0; b2 < 256; b2++) {
                    byte[] w = {0x0E, (byte) b1, (byte) b2, 0x0F};
                    int[] r = tryDecode(cs, w);
                    if (r != null && r != INCOMPLETE && r.length == 1)
                        map.put(hex(new byte[]{(byte) b1, (byte) b2}), r);
                }
            return map;
        }
        if (cs.name().equals("GB18030")) {
            for (int b = 0; b < 256; b++) {
                int[] r = tryDecode(cs, new byte[]{(byte) b});
                if (r != null && r != INCOMPLETE)
                    map.put(hex(new byte[]{(byte) b}), r);
            }
            List<byte[]> two = new ArrayList<>();
            for (int b1 = 0x81; b1 <= 0xFE; b1++)
                for (int b2 = 0x40; b2 <= 0xFE; b2++)
                    if (b2 != 0x7F) two.add(new byte[]{(byte) b1, (byte) b2});
            decodeCandidates(cs, map, two);
            List<byte[]> four = new ArrayList<>();
            for (int b1 = 0x81; b1 <= 0xFE; b1++)
                for (int b2 = 0x30; b2 <= 0x39; b2++)
                    for (int b3 = 0x81; b3 <= 0xFE; b3++)
                        for (int b4 = 0x30; b4 <= 0x39; b4++)
                            four.add(new byte[]{(byte) b1, (byte) b2,
                                                (byte) b3, (byte) b4});
            decodeCandidates(cs, map, four);
        } else {
            ArrayDeque<byte[]> queue = new ArrayDeque<>();
            for (int b = 0; b < 256; b++) queue.add(new byte[]{(byte) b});
            while (!queue.isEmpty()) {
                byte[] w = queue.poll();
                int[] r = tryDecode(cs, w);
                if (r == INCOMPLETE) {
                    if (w.length >= MAX_WORD)
                        throw new IllegalStateException(
                            cs + ": incomplete at cap " + hex(w));
                    for (int b = 0; b < 256; b++) {
                        byte[] nw = Arrays.copyOf(w, w.length + 1);
                        nw[w.length] = (byte) b;
                        queue.add(nw);
                    }
                } else if (r != null && r.length > 0) {
                    map.put(hex(w), r);
                }
            }
        }
        for (byte[] w : encWords) {
            String h = hex(w);
            if (!map.containsKey(h)) {
                int[] r = tryDecode(cs, w);
                if (r != null && r != INCOMPLETE && r.length > 0) map.put(h, r);
            }
        }
        return map;
    }

    static String stem(String name) {
        return name.toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]+", "_")
                   .replaceAll("^_+|_+$", "");
    }

    static String jsonEscape(String s) {
        return s.replace("\\", "\\\\").replace("\"", "\\\"");
    }

    public static void main(String[] args) throws Exception {
        if (args.length < 1) throw new IllegalArgumentException(
            "usage: OpenJdkProbe OUTDIR [charset...]");
        Path outDir = Path.of(args[0]);
        Files.createDirectories(outDir);
        Set<String> only = new HashSet<>(Arrays.asList(args).subList(1, args.length));
        String version = System.getProperty("java.version");
        List<Charset> targets = new ArrayList<>();
        for (Charset cs : Charset.availableCharsets().values()) {
            if (EXCLUDE.containsKey(cs.name())) continue;
            if (!only.isEmpty() && !only.contains(cs.name())) continue;
            targets.add(cs);
        }
        var pool = java.util.concurrent.Executors.newFixedThreadPool(
            Math.max(1, Runtime.getRuntime().availableProcessors()));
        List<java.util.concurrent.Future<?>> futures = new ArrayList<>();
        for (Charset cs : targets) {
            futures.add(pool.submit(() -> {
            String name = cs.name();
            long t0 = System.nanoTime();
            Map<Integer, byte[]> enc = encodeMap(cs);
            boolean ebcdicStateful = enc.values().stream().anyMatch(
                w -> w.length == 4 && w[0] == 0x0E && w[3] == 0x0F);
            // Unwrap SO/SI for the stored table.
            Map<Integer, byte[]> encStored = new TreeMap<>();
            for (var e : enc.entrySet()) {
                byte[] w = e.getValue();
                if (ebcdicStateful && w.length == 4 && w[0] == 0x0E && w[3] == 0x0F)
                    w = Arrays.copyOfRange(w, 1, 3);
                encStored.put(e.getKey(), w);
            }
            Map<String, int[]> dec = decodeMap(cs, ebcdicStateful, encStored.values());
            // mappings: [hex, [cps], flag]
            TreeMap<String, String> rows = new TreeMap<>();
            int mbMin = Integer.MAX_VALUE, mbMax = 0;
            for (var e : dec.entrySet()) {
                int[] cps = e.getValue();
                byte[] encWord = cps.length == 1 ? encStored.get(cps[0]) : null;
                int flag = encWord != null && hex(encWord).equals(e.getKey()) ? 0 : 3;
                rows.put(e.getKey() + "/" + flag, row(e.getKey(), cps, flag));
                int len = e.getKey().length() / 2;
                mbMin = Math.min(mbMin, len); mbMax = Math.max(mbMax, len);
            }
            for (var e : encStored.entrySet()) {
                String h = hex(e.getValue());
                int[] decCps = dec.get(h);
                if (decCps == null || decCps.length != 1 || decCps[0] != e.getKey()) {
                    rows.put(h + "/1/" + e.getKey(), row(h, new int[]{e.getKey()}, 1));
                    int len = e.getValue().length;
                    mbMin = Math.min(mbMin, len); mbMax = Math.max(mbMax, len);
                }
            }
            StringBuilder sb = new StringBuilder();
            sb.append("{\"stem\": \"").append(stem(name))
              .append("\", \"name\": \"").append(jsonEscape(name))
              .append("\", \"aliases\": [");
            boolean first = true;
            for (String a : new TreeSet<>(cs.aliases())) {
                if (!first) sb.append(", ");
                sb.append('"').append(jsonEscape(a)).append('"');
                first = false;
            }
            sb.append("], \"java_version\": \"").append(version).append('"');
            if (ebcdicStateful)
                sb.append(", \"uconv_class\": \"EBCDIC_STATEFUL\", "
                          + "\"charset_family\": \"EBCDIC\"");
            else if (isEbcdicName(name))
                sb.append(", \"charset_family\": \"EBCDIC\"");
            sb.append(", \"mb_cur_min\": ").append(mbMin)
              .append(", \"mb_cur_max\": ").append(mbMax)
              .append(", \"mappings\": [");
            sb.append(String.join(", ", rows.values()));
            sb.append("]}\n");
            Files.writeString(outDir.resolve(stem(name) + ".json"), sb.toString());
            System.out.printf("%s: enc=%d dec=%d rows=%d mb=%d-%d%s %.1fs%n",
                name, encStored.size(), dec.size(), rows.size(), mbMin, mbMax,
                ebcdicStateful ? " EBCDIC_STATEFUL" : "",
                (System.nanoTime() - t0) / 1e9);
            return null;
            }));
        }
        pool.shutdown();
        for (var f : futures) f.get();
        System.out.println("probed " + targets.size() + " charsets, excluded "
            + EXCLUDE.size() + " of " + Charset.availableCharsets().size());
    }

    static String row(String hexWord, int[] cps, int flag) {
        StringBuilder sb = new StringBuilder();
        sb.append("[\"").append(hexWord).append("\", [");
        for (int i = 0; i < cps.length; i++) {
            if (i > 0) sb.append(", ");
            sb.append(cps[i]);
        }
        sb.append("], ").append(flag).append(']');
        return sb.toString();
    }
}
