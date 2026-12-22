"""Escreve versao.json ao lado do index.pck; o jogo lê esse arquivo ao abrir."""
import hashlib, json, re, sys
pasta = sys.argv[1]
cfg = open("project.godot", encoding="utf-8").read()
num = lambda k: int(re.search(r"^config/%s=(\d+)" % k, cfg, re.M).group(1))
dados = open(pasta + "/index.pck", "rb").read()
json.dump({"build": num("build"), "apk_min": num("apk_min"),
           "name": re.search(r'^config/version="([^"]+)"', cfg, re.M).group(1),
           "size": len(dados), "sha256": hashlib.sha256(dados).hexdigest()},
          open(pasta + "/versao.json", "w"))
