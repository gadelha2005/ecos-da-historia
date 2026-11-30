"""[P3] Arte do final (N5): o campus da Unifor em 2026, com um recorte de cada época.

Mesmo estilo das fases (paleta curta, contorno escuro, sombra no chão). O mapa tem 640x400 e
é dividido em 4 recortes, um por época, mais o campus de hoje no meio:
- 1904 (alto à esquerda): bosque de cajueiros, trilha de areia e uma casa de taipa como memória.
- 1973 (alto à direita): biblioteca, auditório e o mural da primeira Mostra.
- 1979 (baixo à esquerda): a lagoa e a mata preservadas.
- 1982 (baixo à direita): a Escola Yolanda Queiroz com crianças no pátio.
- Centro: o laboratório de Computação no alto (de onde o Catalisador sai), a alameda que desce
  até a praça e o portão principal, embaixo.

Também gera a porta aberta do laboratório (hub) e a luz que entra por ela (N5.1), e os
estudantes e crianças de hoje (mesmo gerador de personagens das fases, com mochila).

Uso (na raiz do projeto):  python assets/originais/final/gerar_final.py
Saída: assets/sprites/final/*.png e .tres, assets/sprites/hub/lab/porta_aberta.png e luz_porta.png
"""
from __future__ import annotations

import importlib.util
import math
import os
import random

from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
PASTA = os.path.join(RAIZ, "assets", "sprites", "final")
PASTA_LAB = os.path.join(RAIZ, "assets", "sprites", "hub", "lab")


def _carregar(nome, caminho):
    spec = importlib.util.spec_from_file_location(nome, os.path.join(AQUI, caminho))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


g = _carregar("arte1904", "../fase1904/gerar_arte_1904.py")
pr = _carregar("predios", "../fase1973/gerar_predios.py")
n82 = _carregar("npcs1982", "../fase1982/gerar_npcs_1982.py")
rgb, escurecer, clarear = g.rgb, g.escurecer, g.clarear
nova, ret, contorno, ruido, CONTORNO = pr.nova, pr.ret, pr.contorno, pr.ruido, pr.CONTORNO
m73 = n82.m73


def c(h, a=255):
    v = rgb(h)
    return (v[0], v[1], v[2], a)


SOMBRA = (0, 0, 0, 60)

# recortes do mapa (iguais às Zona_* do final.tscn): 0 = 1904 ... 3 = 1982
ZONA_1904 = (0, 0, 210, 190)
ZONA_1973 = (430, 0, 640, 190)
ZONA_1979 = (0, 190, 210, 400)
ZONA_1982 = (430, 190, 640, 400)
W, H = 640, 400


# ---------------------------------------------------------------- chão

def chao():
    rng = random.Random(2026)
    img = Image.new("RGBA", (W, H), c("6aa84a"))
    px = img.load()
    grama = [c("6aa84a"), c("5e9c40"), c("74b252"), c("5a9440")]
    for y in range(H):
        for x in range(W):
            if rng.random() < 0.45:
                px[x, y] = rng.choice(grama)
    d = ImageDraw.Draw(img)

    # 1904: areia e trilha sinuosa entre os cajueiros
    x0, y0, x1, y1 = ZONA_1904
    for _ in range(60):
        x, y = rng.randint(x0, x1 - 20), rng.randint(y0, y1 - 10)
        d.ellipse([x, y, x + rng.randint(14, 30), y + rng.randint(6, 12)], fill=c("d8c08a"))
    for t in range(0, 200):
        tx = 20 + t * 0.95
        ty = 150 - t * 0.45 + 12 * math.sin(t / 18)
        d.ellipse([tx - 6, ty - 4, tx + 6, ty + 4], fill=c("e4d0a0"))
    ruido(img, x0, y0, x1 - 1, y1 - 1, [c("ccb47e"), c("e8d8a8")], 0.04, rng)

    # 1973: praça de concreto em frente à biblioteca e ao auditório
    x0, y0, x1, y1 = ZONA_1973
    ret(d, x0 + 8, 112, x1 - 8, 176, c("c8c4b8"))
    ruido(img, x0 + 8, 112, x1 - 8, 176, [c("bcb8ac"), c("d0ccc0")], 0.2, rng)
    for x in range(x0 + 8, x1 - 8, 16):
        d.line([x, 112, x, 176], fill=c("aaa69a"))
    for y in range(112, 176, 16):
        d.line([x0 + 8, y, x1 - 8, y], fill=c("aaa69a"))

    # 1979: a lagoa preservada, com margem de areia e taboa
    cx, cy, rx, ry = 104, 300, 70, 44
    d.ellipse([cx - rx - 6, cy - ry - 5, cx + rx + 6, cy + ry + 5], fill=c("c8b080"))
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=c("3a7aa8"))
    d.ellipse([cx - rx + 8, cy - ry + 6, cx + rx - 8, cy + ry - 6], fill=c("2e6a98"))
    for _ in range(50):                                            # brilho na água
        x = rng.randint(cx - rx + 12, cx + rx - 12)
        y = rng.randint(cy - ry + 8, cy + ry - 8)
        if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 0.7:
            d.line([x, y, x + rng.randint(2, 5), y], fill=c("7ab8d8"))
    for a in range(0, 360, 9):                                     # taboa na margem
        r = math.radians(a + rng.randint(-3, 3))
        x = cx + (rx + 2) * math.cos(r)
        y = cy + (ry + 2) * math.sin(r)
        if rng.random() < 0.6:
            d.line([x, y, x, y - 5], fill=c("3e6a2a"))
            px[int(x), int(y - 6)] = c("6a4a2a")
    # deque de madeira entrando na lagoa
    ret(d, 160, 296, 190, 304, c("a87a4a"))
    for x in range(160, 191, 4):
        d.line([x, 296, x, 304], fill=c("7a5432"))
    contorno(d, 160, 296, 190, 304)

    # 1982: pátio cimentado da escola de hoje, com amarelinha
    x0, y0, x1, y1 = ZONA_1982
    ret(d, x0 + 14, 296, x1 - 14, 384, c("c8c4b8"))
    ruido(img, x0 + 14, 296, x1 - 14, 384, [c("bcb8ac"), c("d0ccc0")], 0.2, rng)
    for x in range(x0 + 14, x1 - 14, 16):
        d.line([x, 296, x, 384], fill=c("aaa69a"))
    hx, hy = 586, 330
    for i, (dx, dy) in enumerate([(0, 0), (0, -8), (-5, -16), (5, -16), (0, -24), (-5, -32), (5, -32), (0, -40)]):
        d.rectangle([hx + dx - 4, hy + dy - 7, hx + dx + 4, hy + dy], outline=c("f4f2ec"))
    d.ellipse([480, 350, 504, 370], outline=c("e8c838"))         # roda pintada no chão

    # campus de hoje: alameda do laboratório ao portão e a rua que cruza
    pedra = c("d8d0c0")
    ret(d, 296, 96, 344, H - 1, pedra)
    ret(d, 0, 186, W - 1, 214, pedra)
    ruido(img, 296, 96, 344, H - 1, [c("ccc4b4"), c("e0d8c8")], 0.25, rng)
    ruido(img, 0, 186, W - 1, 214, [c("ccc4b4"), c("e0d8c8")], 0.25, rng)
    for y in range(96, H, 8):                                      # paginação da alameda
        d.line([296, y, 344, y], fill=c("c0b8a8"))
    for x in range(0, W, 8):
        d.line([x, 186, x, 214], fill=c("c0b8a8"))
    for x in (295, 345):
        d.line([x, 96, x, H - 1], fill=c("8a8a80"))                # meio-fio
    for y in (185, 215):
        d.line([0, y, W - 1, y], fill=c("8a8a80"))
    # praça redonda no cruzamento
    d.ellipse([272, 166, 368, 234], fill=c("e4dccc"))
    d.ellipse([272, 166, 368, 234], outline=c("8a8a80"))
    for r in (40, 30):
        d.ellipse([320 - r, 200 - int(r * 0.7), 320 + r, 200 + int(r * 0.7)], outline=c("cfc6b4"))
    # canteiros floridos dos dois lados da alameda
    for (x0_, y0_, x1_, y1_) in [(236, 112, 286, 172), (354, 112, 404, 172), (236, 232, 286, 336), (354, 232, 404, 336)]:
        ret(d, x0_, y0_, x1_, y1_, c("4f8a36"))
        contorno(d, x0_, y0_, x1_, y1_, c("8a8a80"))
        for _ in range(int((x1_ - x0_) * (y1_ - y0_) / 30)):
            x, y = rng.randint(x0_ + 2, x1_ - 2), rng.randint(y0_ + 2, y1_ - 2)
            px[x, y] = rng.choice([c("f0c838"), c("e84a6a"), c("f4f2ec"), c("b04ad0"), c("6ab84a")])
    return img


# ---------------------------------------------------------------- prédios e objetos

def bloco_lab():
    """Laboratório de Computação (2026): concreto claro, vidro azul e a porta do hub."""
    rng = random.Random(7)
    w, h, r = 176, 72, 22
    img = nova(w, h); d = ImageDraw.Draw(img)
    pr.laje(img, d, w, r, rng, extras=False)
    for x in range(12, w - 12, 18):                                # placas solares
        ret(d, x, 5, x + 12, 13, c("2a3a5a"))
        d.line([x, 9, x + 12, 9], fill=c("4a6a9a"))
        contorno(d, x, 5, x + 12, 13)
    pr.faixa_letreiro(d, w, r)
    y0 = r + 10
    pr.base_fachada(img, d, w, y0, h - 1, rng, [c("e8e6e0"), c("dedcd4"), c("f0eee8")])
    pr.janelas(d, 8, 64, y0 + 4, y0 + 20, 10, 8, c("3a6a9a"))
    pr.janelas(d, 112, w - 8, y0 + 4, y0 + 20, 10, 8, c("3a6a9a"))
    ret(d, 0, y0 - 1, w - 1, y0 + 1, c("2a7ac8"))                  # faixa azul
    # porta dupla de metal (a mesma do hub), entreaberta com luz
    cx = w // 2
    ret(d, cx - 14, h - 26, cx + 13, h - 1, c("3a3a40"))
    ret(d, cx - 11, h - 23, cx + 10, h - 1, c("fff4c8"))
    ret(d, cx - 6, h - 23, cx + 5, h - 1, c("ffffff"))
    ret(d, cx - 13, h - 25, cx - 10, h - 1, c("5a5a62"))
    ret(d, cx + 9, h - 25, cx + 12, h - 1, c("5a5a62"))
    contorno(d, cx - 14, h - 26, cx + 13, h - 1)
    pr.fechar(d, w, h)
    return img


def portao_campus():
    """Portão principal: dois pilares e uma viga com a placa (o texto vai por Label)."""
    w, h = 136, 56
    img = nova(w, h); d = ImageDraw.Draw(img)
    ret(d, 4, h - 3, w - 5, h - 1, SOMBRA)
    for x in (4, w - 20):
        ret(d, x, 14, x + 15, h - 3, c("c8c4b8"))
        ruido(img, x, 14, x + 15, h - 3, [c("bcb8ac"), c("d8d4c8")], 0.25, random.Random(x))
        ret(d, x, 14, x + 15, 16, c("e4e0d4"))
        ret(d, x + 3, 22, x + 12, 40, c("2a7ac8"))               # faixa azul dos pilares
        contorno(d, x, 14, x + 15, h - 3)
    ret(d, 0, 2, w - 1, 15, c("2a7ac8"))
    ret(d, 0, 2, w - 1, 4, c("4a9ae0"))
    ret(d, 0, 14, w - 1, 15, c("1a5a98"))
    contorno(d, 0, 2, w - 1, 15)
    return img


def chafariz():
    t = g.Tela(48, 32)
    t.elipse(24, 22, 22, 9, rgb("a8a49a"))
    t.elipse(24, 21, 19, 7, rgb("3a7aa8"))
    t.elipse(24, 20, 14, 5, rgb("4a8ab8"))
    t.ret(22, 8, 25, 20, rgb("c8c4b8"))
    t.elipse(24, 9, 6, 2, rgb("c8c4b8"))
    for x, y in [(20, 4), (28, 4), (24, 2), (17, 8), (31, 8), (24, 6)]:
        t.p(x, y, rgb("a8d8f0"))
    t.contorno(0.5)
    return t.imagem()


def banco():
    t = g.Tela(24, 12)
    t.ret(1, 4, 22, 6, rgb("a87a4a"))
    t.lh(1, 22, 4, rgb("c8945a"))
    t.ret(1, 1, 22, 2, rgb("a87a4a"))
    for x in (3, 20):
        t.ret(x, 7, x + 1, 10, rgb("4a4a50"))
    t.contorno(0.5)
    return t.imagem()


def poste():
    t = g.Tela(12, 40)
    t.ret(5, 6, 6, 38, rgb("3a3a40"))
    t.ret(2, 2, 9, 5, rgb("3a3a40"))
    t.lh(3, 8, 5, rgb("fff4c8"))
    t.ret(3, 37, 8, 39, rgb("2a2a30"))
    t.contorno(0.5)
    return t.imagem()


def marco():
    """Totem de 2026 com a época do recorte (o ano vai por Label)."""
    t = g.Tela(20, 30)
    t.ret(2, 2, 17, 24, rgb("2a5a8a"))
    t.ret(3, 3, 16, 7, rgb("4a8ac0"))
    t.ret(4, 10, 15, 21, rgb("e8e4d8"))
    t.ret(6, 25, 13, 28, rgb("6a6a72"))
    t.contorno(0.5)
    return t.imagem()


def mural_mostra():
    """Mural da primeira Mostra de 1973, pintado numa parede baixa (N5.2)."""
    rng = random.Random(1973)
    w, h = 96, 40
    img = nova(w, h); d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, w - 3, h - 1, SOMBRA)
    ret(d, 0, 4, w - 1, h - 4, c("f2ece0"))
    cores = ["e84a3a", "f0b830", "2a8ac8", "3aa85a", "b04ad0", "e87a2a"]
    for _ in range(22):                                            # manchas e formas de arte
        x, y = rng.randint(2, w - 14), rng.randint(6, h - 14)
        cor = c(rng.choice(cores))
        if rng.random() < 0.5:
            d.ellipse([x, y, x + rng.randint(6, 14), y + rng.randint(5, 10)], fill=cor)
        else:
            d.polygon([(x, y + 8), (x + 6, y), (x + 12, y + 8)], fill=cor)
    ret(d, 0, 2, w - 1, 5, c("c8c4b8"))
    contorno(d, 0, 2, w - 1, h - 4)
    return img


def ipe_amarelo():
    """Ipê amarelo florido: a cor que volta ao campus."""
    rnd = random.Random(5)
    t = g.Tela(40, 52)
    base = t.h - 2
    for y in range(base - 20, base + 1):
        t.ret(19, y, 21, y, rgb("6a5240"))
        t.p(19, y, rgb("4a3828"))
    t.ret(15, base - 12, 19, base - 11, rgb("6a5240"))
    t.ret(21, base - 15, 26, base - 14, rgb("6a5240"))
    antigo = list(g.VERDES)
    g.VERDES[:] = [rgb("fff07a"), rgb("f0c830"), rgb("ffe050"), rgb("c89a18")]
    g._copa(t, [(20, 18, 15, 10), (10, 22, 8, 6), (30, 21, 8, 6), (20, 9, 9, 6)], rnd, 140)
    g.VERDES[:] = antigo
    t.contorno(0.5)
    return t.imagem()


def escola_hoje():
    """A escola de hoje: o prédio de 1982 com pintura nova e um parquinho (reaproveita o N8)."""
    base = Image.open(os.path.join(RAIZ, "assets", "sprites", "fase1982", "escola.png")).convert("RGBA")
    return base


def parquinho():
    t = g.Tela(48, 32)
    for x in (4, 22):                                              # balanço
        t.ret(x, 6, x + 1, 30, rgb("d84a3a"))
    t.ret(4, 5, 23, 6, rgb("d84a3a"))
    for x in (9, 16):
        t.ret(x, 7, x, 20, rgb("6a6a72"))
        t.ret(x - 2, 21, x + 2, 22, rgb("f0b830"))
    t.ret(30, 14, 31, 30, rgb("2a7ac8"))                         # escorregador
    t.ret(30, 12, 36, 13, rgb("2a7ac8"))
    for i in range(14):
        t.ret(36 + i // 2, 13 + i, 38 + i // 2, 14 + i, rgb("f0c830"))
    t.contorno(0.5)
    return t.imagem()


# ---------------------------------------------------------------- hub (N5.1)

def porta_aberta():
    """A porta de saída do laboratório aberta: as folhas encostadas e a luz entrando."""
    fechada = Image.open(os.path.join(PASTA_LAB, "porta_cadeados.png")).convert("RGBA")
    w, h = fechada.size
    img = fechada.copy()
    d = ImageDraw.Draw(img)
    x0, x1, y0, y1 = 5, w - 6, 3, h - 1
    for y in range(y0, y1 + 1):                                    # luz: branco no meio, dourado nas bordas
        for x in range(x0, x1 + 1):
            meio = 1.0 - abs((x - (x0 + x1) / 2) / ((x1 - x0) / 2))
            v = 0.55 + 0.45 * meio
            img.putpixel((x, y), (255, int(232 + 23 * v), int(150 + 105 * v), 255))
    for x in (x0, x1 - 3):                                         # folhas encostadas nos batentes
        ret(d, x, y0, x + 3, y1, c("5a5a62"))
        d.line([x + 3 if x == x0 else x, y0, x + 3 if x == x0 else x, y1], fill=c("2a2a30"))
    contorno(d, 0, 0, w - 1, h - 1)
    return img


def luz_porta():
    """Brilho suave que sai pela porta aberta (usado com mistura aditiva)."""
    w, h = 96, 96
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            dx = (x - w / 2) / (w / 2)
            dy = (y - h * 0.25) / (h * 0.75)
            r = math.sqrt(dx * dx + max(0.0, dy) * dy * 0.6 + (min(0.0, dy) * 3) ** 2)
            a = max(0.0, 1.0 - r)
            px[x, y] = (255, 240, 190, int(200 * a * a))
    return img


# ---------------------------------------------------------------- personagens de hoje

_extras_82 = m73._desenhar_extras


def _extras_hoje(t, p, vista, passo):
    _extras_82(t, p, vista, passo)
    if "mochila" not in p.extras:
        return
    cor = getattr(p, "cor_mochila", rgb("2a4a8a"))
    if vista == "costas":
        t.ret(4, 15, 11, 23, cor)
        t.lh(4, 11, 15, clarear(cor, 0.2))
        t.ret(6, 19, 9, 21, escurecer(cor, 0.8))
    elif vista == "frente":
        t.ret(4, 15, 4, 20, escurecer(cor, 0.7))
        t.ret(11, 15, 11, 20, escurecer(cor, 0.7))
    else:
        t.ret(3, 15, 5, 23, cor)
        t.p(5, 15, clarear(cor, 0.2))


m73._desenhar_extras = _extras_hoje


class PessoaHoje(n82.Pessoa82):
    def __init__(self, cor_mochila=None, **kw):
        super().__init__(**kw)
        if cor_mochila:
            self.cor_mochila = rgb(cor_mochila)


UNIFORME_HOJE = dict(roupa="f4f2ec", calca="1a3a6a", sapato="e84a3a", mangas_curtas=True)

PERSONAGENS = {
    # estudantes da Unifor em 2026: camiseta, jeans, tênis e mochila
    "estudante_1": PessoaHoje(pele="8a5a3a", cabelo="1e1612", roupa="2a8ac8", calca="3a4a6a",
                              sapato="f4f2ec", mangas_curtas=True, extras={"mochila"},
                              cor_mochila="2a2a30"),
    "estudante_2": PessoaHoje(pele="e0b090", cabelo="6a3a20", roupa="e8c838", calca="3a4a6a",
                              sapato="f4f2ec", cabelo_estilo="longo", mangas_curtas=True,
                              extras={"mochila", "oculos"}, cor_mochila="c83a4a"),
    "estudante_3": PessoaHoje(pele="a8703f", cabelo="2a1e18", roupa="3aa85a", calca="5a5a62",
                              sapato="2a2a30", barba="2a1e18", mangas_curtas=True,
                              extras={"mochila"}, cor_mochila="3a5a3a"),
    "estudante_4": PessoaHoje(pele="c58c63", cabelo="1e1612", roupa="b04ad0", calca="2a3a5a",
                              sapato="f4f2ec", cabelo_estilo="coque", mangas_curtas=True,
                              extras={"mochila"}, cor_mochila="e87a2a"),
    # crianças da Escola Yolanda Queiroz hoje: camiseta branca e bermuda azul
    "crianca_hoje_1": PessoaHoje(pele="8a5a3a", cabelo="1e1612", crianca=True,
                                 extras={"mochila"}, cor_mochila="e84a3a", **UNIFORME_HOJE),
    "crianca_hoje_2": PessoaHoje(pele="e0b090", cabelo="a8702a", cabelo_estilo="longo", saia=True,
                                 crianca=True, extras={"faixa"}, **UNIFORME_HOJE),
    "crianca_hoje_3": PessoaHoje(pele="a8703f", cabelo="2a1e18", crianca=True,
                                 extras={"mochila"}, cor_mochila="3aa85a", **UNIFORME_HOJE),
}


def main():
    os.makedirs(PASTA, exist_ok=True)
    sprites = {
        "chao_campus": chao(),
        "bloco_lab": bloco_lab(),
        "portao_campus": portao_campus(),
        "chafariz": chafariz(),
        "banco": banco(),
        "poste": poste(),
        "marco": marco(),
        "mural_mostra": mural_mostra(),
        "ipe_amarelo": ipe_amarelo(),
        "parquinho": parquinho(),
    }
    for nome, im in sprites.items():
        im.save(os.path.join(PASTA, nome + ".png"))
    porta_aberta().save(os.path.join(PASTA_LAB, "porta_aberta.png"))
    luz_porta().save(os.path.join(PASTA_LAB, "luz_porta.png"))
    for id_, p in PERSONAGENS.items():
        n82.folha(p).save(os.path.join(PASTA, f"morador_{id_}.png"))
        with open(os.path.join(PASTA, f"morador_{id_}.tres"), "w", encoding="utf-8") as f:
            f.write(m73.tres(id_).replace("fase1973", "final"))
    print("Arte do final gerada.")


if __name__ == "__main__":
    main()
