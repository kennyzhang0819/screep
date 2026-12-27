"""The arithmetic of the balance lab, standard library only: solving, fitting how strong things are to who won, and equilibria."""
import math


def cholesky(a):
    """The lower triangle L with L L' = a, for a list of rows. `a` is left alone."""
    n = len(a)
    l = [[0.0] * n for _ in range(n)]
    for i in range(n):
        li = l[i]
        for j in range(i + 1):
            lj = l[j]
            s = a[i][j] - sum(map(float.__mul__, li[:j], lj[:j]))
            if i == j:
                li[i] = math.sqrt(max(s, 1e-12))
            else:
                li[j] = s / lj[j]
    return l


def solve(l, b):
    """x with L L' x = b."""
    n = len(b)
    y = [0.0] * n
    for i in range(n):
        y[i] = (b[i] - sum(map(float.__mul__, l[i][:i], y[:i]))) / l[i][i]
    x = [0.0] * n
    for i in range(n - 1, -1, -1):
        s = y[i]
        for k in range(i + 1, n):
            s -= l[k][i] * x[k]
        x[i] = s / l[i][i]
    return x


def inverse(l):
    """The inverse of L L'."""
    n = len(l)
    cols = []  # of the inverse of L
    for j in range(n):
        c = [0.0] * n
        c[j] = 1.0 / l[j][j]
        for i in range(j + 1, n):
            c[i] = -sum(map(float.__mul__, l[i][j:i], c[j:i])) / l[i][i]
        cols.append(c)
    out = [[0.0] * n for _ in range(n)]
    for i in range(n):
        for j in range(i + 1):
            out[i][j] = out[j][i] = sum(map(float.__mul__, cols[i][i:], cols[j][i:]))
    return out


def logistic(x):
    return 1.0 / (1.0 + math.exp(-x)) if x > -500 else 0.0


def normal_cdf(x):
    return 0.5 * math.erfc(-x / math.sqrt(2.0))


def wilson(won, n, z=1.96):
    """The interval of a share of n, when `won` of them (halves for draws) did."""
    if n <= 0:
        return 0.0, 1.0
    p = won / n
    mid = p + z * z / (2 * n)
    half = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return max(0.0, (mid - half) / (1 + z * z / n)), min(1.0, (mid + half) / (1 + z * z / n))


def fit(rows, n, slopes, start, mean, spread, rounds=30, tol=1e-4):
    """The parameters that make the results likeliest, given a normal prior (mean, spread) for each: a penalised logistic
    fit by Newton's steps. rows are (y, weight, what), `slopes(params, what)` gives the logit and its slopes as {index: slope}.
    Returns (params, covariance, log loss)."""
    at = list(start)

    def loss(p):
        s = 0.0
        for y, w, what in rows:
            e = slopes(p, what, False)
            s += w * (math.log1p(math.exp(-abs(e))) + max(e, 0.0) - y * e)
        return s + 0.5 * sum(((p[j] - mean[j]) / spread[j]) ** 2 for j in range(n))

    now = loss(at)
    for _ in range(rounds):
        h = [[0.0] * n for _ in range(n)]
        g = [-(at[j] - mean[j]) / spread[j] ** 2 for j in range(n)]
        for y, w, what in rows:
            e, d = slopes(at, what, True)
            p = logistic(e)
            r, v = w * (y - p), w * p * (1.0 - p)
            items = sorted(d.items())
            for a, (i, di) in enumerate(items):
                g[i] += r * di
                hi, vd = h[i], v * di
                for j, dj in items[:a + 1]:
                    hi[j] += vd * dj
        for j in range(n):
            h[j][j] += 1.0 / spread[j] ** 2
            for i in range(j):
                h[i][j] = h[j][i]
        l = cholesky(h)
        step = solve(l, g)
        size = 1.0
        while size > 1e-3:
            to = [a + size * b for a, b in zip(at, step)]
            then = loss(to)
            if then <= now + 1e-9:
                break
            size *= 0.5
        else:
            break
        moved, at, now = max(abs(size * b) for b in step), to, then
        if moved < tol:
            break
    return at, inverse(l), now


def equilibrium(pay, steps=20000):
    """How often to play each of n strategies so that nothing beats the mix: pay[i][j] is what i makes against j, zero-sum
    (0.5 even). By regret matching, whose average closes in on the equilibrium."""
    n = len(pay)
    regret, total = [0.0] * n, [0.0] * n
    mix = [1.0 / n] * n
    for t in range(steps):
        gains = [sum(p * m for p, m in zip(row, mix)) for row in pay]
        mean = sum(g * m for g, m in zip(gains, mix))
        regret = [max(0.0, r + g - mean) for r, g in zip(regret, gains)]
        s = sum(regret)
        mix = [r / s for r in regret] if s > 0 else [1.0 / n] * n
        if t >= steps // 4:
            total = [a + b for a, b in zip(total, mix)]
    s = sum(total)
    return [x / s for x in total]


def draws(mean, cov, n, rng):
    """Values the parameters may well have, given how sure they are."""
    l = cholesky(cov)
    out = []
    for _ in range(n):
        z = [rng.gauss(0, 1) for _ in mean]
        out.append([m + sum(map(float.__mul__, l[i][:i + 1], z[:i + 1])) for i, m in enumerate(mean)])
    return out


def mean_error(values):
    """The mean of some values and its error."""
    n = len(values)
    mean = sum(values) / max(1, n)
    return mean, math.sqrt(sum((v - mean) ** 2 for v in values) / max(1, n - 1) / max(1, n)) if n > 1 else 9.9


def spread_of(mix):
    """How many strategies a mix is worth: 1 when it is all one, n when all of n are played alike."""
    return math.exp(-sum(p * math.log(p) for p in mix if p > 0))
