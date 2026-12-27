"""Liga nomes de arquivos de jogos aos nomes do acervo de capas (libretro-thumbnails)."""
import re, unicodedata, difflib
def limpo(n):
    n = re.sub(r'\.(pce|png)$', '', n, flags=re.I)
    n = unicodedata.normalize('NFKD', n).encode('ascii', 'ignore').decode().lower()
    n = re.sub(r'\bv\d+\.\d+\b', ' ', re.sub(r'[\(\[].*$', ' ', n))                 # do primeiro parentese em diante so ha marcas da versao
    n = re.sub(r'^(.*?), (the|a)\b', r'\2 \1', n).replace('&', ' and ').replace("'", '')
    return [p for p in re.sub(r'[^a-z0-9]+', ' ', n).split() if p not in ('the', 'a', 'and', 'no', 'of')]
def regiao(n):
    if re.search(r'\((J|Japan)\b', n): return 'J'
    if re.search(r'\((U|USA)\b', n): return 'U'
    return ''
ROM = {'i': '1', 'ii': '2', 'iii': '3', 'iv': '4', 'v': '5'}
num = lambda p: sorted(ROM.get(x, x) for x in p if ROM.get(x, x).isdigit())
junto = lambda p: ''.join(ROM.get(x, x) for x in p)
# jogos que o acervo guarda com outro nome (comeco do nome limpo -> capa)
OUTRO = {
    'Ankoku Densetsu - The Legendary Axe II': 'Ankoku Densetsu (Japan)', 'Armed Formation F': 'Armed F (Japan)', 'Av Poker': 'AV Poker - World Gambler (Japan) (Unl)',
    "Bomberman '93 Special": "Bomberman '93 - Special Version (Japan)", 'Cyber Dodgeball': 'Cyber Dodge (Japan)', 'Daichikun Crisis': 'Daichi-kun Crisis - Do Natural (Japan)',
    'Devil Crash': 'Devil Crash - Naxat Pinball (Japan)', 'Fire Pro Wrestling - 2nd Bout': 'Fire Pro Wrestling 2 - 2nd Bout (Japan)',
    'Gunhed Taikai': 'Gunhed - Special Version (Japan)', 'Gunhed - Hudson Gunhed Taikai': 'Gunhed - Special Version (Japan)', "Jack Nicklaus' Greatest": 'Jack Nicklaus - Championship Golf (Japan)',
    'Makyou Densetsu': 'Makyou Densetsu (Japan)', 'Monster Pro Wrestling': 'Monster Pro Wres (Japan)', 'NHK Okaasan to Issho Niko Niko Pun': 'Niko Niko Pun (Japan)',
    'Nazo no Masquerade': 'Nazo no Mascarade (Japan)', 'Necromancer': 'Jaseiken Necromancer (Japan)', 'Order of the Griffon': 'Dungeons _ Dragons - Order of the Griffon (USA)',
    'Out Live': 'Out Live (Japan)', 'Override - Mission Code': 'Override (Japan)', 'PC Genjin 3 Special': 'PC Genjin 3 - Pithecanthropus Computerurus (Japan) (Sample)', 'PC Pachi-Slot 777': 'PC Pachi-Slot - Idol Gambler (Japan) (Unl)',
    'Panza Kick Boxing': 'Andre Panza Kick Boxing (USA)', 'Power League All Stars': 'All Star Power League (Japan)', 'R-Type Part-1': 'R-Type I (Japan)', 'R-Type Part-2': 'R-Type II (Japan)',
    'Shiryou Sensen': 'Shiryou Sensen - War of the Dead (Japan)', 'Soldier Blade Special': 'Soldier Blade - Special Version (Japan)', 'Takahashi Meijin no Shin Bouken-jima': 'Takahashi Meijin no Shin Bouken-jima (Japan)',
    'Ten no Koe Memory Bank': 'Ten no Koe Bank (Japan)', 'Toshi Tensou Keikaku': 'Eternal City - Toshi Tensou Keikaku (Japan)', 'Tower of Druaga': 'Tower of Druaga, The (Japan)',
    'Usagi no Kuni no Kangaroo Race': 'Wallaby!! - Usagi no Kuni no Kangaroo Race (Japan)', 'Victory Life': 'You-You Jinsei (Japan)', 'Xevious - Fardraut': 'Xevious - Fardraut Saga (Japan)',
    'Genpei Toumaden Ni no Maki': 'Genpei Toumaden - Kan no Ni (Japan)', 'Special Criminal Investigation': 'S.C.I. - Special Criminal Investigation (Japan)', 'Tora eno Michi': 'Tora e no Michi (Japan)',
}
OUTRO = sorted(((limpo(k), v) for k, v in OUTRO.items()), key=lambda x: -len(x[0]))
class Acervo:
    def __init__(s, capas):
        s.c = [(n, limpo(n), regiao(n)) for n in capas]; s.i = {}
        for n, p, r in s.c: s.i.setdefault(junto(p), []).append((n, r))
    def melhor(s, l, r):                                    # mesma regiao; depois a mais simples
        return min(l, key=lambda x: (x[1] != r, x[0].count('('), len(x[0])))[0]
    def acha(s, jogo):
        """(capa, certeza): certeza 'nome' = nome igual; 'parecido' = quase igual, mostrar para conferir; None = nao achou"""
        if re.search(r'\(PD\)|Sounds?\b|\bDemo\b', jogo): return None, None
        p, r = limpo(jogo), regiao(jogo); k = junto(p)
        if not k: return None, None
        if k in s.i: return s.melhor(s.i[k], r), 'nome'
        for q, n in OUTRO:                                     # o nome tem de comecar igual e a capa tem de existir
            if p[:len(q)] == q:
                for c, _, _ in s.c:
                    if c[:-4] == n: return c, 'nome'
        m = []
        for q, l in s.i.items():
            x = difflib.SequenceMatcher(None, k, q, autojunk=False)
            if x.real_quick_ratio() < .88 or x.quick_ratio() < .88: continue
            v = x.ratio()
            if v >= .88 and num(p) == num(limpo(l[0][0])): m.append((v, q))
        if m: return s.melhor(s.i[max(m)[1]], r), 'parecido'
        return None, None
