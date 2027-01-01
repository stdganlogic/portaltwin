#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void put(uint64_t n, uint32_t u) { fwrite(&n, 8, 1, stdout); fwrite(&u, 4, 1, stdout); }
int main(int c, char **v) {
  if (c != 8) return 2;
  uint64_t N = strtoull(v[2], 0, 10);
  uint32_t T = strtoul(v[3], 0, 10), x = strtoul(v[4], 0, 10), y = strtoul(v[5], 0, 10),
           z = strtoul(v[6], 0, 10), w = strtoul(v[7], 0, 10);
  if (!strcmp(v[1], "lfsr")) {
    for (uint64_t n = 0; n < N; n++) {
      if (x > T) put(n, x);
      uint32_t b = (x ^ (x >> 10) ^ (x >> 30) ^ (x >> 31)) & 1;
      x = (x >> 1) | (b << 31);
    }
  } else {
    for (uint64_t n = 0; n < N; n++) {
      if (w > T) put(n, w);
      uint32_t t = x ^ (x << 11);
      x = y; y = z; z = w;
      w = w ^ (w >> 19) ^ t ^ (t >> 8);
    }
  }
  return fflush(stdout) != 0;
}
