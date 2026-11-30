"""[N7] Personagens da fase 1982 no mesmo estilo de 1904, 1973 e 1979.

Reaproveita os geradores anteriores (corpo, cabeça, contorno, folha 48x96 e os extras de
1973/1979) e acrescenta o que é desta fase: avental, farda de vigia, boné, e os objetos de
cada um (colher de pedreiro, tesoura, martelo, lanterna, prato de tapioca, chave de roda).
As crianças (menina da bicicleta e as 3 da abertura) são feitas a partir do corpo adulto,
tirando linhas do tronco e das pernas, para ficarem mais baixas sem perder o estilo.

Uso (na raiz do projeto):  python assets/originais/fase1982/gerar_npcs_1982.py
Saída: assets/sprites/fase1982/morador_<id>.png e .tres
"""
from __future__ import annotations

import importlib.util
import os

from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location(
    "npcs1979", os.path.join(AQUI, "..", "fase1979", "gerar_npcs_1979.py"))
m79 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(m79)
m73, g = m79.m73, m79.g
rgb, escurecer, clarear = g.rgb, g.escurecer, g.clarear

RAIZ = os.path.abspath(os.path.join(AQUI, "..", "..", ".."))
PASTA = os.path.join(RAIZ, "assets", "sprites", "fase1982")

_extras_1979 = m79._extras_1979


def _extras_1982(t, p, vista, passo):
    _extras_1979(t, p, vista, passo)
    ex = p.extras
    frente, costas, lado = vista == "frente", vista == "costas", vista == "lado"

    if "avental" in ex and not costas:
        cor = getattr(p, "cor_avental", rgb("f2eee4"))
        if frente:
            t.ret(5, 16, 10, 24, cor)
            t.lh(5, 10, 16, clarear(cor, 0.1))
            t.p(5, 24, escurecer(cor, 0.85))
            t.p(10, 24, escurecer(cor, 0.85))
        else:
            t.ret(9, 16, 11, 24, cor)
    if "quepe" in ex:                          # quepe de vigia
        c = rgb("3a4450")
        t.ret(3, 1, 12, 4, c)
        t.lh(3, 12, 2, clarear(c, 0.2))
        if not costas:
            t.lh(2 if frente else 8, 13 if frente else 14, 5, rgb("1e2228"))
        t.p(7, 3, rgb("d8b040"))
    if "lapis" in ex and frente:               # lápis atrás da orelha
        t.ret(12, 7, 12, 9, rgb("e8c030"))

    item = getattr(p, "item82", None)
    if costas or item is None:
        return
    x_mao = 13 if frente else 10
    y_mao = 20 + (1 if (passo == 1 and frente) else 0)
    if item == "colher":                       # colher de pedreiro
        t.ret(x_mao, y_mao - 1, x_mao, y_mao + 1, g.MADEIRA)
        t.ret(x_mao - 1, y_mao + 2, x_mao + 1, y_mao + 4, rgb("a8a8b0"))
        t.p(x_mao, y_mao + 5, rgb("a8a8b0"))
    elif item == "tesoura":
        t.p(x_mao, y_mao - 2, rgb("c8c8d0"))
        t.p(x_mao + 1, y_mao - 3, rgb("c8c8d0"))
        t.p(x_mao - 1, y_mao - 3, rgb("c8c8d0"))
        t.ret(x_mao - 1, y_mao, x_mao + 1, y_mao, rgb("c83a3a"))
    elif item == "martelo":
        t.ret(x_mao, y_mao - 3, x_mao, y_mao + 1, g.MADEIRA)
        t.ret(x_mao - 1, y_mao - 4, x_mao + 2, y_mao - 3, rgb("6a6a72"))
    elif item == "lanterna":
        t.ret(x_mao, y_mao - 1, x_mao + 1, y_mao + 2, rgb("2a2a30"))
        t.p(x_mao, y_mao - 2, rgb("f8e890"))
        t.p(x_mao + 1, y_mao - 2, rgb("f8e890"))
    elif item == "tapioca":                    # prato com tapioca dobrada
        t.ret(x_mao - 2, y_mao - 1, x_mao + 2, y_mao, rgb("f4f0e8"))
        t.ret(x_mao - 1, y_mao - 2, x_mao + 1, y_mao - 1, rgb("f8f0d8"))
        t.p(x_mao, y_mao - 2, rgb("e8c890"))
    elif item == "chave_roda":
        t.ret(x_mao, y_mao - 3, x_mao, y_mao + 2, rgb("8a8a92"))
        t.lh(x_mao - 1, x_mao + 1, y_mao + 2, rgb("8a8a92"))
    elif item == "caderno":
        t.ret(x_mao - 1, y_mao - 3, x_mao + 1, y_mao + 1, rgb("2a5a9a"))
        t.lh(x_mao - 1, x_mao + 1, y_mao - 1, rgb("f4f0e4"))


m73._desenhar_extras = _extras_1982


class Pessoa82(m79.Pessoa79):
    def __init__(self, item82=None, cor_avental=None, crianca=False, **kw):
        super().__init__(**kw)
        self.item82 = item82
        self.crianca = crianca
        if cor_avental:
            self.cor_avental = rgb(cor_avental)


LINHAS_TIRADAS = (15, 18, 21, 25, 28)   # linhas do tronco e das pernas que somem na criança


def encolher(quadro: Image.Image) -> Image.Image:
    """Tira linhas do quadro 16x32 e encosta embaixo (a criança fica com 27 px)."""
    linhas = [y for y in range(32) if y not in LINHAS_TIRADAS]
    novo = Image.new("RGBA", (16, 32))
    topo = 32 - len(linhas)
    for i, y in enumerate(linhas):
        novo.paste(quadro.crop((0, y, 16, y + 1)), (0, topo + i))
    return novo


def folha(p):
    im = m73.folha(p)
    if not getattr(p, "crianca", False):
        return im
    out = Image.new("RGBA", im.size)
    for lin in range(3):
        for col in range(3):
            q = im.crop((col * 16, lin * 32, col * 16 + 16, lin * 32 + 32))
            out.paste(encolher(q), (col * 16, lin * 32))
    return out


UNIFORME = dict(roupa="f4f2ec", calca="2a4a8a", sapato="1e1c22", mangas_curtas=True)

# Entorno da Unifor, 1982: véspera da abertura da Escola Yolanda Queiroz (Narrativa N4).
PERSONAGENS = {
    # Professor Edmar: camisa social de manga curta, calça de tergal, óculos, caderno de chamada
    "professor_escola": Pessoa82(pele="a8703f", cabelo="2a1e18", roupa="e8dcc0", calca="5a4a3a",
                                 sapato="3a2418", bigode="2a1e18", mangas_curtas=True,
                                 extras={"oculos"}, item82="caderno"),
    # coordenadora da Fundação: blazer vinho, saia, cabelo armado anos 80, prancheta
    "coordenadora": Pessoa82(pele="d9a47c", cabelo="5a3020", roupa="8a2a3a", calca="3a3040",
                             sapato="2a2224", saia=True, cabelo_estilo="longo",
                             extras={"volumoso", "lapela"}, extra_item="prancheta"),
    # Seu Valdir, motorista de caminhão: boné, camisa de botão aberta, bigode, chave de roda
    "motorista": Pessoa82(pele="b07850", cabelo="3a2a20", roupa="c86a3a", calca="3a4a6a",
                          sapato="3a2a20", chapeu="bone", bigode="3a2a20", camisa_aberta=True,
                          largo=True, item82="chave_roda"),
    # Dona Fátima, tapioqueira: lenço na cabeça, avental branco, prato de tapioca
    "vendedora": Pessoa82(pele="8a5a3a", cabelo="1e1612", roupa="e8a040", calca="a86a3a",
                          sapato="5a3a26", saia=True, cabelo_estilo="coque", lenco="f4f0e8",
                          extras={"avental"}, item82="tapioca"),
    # Seu Bené, pedreiro: boné, regata, calça suja de cimento, colher de pedreiro
    "pedreiro": Pessoa82(pele="7a4a30", cabelo="1e1612", roupa="d8d4c8", calca="8a8478",
                         sapato="5a5048", chapeu="bone", mangas_curtas=True, arregacada=True,
                         remendos="b8b4a8", item82="colher"),
    # Clarinha, a menina da bicicleta: maria-chiquinha, blusa amarela, short
    "menina": Pessoa82(pele="c58c63", cabelo="3a2418", roupa="f0c838", calca="d85a6a",
                       sapato="f4f0e8", cabelo_estilo="longo", mangas_curtas=True,
                       extras={"faixa"}, crianca=True),
    # Dona Zuleide, costureira: óculos, fita no pescoço, vestido estampado, tesoura
    "costureira": Pessoa82(pele="e0b090", cabelo="a8a4a0", roupa="5a8ab0", calca="4a7aa0",
                           sapato="3a2a20", saia=True, cabelo_estilo="coque",
                           estampa="f4e8d0", extras={"oculos"}, item82="tesoura"),
    # Seu Damião, marceneiro: avental de couro, mangas arregaçadas, lápis na orelha, martelo
    "marceneiro": Pessoa82(pele="b07850", cabelo="6a6460", roupa="8a9a7a", calca="4a4038",
                           sapato="3a2a20", barba="6a6460", arregacada=True,
                           extras={"avental", "lapis"}, cor_avental="8a5a32", item82="martelo"),
    # Seu Nonato, dono da venda: barriga, avental, bigode, lápis na orelha
    "dono_venda": Pessoa82(pele="d9a47c", cabelo="2a1e18", roupa="f2f0ea", calca="4a4a50",
                           sapato="2a2224", bigode="2a1e18", largo=True, mangas_curtas=True,
                           extras={"avental", "lapis"}, cor_avental="d8c8a0"),
    # Seu Expedito, vigia da obra: farda cinza, quepe, lanterna
    "vigia": Pessoa82(pele="7a4a30", cabelo="2a1e18", roupa="5a6470", calca="3a4450",
                      sapato="1e1c22", bigode="2a1e18", extras={"quepe"}, item82="lanterna"),
    # crianças da abertura, de uniforme (camisa branca, short/saia azul)
    "crianca_1": Pessoa82(pele="8a5a3a", cabelo="1e1612", crianca=True, **UNIFORME),
    "crianca_2": Pessoa82(pele="c58c63", cabelo="5a3020", cabelo_estilo="longo", saia=True,
                          crianca=True, **UNIFORME),
    "crianca_3": Pessoa82(pele="a8703f", cabelo="2a1e18", cabelo_estilo="longo", saia=True,
                          extras={"faixa"}, crianca=True, **UNIFORME),
}


def main():
    os.makedirs(PASTA, exist_ok=True)
    for id_, p in PERSONAGENS.items():
        folha(p).save(os.path.join(PASTA, f"morador_{id_}.png"))
        with open(os.path.join(PASTA, f"morador_{id_}.tres"), "w", encoding="utf-8") as f:
            f.write(m73.tres(id_).replace("fase1973", "fase1982"))
    print("Personagens da fase 1982 gerados.")


if __name__ == "__main__":
    main()
