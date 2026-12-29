"""Rebuild all of the game's original audio assets. Requires NumPy only."""
from pathlib import Path
import wave
import numpy as np

rng = np.random.default_rng(7400)
RATE = 24000
TAU = 2 * np.pi


def time(duration):
    return np.arange(round(RATE * duration)) / RATE


def wave_at(p):
    return np.sin(TAU * p)


def rms(x):
    return np.sqrt((x * x).mean())


def noise(t, low, high):
    """Band-pass periodic turbulence with smoothly falling edges."""
    f = np.fft.rfftfreq(t.size, 1 / RATE)
    a = np.fft.rfft(rng.normal(size=t.size))
    x = np.fft.irfft(a / (1 + (low / (f + .001)) ** 4) / (1 + (f / high) ** 4), t.size)
    return x / rms(x)


def sweep(t, start, end, duration=.1):
    return wave_at(end * t + (start - end) * duration * (1 - np.exp(-t / duration)))


def pulse(t, attack=.002, decay=.08):
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay)


def save(name, samples, loop=False):
    samples -= np.mean(samples, axis=0)
    # Soft limiting prevents a few sharp peaks dominating the mix.
    y = np.tanh(samples / (3.4 * rms(samples)))
    if not loop:
        y[-400:] *= np.linspace(1, 0, 400)
    with wave.open(str(Path(__file__).with_name(name + ".wav")), "w") as stream:
        stream.setparams((1 if y.ndim == 1 else y.shape[1], 2, RATE, 0, "NONE", ""))
        stream.writeframes(np.array(y * 30900, dtype="<i2").tobytes())


# A V8 cycle lasts two revolutions. Drive each exhaust resonator with
# differently spaced, slightly irregular pulses from the two banks.
def engine(name, duration, cycles, throttle, tremor):
    t = time(duration)
    p = t * cycles / duration
    p += tremor * (wave_at(t / duration) + .38 * wave_at(5 * t / duration)
                   + .12 * noise(t, 2, 25))
    rpm = 120 * cycles / duration
    impulses = np.zeros_like(t)
    for i, strength in enumerate([1, .48, .89, .7, .49, .91, .47, .83]):
        turn = p - (i + rng.uniform(-.06, .06)) / 8
        previous = np.roll(turn, 1)
        previous[0] -= cycles
        impulses += (np.floor(turn) > np.floor(previous)) * strength
    impulses *= 1 + noise(t, 5, 130) * (.15 - .09 * throttle)
    # Short delays represent echoes within the exhaust system.
    impulses += .25 * np.roll(impulses, 19) - .15 * np.roll(impulses, 27)
    f = np.fft.rfftfreq(t.size, 1 / RATE)

    def tube(hz, q):
        return 1 / (1 + 1j * q * (f / hz - hz / (f + .001)))

    eq = (1.35 * tube(139, 1.5) + 1.5 * tube(305, 2) +
          throttle * tube(612, 2.5) + .5 * tube(1220, 3) +
          .4 * throttle * tube(2450, 5)) / (1 + (f / 4400) ** 6)
    x = np.fft.irfft(np.fft.rfft(impulses) * eq)
    x /= rms(x)
    x += .45 * wave_at(p * 4) + .35 * wave_at(p * 2)
    x += .28 * wave_at(p * 8 + .7) + throttle * .12 * wave_at(p * 16)
    x *= 1 + noise(t, 8, 160) * (.18 - .09 * throttle)
    x = np.tanh(x * (.47 + .37 * throttle))
    x += .1 * noise(t, 65, 340) + (.025 + .045 * throttle) * noise(t, 420, 2800)
    save(name, x, True)
    print(name, rpm, "rpm")


engine("intake", 1.5, 60, 1, .011)
engine("exhaust", 1.5, 60, .14, .016)
engine("idle", 2, 20, .32, .042)

# Stereo buffeting, rubber chirps, and high-pressure gas.
t = time(2)
road = .72 * noise(t, 45, 240) + .2 * noise(t, 450, 2200)
save("wind", np.column_stack([road + .47 * noise(t, 140, 850) +
     .14 * noise(t, 1800, 4800) for _ in range(2)]), True)
t = time(1.5)
rubber = noise(t, 350, 1550) * .43
for f in [819, 972, 1120]:
    pitch = f * (1 + .052 * noise(t, 2, 14) + .046 * noise(t, 30, 180))
    p = pitch.cumsum() / RATE
    p -= (p[-1] - round(p[-1])) * t / 1.5
    rubber += (1 + .4 * noise(t, 8, 42)) * (wave_at(p) + .21 * wave_at(p * 2))
save("rubber", rubber + noise(t, 1650, 3600) * .26, True)
t = time(1)
save("jet", .5 * noise(t, 32, 140) + noise(t, 260, 640) + .48 * noise(t, 930, 4400)
     + .24 * wave_at(1462 * t + .5 * wave_at(3 * t)), True)

t = time(.11)
save("select", pulse(t, .001, .016) * (sweep(t, 2400, 1100, .006) + .8 * noise(t, 2800, 5500))
     + .6 * pulse(t, .002, .02) * sweep(t, 430, 98, .014))
t = time(.84)
save("start", pulse(t, .002, .14) * sweep(t, 230, 52, .025)
     + pulse(t, .05, .15) * (.7 * noise(t, 240, 1300) + .51 * sweep(t, 240, 840, .22)))
t = time(.26)
save("count", pulse(t, .001, .052) * (wave_at(715 * t) + .28 * wave_at(1430 * t))
     + pulse(t, .001, .01) * noise(t, 2500, 4600))
t = time(.58)
save("go", pulse(t, .002, .14) * (wave_at(1430 * t) + .17 * wave_at(2860 * t))
     + pulse(t, .01, .065) * (noise(t, 1800, 6200) + 1.8 * sweep(t, 180, 58, .033)))
t = time(.8)
save("crash", pulse(t, .001, .12) * (1.45 * noise(t, 43, 217) + .55 * noise(t, 260, 2000))
     + pulse(t, .023, .15) * .29 * noise(t, 3460, 6100)
     + pulse(t, .001, .055) * (sweep(t, 204, 54, .017) + noise(t, 800, 3800)))
t = time(.65)
save("lap", pulse(t, .007, .13) * (sweep(t, 540, 1040, .042) +
     .32 * sweep(t, 1080, 2080, .05) + .34 * noise(t, 240, 1100)))
t = time(1.4)
save("finish", pulse(t, .004, .2) * (sweep(t, 370, 54, .012) + .4 * noise(t, 800, 6800))
     + pulse(t, .14, .25) * (sweep(t, 250, 1010, .083) + .32 * sweep(t, 530, 2020, .083)
     + .52 * noise(t, 140, 860)))
t = time(.85)
save("boost", pulse(t, .012, .24) * (noise(t, 150, 450) + .5 * noise(t, 1030, 5800)
     + .41 * sweep(t, 350, 1580, .11)) + pulse(t, .004, .08) * 2 * sweep(t, 200, 40, .012))
t = time(.27)
save("shift", pulse(t, .001, .045) * (noise(t, 150, 900) + 2 * sweep(t, 250, 80, .021))
     + pulse(t, .009, .045) * noise(t, 1200, 4900))
