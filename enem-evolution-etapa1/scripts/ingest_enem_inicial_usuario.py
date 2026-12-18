
"""Pipeline de ingestao de provas do ENEM (Inep) -> PostgreSQL/CSV.
Uso: pip install requests beautifulsoup4 pdfplumber pymupdf psycopg2-binary
     python ingest_enem.py --anos 2023 2024 2025
Saidas: data/pdfs/, data/questoes.csv, data/gabaritos.csv, data/revisao.csv
"""
import argparse, csv, os, re, time
from urllib.parse import urljoin
import requests
from bs4 import BeautifulSoup
import pdfplumber
import fitz  # PyMuPDF

BASE = "https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enem/provas-e-gabaritos/"
HDR = {"User-Agent": "Mozilla/5.0 (projeto-educacional-enem)"}
os.makedirs("data/pdfs", exist_ok=True); os.makedirs("data/img", exist_ok=True)

AREAS = [(1, 45, "Linguagens"), (46, 90, "Linguagens"), (91, 135, "Humanas"), (136, 180, "Natureza")]

def descobrir_links(ano):
    """Le a pagina do ano e devolve [(rotulo, tipo, url)] apenas de Aplicacao regular."""
    r = requests.get(f"{BASE}{ano}", headers=HDR, timeout=60); r.raise_for_status()
    soup = BeautifulSoup(r.text, "html.parser")
    out, regular = [], False
    for el in soup.find_all(["h2", "h3", "h4", "p", "li", "a"]):
        t = el.get_text(" ", strip=True)
        if el.name in ("h2", "h3", "h4"):
            regular = "regular" in t.lower() and "reaplica" not in t.lower()
        if el.name == "a" and el.get("href", "").lower().endswith(".pdf") and regular:
            out.append((t, urljoin(BASE, el["href"])))
    return out

def baixar(url, ano):
    nome = f"data/pdfs/{ano}_" + re.sub(r"[^\w.-]", "_", url.split("/")[-1])
    if not os.path.exists(nome):
        with open(nome, "wb") as f: f.write(requests.get(url, headers=HDR, timeout=120).content)
        time.sleep(1)
    return nome

def extrair_gabarito(pdf):
    """Gabarito Inep: linhas 'numero  letra'. Retorna {questao: letra}."""
    g = {}
    with pdfplumber.open(pdf) as p:
        for pg in p.pages:
            for n, l in re.findall(r"\b(\d{1,3})\s+([A-E])\b", pg.extract_text() or ""):
                g[int(n)] = l
    return g

def extrair_questoes(pdf, ano, dia, cor):
    """Divide o caderno em blocos 'QUESTAO NN' e separa enunciado/alternativas A-E."""
    doc = fitz.open(pdf); txt = "\n".join(pg.get_text() for pg in doc)
    blocos = re.split(r"\n\s*QUEST[AÃ]O\s+(\d{2,3})\s*\n", txt)
    qs = []
    for i in range(1, len(blocos), 2):
        num, corpo = int(blocos[i]), blocos[i + 1]
        alts = re.split(r"\n\s*([A-E])\s*\n", corpo)
        enun = alts[0].strip()
        alternativas = {alts[j]: alts[j + 1].strip() for j in range(1, len(alts) - 1, 2)}
        suspeita = len(alternativas) != 5 or len(enun) < 20
        qs.append(dict(ano=ano, dia=dia, cor=cor, numero=num, enunciado=enun,
                       **{f"alt_{k}": alternativas.get(k, "") for k in "ABCDE"},
                       revisar=int(suspeita)))
    return qs

def salvar_imagens(pdf, ano, cor):
    doc = fitz.open(pdf)
    for pn, pg in enumerate(doc):
        for k, im in enumerate(pg.get_images(full=True)):
            pix = fitz.Pixmap(doc, im[0])
            if pix.n > 4: pix = fitz.Pixmap(fitz.csRGB, pix)
            pix.save(f"data/img/{ano}_{cor}_p{pn+1}_{k}.png")

def area_da_questao(numero, dia):
    # dia 1: 1-45 Linguagens, 46-90 Humanas | dia 2: 91-135 Natureza, 136-180 Matematica
    if dia == 1: return "Linguagens" if numero <= 45 else "Humanas"
    return "Natureza" if numero <= 135 else "Matematica"

def main(anos):
    todas, gabs = [], []
    for ano in anos:
        for rotulo, url in descobrir_links(ano):
            m = re.search(r"([12])[ºo°]?\s*dia.*?caderno\s*(\d+).*?(azul|amarelo|branco|rosa|cinza|verde)", rotulo, re.I)
            arq = baixar(url, ano)
            if "gabarito" in rotulo.lower():
                for n, l in extrair_gabarito(arq).items():
                    gabs.append(dict(ano=ano, arquivo=arq, numero=n, resposta=l))
            elif m and "ledor" not in rotulo.lower() and "especializado" not in rotulo.lower():
                dia, cor = int(m.group(1)), m.group(3).lower()
                for q in extrair_questoes(arq, ano, dia, cor):
                    q["area"] = area_da_questao(q["numero"], dia); q["fonte"] = url
                    todas.append(q)
                salvar_imagens(arq, ano, cor)
    for nome, dados in (("questoes", todas), ("gabaritos", gabs)):
        if dados:
            with open(f"data/{nome}.csv", "w", newline="", encoding="utf-8") as f:
                w = csv.DictWriter(f, fieldnames=dados[0].keys()); w.writeheader(); w.writerows(dados)
    rev = [q for q in todas if q["revisar"]]
    if rev:
        with open("data/revisao.csv", "w", newline="", encoding="utf-8") as f:
            w = csv.DictWriter(f, fieldnames=rev[0].keys()); w.writeheader(); w.writerows(rev)
    print(f"{len(todas)} questoes, {len(gabs)} respostas, {len(rev)} para revisao humana")

if __name__ == "__main__":
    ap = argparse.ArgumentParser(); ap.add_argument("--anos", nargs="+", type=int, required=True)
    main(ap.parse_args().anos)
