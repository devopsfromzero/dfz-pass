[English](USER-GUIDE.md) | **Türkçe**

# Kullanım kılavuzu

DFZ Pass'i her gün kullanan herkes için. Kurulum ve işletme [README](../README.tr.md) ve
[Yönetim](ADMINISTRATION.tr.md) belgelerinde.

Buradaki menü ve düğme adları Türkçe arayüzdekilerdir. Arayüzünüz İngilizce açılıyorsa üst çubuktaki dil düğmesiyle
Türkçeye geçin.

## Temel fikir

Her şey bir **projeye** aittir. Projede **sunucular**, **URL'ler** ve **credential'lar** (kullanıcı adı ile parola ya da
anahtar notu) bulunur; isterseniz bunları **klasörlere** ayırırsınız. Yalnız eklendiğiniz projeleri görürsünüz, ötekilerden
hiçbir şey görmezsiniz.

## Neler yapabilirsiniz

Proje yöneticisi (manager) her üyeye bir rol verir:

| Rol | Yapabildikleri |
|---|---|
| Viewer | Projenin kayıtlarını görür |
| Editor | Ayrıca kayıt ekler, değiştirir, import eder ve siler |
| Manager | Ayrıca üyeleri ve projenin ayarlarını yönetir |

**Parola görme ayrı bir izindir.** Bu izni olmayan bir editor kayıtları yönetebilir ama parolalarını açamaz. Yetki yalnız
sunucularla ya da yalnız URL'lerle sınırlanabilir, tek bir klasör için de verilebilir.

Yetki kişiye olduğu gibi **gruba** da verilebilir. Birden çok yetkiniz varsa hepsi birlikte geçerlidir.

## Parolalar ve Vault

Giriş yaptıktan sonra 15 dakika boyunca parolaları görebilir ve kopyalayabilirsiniz. Süre dolunca Vault kilitlenir:
oturumunuz açık kalır, ama parola görmek için kendi parolanızı yeniden girmeniz gerekir. Masanızdan kalkarken üst çubuktaki
kilit düğmesiyle Vault'u hemen kilitleyebilirsiniz. 15 dakikalık süreyi yönetici değiştirebilir.

Bir parolayı göstermek, kopyalamak ya da export etmek adınızla birlikte audit log'a yazılır.

Açıklamaya ya da nota parola yazmayın. Bu alanlar şifrelenmez, kaydı gören herkes okuyabilir.

## Arama

Her yerde `Ctrl+K`'ye basın ya da listenin üstündeki arama kutusunu kullanın. Büyük küçük harf fark etmez.

| Yazdığınız | Bulduğu |
|---|---|
| `web-01` | Adında, host'unda, IP'sinde ya da URL'sinde bu metin geçen her şey |
| `192.0.2.10` | Tam olarak bu adres |
| `192.0.2.0/24` ya da `192.0.2.*` | Bu ağdaki bütün adresler |
| `192.0.2.10-50` | .10 ile .50 arasındaki adresler |
| `os:ubuntu tag:prod` | İkisine birden uyan kayıtlar; ayrıca `name:` `host:` `ip:` `url:` `env:` |

Arama sayfanın adresinde yer alır, bağlantıyı bir çalışma arkadaşınıza gönderebilirsiniz. O da yalnız yetkili olduğu
kayıtları görür.

## Toplu kayıt ekleme

**Import** sayfasını açıp bir dosya seçin: CSV, Excel, KeePass (`.kdbx`) ya da MobaXterm. Neyin ekleneceğini, değişeceğini
ya da atlanacağını görürsünüz. **Siz onaylamadan hiçbir şey kaydedilmez.**

CSV dosyasında başlık satırı olmalı. İşe yarayan en küçük örnek:

```csv
Name;Host;Protocol;Port;Project;Folder;Tags
web-01;web-01.example.test;ssh;22;Demo;prod/web;linux,web
db-01;192.0.2.20;ssh;22;Demo;prod/db;linux
```

URL'ler için:

```csv
Name;URL;Project
Customer portal;https://portal.example.test/;Demo
```

Ayraç olarak `;`, `,` ve sekme kullanılabilir. Başlıklar İngilizce de olabilir Türkçe de. `Kullanıcı Adı`, `Parola` ve
`Son Kullanma Tarihi` dahil bütün sütunlar Import sayfasının **Dosya biçimi** bölümünde listelenir. Bir
dosyada en çok 5000 kayıt olabilir, dosya 10 MB'ı geçemez. İçinde parola olan dosyayı import bitince silin.

Birkaç kayıt için **Toplu ekle** ile satırları elle yazabilir ya da yapıştırabilirsiniz.

## Silme

Silinen sunucu, URL ya da credential 30 gün boyunca projesinin çöp kutusunda bekler; manager onu geri getirebilir. Bir
projeyi tümüyle yalnız yöneticiler (Admin) silebilir ve bunun geri dönüşü yoktur.

## Hesabınız

Adınızın altındaki menüden profilinize, oturumlarınıza ve yönetici API'yi açtıysa API token'larınıza ulaşırsınız. Dizin (AD)
hesabınızla giriyorsanız parolanızı burada değil, dizinde değiştirin.
