/* Development-only test for the native root identifier arithmetic. */
#include "rootid.h"
#include <stdio.h>
#include <string.h>

int
main(int argc, char **argv)
{
    char out[1024], exact[2], shortbuf[1];
    enum bk_rootid_status status;

    if (argc == 2 && !strcmp(argv[1], "--interface")) {
        if (bk_rootid_xor_base36("A", "a", exact, sizeof(exact)) != BK_ROOTID_OK ||
            strcmp(exact, "0"))
            return 1;
        if (bk_rootid_xor_base36("a", "5", shortbuf, sizeof(shortbuf)) != BK_ROOTID_ERROR ||
            shortbuf[0] != 0)
            return 1;
        if (bk_rootid_xor_base36("base36", "1", out, sizeof(out)) != BK_ROOTID_UNSUPPORTED ||
            out[0] != 0)
            return 1;
        if (bk_rootid_xor_base36("00000000000000000000000000000",
            "00000000000000000000000000000", exact, sizeof(exact)) != BK_ROOTID_OK ||
            strcmp(exact, "0"))
            return 1;
        if (bk_rootid_xor_base36("000000000000000000000000000g1",
            "0", out, sizeof(out)) != BK_ROOTID_UNSUPPORTED || out[0] != 0)
            return 1;
        if (bk_rootid_xor_base36("ffffffffffffffff", "0", out, sizeof(out))
            != BK_ROOTID_OK || strcmp(out, "3w5e11264sgsf"))
            return 1;
        if (bk_rootid_xor_base36("10000000000000000", "0", out, sizeof(out))
            != BK_ROOTID_OK || strcmp(out, "3w5e11264sgsg"))
            return 1;
        if (bk_rootid_legacy("-1", "23", exact, sizeof(exact)) != BK_ROOTID_ERROR ||
            exact[0] != 0) return 1;
        if (bk_rootid_legacy("bad-key", "A", exact, sizeof(exact)) != BK_ROOTID_OK ||
            strcmp(exact, "a")) return 1;
        return 0;
    }
    if (argc == 5 && !strcmp(argv[1], "--legacy")) {
        status = bk_rootid_legacy(argv[2], argv[3], out, sizeof(out));
        return status != BK_ROOTID_OK || strcmp(argv[4], out) != 0;
    }
    if (argc != 4)
        return 2;
    status = bk_rootid_xor_base36(argv[1], argv[2], out, sizeof(out));
    if (status != BK_ROOTID_OK || strcmp(argv[3], out)) {
        fprintf(stderr, "Expected %s, got %s (status %d)\n", argv[3], out, status);
        return 1;
    }
    return 0;
}
