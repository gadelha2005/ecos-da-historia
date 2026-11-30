"""[P4] Músicas e efeitos do jogo, sintetizados por código (sem amostras de terceiros).

Cada música é um loop de 8 ou 16 compassos montado nota a nota por um sequenciador simples.
Os instrumentos são feitos com síntese aditiva, FM e Karplus-Strong (corda dedilhada), e as
baterias com ruído e senoides. Todas as faixas usam o mesmo motivo de 8 tempos, o "eco"
(graus 1 3 5 6 5 3 2 1), em modo maior ou menor conforme a época.

- menu:      pad calmo e sino com o motivo do eco.
- hub:       laboratório: arpejo de sintetizador, pad e batida leve (Em C Am B).
- 1904:      tenso: cordas em trêmolo, tímpano e motivo em ré menor.
- 1973:      baião: zabumba, triângulo, viola dedilhada e sanfona (cultura nordestina).
- 1979:      mata: tambores, chocalho, flauta e pássaros.
- 1982:      obra com sopros: metais, baixo andando, caixa e marteladas.
- final:     alegre: tudo junto em dó maior, o motivo nas cordas e no sino.
- creditos:  versão calma do tema final.
Efeitos: botao, chave, item, fechadura, portal, porta_abrir, acerto, erro, tensao, relogio, card.

Uso (na raiz do projeto):  python assets/originais/audio/gerar_audio.py
Precisa de numpy e do ffmpeg (com libvorbis) no PATH.
Saída: assets/audio/musica/<id>.ogg e assets/audio/efeitos/<id>.ogg
"""
from __future__ import annotations

import os
import subprocess
import tempfile
import wave

import numpy as np

SR = 32000
AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
PASTA_MUSICA = os.path.join(RAIZ, "assets", "audio", "musica")
PASTA_EFEITOS = os.path.join(RAIZ, "assets", "audio", "efeitos")
RNG = np.random.default_rng(1904)


# ---------------------------------------------------------------- básicos

def mtof(m: float) -> float:
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def tempo(n: int) -> np.ndarray:
    return np.arange(n) / SR


def envelope(n: int, a: float, d: float, s: float, r: float, nota: float) -> np.ndarray:
    """ADSR: `nota` é quanto tempo a nota fica segurada (segundos); o release vem depois."""
    t = tempo(n)
    env = np.where(t < a, t / max(a, 1e-4), 1.0)
    dec = np.clip((t - a) / max(d, 1e-4), 0.0, 1.0)
    env = np.where(t >= a, 1.0 - (1.0 - s) * dec, env)
    rel = np.clip((t - nota) / max(r, 1e-4), 0.0, 1.0)
    return env * (1.0 - rel)


def passa_baixa(x: np.ndarray, corte: float, suave: float = 0.25) -> np.ndarray:
    """Filtro passa-baixa pelo domínio da frequência (curva suave em volta do corte)."""
    if len(x) < 8:
        return x
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / SR)
    X *= 1.0 / (1.0 + (f / corte) ** (2.0 / max(suave, 0.05)))
    return np.fft.irfft(X, len(x))


def passa_alta(x: np.ndarray, corte: float) -> np.ndarray:
    return x - passa_baixa(x, corte, 0.3)


def eco_sala(x: np.ndarray, segundos: float = 1.6, mistura: float = 0.25) -> np.ndarray:
    """Reverb simples: convolução com ruído decaindo."""
    n = int(segundos * SR)
    ir = RNG.standard_normal(n) * np.exp(-tempo(n) * 5.0 / segundos)
    ir = passa_baixa(ir, 5000)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    tam = 1 << int(np.ceil(np.log2(len(x) + n)))
    molhado = np.fft.irfft(np.fft.rfft(x, tam) * np.fft.rfft(ir, tam), tam)[: len(x) + n]
    seco = np.concatenate([x, np.zeros(n)])
    return seco * (1.0 - mistura) + molhado * mistura


def aditiva(f: float, n: int, harmonicos, vibrato: float = 0.0, vib_freq: float = 5.0, atraso_vib: float = 0.2) -> np.ndarray:
    t = tempo(n)
    vib = vibrato * np.clip((t - atraso_vib) / 0.3, 0.0, 1.0) * np.sin(2 * np.pi * vib_freq * t)
    fase = 2 * np.pi * f * np.cumsum(1.0 + vib) / SR
    y = np.zeros(n)
    for k, a in harmonicos:
        if f * k < SR / 2 - 500:
            y += a * np.sin(k * fase)
    return y


# ---------------------------------------------------------------- instrumentos (freq, segundos, velocidade)

def pad(f, dur, vel):
    n = int((dur + 1.2) * SR)
    y = np.zeros(n)
    for desafino in (-0.12, 0.0, 0.11):
        ff = f * 2 ** (desafino / 12)
        y += aditiva(ff, n, [(k, 1.0 / k) for k in range(1, 14)])
    y = passa_baixa(y, 1400) * envelope(n, 0.5, 0.4, 0.8, 1.1, dur)
    return 0.12 * vel * y


def cordas(f, dur, vel, tremolo=0.0):
    n = int((dur + 0.6) * SR)
    y = np.zeros(n)
    for desafino in (-0.08, -0.03, 0.04, 0.09):
        ff = f * 2 ** (desafino / 12)
        y += aditiva(ff, n, [(k, 1.0 / k) for k in range(1, 16)], vibrato=0.004, vib_freq=5.5)
    y = passa_baixa(y, 2600)
    env = envelope(n, 0.12, 0.2, 0.85, 0.45, dur)
    if tremolo:
        env *= 0.55 + 0.45 * (0.5 + 0.5 * np.sin(2 * np.pi * tremolo * tempo(n)))
    return 0.09 * vel * y * env


def corda_dedilhada(f, dur, vel, brilho=0.5):
    """Karplus-Strong: viola/violão."""
    p = max(2, int(round(SR / f)))
    n = int((dur + 1.0) * SR)
    y = np.zeros(n + 2 * p)
    ruido = RNG.uniform(-1, 1, p)
    ruido = brilho * ruido + (1 - brilho) * np.convolve(ruido, np.ones(4) / 4, "same")
    y[p: 2 * p] = ruido
    perda = 0.996 if f < 400 else 0.993
    bloco = 2
    while (bloco + 1) * p <= len(y):
        i0 = bloco * p
        ant = y[i0 - p: i0]
        ant2 = y[i0 - p - 1: i0 - 1]
        y[i0: i0 + p] = perda * 0.5 * (ant + ant2)
        bloco += 1
    y = y[p: p + n]
    y *= envelope(n, 0.002, 0.0, 1.0, 0.15, dur + 0.6)
    return 0.45 * vel * y


def sino(f, dur, vel):
    n = int((dur + 2.0) * SR)
    t = tempo(n)
    indice = 2.2 * np.exp(-t * 3.0)
    y = np.sin(2 * np.pi * f * t + indice * np.sin(2 * np.pi * f * 3.5 * t))
    y += 0.3 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 4)
    return 0.22 * vel * y * np.exp(-t * 1.6) * envelope(n, 0.003, 0, 1, 0.3, dur + 1.6)


def marimba(f, dur, vel):
    n = int((dur + 0.8) * SR)
    t = tempo(n)
    y = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * f * 4.0 * t) * np.exp(-t * 18)
    return 0.3 * vel * y * np.exp(-t * 5.5)


def flauta(f, dur, vel):
    n = int((dur + 0.3) * SR)
    y = aditiva(f, n, [(1, 1.0), (2, 0.25), (3, 0.08)], vibrato=0.006, vib_freq=5.2, atraso_vib=0.25)
    sopro = passa_baixa(RNG.standard_normal(n), 2500) * 0.05
    return 0.22 * vel * (y + sopro) * envelope(n, 0.06, 0.1, 0.85, 0.18, dur)


def metais(f, dur, vel):
    """Trompete/trombone: os harmônicos agudos abrem com o envelope (som de sopro)."""
    n = int((dur + 0.3) * SR)
    t = tempo(n)
    env = envelope(n, 0.04, 0.15, 0.75, 0.15, dur)
    abre = np.clip(t / 0.08, 0, 1) * (0.7 + 0.3 * env)
    fase = 2 * np.pi * f * np.cumsum(1.0 + 0.004 * np.clip((t - 0.2) / 0.2, 0, 1) * np.sin(2 * np.pi * 5.5 * t)) / SR
    y = np.zeros(n)
    for k in range(1, 12):
        if f * k < SR / 2 - 500:
            y += (1.0 / k) * abre ** (0.4 * k) * np.sin(k * fase)
    return 0.16 * vel * y * env


def sanfona(f, dur, vel):
    n = int((dur + 0.25) * SR)
    y = np.zeros(n)
    for desafino in (-0.06, 0.06):
        y += aditiva(f * 2 ** (desafino / 12), n, [(1, 1.0), (2, 0.5), (3, 0.6), (4, 0.25), (5, 0.3), (7, 0.12)])
    y = passa_baixa(y, 3200) * envelope(n, 0.03, 0.1, 0.85, 0.12, dur)
    return 0.1 * vel * y


def baixo(f, dur, vel):
    n = int((dur + 0.3) * SR)
    y = aditiva(f, n, [(1, 1.0), (2, 0.35), (3, 0.12)])
    return 0.32 * vel * y * envelope(n, 0.01, 0.25, 0.6, 0.12, dur)


def sintetizador(f, dur, vel):
    n = int((dur + 0.4) * SR)
    t = tempo(n)
    y = aditiva(f, n, [(1, 1.0), (3, 0.33), (5, 0.2), (7, 0.14)])
    y = passa_baixa(y, 2400)
    return 0.15 * vel * y * np.exp(-t * 4.0) * envelope(n, 0.005, 0, 1, 0.2, dur)


# ---------------------------------------------------------------- percussão (velocidade)

def bumbo(vel, grave=55.0):
    n = int(0.45 * SR)
    t = tempo(n)
    f = grave + 90 * np.exp(-t * 30)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 9)
    return 0.7 * vel * y


def caixa(vel):
    n = int(0.25 * SR)
    t = tempo(n)
    ruido = passa_alta(RNG.standard_normal(n), 1200) * np.exp(-t * 18)
    tom = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25)
    return 0.32 * vel * (0.7 * ruido + 0.6 * tom)


def chimbal(vel, aberto=False):
    n = int((0.25 if aberto else 0.06) * SR)
    t = tempo(n)
    y = passa_alta(RNG.standard_normal(n), 7000) * np.exp(-t * (12 if aberto else 70))
    return 0.18 * vel * y


def chocalho(vel):
    n = int(0.09 * SR)
    t = tempo(n)
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t * 40)
    return 0.12 * vel * passa_alta(RNG.standard_normal(n), 5000) * env


def triangulo(vel, aberto=True):
    n = int((0.6 if aberto else 0.05) * SR)
    t = tempo(n)
    y = sum(np.sin(2 * np.pi * f * t) * a for f, a in [(4200, 1.0), (6100, 0.5), (8300, 0.35)])
    return 0.08 * vel * y * np.exp(-t * (6 if aberto else 80))


def zabumba(vel, bacalhau=False):
    if bacalhau:                                     # a vareta fina na pele de baixo
        n = int(0.05 * SR)
        t = tempo(n)
        return 0.22 * vel * passa_alta(RNG.standard_normal(n), 2500) * np.exp(-t * 90)
    return bumbo(vel, grave=70.0) * 0.9


def tambor(vel, f=120.0):
    n = int(0.5 * SR)
    t = tempo(n)
    ff = f * (1 + 0.5 * np.exp(-t * 40))
    y = np.sin(2 * np.pi * np.cumsum(ff) / SR) * np.exp(-t * 7)
    y += 0.2 * passa_baixa(RNG.standard_normal(n), 800) * np.exp(-t * 30)
    return 0.5 * vel * y


def timpano(vel, f=73.4):
    n = int(1.4 * SR)
    t = tempo(n)
    y = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) * np.exp(-t * 3)
    y += 0.3 * passa_baixa(RNG.standard_normal(n), 400) * np.exp(-t * 20)
    return 0.45 * vel * y * np.exp(-t * 2.2)


def martelada(vel):
    n = int(0.3 * SR)
    t = tempo(n)
    y = sum(np.sin(2 * np.pi * f * t) * a for f, a in [(1830, 1.0), (2950, 0.6), (4410, 0.4)])
    return 0.12 * vel * y * np.exp(-t * 22)


def passaro(vel):
    n = int(0.22 * SR)
    t = tempo(n)
    base = RNG.uniform(2600, 3800)
    f = base + 900 * np.sin(2 * np.pi * RNG.uniform(12, 22) * t)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR)
    env = np.sin(np.pi * t / t[-1]) ** 2
    return 0.07 * vel * y * env


# ---------------------------------------------------------------- sequenciador

class Faixa:
    """Loop de `compassos` compassos de 4 tempos. As caudas que passam do fim voltam para o
    começo, então o loop não tem emenda."""

    def __init__(self, bpm: float, compassos: int):
        self.bpm = bpm
        self.seg_tempo = 60.0 / bpm
        self.n = int(round(compassos * 4 * self.seg_tempo * SR))
        self.buf = np.zeros(self.n + 6 * SR)
        self.compassos = compassos

    def s(self, tempo_: float) -> int:
        return int(round(tempo_ * self.seg_tempo * SR))

    def soar(self, som: np.ndarray, quando: float):
        i = self.s(quando) % self.n
        fim = min(len(self.buf), i + len(som))
        self.buf[i:fim] += som[: fim - i]

    def nota(self, inst, quando, dur, midi, vel=1.0, **kw):
        self.soar(inst(mtof(midi), dur * self.seg_tempo, vel, **kw), quando)

    def final(self, reverb=0.2, sala=1.6) -> np.ndarray:
        y = self.buf.copy()
        if reverb > 0:
            y = eco_sala(y, sala, reverb)
        loop = y[: self.n].copy()
        cauda = y[self.n:]
        loop[: len(cauda)] += cauda[: self.n]
        return loop


MAIOR = [0, 2, 4, 5, 7, 9, 11]
MENOR = [0, 2, 3, 5, 7, 8, 10]
# o motivo do eco: graus e durações (em tempos), 8 tempos ao todo
MOTIVO = [(0, 1.0), (2, 0.5), (4, 0.5), (5, 1.0), (4, 0.5), (2, 0.5), (1, 1.0), (0, 3.0)]


def grau(tonica: int, escala, g: int) -> int:
    oit, i = divmod(g, 7)
    return tonica + 12 * oit + escala[i]


def acorde(raiz: int, menor=False, setima=False):
    notas = [raiz, raiz + (3 if menor else 4), raiz + 7]
    if setima:
        notas.append(raiz + (10 if menor else 10))
    return notas


def motivo(f: Faixa, inst, inicio, tonica, escala, vel=1.0, oitava=0, variacao=None):
    t = inicio
    for i, (g, d) in enumerate(MOTIVO):
        if variacao and i in variacao:
            g = variacao[i]
        f.nota(inst, t, d * 0.95, grau(tonica, escala, g) + 12 * oitava, vel)
        t += d


# ---------------------------------------------------------------- músicas

def musica_menu():
    f = Faixa(78, 8)
    prog = [(57, True), (53, False), (48, False), (55, False)] * 2      # Am F C G
    for c, (r, m) in enumerate(prog):
        for nt in acorde(r, m):
            f.nota(pad, c * 4, 4, nt, 0.9)
        f.nota(baixo, c * 4, 3.5, r - 12, 0.6)
    motivo(f, sino, 0, 69, MENOR, 0.8)
    motivo(f, sino, 16, 72, MAIOR, 0.7, variacao={7: 4})
    for c in range(8):
        for b in (1.5, 3.5):
            f.nota(marimba, c * 4 + b, 0.5, prog[c][0] + 24 + (7 if b > 2 else 4), 0.25)
    return f.final(0.35, 2.4)


def musica_hub():
    f = Faixa(96, 8)
    prog = [(52, True), (48, False), (45, True), (47, False)] * 2      # Em C Am B
    for c, (r, m) in enumerate(prog):
        notas = acorde(r + 12, m)
        for i in range(16):
            nt = notas[[0, 1, 2, 1][i % 4]] + (12 if i % 8 >= 4 else 0)
            f.nota(sintetizador, c * 4 + i * 0.25, 0.25, nt, 0.7 if i % 4 == 0 else 0.5)
        for nt in acorde(r, m):
            f.nota(pad, c * 4, 4, nt, 0.6)
        f.nota(baixo, c * 4, 1.5, r - 12, 0.7)
        f.nota(baixo, c * 4 + 2.5, 1.0, r - 12, 0.5)
        f.soar(bumbo(0.55), c * 4)
        f.soar(bumbo(0.4), c * 4 + 2)
        for b in (1, 3):
            f.soar(chimbal(0.5, aberto=True), c * 4 + b + 0.5)
    motivo(f, sino, 16, 76, MENOR, 0.5)
    return f.final(0.25, 1.8)


def musica_1904():
    f = Faixa(76, 8)
    prog = [(50, True), (46, False), (43, True), (45, False)] * 2      # Dm Bb Gm A
    for c, (r, m) in enumerate(prog):
        for nt in acorde(r, m):
            f.nota(cordas, c * 4, 4, nt, 0.7, tremolo=9.0)
        for i in range(8):                                             # ostinato grave
            f.nota(cordas, c * 4 + i * 0.5, 0.45, r - 12 + (7 if i % 4 == 2 else 0), 0.6)
        f.soar(timpano(0.8 if c % 2 == 0 else 0.5, mtof(r - 24)), c * 4)
        if c % 2 == 1:
            f.soar(timpano(0.4, mtof(r - 24)), c * 4 + 3.5)
    motivo(f, cordas, 0, 62, MENOR, 0.9, oitava=1)
    motivo(f, cordas, 16, 62, MENOR, 1.0, oitava=1, variacao={3: 4, 7: -1})
    for c in (2, 3, 6, 7):
        f.nota(corda_dedilhada, c * 4 + 1, 1, prog[c][0] + 12, 0.5)
        f.nota(corda_dedilhada, c * 4 + 3, 1, prog[c][0] + 15, 0.4)
    return f.final(0.3, 2.0)


def musica_1973():
    f = Faixa(112, 8)
    prog = [(55, False), (60, False), (62, False), (55, False)] * 2    # G C D G
    for c, (r, m) in enumerate(prog):
        t0 = c * 4
        # zabumba do baião: 1 e o "e" do 2 graves, bacalhau no contratempo
        for b in (0, 1.5, 2, 3.5):
            f.soar(zabumba(0.8 if b in (0, 2) else 0.55), t0 + b)
        for b in (1, 3):
            f.soar(zabumba(0.6, bacalhau=True), t0 + b)
        for i in range(8):                                             # triângulo
            f.soar(triangulo(0.7 if i % 2 else 0.5, aberto=i % 2 == 1), t0 + i * 0.5)
        notas = acorde(r - 12, m)
        for i, b in enumerate((0, 0.75, 1.5, 2, 2.75, 3.5)):          # viola dedilhada
            f.nota(corda_dedilhada, t0 + b, 0.6, notas[i % 3] + 12, 0.6)
        f.nota(baixo, t0, 1.4, r - 24, 0.7)
        f.nota(baixo, t0 + 1.5, 0.5, r - 24 + 7, 0.5)
        f.nota(baixo, t0 + 2, 1.5, r - 24, 0.6)
    # sanfona com o motivo em modo mixolídio (cara de baião)
    mixo = [0, 2, 4, 5, 7, 9, 10]
    motivo(f, sanfona, 0, 67, mixo, 0.9)
    motivo(f, sanfona, 8, 67, mixo, 0.85, variacao={5: 6, 6: 4})
    motivo(f, sanfona, 16, 67, mixo, 0.9, oitava=0, variacao={3: 7})
    motivo(f, sanfona, 24, 67, mixo, 0.9, variacao={7: 0})
    return f.final(0.15, 1.2)


def musica_1979():
    f = Faixa(100, 8)
    prog = [(57, True), (55, False), (53, False), (55, False)] * 2     # Am G F G
    for c, (r, m) in enumerate(prog):
        t0 = c * 4
        for b, fr in ((0, 110), (0.75, 150), (1.5, 110), (2, 90), (2.5, 150), (3, 110), (3.5, 180)):
            f.soar(tambor(0.75 if b in (0, 2) else 0.45, fr), t0 + b)
        for i in range(16):
            f.soar(chocalho(0.8 if i % 4 == 2 else 0.45), t0 + i * 0.25)
        for nt in acorde(r, m):
            f.nota(pad, t0, 4, nt, 0.45)
        f.nota(baixo, t0, 3, r - 12, 0.5)
    dorico = [0, 2, 3, 5, 7, 9, 10]
    motivo(f, flauta, 0, 69, dorico, 0.9, oitava=1)
    motivo(f, flauta, 16, 69, dorico, 0.9, oitava=1, variacao={3: 6, 4: 5})
    for _ in range(14):                                                # pássaros da mata
        f.soar(passaro(RNG.uniform(0.5, 1.0)), RNG.uniform(0, 31))
    return f.final(0.3, 2.2)


def musica_1982():
    f = Faixa(120, 8)
    prog = [(53, False), (58, False), (60, False), (53, False)] * 2    # F Bb C F
    for c, (r, m) in enumerate(prog):
        t0 = c * 4
        f.soar(bumbo(0.6), t0)
        f.soar(bumbo(0.5), t0 + 2)
        for b in (1, 3):
            f.soar(caixa(0.7), t0 + b)
        f.soar(caixa(0.35), t0 + 3.75)
        for i in range(8):
            f.soar(chimbal(0.45), t0 + i * 0.5)
        escala = acorde(r - 24, m) + [r - 24 + 9]
        for i, b in enumerate((0, 1, 2, 3)):                           # baixo andando
            f.nota(baixo, t0 + b, 0.9, escala[i], 0.7)
        for b in (0.5, 2.5):                                           # metais nos contratempos
            for nt in acorde(r, m):
                f.nota(metais, t0 + b, 0.4, nt, 0.45)
        if c % 2 == 1:
            f.soar(martelada(0.8), t0 + 1.5)
            f.soar(martelada(0.6), t0 + 1.75)
    motivo(f, metais, 0, 65, MAIOR, 1.0, oitava=1)
    motivo(f, metais, 16, 65, MAIOR, 1.0, oitava=1, variacao={3: 7, 7: 7})
    for c in range(8):
        f.nota(marimba, c * 4 + 3.5, 0.5, prog[c][0] + 24 + 7, 0.35)
    return f.final(0.18, 1.4)


def musica_final(calma=False):
    bpm = 84 if calma else 104
    compassos = 8 if calma else 16
    f = Faixa(bpm, compassos)
    base = [(48, False), (55, False), (57, True), (53, False)]         # C G Am F
    prog = base * (compassos // 4)
    for c, (r, m) in enumerate(prog):
        t0 = c * 4
        for nt in acorde(r, m):
            f.nota(cordas if not calma else pad, t0, 4, nt + 12, 0.55)
        f.nota(baixo, t0, 1.5, r - 12, 0.7)
        f.nota(baixo, t0 + 2, 1.5, r - 12 + 7, 0.55)
        notas = acorde(r + 12, m)
        for i, b in enumerate((0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5)):
            f.nota(corda_dedilhada if not calma else marimba, t0 + b, 0.5, notas[i % 3], 0.45)
        if not calma and c >= 4:
            f.soar(bumbo(0.55), t0)
            f.soar(bumbo(0.45), t0 + 2)
            for b in (1, 3):
                f.soar(caixa(0.5), t0 + b)
            for i in range(8):
                f.soar(triangulo(0.4, aberto=i % 2 == 1), t0 + i * 0.5)
    motivo(f, sino, 0, 72, MAIOR, 0.8)
    motivo(f, sino, 8, 72, MAIOR, 0.75, variacao={7: 4})
    if not calma:
        motivo(f, cordas, 16, 72, MAIOR, 0.9, oitava=0)
        motivo(f, flauta, 24, 72, MAIOR, 0.8, oitava=1, variacao={7: 7})
        motivo(f, metais, 40, 60, MAIOR, 0.8, oitava=1)
        motivo(f, sino, 48, 72, MAIOR, 0.9, oitava=1)
        motivo(f, sino, 56, 72, MAIOR, 0.8, oitava=1, variacao={7: 0})
        for _ in range(8):
            f.soar(passaro(0.6), RNG.uniform(16, 60))
    else:
        motivo(f, flauta, 16, 72, MAIOR, 0.6)
        motivo(f, flauta, 24, 72, MAIOR, 0.55, variacao={7: 4})
    return f.final(0.3, 2.2)


# ---------------------------------------------------------------- efeitos

def _junta(*partes):
    n = max(int(i * SR) + len(s) for i, s in partes)
    y = np.zeros(n)
    for i, s in partes:
        j = int(i * SR)
        y[j: j + len(s)] += s
    return y


def ef_botao():
    n = int(0.06 * SR)
    t = tempo(n)
    return 0.5 * np.sin(2 * np.pi * 1200 * t) * np.exp(-t * 70)


def ef_chave():
    return _junta(*[(i * 0.07, sino(mtof(m), 0.3, 0.9)) for i, m in enumerate([76, 79, 83, 88])])


def ef_item():
    return _junta((0, marimba(mtof(79), 0.2, 1.0)), (0.08, marimba(mtof(86), 0.3, 1.0)))


def ef_fechadura():
    n = int(0.12 * SR)
    t = tempo(n)
    clique = passa_alta(RNG.standard_normal(n), 2000) * np.exp(-t * 60)
    metal = martelada(1.0)[:n]
    return _junta((0, 0.4 * clique + 0.8 * metal), (0.07, 0.3 * clique))


def ef_portal():
    n = int(1.1 * SR)
    t = tempo(n)
    ruido = RNG.standard_normal(n)
    varre = np.zeros(n)
    for i in range(0, n, 2048):                                        # filtro que abre e fecha
        corte = 300 + 4000 * np.sin(np.pi * i / n)
        varre[i:i + 2048] = passa_baixa(ruido[i:i + 2048], corte)
    tom = np.sin(2 * np.pi * np.cumsum(220 + 440 * t / t[-1]) / SR)
    env = np.sin(np.pi * t / t[-1])
    return 0.35 * (varre + 0.4 * tom) * env


def ef_porta_abrir():
    partes = [(0, pad(mtof(m), 2.0, 2.2)) for m in (48, 55, 64, 67, 72)]
    partes += [(0.1 * i, sino(mtof(m), 0.5, 0.6)) for i, m in enumerate([72, 76, 79, 84])]
    return eco_sala(_junta(*partes), 1.5, 0.3)


def ef_acerto():
    return _junta((0, marimba(mtof(72), 0.2, 0.9)), (0.09, marimba(mtof(76), 0.2, 0.9)), (0.18, marimba(mtof(79), 0.4, 1.0)))


def ef_erro():
    return _junta((0, sintetizador(mtof(52), 0.25, 1.4)), (0.16, sintetizador(mtof(49), 0.4, 1.4)))


def ef_tensao():
    n = int(0.9 * SR)
    t = tempo(n)
    y = _junta((0, bumbo(1.0, 45)), (0.28, bumbo(0.8, 45)))
    grave = np.sin(2 * np.pi * 58 * t) * np.exp(-t * 2) * 0.3
    return _junta((0, y), (0, grave))


def ef_relogio():
    tic = _junta((0, martelada(0.8)[: int(0.05 * SR)]))
    return _junta(*[(i * 0.25, tic) for i in range(4)], (1.0, sino(mtof(84), 0.4, 0.8)))


def ef_card():
    return _junta(*[(i * 0.09, sino(mtof(m), 0.6, 0.7)) for i, m in enumerate([72, 79, 84])])


# ---------------------------------------------------------------- saída

def normalizar(y, pico=0.89):
    y = y - np.mean(y)
    m = np.max(np.abs(y)) + 1e-9
    y = y / m * pico
    return np.tanh(y * 1.1) / np.tanh(1.1) * pico if m > 0 else y


def salvar_ogg(y, caminho, qualidade=4):
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    dados = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        nome = tmp.name
    with wave.open(nome, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(dados.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", nome, "-c:a", "libvorbis",
                    "-q:a", str(qualidade), caminho], check=True)
    os.remove(nome)


MUSICAS = {
    "menu": musica_menu, "hub": musica_hub, "1904": musica_1904, "1973": musica_1973,
    "1979": musica_1979, "1982": musica_1982, "final": musica_final,
    "creditos": lambda: musica_final(calma=True),
}
EFEITOS = {
    "botao": ef_botao, "chave": ef_chave, "item": ef_item, "fechadura": ef_fechadura,
    "portal": ef_portal, "porta_abrir": ef_porta_abrir, "acerto": ef_acerto, "erro": ef_erro,
    "tensao": ef_tensao, "relogio": ef_relogio, "card": ef_card,
}


def main():
    for nome, fn in MUSICAS.items():
        y = normalizar(fn(), 0.8)
        salvar_ogg(y, os.path.join(PASTA_MUSICA, nome + ".ogg"))
        print(f"música {nome}: {len(y) / SR:.1f} s")
    for nome, fn in EFEITOS.items():
        salvar_ogg(normalizar(fn(), 0.85), os.path.join(PASTA_EFEITOS, nome + ".ogg"), 5)
    print("Efeitos gerados.")


if __name__ == "__main__":
    main()
