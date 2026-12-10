# SPEC.md – Final Projesi Spesifikasyonu
**BLP211 Mobil Programlama · Final Projesi**

| | |
|---|---|
| Ad Soyad | Nilsen Toprak |
| Öğrenci No | 25380101014 |
| Uygulamanın adı | ATC Telsiz Pratiği |
| Sürüm | 1.0 |
| Tarih | 10.12.2026 |

## 1. Uygulamanın özeti
ATC Telsiz Pratiği, havacılık İngilizcesindeki telsiz konuşmasını çalışmak isteyen pilot adayları ve hobi pilotları için bir alıştırma uygulamasıdır. Kule bir talimatı sesli okur, kullanıcı doğru yanıtı kendi çağrı adıyla İngilizce olarak mikrofona söyler. Uygulama söyleneni beklenen yanıtla karşılaştırıp yüzde puan verir. Böylece kullanıcı telsiz kalıplarını ezberler ve hangi kelimeleri atladığını görür.

## 2. Kapsam

### 2.1 Zorunlu özellikler
1. Kullanıcı üç senaryodan (kalkış ve tırmanış, yaklaşma ve iniş, acil durum) birini seçer; her senaryonun en iyi puanı ana sayfada görünür, hiç denenmemiş senaryoda "-" görünür.
2. Kule talimatı uygulama tarafından sesli okunur.
3. Kullanıcı yanıtını mikrofona söyler ve söyledikleri yazıya çevrilir.
4. Söylenen yanıt beklenen yanıtla karşılaştırılır; yüzde puan ve doğru/eksik kelimeler gösterilir.
5. Puanlar ve deneme geçmişi cihazda saklanır, uygulama kapanıp açılsa da kaybolmaz.

### 2.2 Vakit kalırsa
- Yakın telaffuzu kabul eden esnek kelime eşleştirme.
- Kelime sırasını da puana katmak.
- Daha fazla senaryo eklemek.

### 2.3 Kapsam dışı
- Kullanıcı girişi ve hesap yok.
- Türkçe telsiz konuşması yok; telsiz kısmı yalnızca İngilizcedir.
- İnternetsiz (çevrimdışı) konuşma tanıma yok.
- Sunucu, online sıralama ya da başka kullanıcılarla karşılaştırma yok.

## 3. Ekranlar ve akış

| Ekran | Üzerinde ne var? | Buradan nereye gidilir? |
|---|---|---|
| Ana sayfa | Çağrı adı, üç senaryo kartı (4, 4 ve 3 evre), her kartta en iyi puan (denenmemişse "-"); geçmiş düğmesi | Uçuş ekranı, Geçmiş |
| Uçuş ekranı | Evre numarası, kule talimatı, "Uçuşa başla" ve mikrofon düğmesi, söylenen metin | Sonuç ekranı |
| Sonuç ekranı | Her yanıttan sonra yüzde puan, doğru (yeşil) ve yanlış ya da eksik (kırmızı) kelimeler; senaryo bitince tüm uçuşun özeti | Ana sayfa |
| Geçmiş | Önceki denemelerin senaryosu, puanı ve tarihi | Ana sayfaya geri |

Akış: Ana sayfa → Uçuş → Sonuç → Ana sayfa; Ana sayfa → Geçmiş → Ana sayfa.

## 4. Kullanıcı senaryoları
1. Kullanıcı uygulamayı ilk kez açar; üç senaryo kartı görünür ve en iyi puanlar boştur.
2. Kullanıcı "Kalkış ve tırmanış" kartına dokunup "Uçuşa başla"ya basar; kule talimatı sesli okunur.
3. Kullanıcı ilk kullanımda mikrofon izni verir; izin verince yanıtını söyleyebilir.
4. Kullanıcı mikrofona basıp doğru yanıtı söyler ve tekrar basar; yüzde puanı görür, doğru kelimeler yeşil, yanlış ya da eksik kelimeler kırmızı görünür.
5. Kullanıcı hiçbir şey söylemeden mikrofonu kapatır; "Seni duyamadım, tekrar dene." uyarısı çıkar ve tekrar deneyebilir.
6. Kullanıcı senaryonun tüm evrelerini bitirir; uçuşun özeti görünür, puan ana sayfadaki en iyi puana yansır ve deneme geçmişe eklenir.
7. Kullanıcı geçmiş düğmesine dokunur; önceki denemelerini puanlarıyla görür.
8. Kullanıcı uygulamayı kapatıp yeniden açar; en iyi puanlar ve geçmiş aynen durur.

## 5. Veri

| Bilgi | Alanları |
|---|---|
| Senaryo | ad, açıklama, evreler (kule talimatı, beklenen yanıt) |
| Deneme (geçmiş) | senaryo, yüzde puan, tarih |
| En iyi puan | senaryo, en yüksek yüzde |

Veri nerede durur? Cihazda kalıcı; çünkü kullanıcı ilerlemesini günlerce takip edebilmeli ve uygulama kapanınca puanlar silinmemeli. Senaryo metinleri uygulamanın içinde hazır gelir, kullanıcı değiştirmez.

## 6. Kısıtlar ve kurallar
- Flutter ile yazılacak; Android emülatörde çalışacak.
- Kullanılacak ek paketler:
  - speech_to_text: kullanıcının sesini yazıya çevirmek için,
  - flutter_tts: kule talimatını seslendirmek için,
  - shared_preferences: puan ve geçmişi kalıcı saklamak için.
- Bu belgede yazmayan özellik eklenmeyecek.
- Değişken ve sınıf adlarının dili: İngilizce.
- Konuşma tanıma internet bağlantısı gerektirir.

## 7. Kabul ölçütleri

| No | Özellik | Adım | Beklenen sonuç |
|---|---|---|---|
| K1 | Senaryo seçme | Uygulamayı aç | Üç senaryo kartı, her birinde en iyi puan (denenmemiş senaryoda "-") ve geçmiş düğmesi görünür |
| K2 | Sesli okuma | "Kalkış ve tırmanış" → "Uçuşa başla" | Kule talimatı sesli okunur |
| K3 | Mikrofonla yanıt | Mikrofona bas, doğru yanıtı İngilizce söyle, tekrar bas | Söylenen metin yazıya dökülür ve yüzde puan gösterilir |
| K4 | Puanlama | Beklenen yanıtın tamamını söyle | Yüksek yüzde puan çıkar, doğru kelimeler yeşil, yanlışlar kırmızı görünür |
| K5 | Rakam eşleşmesi | "four thousand" yerine "4000" söyle (ya da tersi) | İkisi de doğru sayılır |
| K6 | Sessizlik | Mikrofona bas, hiçbir şey söylemeden tekrar bas | "Seni duyamadım, tekrar dene." uyarısı çıkar; sonuç ekranı açılmaz |
| K7 | Geçmiş ve kalıcılık | Bir senaryoyu bitir, uygulamayı tamamen kapat ve yeniden aç | En iyi puan ve geçmişteki deneme (tarihiyle) aynen durur |

## 8. Açık sorular ve varsayımlar
- Puanlama kelime sırasına bakmaz; doğru kelimeler hangi sırayla söylenirse söylensin aynı puan verilir.
- Konuşma tanıma Google servislerine bağlı olduğu için internet yoksa çalışmaz.
- Emülatörün mikrofonu zayıf olduğu için tanıma bazı kelimeleri yanlış yazabilir (örneğin "alpha" yerine başka bir kelime) ve puan düşer; puanlama mantığı ayrıca Chrome üzerinde de denendi.
- Arayüz metinleri Türkçe, telsiz konuşması İngilizcedir.

## 9. Değişiklik günlüğü

| Sürüm | Tarih | Ne değişti? | Neden? |
|---|---|---|---|
| 1.0 | 10.12.2026 | İlk sürüm | - |