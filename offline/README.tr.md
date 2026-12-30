[English](README.md) | **Türkçe**

# DFZ Pass: çevrimdışı kurulum

İnternet bağlantısı olmayan sunucular için. Gereken her şey bu klasördedir: container image'ları, compose dosyası ve kurulum
betiği. Kurulum sırasında hiçbir şey indirilmez.

DFZ Pass'i denemek ücretsizdir; düzenli kullanım ya da canlı ortam için yazılı izin gerekir. Bu klasördeki `TERMS.md`
dosyasına bakın (İngilizce).

Sunucuda Docker Engine, Docker Compose v2.20 ya da daha yenisi, yaklaşık 1 GB boş disk ve 3000 ile 443 portları gerekir.

## Kurulum

**Birini seçin:**

**A. Doğrudan bu sunucuya** (en kolayı)

```bash
./install.sh --no-registry
```

**B. Kendi registry'niz üzerinden**, kurumunuz bütün image'ların oradan gelmesini istiyorsa

```bash
cp config.env.example config.env
vi config.env                  # REGISTRY ve gerekiyorsa push yetkisi olan bir hesap
./install.sh
```

Betik iki image'ı da registry'nize push eder ve oradan çalıştırır. Bitince parolayı `config.env` dosyasından silin.

**Ardından hemen `http://<server>:3000` adresini açın** (`<server>` yerine sunucunuzun adını ya da IP adresini yazın). Sayfa
İngilizce açılır; üstteki dil düğmesiyle Türkçeye geçin ve **Yeni kurulum**'u seçin. Sayfayı ilk açan kişi yönetici olur.

**Bu sunucuya başkaları şimdiden erişebiliyorsa** kurulumdan önce içinde `APP_PORT=127.0.0.1:3000` ve
`HTTPS_PORT=127.0.0.1:443` satırları olan bir `.env` dosyası oluşturun. Böylece sayfayı yalnız sunucunun kendisi açabilir;
siz de örneğin `ssh -L 3000:127.0.0.1:3000 you@server` ile bağlanırsınız. Hesabı oluşturduktan sonra iki satırı silip
`docker compose up -d` komutunu çalıştırın. `ufw` kuralı yetmez, Docker'ın açtığı portlar ona takılmaz.

Sonra **Sistem ayarları → Yedekler** sayfasında bir yedek parolası belirleyin. Yükseltme için gereklidir.

### Başka portlar

3000 ya da 443 doluysa kurulumdan önce `.env` adında bir dosya oluşturun (satırlar `.env.example` dosyasında):

```bash
APP_PORT=3100
HTTPS_PORT=8443
```

## Yükseltme

Yeni paketi sunucuya taşıyın ve **aynı klasörün üzerine** açın. `.env` ve `config.env` dosyalarınız pakette olmadığı için
yerinde kalır.

```bash
cd ..                                      # bu klasörün bir üstü
sha256sum -c dfz-pass-offline-amd64.tar.gz.sha256
tar xzf dfz-pass-offline-amd64.tar.gz
cd dfz-pass-offline-amd64
./install.sh --status                      # kurulu sürüm ve bu paketin sürümü
./install.sh                               # yükseltme
```

Seçenek vermeniz gerekmez: betik A'yı mı B'yi mi seçtiğinizi hatırlar. Önce yedek alır, alamazsa durur. Veriniz Docker'ın
volume'larında kalır.

## Önceki sürüme dönme

Yeni sürümün veritabanı eski sürümde açılmaz. Bu yüzden geri dönmek, yükseltmeden önce alınan yedeği geri yüklemek demektir.
O zamandan beri girilen her şey kaybolur.

Yedeğin adını **Sistem ayarları → Yedekler** sayfasında bulun: yükseltme saatinde alınmış olandır. Önceki paketi bu klasörün
üzerine açın, sonra geri yükleyin:

```bash
docker compose stop app checker
cd .. && tar xzf <the previous bundle>.tar.gz && cd dfz-pass-offline-amd64
./install.sh --load-only
docker compose run --rm --no-deps app node cli/restore.mjs /backups/<file>.dfzbak
docker compose up -d
```

Kendi registry'niz üzerinden kurduysanız önce `.env` dosyasındaki `APP_IMAGE` ve `PROXY_IMAGE` satırlarının sonundaki sürümü
önceki sürümle değiştirin.

## Seçenekler

| Seçenek | Ne yapar |
|---|---|
| `--status` | Kurulu sürümü ve bu paketin sürümünü gösterir; hiçbir şeyi değiştirmez |
| `--no-registry` | Bu paketteki image'lardan çalıştırır |
| `--load-only` | Image'ları Docker'a yükler ve durur |
| `--no-backup` | Yedek almadan yükseltir |
| `--config FILE` | Registry ayarlarını başka bir dosyadan okur |

`REGISTRY`, `REGISTRY_USERNAME` ve `REGISTRY_PASSWORD` ortam değişkeni olarak da verilebilir; böylece parolayı bir dosyaya
yazmanız gerekmez.

## Bir şey ters giderse

`./install.sh` komutunu yeniden çalıştırmak güvenlidir; betik yapabildiği yerden devam eder.

| Gördüğünüz | Yapılacak |
|---|---|
| Yükseltme sırasında `no_recovery_key` | **Sistem ayarları → Yedekler** sayfasında bir yedek parolası belirleyin, sonra yeniden çalıştırın |
| `port is already allocated` | [Başka portlar](#başka-portlar) bölümüne bakın |
| `The HTTPS proxy does not answer` | Uygulama çalışıyor, `https://` çalışmıyor. Nedeni `docker compose logs proxy` çıktısındadır |
| Sertifika ya da HTTPS hatasıyla birlikte `docker login failed` | Docker registry'nize güvenmiyor. CA'sını `/etc/docker/certs.d/<registry>/ca.crt` dosyasına koyun. Registry düz HTTP kullanıyorsa `/etc/docker/daemon.json` içindeki `insecure-registries` listesine ekleyip Docker'ı yeniden başlatın |
| `The registry refused ...` | Çoğunlukla namespace henüz yoktur, hesabın oraya yazma yetkisi yoktur ya da adreste port eksiktir |
| `This bundle is for amd64, this host is arm64` | Öteki paketi indirin |

HTTPS, LDAP, yedekler ve geri kalan her şey çevrimiçi kurulumdaki gibidir:
<https://github.com/devopsfromzero/dfz-pass/blob/main/README.tr.md>
