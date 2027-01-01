#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define FCLK 100000000u
#define GATE 1000000000LL
#define DEAD 256
#define FIRST_VALID 36
#define WARM_UP 20000
#define MAX_RATES 16
#define MAX_THREADS 64

typedef unsigned __int128 u128;
typedef struct { uint32_t x, y, z, w; } state;
typedef struct { u128 column[128]; } matrix;
typedef struct { uint32_t events, pulses, lost; } counts;

static const state SEED = {123456789, 362436069, 521288629, 88675123};
static matrix one_step;
static uint32_t rate[MAX_RATES], T[MAX_RATES], lowest = UINT32_MAX;
static int rates;
static long first, last, next;
static counts (*table)[MAX_RATES];
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;

static inline void step(state *s) {
  uint32_t t = s->x ^ (s->x << 11);
  s->x = s->y; s->y = s->z; s->z = s->w;
  s->w = s->w ^ (s->w >> 19) ^ t ^ (t >> 8);
}

static u128 pack(state s) {
  return (u128)s.x << 96 | (u128)s.y << 64 | (u128)s.z << 32 | s.w;
}

static state unpack(u128 v) {
  state s = {(uint32_t)(v >> 96), (uint32_t)(v >> 64), (uint32_t)(v >> 32), (uint32_t)v};
  return s;
}

static u128 apply(const matrix *m, u128 v) {
  u128 r = 0;
  for (int i = 0; i < 128; i++) if (v >> i & 1) r ^= m->column[i];
  return r;
}

static state jump(state s, uint64_t n) {
  matrix power = one_step, square;
  u128 v = pack(s);
  for (; n; n >>= 1) {
    if (n & 1) v = apply(&power, v);
    for (int i = 0; i < 128; i++) square.column[i] = apply(&power, power.column[i]);
    power = square;
  }
  return unpack(v);
}

static uint32_t threshold(uint64_t r) {
  return r >= FCLK ? 0 : UINT32_MAX - (uint32_t)((r * UINT32_MAX + FCLK - 1) / FCLK);
}

static void run_gate(long gate) {
  int64_t start = gate * GATE, end = start + GATE;
  int64_t clock = start > WARM_UP ? start - WARM_UP : 1;
  int64_t last_pulse[MAX_RATES];
  counts n[MAX_RATES] = {{0, 0, 0}};
  state s = jump(SEED, clock - 1);
  for (int i = 0; i < rates; i++) last_pulse[i] = -DEAD - 1;
  for (; clock < end; clock++) {
    uint32_t u = s.w;
    step(&s);
    if (u <= lowest || clock <= FIRST_VALID) continue;
    for (int i = 0; i < rates; i++) {
      if (u <= T[i]) continue;
      int inside = clock >= start, pulse = clock - last_pulse[i] > DEAD;
      if (pulse) last_pulse[i] = clock;
      n[i].events += inside;
      n[i].pulses += inside && pulse;
      n[i].lost += inside && !pulse;
    }
  }
  for (int i = 0; i < rates; i++) table[gate - first][i] = n[i];
}

static void *work(void *unused) {
  (void)unused;
  for (;;) {
    pthread_mutex_lock(&lock);
    long gate = next++;
    pthread_mutex_unlock(&lock);
    if (gate > last) return 0;
    run_gate(gate);
  }
}

int main(int c, char **v) {
  if (c < 5 || c - 4 > MAX_RATES) return 2;
  first = next = atol(v[1]);
  last = atol(v[2]);
  int threads = atoi(v[3]);
  if (threads < 1) threads = 1;
  if (threads > MAX_THREADS) threads = MAX_THREADS;
  rates = c - 4;
  for (int i = 0; i < rates; i++) {
    rate[i] = strtoul(v[4 + i], 0, 10);
    T[i] = threshold(rate[i]);
    if (T[i] < lowest) lowest = T[i];
  }
  for (int i = 0; i < 128; i++) {
    state s = unpack((u128)1 << i);
    step(&s);
    one_step.column[i] = pack(s);
  }
  state s = SEED;
  for (int i = 0; i < 123457; i++) step(&s);
  if (pack(s) != pack(jump(SEED, 123457))) return 3;

  table = calloc(last - first + 1, sizeof *table);
  if (!table) return 4;
  pthread_t thread[MAX_THREADS];
  for (int i = 0; i < threads; i++) if (pthread_create(&thread[i], 0, work, 0)) return 5;
  for (int i = 0; i < threads; i++) pthread_join(thread[i], 0);
  for (long gate = first; gate <= last; gate++)
    for (int i = 0; i < rates; i++) {
      counts n = table[gate - first][i];
      printf("%ld %u %u %u %u\n", gate, rate[i], n.events, n.pulses, n.lost);
    }
  return fflush(stdout) != 0;
}
