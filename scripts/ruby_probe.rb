#!/usr/bin/env ruby
# frozen_string_literal: true

# Probe every table-like Ruby Encoding in both directions and write
# .sources/ruby-probed/<stem>.json (consumed by
# parse_all.parse_ruby_probed).  Run via scripts/probe_ruby.py, which
# builds the pinned Ruby release first; this script itself only needs
# a ruby binary of that version.
#
# Method (mirrors scripts/probe_libiconv.py):
#   encode: every Unicode scalar value, chunked with a separator and
#           an undef-replacement sentinel; chunks whose field count
#           does not match (separator byte inside a word) fall back
#           to per-character probing.
#   decode: breadth-first over byte prefixes; a prefix is extended
#           only when Ruby reports it as "incomplete", so invalid
#           bytes are pruned.  Encoder-emitted words are also decoded
#           as a whole (UTF8-MAC composition: a valid prefix can be
#           part of a longer word).
# Flags follow the UCM convention used across this project:
#   |0 word decodes to the code points and re-encodes to the same word
#   |3 word decodes but re-encodes differently (decode-only)
#   |1 encoder emits the word for a code point it does not decode to
#
# Excluded encodings are listed in EXCLUDE with reasons: algorithmic
# and stateful encodings duplicate the std:* models, dummy encodings
# have no character repertoire of their own, and Emacs-Mule / EUC-TW /
# MacJapanese / Windows-1258 / GB1988 / macCentEuro / macThai have
# no Unicode transcoder in Ruby at all
# (Encoding::ConverterNotFoundError both ways), so there is no Ruby
# mapping table to probe for them.
#
# Note on stateless-ISO-2022-JP(-KDDI): Ruby's stateless form is an
# internal representation whose words start with marker bytes 0x90 /
# 0x92, not the ISO-2022 wire escape sequences.  The probed table is
# truthful to Ruby's Encoding, not to the wire format.

require "json"
require "fileutils"

OUT = ARGV[0] or abort "usage: ruby_probe.rb OUTDIR [encoding...]"
FileUtils.mkdir_p(OUT)
only = ARGV[1..]

EXCLUDE = {
  "ASCII-8BIT" => "binary identity, not a character encoding table",
  "UTF-8" => "algorithmic, std:utf-8 model",
  "UTF-16BE" => "algorithmic, std model",
  "UTF-16LE" => "algorithmic, std model",
  "UTF-32BE" => "algorithmic, std model",
  "UTF-32LE" => "algorithmic, std model",
  "UTF-16" => "dummy (BOM-generic)",
  "UTF-32" => "dummy (BOM-generic)",
  "CESU-8" => "algorithmic, std:cesu-8 model",
  "ISO-2022-JP" => "stateful dummy, std:iso-2022-jp model",
  "ISO-2022-JP-2" => "stateful dummy, std:iso-2022-jp-2 model",
  "CP50220" => "stateful dummy, std:cp50220 model",
  "CP50221" => "stateful dummy, std:cp50221 model",
  "ISO-2022-JP-KDDI" => "stateful dummy, no std model yet",
  "UTF-7" => "stateful dummy, std:utf-7 model",
  "Emacs-Mule" => "no Unicode transcoder in Ruby",
  "EUC-TW" => "no Unicode transcoder in Ruby",
  "MacJapanese" => "no Unicode transcoder in Ruby",
  "Windows-1258" => "no Unicode transcoder in Ruby",
  "GB1988" => "no Unicode transcoder in Ruby",
  "macCentEuro" => "no Unicode transcoder in Ruby",
  "macThai" => "no Unicode transcoder in Ruby",
}.freeze

ALL_SCALARS = (0..0x10FFFF).reject { |c| (0xD800..0xDFFF).cover?(c) }.freeze
SENTINEL = "\x01\x02\x03\x04\x05\x06\x07\x08"
SEP = "\n"
MAX_WORD = 8

def encode_map(enc)
  map = {}
  begin
    sentinel_field = SENTINEL.encode(enc).bytes
  rescue StandardError
    sentinel_field = nil
  end
  sep_str = SEP.encode(enc)
  ALL_SCALARS.each_slice(8192) do |slice|
    chunk = slice.map { |c| c.chr(Encoding::UTF_8) }.join(SEP)
    fields = nil
    begin
      t = chunk.encode(enc, undef: :replace, replace: SENTINEL)
      f = t.split(sep_str, -1)
      fields = f if f.size == slice.size
    rescue StandardError
      fields = nil
    end
    if fields
      slice.zip(fields) do |cp, field|
        b = field.bytes
        map[cp] = b unless b == sentinel_field
      end
    else
      slice.each do |cp|
        begin
          map[cp] = cp.chr(Encoding::UTF_8).encode(enc).bytes
        rescue Encoding::UndefinedConversionError,
               Encoding::ConverterNotFoundError
          # unmappable code point
        end
      end
    end
  end
  map
end

def try_decode(enc, bytes)
  bytes.pack("C*").force_encoding(enc).encode(Encoding::UTF_8).codepoints
rescue Encoding::InvalidByteSequenceError => e
  e.message.start_with?("incomplete") ? :incomplete : :invalid
rescue Encoding::UndefinedConversionError
  :invalid
end

# Chunked decode of pattern-enumerated candidate words (GB18030
# four-byte ranges, UTF-8-structured encodings), where breadth-first
# per-word probing would need >1M decode calls.  Candidates must not
# contain the separator byte 0x0A.  A chunk whose field count does
# not match (invalid sequence resynchronisation ate the separator)
# falls back to per-word probing.
def decode_candidates(enc, map, candidates)
  candidates.each_slice(8192) do |slice|
    bytes = slice.flat_map { |w| w + [0x0A] }
    fields = nil
    begin
      t = bytes.pack("C*").force_encoding(enc)
               .encode(Encoding::UTF_8, invalid: :replace,
                       undef: :replace, replace: "\u{10FFFE}")
      f = t.split("\n", -1)
      fields = f if f.size == slice.size + 1
    rescue StandardError
      fields = nil
    end
    if fields
      slice.zip(fields) do |word, field|
        map[word] = field.codepoints unless field == "\u{10FFFE}"
      end
    else
      slice.each do |word|
        r = try_decode(enc, word)
        map[word] = r if r.is_a?(Array)
      end
    end
  end
  map
end

def decode_map(enc, enc_map)
  map = {}
  if enc == "GB18030"
    (0..255).each do |b|
      r = try_decode(enc, [b])
      map[[b]] = r if r.is_a?(Array)
    end
    decode_candidates(enc, map,
                      (0x81..0xFE).flat_map { |b1|
                        (0x40..0xFE).reject { |b2| b2 == 0x7F }
                                    .map { |b2| [b1, b2] }
                      })
    decode_candidates(enc, map,
                      (0x81..0xFE).flat_map { |b1|
                        (0x30..0x39).flat_map { |b2|
                          (0x81..0xFE).flat_map { |b3|
                            (0x30..0x39).map { |b4| [b1, b2, b3, b4] }
                          }
                        }
                      })
  elsif %w[UTF8-MAC UTF8-DoCoMo UTF8-KDDI UTF8-SoftBank].include?(enc)
    (0..255).each do |b|
      r = try_decode(enc, [b])
      map[[b]] = r if r.is_a?(Array)
    end
    decode_candidates(enc, map,
                      ALL_SCALARS.select { |cp| cp >= 0x80 }
                                 .map { |cp| cp.chr(Encoding::UTF_8).bytes })
  else
    queue = (0..255).map { |b| [b] }
    head = 0
    while head < queue.size
      word = queue[head]
      head += 1
      case (r = try_decode(enc, word))
      when :incomplete
        raise "#{enc}: incomplete at cap #{word.inspect}" if word.size >= MAX_WORD

        (0..255).each { |b| queue << (word + [b]) }
      when :invalid
        # hole
      else
        map[word] = r
      end
    end
  end
  enc_map.each_value do |word|
    next if map.key?(word)

    r = try_decode(enc, word)
    map[word] = r if r.is_a?(Array)
  end
  map
end

targets = Encoding.list.map(&:name) - EXCLUDE.keys
targets &= only unless only.empty?
targets.each do |name|
  t0 = Time.now
  em = encode_map(name)
  dm = decode_map(name, em)
  mappings = []
  dm.each do |word, cps|
    flag = (cps.size == 1 && em[cps[0]] == word) ? 0 : 3
    mappings << [word.map { |b| "%02x" % b }.join, cps, flag]
  end
  em.each do |cp, word|
    next if dm[word] == [cp]

    mappings << [word.map { |b| "%02x" % b }.join, [cp], 1]
  end
  mappings.sort_by! { |hex, cps, flag| [hex, cps, flag] }
  stem = name.downcase.gsub(/[^a-z0-9]+/, "_")
  data = {
    "stem" => stem, "name" => name,
    "aliases" => Encoding.find(name).names,
    "ruby_version" => RUBY_VERSION,
    "mb_cur_min" => mappings.map { |m| m[0].size / 2 }.min,
    "mb_cur_max" => mappings.map { |m| m[0].size / 2 }.max,
    "mappings" => mappings,
  }
  File.write(File.join(OUT, "#{stem}.json"), JSON.generate(data))
  warn format("%<name>s: encode=%<e>d decode=%<d>d mappings=%<m>d (%<t>.1fs)",
              name: name, e: em.size, d: dm.size, m: mappings.size,
              t: Time.now - t0)
end
warn "excluded: #{EXCLUDE.map { |k, v| "#{k} (#{v})" }.join('; ')}"
