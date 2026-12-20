# Gece Ziyaretçisi

Saat 19.42. Okul gezisi çoktan bitti. Deniz, müze holünde Dr. Suna’nın önlüğünden düşen kartı buluyor. Köşesinde tanıdık bir yıldız çıkartması var. Kartın arkasını çevirir misin?

![Deniz, müze holünde yerdeki kartı buluyor](docs/hol.png)

## Godot 0.1.0 · İlk gece

Türkçe, tek oyunculu, üçüncü şahıs kameralı bir gizlilik ve rol yapma oyunu. Holdeki kartı bul, nöbetçiyi atlat, gözlem odasında Deney 07’yi izle. Ayrılmadan önce eşyaları eski yerlerine koy. Dr. Suna seni yakalarsa ne söyleyeceğin sana kalmış.

Bu sürüm üç oynanabilir mekân ve bir gece içerir. LAB 02 ve LAB 03 kapılarında ipuçları var. İçlerine henüz girilemiyor. Oyun ilerlemeyi diske kaydetmez.

### Nasıl oynanır?

| Eylem | Kontrol |
| --- | --- |
| Yürü | WASD, yön tuşları veya zemine tıkla |
| Hedefe yürü | Mesafe işaretine tıkla |
| Kamerayı döndür | Fareyle sürükle veya Q ve R |
| Kamerayı hizala | F |
| Yaklaş ve uzaklaş | Fare tekerleği |
| Eğil ve doğrul | C veya boşluk |
| Etkileşim | E veya sağ alttaki düğme |
| Karar ver | 1, 2 veya seçeneğe tıkla |
| Notlar | N |
| Ses | M |
| Oyunu duraklat | Esc |

Notları okurken ve karar verirken süre durur. Nöbetçiye yakalanırsan yalnızca koridoru tekrar denersin. Ses başlangıçta kapalıdır.

### Godot ile çalıştırma

Godot **4.7.2 Standard** ile proje yöneticisinden `project.godot` dosyasını içe aktar. İlk açılışta 3B modellerin işlenmesini bekle. F5 ile başlat. Proje GDScript ve Compatibility görüntüleyicisini kullanır.

Komut satırından proje klasöründe şu adımlar çalışır.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script res://tests/night_test.gd
godot
```

### Dağıtım

Aynı Godot sürümünün dışa aktarma şablonlarını kur. `build/web` klasörünü oluştur. Proje dizininde aşağıdaki komutlarla Windows x64 için gömülü oyun verisi içeren bir EXE ve WebGL 2 için web paketi üretilebilir.

```sh
godot --headless --export-release Windows build/Gece-Ziyaretcisi.exe
godot --headless --export-release Web build/web/index.html
python -m http.server 3000 --directory build/web
```

Web sürümü yerel sunucu üzerinden [localhost](http://localhost:3000) adresinde açılır. Derlenmiş çıktılar ve Godot’un önbelleği sürüm kontrolü dışında tutulur.

### Proje yapısı

- `scenes/night.tscn` ana sahnedir.
- `scripts/night.gd` gece akışını, kararları, devriyeyi ve zamanı yönetir.
- `scripts/museum.gd` odaları yükler ve hareketli nesneleri denetler.
- `scripts/walker.gd` hareketi ve kamerayı yönetir. `actor.gd` karakterleri canlandırır.
- `scripts/hud.gd` Türkçe arayüzü, `scripts/sound.gd` adım ve ortam seslerini üretir.
- `assets/models` GLB modellerini, dokuları ve oda ışıklarını içerir.
- `tests/night_test.gd` iki farklı sonu, yakalanma koşullarını ve izleri temizleme kuralını sınar.

### Lisans bildirimleri

Godot için [NOTICE.txt](NOTICE.txt) ve [THIRD_PARTY.txt](THIRD_PARTY.txt) dosyalarına bakabilirsin. [Jersey 10](assets/fonts/Jersey-LICENSE.txt) ve [Nunito](assets/fonts/Nunito-LICENSE.txt) yazı tipleri SIL Open Font License 1.1 ile dağıtılıyor.
