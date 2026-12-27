# Real Cooking Simulator

Simulator memasak 3D untuk browser, dibuat dengan Godot 4.8 (GDScript, renderer Compatibility).

## Menjalankan
Buka folder ini di Godot 4.8 lalu tekan F5.

## Tes
    godot --headless --path . res://tests/test_recipes.tscn --fixed-fps 60
    BOT=nasgor_spesial godot --headless --path . --fixed-fps 30

## Build web
    node tools/pack.mjs <web_nothreads_release.zip> dist

`dist/` berisi berkas yang diunggah ke Cloudflare Workers (static assets).

## Aset
Model & tekstur: Poly Haven dan ambientCG (CC0). Tangan: WebXR Input Profiles (MIT). Ikon: Lucide (ISC). Suara disintesis di dalam game.
