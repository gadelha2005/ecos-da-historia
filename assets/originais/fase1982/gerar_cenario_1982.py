"""[N8] Cenário e ícones da fase 1982: o entorno da obra da Escola Yolanda Queiroz (N4.1).

Mesmo estilo do resto do jogo (paleta curta, contorno escuro, sombra no chão). Cores de obra:
tijolo, poeira e céu aberto.
- chao_1982.png (640x400): terra batida com poeira, ruas de terra com marcas de pneu, calçada
  na frente da venda e do ateliê, pátio cimentado da escola e a areia da obra vizinha.
- escola (fachada nova, muro e portão de ferro), caminhão, banca de tapioca, venda com toldo,
  ateliê de costura, marcenaria, tapume da obra vizinha, betoneira, pilha de tijolos,
  bicicleta e postes.
- itens/<id>.png (16x16): os 5 itens da escola e os 5 itens de troca, para o HUD.

Uso (na raiz do projeto):  python assets/originais/fase1982/gerar_cenario_1982.py
Saída: assets/sprites/fase1982/*.png e assets/sprites/fase1982/itens/*.png
"""
from __future__ import annotations

import importlib.util
import math
import os
import random

from PIL import Image, ImageDraw

AQUI = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
PASTA = os.path.join(RAIZ, "assets", "sprites", "fase1982")


def _carregar(nome, caminho):
    spec = importlib.util.spec_from_file_location(nome, os.path.join(AQUI, caminho))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


g = _carregar("arte1904", "../fase1904/gerar_arte_1904.py")
pr = _carregar("predios", "../fase1973/gerar_predios.py")
rgb = g.rgb
nova, ret, contorno, ruido, CONTORNO = pr.nova, pr.ret, pr.contorno, pr.ruido, pr.CONTORNO


def c(h, a=255):
    v = rgb(h)
    return (v[0], v[1], v[2], a)


SOMBRA = (0, 0, 0, 60)

# trechos do mapa (iguais aos Trecho_* do .tscn)
ESCOLA = (220, 0, 420, 160)
OBRA = (0, 0, 220, 160)
COMERCIO = (0, 160, 220, 400)
RUA = (220, 160, 420, 400)
ESTRADA = (420, 0, 640, 400)


# ---------------------------------------------------------------- chão

def chao():
    rng = random.Random(1982)
    w, h = 640, 400
    img = Image.new("RGBA", (w, h), c("c8a06a"))
    px = img.load()
    terra = [c("c8a06a"), c("bc9460"), c("d2aa74"), c("b48a58")]
    for y in range(h):
        for x in range(w):
            if rng.random() < 0.4:
                px[x, y] = rng.choice(terra)
    d = ImageDraw.Draw(img)
    # areia e restos da obra vizinha
    x0, y0, x1, y1 = OBRA
    for _ in range(30):
        x, y = rng.randint(x0 + 4, x1 - 20), rng.randint(y0 + 4, y1 - 14)
        d.ellipse([x, y, x + rng.randint(10, 26), y + rng.randint(5, 10)], fill=c("dcc08a"))
    for _ in range(40):
        x, y = rng.randint(x0, x1 - 3), rng.randint(y0, y1 - 3)
        ret(d, x, y, x + 1, y, c("a8503a"))                         # caquinhos de tijolo
    # pátio cimentado da escola com juntas
    x0, y0, x1, y1 = ESCOLA
    ret(d, x0 + 6, y0, x1 - 6, y1 - 4, c("c8c4b8"))
    ruido(img, x0 + 6, y0, x1 - 6, y1 - 4, [c("bcb8ac"), c("d0ccc0")], 0.2, rng)
    for x in range(x0 + 6, x1 - 6, 16):
        d.line([x, y0, x, y1 - 4], fill=c("aaa69a"))
    for y in range(y0, y1 - 4, 16):
        d.line([x0 + 6, y, x1 - 6, y], fill=c("aaa69a"))
    # calçada da venda e do ateliê
    x0, y0, x1, y1 = COMERCIO
    ret(d, x0, y0 + 96, x1 - 10, y0 + 116, c("b8b0a0"))
    for x in range(x0, x1 - 10, 10):
        d.line([x, y0 + 96, x, y0 + 116], fill=c("a09888"))
    # ruas de terra mais batida, com marcas de pneu: uma horizontal e uma vertical (estrada)
    estrada = c("a88458")
    ret(d, 0, 176, w - 1, 204, estrada)
    ret(d, 470, 0, 510, h - 1, estrada)
    ret(d, 304, 204, 336, h - 1, estrada)
    for y in (184, 196):
        for x in range(0, w, 3):
            if (x // 6) % 2 == 0:
                px[x, y] = c("8a6a44")
    for x in (478, 500):
        for y in range(0, h, 3):
            if (y // 6) % 2 == 0:
                px[x, y] = c("8a6a44")
    ruido(img, 0, 176, w - 1, 204, [c("b8946a"), c("98764c")], 0.15, rng)
    ruido(img, 470, 0, 510, h - 1, [c("b8946a"), c("98764c")], 0.15, rng)
    ruido(img, 304, 204, 336, h - 1, [c("b8946a"), c("98764c")], 0.15, rng)
    # tufos de mato nas bordas
    for _ in range(260):
        x, y = rng.randint(0, w - 2), rng.randint(0, h - 3)
        if 176 <= y <= 206 or 468 <= x <= 512:
            continue
        px[x, y] = c("6a8a3a")
        px[x, y + 1] = c("4f7a2e")
    return img


# ---------------------------------------------------------------- prédios

def _telhado(img, d, w, y0, y1, recuo, cor=("b65a36", "d07a4a", "82402a")):
    telha, telha_cl, telha_esc = c(cor[0]), c(cor[1]), c(cor[2])
    for y in range(y0, y1):
        a = recuo - ((y - y0) * recuo) // max(1, (y1 - y0))
        for x in range(a, w - a):
            cc = telha if (x // 3) % 2 == 0 else telha_esc
            if (x // 3) % 2 == 0 and x % 3 == 1:
                cc = telha_cl
            if y % 5 == 0:
                cc = telha_esc
            img.putpixel((x, y), cc)
    d.line([recuo, y0 - 1, w - 1 - recuo, y0 - 1], fill=CONTORNO)
    ret(d, 0, y1, w - 1, y1 + 1, telha_esc)
    d.line([0, y1 + 2, w - 1, y1 + 2], fill=CONTORNO)
    for y in range(y0, y1):
        a = recuo - ((y - y0) * recuo) // max(1, (y1 - y0))
        img.putpixel((a, y), CONTORNO)
        img.putpixel((w - 1 - a, y), CONTORNO)


def escola():
    """Fachada nova da escola: dois blocos térreos caiados, faixa azul, janelas basculantes,
    porta dupla no meio e placa (o nome vai num Label no .tscn)."""
    rng = random.Random(6)
    w, h = 176, 84
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, w - 3, h - 1, SOMBRA)
    x0, y0, x1, y1 = 3, 30, w - 4, h - 3
    ret(d, x0, y0, x1, y1, c("f2eee2"))
    ruido(img, x0, y0, x1, y1, [c("e8e4d8"), c("f8f4ea")], 0.2, rng)
    ret(d, x0, y1 - 7, x1, y1, c("2a6ab8"))                       # barra azul
    contorno(d, x0, y0, x1, y1)
    for jx in list(range(10, 60, 18)) + list(range(120, 166, 18)):  # basculantes
        ret(d, jx, 40, jx + 12, 54, c("2a5a9a"))
        for yy in (44, 48, 52):
            d.line([jx + 1, yy, jx + 11, yy], fill=c("a8d4e8"))
        contorno(d, jx - 1, 39, jx + 13, 55, c("1e3a6a"))
    ret(d, 76, 50, 99, y1, c("6a8ab0"))                           # porta dupla
    d.line([87, 50, 87, y1], fill=c("3a5a80"))
    contorno(d, 75, 49, 100, y1, c("1e3a6a"))
    ret(d, 62, 32, 113, 44, c("1e5a3a"))                          # placa verde (texto no .tscn)
    contorno(d, 61, 31, 114, 45, c("f4f0e4"))
    _telhado(img, d, w, 6, 28, 10)
    return img


def muro(larg):
    """Muro baixo caiado com chapisco, para cercar o pátio da escola."""
    rng = random.Random(larg)
    img = nova(larg, 20)
    d = ImageDraw.Draw(img)
    ret(d, 0, 17, larg - 1, 19, SOMBRA)
    ret(d, 0, 4, larg - 1, 17, c("ece6d6"))
    ruido(img, 0, 4, larg - 1, 17, [c("dcd6c6")], 0.25, rng)
    ret(d, 0, 2, larg - 1, 4, c("c8c0ac"))
    for x in range(0, larg, 24):
        ret(d, x, 2, x + 3, 17, c("d8d0c0"))
    contorno(d, 0, 2, larg - 1, 17)
    return img


def portao():
    """Portão de ferro de duas folhas, pintado de verde, fechado com cadeado."""
    w, h = 40, 28
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 0, h - 3, w - 1, h - 1, SOMBRA)
    verde, verde_cl = c("2a7a4a"), c("4a9a6a")
    for x in range(1, w - 1, 4):
        ret(d, x, 3, x + 1, h - 4, verde)
        img.putpixel((x, 3), verde_cl)
        img.putpixel((x, 2), verde)
    for y in (6, 14, h - 6):
        ret(d, 1, y, w - 2, y + 1, verde)
    d.line([w // 2, 3, w // 2, h - 4], fill=c("1e4a2e"))
    ret(d, w // 2 - 2, 13, w // 2 + 1, 17, c("d8b040"))            # cadeado
    contorno(d, 0, 2, w - 1, h - 3, c("1e3a26"))
    return img


def caminhao():
    """Caminhão-baú de 1982, visto de lado, com a cabine na frente (para a esquerda)."""
    w, h = 96, 52
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 4, h - 4, w - 4, h - 1, SOMBRA)
    ret(d, 30, 6, w - 4, 38, c("e8e0cc"))                         # baú
    for x in range(34, w - 4, 6):
        d.line([x, 7, x, 37], fill=c("d0c8b2"))
    ret(d, 30, 30, w - 4, 38, c("b83a2a"))
    contorno(d, 29, 5, w - 3, 39)
    ret(d, 4, 14, 30, 40, c("c83a2a"))                            # cabine
    ret(d, 8, 17, 26, 27, c("8ac0d8"))
    d.line([8, 17, 14, 17], fill=c("d8f0f8"))
    ret(d, 4, 33, 30, 34, c("8a2a1e"))
    ret(d, 2, 36, 8, 40, c("d8d8de"))                             # para-choque
    img.putpixel((5, 31), c("f8e890"))
    contorno(d, 3, 13, 31, 41)
    ret(d, 4, 40, w - 6, 42, c("2a2a2e"))                         # chassi
    for cx_ in (18, 68, 82):
        d.ellipse([cx_ - 8, 34, cx_ + 8, 50], fill=c("1e1e22"))
        d.ellipse([cx_ - 4, 38, cx_ + 4, 46], fill=c("8a8a90"))
    return img


def banca_tapioca():
    w, h = 48, 46
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 4, h - 3, w - 5, h - 1, SOMBRA)
    for i in range(18):                                           # guarda-sol listrado
        a = 22 - i
        cor = c("e8402a") if (i // 3) % 2 == 0 else c("f4f0e4")
        d.line([24 - a, 4 + i // 2, 24 + a, 4 + i // 2], fill=cor)
    d.polygon([(2, 14), (24, 2), (46, 14)], outline=CONTORNO)
    ret(d, 23, 14, 24, 26, c("6a6a70"))
    ret(d, 8, 26, 40, 34, c("b8844e"))                            # tabuleiro
    ret(d, 8, 26, 40, 27, c("d8a46a"))
    for x in (12, 20, 28):
        d.ellipse([x, 22, x + 6, 26], fill=c("f8f0d8"))           # tapiocas
    ret(d, 34, 21, 39, 25, c("4a4a50"))                           # chapa
    contorno(d, 7, 25, 41, 35)
    ret(d, 10, 35, 11, h - 3, c("6a4428"))
    ret(d, 37, 35, 38, h - 3, c("6a4428"))
    d.ellipse([16, 38, 22, 44], fill=c("2a2a2e"))                 # rodinha
    return img


def venda():
    """Bodega de esquina: parede amarela, toldo listrado, portas de enrolar e sacos na frente."""
    rng = random.Random(9)
    w, h = 84, 62
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, w - 3, h - 1, SOMBRA)
    x0, y0, x1, y1 = 3, 22, w - 4, h - 3
    ret(d, x0, y0, x1, y1, c("e8c450"))
    ruido(img, x0, y0, x1, y1, [c("dcb848"), c("f0d060")], 0.2, rng)
    contorno(d, x0, y0, x1, y1)
    for px_ in (10, 44):                                          # portas abertas com prateleiras
        ret(d, px_, 36, px_ + 28, y1, c("3a2a20"))
        for yy in (40, 46, 52):
            ret(d, px_ + 1, yy, px_ + 27, yy, c("8a5a32"))
            for xx in range(px_ + 2, px_ + 26, 4):
                img.putpixel((xx, yy - 1), rng.choice([c("d84a3a"), c("3a8ad8"), c("f0d040"), c("4aa04a")]))
        contorno(d, px_ - 1, 35, px_ + 29, y1, c("6a4428"))
    ret(d, 10, 24, 72, 32, c("f4f0e4"))                           # letreiro (texto no .tscn)
    contorno(d, 9, 23, 73, 33)
    for x in range(0, w):                                         # toldo
        for y in range(4, 20):
            img.putpixel((x, y), c("2a7ab8") if (x // 6) % 2 == 0 else c("f4f0e4"))
    for x in range(0, w, 6):
        ret(d, x, 20, x + 2, 21, c("2a7ab8"))
    contorno(d, 0, 3, w - 1, 20)
    for sx in (60, 68):                                           # sacos de farinha
        d.ellipse([sx, h - 14, sx + 9, h - 3], fill=c("e8e0c8"))
        d.ellipse([sx, h - 14, sx + 9, h - 3], outline=CONTORNO)
    return img


def atelie():
    """Casinha rosa do ateliê de costura, com vitrine e um manequim."""
    rng = random.Random(10)
    w, h = 68, 56
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, w - 3, h - 1, SOMBRA)
    x0, y0, x1, y1 = 3, 24, w - 4, h - 3
    ret(d, x0, y0, x1, y1, c("e8a8b0"))
    ruido(img, x0, y0, x1, y1, [c("dc9ca4"), c("f0b4bc")], 0.2, rng)
    ret(d, x0, y1 - 6, x1, y1, c("b86a78"))
    contorno(d, x0, y0, x1, y1)
    ret(d, 36, 32, 58, 46, c("a8d4e8"))                           # vitrine
    ret(d, 45, 34, 49, 44, c("f4f0e4"))                           # manequim com camisa
    ret(d, 46, 35, 48, 37, c("2a4a8a"))
    contorno(d, 35, 31, 59, 47, c("6a3a48"))
    ret(d, 10, 32, 24, y1, c("7a4a3a"))                           # porta
    contorno(d, 9, 31, 25, y1, c("4a2a22"))
    ret(d, 8, 26, 30, 30, c("f4f0e4"))                            # plaquinha
    _telhado(img, d, w, 4, 22, 7)
    return img


def marcenaria():
    """Galpão aberto da marcenaria com tábuas encostadas e uma carteira quebrada."""
    rng = random.Random(11)
    w, h = 80, 60
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, w - 3, h - 1, SOMBRA)
    ret(d, 4, 22, w - 5, h - 3, c("5a4030"))                      # fundo escuro do galpão
    for x in (4, w - 9):
        ret(d, x, 20, x + 4, h - 3, c("8a6a42"))                  # esteios
        contorno(d, x - 1, 19, x + 5, h - 3)
    for i, x in enumerate(range(14, 34, 4)):                      # tábuas encostadas
        ret(d, x, 30 + (i % 2) * 2, x + 2, h - 4, c("c8945a") if i % 2 else c("b07a48"))
    ret(d, 42, 44, 62, 47, c("b8844e"))                           # bancada
    ret(d, 43, 48, 44, h - 4, c("6a4428"))
    ret(d, 60, 48, 61, h - 4, c("6a4428"))
    ret(d, 48, 40, 54, 43, c("9a9aa2"))                           # serrote
    ruido(img, 6, h - 8, w - 8, h - 4, [c("e8c890")], 0.3, rng)    # serragem
    for y in range(2, 21):                                        # telhado de fibrocimento
        for x in range(0, w):
            img.putpixel((x, y), c("a8a49c") if (x // 3) % 2 == 0 else c("8a867e"))
    contorno(d, 0, 1, w - 1, 21)
    return img


def tapume():
    """Tapume de madeira da obra vizinha, com o portão (do vigia) no meio."""
    rng = random.Random(12)
    w, h = 112, 40
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 0, h - 3, w - 1, h - 1, SOMBRA)
    ret(d, 0, 6, w - 1, h - 3, c("a8885a"))
    for x in range(0, w, 8):
        d.line([x, 6, x, h - 3], fill=c("8a6a40"))
    ruido(img, 0, 6, w - 1, h - 3, [c("b8946a"), c("98784c")], 0.12, rng)
    ret(d, 44, 10, 68, h - 3, c("6a6a72"))                        # portão de chapa
    d.line([56, 10, 56, h - 3], fill=c("4a4a52"))
    ret(d, 54, 22, 58, 26, c("d8b040"))                           # cadeado
    contorno(d, 43, 9, 69, h - 3)
    ret(d, 8, 14, 32, 24, c("f4f0e4"))                            # "OBRA" (placa)
    ret(d, 8, 14, 32, 16, c("e8402a"))
    contorno(d, 0, 5, w - 1, h - 3)
    return img


def betoneira():
    w, h = 32, 30
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 3, h - 3, w - 4, h - 1, SOMBRA)
    d.polygon([(6, 6), (22, 2), (26, 16), (10, 20)], fill=c("e86a2a"))
    d.line([(8, 10), (24, 6)], fill=c("f89a5a"))
    d.polygon([(6, 6), (22, 2), (26, 16), (10, 20)], outline=CONTORNO)
    ret(d, 14, 18, 16, 26, c("4a4a52"))
    ret(d, 6, 24, 26, 26, c("4a4a52"))
    for cx_ in (8, 24):
        d.ellipse([cx_ - 3, 24, cx_ + 3, 29], fill=c("1e1e22"))
    return img


def tijolos():
    w, h = 36, 22
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 1, h - 3, w - 2, h - 1, SOMBRA)
    for fila, y in enumerate(range(h - 6, 2, -4)):
        off = 0 if fila % 2 == 0 else 4
        for x in range(2 + off, w - 4 - (fila * 2), 8):
            ret(d, x, y, x + 6, y + 3, c("b85a3a"))
            d.line([x, y, x + 6, y], fill=c("d8784a"))
            contorno(d, x - 1, y - 1, x + 7, y + 4, c("6a2e1e"))
    return img


def bicicleta():
    w, h = 28, 18
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    for cx_ in (6, 21):
        d.ellipse([cx_ - 5, 7, cx_ + 5, 17], outline=c("2a2a2e"))
        img.putpixel((cx_, 12), c("8a8a90"))
    quadro = c("d83a5a")
    d.line([(6, 12), (12, 6), (21, 12)], fill=quadro)
    d.line([(12, 6), (19, 6), (21, 12)], fill=quadro)
    d.line([(19, 6), (20, 3)], fill=c("2a2a2e"))
    d.line([(17, 3), (22, 3)], fill=c("2a2a2e"))
    ret(d, 10, 4, 14, 5, c("2a2a2e"))                             # selim
    ret(d, 22, 4, 26, 8, c("6a9ad8"))                             # cestinha
    return img


def poste():
    w, h = 12, 56
    img = nova(w, h)
    d = ImageDraw.Draw(img)
    ret(d, 2, h - 3, 9, h - 1, SOMBRA)
    ret(d, 5, 6, 6, h - 2, c("a8a49c"))
    ret(d, 1, 4, 10, 6, c("8a867e"))
    ret(d, 1, 7, 3, 8, c("f8e890"))
    contorno(d, 4, 5, 7, h - 2)
    return img


# ---------------------------------------------------------------- ícones 16x16

def icone(desenho):
    t = g.Tela(16, 16)
    desenho(t)
    t.contorno(0.5)
    return t.imagem()


def _livros(t):
    t.ret(1, 6, 14, 14, rgb("c89858"))
    t.ret(1, 6, 14, 7, rgb("d8b070"))
    t.lh(1, 14, 10, rgb("a87a40"))
    for i, cor in enumerate(["c83a3a", "2a6ab8", "3a9a4a"]):
        t.ret(3 + i * 4, 2, 5 + i * 4, 6, rgb(cor))


def _quadro(t):
    t.ret(1, 2, 14, 11, rgb("8a5a32"))
    t.ret(2, 3, 13, 10, rgb("2a4a3a"))
    t.lh(4, 9, 5, rgb("f4f0e4"))
    t.lh(4, 7, 7, rgb("f4f0e4"))
    t.ret(3, 12, 3, 15, rgb("8a5a32"))
    t.ret(12, 12, 12, 15, rgb("8a5a32"))


def _carteiras(t):
    t.ret(2, 4, 13, 6, rgb("c8945a"))
    t.ret(3, 7, 4, 15, rgb("5a5a62"))
    t.ret(11, 7, 12, 15, rgb("5a5a62"))
    t.ret(5, 10, 10, 11, rgb("b07a48"))


def _mapa(t):
    t.ret(1, 2, 14, 13, rgb("4a8ab8"))
    t.ret(3, 4, 6, 8, rgb("4a9a4a"))
    t.ret(8, 3, 12, 6, rgb("4a9a4a"))
    t.ret(9, 8, 11, 11, rgb("4a9a4a"))
    t.ret(4, 10, 5, 11, rgb("d8b050"))


def _uniformes(t):
    t.ret(3, 2, 12, 10, rgb("f4f2ec"))
    t.ret(1, 2, 3, 5, rgb("f4f2ec"))
    t.ret(12, 2, 14, 5, rgb("f4f2ec"))
    t.ret(6, 2, 9, 3, rgb("2a4a8a"))
    t.ret(4, 11, 11, 15, rgb("2a4a8a"))


def _recado(t):
    t.ret(2, 4, 13, 12, rgb("f4f0e4"))
    t.lh(4, 11, 6, rgb("5a5a62"))
    t.lh(4, 9, 8, rgb("5a5a62"))
    t.lh(4, 10, 10, rgb("5a5a62"))


def _pacote(t):
    t.ret(2, 4, 13, 13, rgb("c8a070"))
    t.ret(7, 4, 8, 13, rgb("c83a3a"))
    t.lh(2, 13, 8, rgb("c83a3a"))
    t.ret(6, 2, 9, 3, rgb("c83a3a"))


def _parafusos(t):
    for x in (3, 8, 12):
        t.ret(x - 1, 3, x + 1, 4, rgb("a8a8b0"))
        t.ret(x, 5, x, 12, rgb("8a8a92"))
        t.p(x, 7, rgb("c8c8d0"))
        t.p(x, 10, rgb("c8c8d0"))


def _botoes(t):
    for x, y, cor in ((4, 4, "2a4a8a"), (10, 5, "f4f0e4"), (6, 10, "2a4a8a"), (11, 11, "f4f0e4")):
        t.elipse(x, y, 2.2, 2.2, rgb(cor))
        t.p(x, y, rgb("1e1e22"))


def _chave_portao(t):
    t.elipse(4.5, 5.5, 3.2, 3.2, rgb("d8b040"))
    t.p(4, 5, (0, 0, 0, 0))
    t.p(5, 5, (0, 0, 0, 0))
    t.ret(7, 5, 14, 6, rgb("d8b040"))
    t.ret(12, 7, 12, 9, rgb("d8b040"))
    t.ret(14, 7, 14, 8, rgb("d8b040"))


ICONES = {"livros": _livros, "quadro": _quadro, "carteiras": _carteiras, "mapa": _mapa,
          "uniformes": _uniformes, "recado": _recado, "pacote": _pacote,
          "parafusos": _parafusos, "botoes": _botoes, "chave_portao": _chave_portao}


def main():
    os.makedirs(os.path.join(PASTA, "itens"), exist_ok=True)
    salvar = {
        "chao_1982.png": chao(),
        "escola.png": escola(),
        "muro.png": muro(64),
        "portao.png": portao(),
        "caminhao.png": caminhao(),
        "banca_tapioca.png": banca_tapioca(),
        "venda.png": venda(),
        "atelie.png": atelie(),
        "marcenaria.png": marcenaria(),
        "tapume.png": tapume(),
        "betoneira.png": betoneira(),
        "tijolos.png": tijolos(),
        "bicicleta.png": bicicleta(),
        "poste.png": poste(),
        "coqueiro.png": g.coqueiro(True),
        "cajueiro.png": g.cajueiro_pequeno(),
    }
    for nome, im in salvar.items():
        im.save(os.path.join(PASTA, nome))
    for nome, f in ICONES.items():
        icone(f).save(os.path.join(PASTA, "itens", f"{nome}.png"))
    print("Cenário da fase 1982 gerado:", ", ".join(salvar), "+ 10 ícones")


if __name__ == "__main__":
    main()
