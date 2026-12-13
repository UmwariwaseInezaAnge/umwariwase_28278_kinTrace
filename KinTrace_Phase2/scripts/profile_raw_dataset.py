"""
KinTrace - Phase II data-quality profile (READ-ONLY).

Opens data/raw/deceased_persons_mexico.xlsx and prints the counts used in
docs/design/data_quality_report.md. It never writes to or changes the workbook.

Run from the project root:
    python scripts/profile_raw_dataset.py
"""
import re
import sys
from collections import Counter

import pandas as pd
from openpyxl import load_workbook

RAW = "data/raw/deceased_persons_mexico.xlsx"
SHEET = "BASE COMPLETA"
HEADER_ROW = 1  # row 1 of the sheet is a title; headers are on row 2 (0-based 1)

MARKERS = ("S/D", "ANONIMIZADO", "N/A", "PFSI")


def load():
    return pd.read_excel(RAW, sheet_name=SHEET, header=HEADER_ROW, dtype=object)


def norm_muni(x):
    x = str(x).strip().upper()
    x = x.replace("CUAHUTEMOC", "CUAUHTEMOC")
    return re.sub(r"^ALCALDIA ", "", x)


def profile():
    df = load()
    p = {"rows": len(df), "cols": df.shape[1]}

    # --- per-column marker counts
    per_col = []
    for c in df.columns:
        s = df[c]
        st = s.astype(str).str.strip().str.upper()
        blank = int(s.isna().sum())
        sd = int((st == "S/D").sum())
        an = int((st == "ANONIMIZADO").sum())
        na = int((st == "N/A").sum())
        pf = int((st == "PFSI").sum())
        ind = int(st.isin(["INDETERMINABLE", "NO DETERMINABLE"]).sum())
        real = len(df) - blank - sd - an - na - pf
        per_col.append(dict(col=c, blank=blank, sd=sd, anon=an, na=na, pfsi=pf,
                            indet=ind, real=real,
                            distinct=int(s[~st.isin(MARKERS) & s.notna()].nunique())))
    p["per_col"] = per_col

    # --- duplicates
    dup_extra = int(df.duplicated().sum())
    dup_rows = df[df.duplicated(keep=False)]
    p["dup_extra"] = dup_extra
    p["dup_rows"] = len(dup_rows)
    p["dup_groups"] = int(dup_rows.groupby(list(df.columns), dropna=False).ngroups)
    p["dup_by_state"] = dup_rows["ENTIDAD DE HALLAZGO"].value_counts().to_dict()

    # --- numbers stored as text (real Excel cell types)
    wb = load_workbook(RAW, read_only=False)
    ws = wb[SHEET]
    hdr = [c.value for c in ws[2]]
    idx = {h: i for i, h in enumerate(hdr)}
    types = {}
    for h in ["EDAD", "ESTATURA", "AÑO DE INGRESO", "AÑO DE NACIMIENTO", "FECHA DE CAPTURA"]:
        cnt = Counter()
        for r in ws.iter_rows(min_row=3, values_only=True):
            v = r[idx[h]]
            if v is None:
                cnt["blank"] += 1
            elif isinstance(v, (int, float)):
                cnt["number"] += 1
            elif hasattr(v, "year"):
                cnt["real date"] += 1
            else:
                s = str(v).strip()
                if re.fullmatch(r"\d+(\.\d+)?", s):
                    cnt["number stored as text"] += 1
                elif h == "FECHA DE CAPTURA" and re.fullmatch(r"\d\d/\d\d/\d{4}", s):
                    cnt["date stored as text (DD/MM/YYYY)"] += 1
                elif h == "EDAD" and re.fullmatch(r"\d+-\d+", s):
                    cnt["age range stored as text"] += 1
                else:
                    cnt["text (S/D or other)"] += 1
        types[h] = dict(cnt)
    p["cell_types"] = types

    # --- years / ages / heights / dates
    yi = pd.to_numeric(df["AÑO DE INGRESO"], errors="coerce")
    yn = pd.to_numeric(df["AÑO DE NACIMIENTO"], errors="coerce")
    p["impossible_years"] = df.loc[yi > 2026, "AÑO DE INGRESO"].tolist()
    p["born_after_admission"] = int((yn > yi).sum())
    p["ingreso_min"], p["ingreso_max_valid"] = int(yi.min()), int(yi[yi <= 2026].max())
    est = df["ESTATURA"].astype(str)
    p["height_values"] = int(est.str.fullmatch(r"\d+(\.\d+)?").sum())
    p["height_cm"] = int(est.str.fullmatch(r"\d{3}").sum())
    age = df["EDAD"].astype(str)
    p["age_range"] = int(age.str.contains("-").sum())
    p["age_exact"] = int(age.str.fullmatch(r"\d+").sum())
    p["age_sd"] = int((age == "S/D").sum())
    p["capture_dates"] = df["FECHA DE CAPTURA"].value_counts().to_dict()

    # --- spelling / vocabulary
    muni = df["MUNICIPIO O ZONA FORENSE DE HALLAZGO"].astype(str)
    groups = {}
    for raw in muni.unique():
        groups.setdefault(norm_muni(raw), set()).add(raw)
    p["muni_variants"] = {k: sorted(v) for k, v in groups.items() if len(v) > 1}
    p["muni_variant_rows"] = int(sum(muni.isin(v).sum() for v in p["muni_variants"].values()))
    p["muni_leading_space"] = int((muni != muni.str.strip()).sum())
    sets = {
        "PIEL: BLANCO / BLANCA": ("PIEL", ["BLANCO", "BLANCA"]),
        "PIEL: MORENO CLARO / MORENO CLARA / MORENA CLARA": ("PIEL", ["MORENO CLARO", "MORENO CLARA", "MORENA CLARA"]),
        "PIEL: TRIGUEÑO / TRIGUENO": ("PIEL", ["TRIGUEÑO", "TRIGUENO"]),
        "PIEL: INDETERMINABLE / NO DETERMINABLE": ("PIEL", ["INDETERMINABLE", "NO DETERMINABLE"]),
        "OJOS: CAFE OSCURO / CAFE OBSCURO": ("OJOS", ["CAFE OSCURO", "CAFE OBSCURO"]),
        "OJOS: VERDE / VERDES": ("OJOS", ["VERDE", "VERDES"]),
        "OJOS: INDETERMINABLE / NO DETERMINABLE": ("OJOS", ["INDETERMINABLE", "NO DETERMINABLE"]),
        "COMPLEXION: INDETERMINABLE / NO DETERMINABLE": ("COMPLEXION", ["INDETERMINABLE", "NO DETERMINABLE"]),
        "COMPLEXION: ECTOMORFO / ECTOMORFO (DELGADO) / DELGADA": ("COMPLEXION", ["ECTOMORFO", "ECTOMORFO (DELGADO)", "DELGADA"]),
        "COMPLEXION: MESOMORFO / MESOMORFO (MEDIANO Y ROBUSTO) / MEDIANA": ("COMPLEXION", ["MESOMORFO", "MESOMORFO (MEDIANO Y ROBUSTO)", "MEDIANA"]),
        "COMPLEXION: ENDOMORFO / ENDOMORFO (OBESO) / OBESA": ("COMPLEXION", ["ENDOMORFO", "ENDOMORFO (OBESO)", "OBESA"]),
    }
    p["spelling"] = {k: {v: int((df[c] == v).sum()) for v in vals} for k, (c, vals) in sets.items()}

    # --- misplaced text (content that belongs to another column)
    m1 = df["VELLO FACIAL"].astype(str).str.contains("PANTALON|PLAYERA|SABANA|CASTAÑO")
    m2 = df["PIEL"] == "CORTO"
    m3 = df["OJOS"].astype(str).str.contains("RAPADO|CASTAÑO")
    p["misplaced"] = dict(vello_facial=int(m1.sum()), piel=int(m2.sum()), ojos=int(m3.sum()),
                          rows=int((m1 | m2 | m3).sum()))

    # --- misc
    p["gender"] = df["GENERO"].value_counts().to_dict()
    p["foreign_born"] = int((df["ENTIDAD DE NACIMIENTO"] == "NACIDO EN EL EXTRANJERO").sum())
    p["states_found"] = df["ENTIDAD DE HALLAZGO"].value_counts().to_dict()

    # --- items (marks + belongings) for the planned tables
    anon = lambda c: (df[c].astype(str).str.upper() == "ANONIMIZADO")
    marks = {c: int(anon(c).sum()) for c in ["SEÑAS PARTICULARES", "CICATRICES", "TATUAJES"]}
    belong = {c: int(anon(c).sum()) for c in ["PRENDAS Y/U OBJETOS", "OBJETOS"]}
    p["marks"], p["belongings"] = marks, belong
    any_item = anon("SEÑAS PARTICULARES") | anon("CICATRICES") | anon("TATUAJES") | anon("PRENDAS Y/U OBJETOS") | anon("OBJETOS")
    p["cases_with_no_item"] = int((~any_item).sum())

    # --- reference-table sizes
    def clean(s):
        return s[(s.notna()) & (s.astype(str).str.upper() != "S/D")]
    states = set(df["ENTIDAD DE HALLAZGO"]) | set(clean(df["ENTIDAD DE NACIMIENTO"])) | set(clean(df["ENTIDAD DE DOMICILIO ELECTORAL"]))
    p["n_states"] = len(states)
    loc = df[["ENTIDAD DE HALLAZGO", "MUNICIPIO O ZONA FORENSE DE HALLAZGO"]].copy()
    loc["m"] = loc.iloc[:, 1].astype(str).str.strip().replace({"S/D": None})
    p["n_locations_raw_spelling"] = int(loc.drop_duplicates(["ENTIDAD DE HALLAZGO", "m"]).shape[0])
    return p


if __name__ == "__main__":
    pr = profile()
    for k, v in pr.items():
        if k == "per_col":
            print("== per column ==")
            for r in v:
                print(r)
        else:
            print(f"{k}: {v}")
    sys.exit(0)
