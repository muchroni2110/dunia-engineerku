# Peta bunyi

Sumber: `Real_Cooking_Simulator_Audio_Library_v1` (24 WAV). Menurut README pustaka itu, isinya prototipe prosedural, bukan rekaman Foley akhir.
`tools/build_audio.py` memisahkan tiap ketukan menjadi 2-6 variasi, menjahit loop dengan crossfade, memberi saringan agar desis tidak menusuk, lalu menyimpannya sebagai OGG (0,8 MB).
Bunyi diputar di posisi 3D sumbernya, lewat bus Water, Preparation, Cooking, Equipment, dan UI. Variasi nada ±3%.

| Kejadian di game | Bunyi |
|---|---|
| Bilah menyentuh talenan | chop_carrot / onion / chili / garlic / meat menurut bahan; mince untuk cincang dan daun |
| Pengupas menggores | peel |
| Geprek, pisau ditaruh/diambil | knife |
| Keran terbuka | faucet (loop) |
| Tangan bergerak di air | rinse (cuci tangan) / splash (cuci bahan), volume mengikuti kecepatan tangan |
| Cairan benar-benar mengalir | pour_pot (> 60 g) / pour_sauce, volume mengikuti debit |
| Api dinyalakan dari 0 | ignite |
| Bahan basah di alat panas | sizzle, dari simulasi suhu dan kelembapan |
| Spatula mengaduk bahan | saute + spatula |
| Air mendidih, uap mulai keluar | boil + steam |
| Wajan/panci ditaruh, piring/mangkuk ditaruh, menyajikan | pan_set, plate_set, plating |
| Beras, biji, tepung dituang | rice |
| Kulkas; laci rak dan oven | fridge; drawer |

Tidak ada di pustaka, jadi masih sintetis: klik tombol, tanda langkah selesai, telur retak, ulekan, benda lunak ditaruh.
