"""Summarize measured samples; never invent missing runs or VRAM totals."""
from pathlib import Path
import json
import statistics

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "build" / "weather"
CASES = ("baseline_single", "baseline_split", "rain_single", "rain_split", "sun_single", "sun_split")


def main():
    rows = []
    for case in CASES:
        path = OUTPUT / f"{case}_benchmark.json"
        if not path.exists():
            continue
        data = json.loads(path.read_text(encoding="utf-8"))
        samples = [s for s in data["samples"] if s["case"] == case]
        if len(samples) != 3 or any(s["primitives_mean"] < 10000 for s in samples):
            print(f"Incomplete or invalid rendering samples: {case}")
            continue
        if not case.startswith("baseline") and data.get("revision") != "weather-six-slots-256-revised-budget":
            print(f"Earlier budget, not final: {case}")
            continue
        # Files may include earlier cases from the same run. Filter explicitly.
        seconds = sum(s["seconds"] for s in samples)
        fps = sum(s["frames"] for s in samples) / seconds
        row = dict(case=case, takes=len(samples), fps=fps,
                   p95_ms_mean=statistics.mean(s["p95_ms"] for s in samples),
                   p99_ms_worst=max(s["p99_ms"] for s in samples),
                   draw_calls_mean=statistics.mean(s["draw_calls_mean"] for s in samples),
                   primitives_mean=statistics.mean(s["primitives_mean"] for s in samples),
                   renderer_memory_peak_mib=max(s["video_memory_peak_bytes"] for s in samples) / 1048576)
        rows.append(row)
    lines = ["# Desempenho — Laboratório Sol e Chuva", "",
             "RTX 3050 Laptop 6 GB; Godot 4.6.3 Forward+ / Vulkan; 1920×1080; MSAA 2×; sem VSync.", "",
             "Replay visual determinístico, com os dois carros apoiados e corpos físicos congelados;",
             "18 m/s, mesmas três câmeras e trajeto antes/depois. Não é uma volta de física/IA.",
             "Cada tomada: 15 s de aquecimento + 60 s medidos. Viewport sempre renderizado,",
             "inclusive com janela coberta, para não confundir quadros sem GPU com FPS reais.", "",
             "P95: média dos percentis por tomada; P99: pior percentil entre as tomadas.",
             "Memória: pico reportado pelo renderer, não uso total de VRAM do sistema.", "",
             "| Condição | Tomadas | FPS | P95 ms | P99 ms (pior) | Draw calls | Primitivas M | Memória MiB |",
             "|---|---:|---:|---:|---:|---:|---:|---:|"]
    for r in rows:
        lines.append(f"| {r['case']} | {r['takes']} | {r['fps']:.1f} | {r['p95_ms_mean']:.2f} | "
                     f"{r['p99_ms_worst']:.2f} | {r['draw_calls_mean']:.0f} | "
                     f"{r['primitives_mean']/1e6:.2f} | {r['renderer_memory_peak_mib']:.1f} |")
    lines += ["", "As metas são médias de 60 FPS individual / 45 FPS dividido; não são garantias de mínimos.",
              "Baseline corresponde à entrada .2 anterior, chuvosa. Não existia baseline de Sol.",
              "Os arquivos JSON conservam os resultados brutos por tomada.", ""]
    (OUTPUT / "PERFORMANCE.md").write_text("\n".join(lines), encoding="utf-8")
    (OUTPUT / "summary.json").write_text(json.dumps(rows, indent=2), encoding="utf-8")
    print("\n".join(lines))


if __name__ == "__main__":
    main()
