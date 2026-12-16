"""Copie les documents du projet en .txt dans docs_studio/ : Rojo les synchronise dans
ServerStorage.Docs (StringValue) pour que l'Assistant Roblox puisse les lire dans Studio.
Usage : python tools/sync_docs.py"""
import pathlib
import shutil

racine = pathlib.Path(__file__).resolve().parent.parent
sortie = racine / "docs_studio"
sortie.mkdir(exist_ok=True)
for ancien in sortie.glob("*.txt"):
    ancien.unlink()
sources = list((racine / "docs").glob("*.md")) + [racine / "simulations" / "params.json"]
plan = pathlib.Path.home() / "Downloads" / "02_plan_opus_etapes.md"
if plan.exists():
    sources.append(plan)
for source in sources:
    shutil.copyfile(source, sortie / (source.stem + ".txt"))
print(f"{len(sources)} documents copiés dans {sortie}")
