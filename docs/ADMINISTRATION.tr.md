[English](ADMINISTRATION.md) | **Türkçe**

# Yönetim

DFZ Pass'i işleten kişi için. Önce [README](../README.tr.md) belgesini okuyun; gerisi bu sayfada.

Buradaki menü ve ayar adları Türkçe arayüzdekilerdir. Arayüzünüz İngilizce açılıyorsa üst çubuktaki dil düğmesiyle Türkçeye
geçin.

- [Ayarlar](#ayarlar)
- [Dışarıda kaldıysanız](#dışarıda-kaldıysanız)
- [Neyin nerede saklandığı](#neyin-nerede-saklandığı)
- [Ana anahtar](#ana-anahtar)
- [Kendi proxy'niz varsa](#kendi-proxyniz-varsa)
- [Bağlantı kontrolü](#bağlantı-kontrolü)
- [API](#api)
- [Container'lar nasıl kısıtlandı](#containerlar-nasıl-kısıtlandı)
- [Bilmekte yarar var](#bilmekte-yarar-var)

## Ayarlar

Neredeyse her şey uygulamanın içinden ayarlanır: **Sistem ayarları → Kurulum ayarları**. Değişiklik hemen geçerli olur ve
audit log'a yazılır. En çok sorulanlar:

| Ayar | Varsayılan |
|---|---|
| Hareketsizlikte oturum kapanması | 60 dakika |
| En uzun oturum | 12 saat |
| Vault açık kalma süresi | 15 dakika |
| Saklanan önceki parola | credential başına 5 parola, 180 gün |
| Silinenleri çöp kutusunda tutma süresi | 30 gün |
| Zamanlanmış yedek | kapalı |
| REST API | kapalı |
| Bağlantı kontrolü ve Ağ keşfi | kapalı |

`.env` dosyası yalnız sunucudaki portlar ve kendi registry'nizdeki image'lar içindir; bkz. [.env.example](../.env.example).

## Dışarıda kaldıysanız

Bu komutlar sayfa açılmasa bile sunucuda çalışır:

```bash
docker compose exec app node cli/settings.mjs list                    # bütün ayarlar ve değerleri
docker compose exec app node cli/settings.mjs reset https-only        # düz HTTP'yi yeniden kabul eder
docker compose exec app node cli/settings.mjs reset cookie-secure     # HTTP üzerinden giriş yeniden çalışır
docker compose exec app node cli/settings.mjs certificate-temporary   # çalışmayan sertifikayı kaldırır
```

## Neyin nerede saklandığı

Docker volume'ları, `dfz-pass_<name>` adıyla:

| Volume | İçindeki |
|---|---|
| `data` | Veritabanı: girdiğiniz her şey |
| `keys` | Kayıtlı parolaları açan ana anahtar |
| `backups` | Yedek dosyaları (şifreli) |
| `tls` | HTTPS sertifikası ve anahtarı |

Hepsi sunucunun **yerel diskinde** olmalı. Veritabanı NFS ya da SMB üzerinde güvenilir çalışmaz.

Yedekleri başka bir diske almak için `docker-compose.yml` dosyasında `app` servisinin `backups` satırını değiştirin.
Klasörün sahibi uid 1000 olmalı:

```bash
sudo install -d -o 1000 -g 1000 -m 700 /mnt/other-disk/dfz-pass-backups
```

```yaml
      - /mnt/other-disk/dfz-pass-backups:/backups
```

## Ana anahtar

Kayıtlı parolalar ayrı anahtarlarla şifrelenir, bu anahtarları da tek bir ana anahtar korur. Ana anahtar ilk açılışta `keys`
volume'unda oluşturulur ve uygulamada hiçbir zaman gösterilmez.

Normal bir yedek (`.dfzbak`) onu yedek parolasıyla korunmuş olarak içerir; yani **yedekleriniz yeterlidir**. Yine de ayrı
bir kopya istiyorsanız ona parolaların kendisi kadar özen gösterin:

```bash
docker compose cp app:/keys/secret-keys ./secret-keys
```

Ana anahtar kaybolduysa ve yedek yoksa kayıtlı parolaları kimse kurtaramaz. Bu durumda uygulama yeni anahtar üretmez,
açılmayı reddeder.

Parolalar şifrelenir; adlar, adresler, kullanıcı adları, notlar ve audit log şifrelenmez. Sunucunun diskini buna göre
koruyun.

## Kendi proxy'niz varsa

3000 portunun önüne kendi nginx, F5 ya da başka bir proxy'nizi koyabilirsiniz. DFZ Pass'e ayrı bir host adı verin; başka bir
sitenin alt yolunda (`/pass/`) yayımlamak desteklenmez. Proxy'nizi 443'teki paketli proxy'ye yönlendirmeyin.

Kullanmak için bu kadarı yeter:

```nginx
location / {
    proxy_pass http://<server>:3000;
    proxy_set_header Host $http_host;
    client_max_body_size 12m;
}
```

- **nginx aynı sunucudaysa** 443 portunu zaten o kullanıyordur. Paketli proxy'ye yalnız sunucunun erişebileceği başka bir
  port verin: `.env` dosyasına `HTTPS_PORT=127.0.0.1:8443` yazın, sonra `docker compose up -d` komutunu çalıştırın.
- **nginx bir container'daysa** `127.0.0.1` sunucuyu değil, o container'ı gösterir. `proxy_pass` satırına sunucunun adresini
  yazın.
- **`client_max_body_size`:** bu satır olmazsa nginx 1 MB'tan büyük dosyaları reddeder; import dosyası ise 10 MB olabilir.
  Daha büyük bir yedek dosyasından kurulum yapacaksanız doğrudan `http://<server>:3000` adresini açın.
- **Aynı nginx'te başka siteler varsa:** nginx, IP adresiyle ya da bilinmeyen bir adla gelen istekleri ilk okuduğu siteye
  verir. Yeni dosyaya, var olanlardan sonra gelecek bir ad verin; örneğin `default.conf` varken `dfz-pass.conf`.
- **`proxy_pass` satırına container adı değil adres yazın:** ad yazarsanız DFZ Pass kapalıyken nginx açılamaz, öteki siteler de
  onunla birlikte kapanır.
- Sertifika sizin proxy'nizde durur, DFZ Pass'e ayrıca yüklemezsiniz.

Gerçek kullanıcı adreslerini kaydetmek ve **Yalnız HTTPS** ayarını açabilmek için **Kurulum ayarları → Kendi proxy'm var**
ayarını açın. Uygulama size bir anahtar verir ve onu yalnız bir kez gösterir. Proxy'niz bu anahtarı göndermeli, aşağıdaki
başlıklarda tarayıcıdan gelen değerlerin de üzerine yazmalı:

```nginx
location / {
    proxy_pass http://<server>:3000;
    proxy_set_header Host $http_host;
    client_max_body_size 12m;
    proxy_set_header X-DFZ-Pass-Proxy "<the key>";
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Forwarded-Proto $scheme;
    proxy_set_header X-Forwarded-Host $http_host;
}
```

Bu anahtar parola gibidir: 3000 portuna yalnız proxy'niz erişebilsin. Anahtar başkasının eline geçerse aynı sayfada yenisini
üretin. Proxy'niz çalışmıyorsa ve giremiyorsanız: `docker compose exec app node cli/settings.mjs reset own-proxy`.

## Bağlantı kontrolü

DFZ Pass, kayıtlı sunucuların ve URL'lerin cevap verip vermediğini kontrol edebilir. Bu iş ayrı bir container'da çalışır ve
yalnız izin verdiğiniz adres aralıklarına bağlanır. Sunucuda kayıtlı porta bağlantı açar, URL'ye tek bir `HEAD` isteği
gönderir.

1. **Kurulum ayarları** sayfasında **Bağlantı kontrolü** ayarını açın ve **İzinli ağlar**'a aralıkları yazın, örneğin
   `192.0.2.0/24`. Liste boşsa hiçbir şey kontrol edilmez.
2. Container'ı başlatın:

   ```bash
   docker compose --profile checks up -d
   ```

3. Kontrol edilecek her projede ayrıca açın: proje sayfası → **Bağlantı kontrolü**.

**Ağ keşfi** (bir adres aralığındaki sunucuları bulma) aynı container'ı kullanır ve ayrı bir ayarla açılır. İkisini de
kullanmadan önce güvenlik ekibinize haber verin; port taraması gibi görünebilir.

## API

`/api/v1` altında bir REST API vardır ve varsayılan olarak kapalıdır. **Kurulum ayarları → API** bölümünden açın; sonra her
kullanıcı kendi hesap sayfasında token üretir. Token'lar `dfzp_` ile başlar, süreleri dolar ve sahibinin yetkisinden
fazlasına izin vermez.

```bash
curl -H "Authorization: Bearer dfzp_..." https://pass.example.test/api/v1/openapi.json
```

Bu adres API'nin tam tanımını döndürür. Token'lar yalnız HTTPS üzerinden kabul edilir. Parolaların API ile okunması ayrı bir
ayardır.

## Container'lar nasıl kısıtlandı

- Bütün container'lar uid 1000 ile çalışır, hiçbiri root değildir. Linux capability'leri yoktur, `no-new-privileges`
  açıktır.
- Container'ların dosya sistemi salt okunurdur; image'larda shell ve araç bulunmaz. Bu yüzden
  `docker compose exec app sh` çalışmaz, bu sayfadaki komutlar çalışır. Bir volume'daki dosyaları görmek için:
  `docker compose exec app node cli/files.mjs list /backups`.
- Ana anahtar yalnız uygulamaya bağlanır; proxy ve checker onu görmez.
- İnternete hiçbir bağlantı kurulmaz: telemetri, güncelleme denetimi, çevrimiçi yazı tipi yoktur. Uygulama girdiğiniz LDAP
  sunucularına, checker izin verdiğiniz aralıklara bağlanır.
- Adreslerde arama metni bulunabildiği için proxy erişim log'u tutmaz.

Sunucuda root olan ya da Docker'ına erişebilen herkes ana anahtarı okuyabilir. Bunu değiştiren bir ayar yoktur.

## Bilmekte yarar var

- Her kurulumda tek uygulama container'ı çalışır; cluster modu yoktur.
- Büyük bir KeePass dosyası açılırken öteki istekler birkaç saniye bekleyebilir.
- Veritabanı her gün bozulmaya karşı denetlenir. Sorun bulunursa **Sistem** sayfasında yazar; bir yedeği geri yükleyin.
- Log'lar Docker'a gider ve Docker varsayılan olarak hepsini süresiz saklar. Sınırlamak için `/etc/docker/daemon.json`
  dosyasında `max-size` değerini ayarlayın.
