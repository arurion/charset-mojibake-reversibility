/* Exhaustive probing of one GNU libiconv encoding, both directions.
 *
 * Usage: libiconv_probe ENCODING
 * Output (stdout, one mapping per line):
 *   E <cp_hex> <word_hex>                 encoder: U+cp -> word
 *   D <word_hex> <cp_hex>[,<cp_hex>...] <reenc_word_hex|->
 *                                         decoder: word -> code points,
 *                                         and re-encoding those code points
 *                                         (roundtrip check; "-" = fails)
 *
 * Encode scan: every Unicode scalar value (surrogates excluded) is
 * converted from UTF-32LE to ENCODING individually.
 * Decode scan: breadth-first over byte prefixes.  A prefix that iconv
 * reports as incomplete (EINVAL) is extended by one byte; a prefix that
 * converts cleanly consuming all input is recorded as a word; invalid
 * prefixes (EILSEQ) are pruned.  This assumes table encodings are
 * prefix-free (a complete word is not also a prefix of a longer word),
 * which holds for the libiconv SBCS/MBCS/charset tables probed here;
 * stateful and algorithmic encodings are excluded by the driver script.
 * Words longer than MAX_WORD bytes are not explored.
 */
#include <errno.h>
#include <iconv.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MAX_WORD 8
#define MAX_CPS 8

static iconv_t cd_enc; /* UTF-32LE -> target */
static iconv_t cd_dec; /* target -> UTF-32LE */

/* Convert in[0..inlen) with cd, resetting state first.
 * Returns 0 on clean full conversion, 1 on incomplete input (EINVAL
 * with all input consumed as a prefix), -1 otherwise. */
static int convert(iconv_t cd, const char *in, size_t inlen,
                   char *out, size_t outcap, size_t *outlen) {
    char *inp = (char *)in;
    size_t inleft = inlen;
    char *outp = out;
    size_t outleft = outcap;
    iconv(cd, NULL, NULL, NULL, NULL); /* reset state */
    errno = 0;
    size_t r = iconv(cd, &inp, &inleft, &outp, &outleft);
    *outlen = outcap - outleft;
    if (r != (size_t)-1 && inleft == 0)
        return 0;
    if (errno == EINVAL && inleft > 0 && (size_t)(inp - in) + inleft == inlen
        && *outlen == 0)
        return 1; /* whole input is an incomplete prefix */
    return -1;
}

static void print_hex(const unsigned char *p, size_t n) {
    for (size_t i = 0; i < n; i++)
        printf("%02x", p[i]);
}

int main(int argc, char **argv) {
    if (argc != 2) {
        fprintf(stderr, "usage: %s ENCODING\n", argv[0]);
        return 2;
    }
    const char *enc = argv[1];
    cd_enc = iconv_open(enc, "UTF-32LE");
    cd_dec = iconv_open("UTF-32LE", enc);
    if (cd_enc == (iconv_t)-1 || cd_dec == (iconv_t)-1) {
        fprintf(stderr, "iconv_open failed for %s: %s\n", enc, strerror(errno));
        return 1;
    }

    /* ---- encode scan: all scalar values ---- */
    for (uint32_t cp = 0; cp <= 0x10FFFF; cp++) {
        if (cp >= 0xD800 && cp <= 0xDFFF)
            continue;
        unsigned char in[4] = {cp & 0xFF, (cp >> 8) & 0xFF,
                               (cp >> 16) & 0xFF, (cp >> 24) & 0xFF};
        char out[64];
        size_t outlen;
        if (convert(cd_enc, (char *)in, 4, out, sizeof(out), &outlen) == 0
            && outlen > 0) {
            printf("E %x ", cp);
            print_hex((unsigned char *)out, outlen);
            printf("\n");
        }
    }

    /* ---- decode scan: BFS over byte prefixes ---- */
    /* Queue of prefixes to extend (incomplete ones), plus the initial
     * 256 one-byte candidates handled as level 1. */
    size_t qcap = 1 << 16, qlen = 0, qhead = 0;
    unsigned char (*queue)[MAX_WORD] = malloc(qcap * sizeof(*queue));
    unsigned char *qlens = malloc(qcap);
    if (!queue || !qlens)
        return 1;

    for (int level = 1; level <= MAX_WORD; level++) {
        size_t level_end = (level == 1) ? 256 : qlen;
        for (size_t qi = (level == 1) ? 0 : qhead; qi < level_end; qi++) {
            unsigned char cand[MAX_WORD];
            size_t clen;
            if (level == 1) {
                cand[0] = (unsigned char)qi;
                clen = 1;
            } else {
                memcpy(cand, queue[qi], qlens[qi]);
                clen = qlens[qi];
            }
            char out[MAX_CPS * 4];
            size_t outlen;
            int rc = convert(cd_dec, (char *)cand, clen,
                             out, sizeof(out), &outlen);
            if (rc == 0 && outlen > 0 && outlen % 4 == 0) {
                size_t ncps = outlen / 4;
                /* Re-encode the decoded code points (roundtrip check). */
                char reenc[64];
                size_t reenclen;
                int rrc = convert(cd_enc, out, outlen,
                                  reenc, sizeof(reenc), &reenclen);
                printf("D ");
                print_hex(cand, clen);
                printf(" ");
                for (size_t i = 0; i < ncps; i++) {
                    uint32_t cp = (unsigned char)out[i * 4]
                        | ((uint32_t)(unsigned char)out[i * 4 + 1] << 8)
                        | ((uint32_t)(unsigned char)out[i * 4 + 2] << 16)
                        | ((uint32_t)(unsigned char)out[i * 4 + 3] << 24);
                    printf("%s%x", i ? "," : "", cp);
                }
                printf(" ");
                if (rrc == 0 && reenclen > 0)
                    print_hex((unsigned char *)reenc, reenclen);
                else
                    printf("-");
                printf("\n");
            } else if (rc == 1 && level < MAX_WORD) {
                for (int b = 0; b < 256; b++) {
                    if (qlen == qcap) {
                        qcap *= 2;
                        queue = realloc(queue, qcap * sizeof(*queue));
                        qlens = realloc(qlens, qcap);
                        if (!queue || !qlens)
                            return 1;
                    }
                    memcpy(queue[qlen], cand, clen);
                    queue[qlen][clen] = (unsigned char)b;
                    qlens[qlen] = (unsigned char)(clen + 1);
                    qlen++;
                }
            }
        }
        if (level > 1)
            qhead = level_end;
        if (qlen == qhead && level > 1)
            break;
        if (level == 1 && qlen == 0)
            break;
    }
    return 0;
}
