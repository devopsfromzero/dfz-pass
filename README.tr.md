[English](README.md) | **Türkçe**

# DFZ Pass

Sunucularınız, URL'leriniz ve parolaları tek yerde, kendi sunucunuzda.

DFZ Pass, altyapı yöneten ekipler için bir web uygulamasıdır. Sunucu ve URL envanterini tutar, credential'ları şifreli
saklar ve herkese yalnız yetkili olduğu projeleri gösterir.

- **Envanter:** sunucular ve URL'ler proje ve klasörlerde durur; ada, adrese ya da IP aralığına göre aranır
- **Credential'lar:** parolalar AES-256-GCM ile şifrelenir; her görüntüleme ve kopyalama audit log'a yazılır
- **Yetkiler:** her projede viewer, editor ya da manager rolü; parola görme ayrı bir izindir
- **Giriş:** yerel hesaplar, LDAP / Active Directory
- **Import:** CSV, Excel, KeePass ve MobaXterm dosyaları; kaydetmeden önce her zaman önizleme
- **Yedekleme:** şifreli; elle ya da zamanlanmış
- **İnternet gerekmez:** dışarıya kapalı bir ağa da kurulur ([çevrimdışı kurulum](#çevrimdışı-kurulum))

Arayüz İngilizce ve Türkçedir.

**Denemesi ücretsiz.** Düzenli kullanım ya da canlı ortam için şimdilik yazılı iznimiz gerekiyor; bunun koşulları henüz
belli değil. Ayrıntısı [Lisans](#lisans) bölümünde.

## 5 dakikada kurulum

Gerekenler: [Docker Engine](https://docs.docker.com/engine/install/) ile Docker Compose v2.20 ya da daha yenisi kurulu bir
sunucu ve boşta olan 3000 ve 443 portları. Ayrıca veritabanı kurmanız gerekmez.

> **Sunucunuza internetten erişilebiliyor mu?** Öyleyse önce [şunu](#başkalarının-erişebildiği-bir-sunucuda-ilk-açılış)
> yapın. Yeni kurulumda henüz hesap yoktur, sayfayı ilk açan kişi yönetici olur. `ufw` güvenlik duvarı bunu önlemez,
> Docker'ın açtığı portlar ona takılmaz.

**1. İndirin ve başlatın**

```bash
git clone https://github.com/devopsfromzero/dfz-pass.git
cd dfz-pass
docker compose up -d
```

**2. Çalıştığını kontrol edin**

```bash
docker compose ps
```

Bir dakika içinde `app` için `healthy`, `proxy` için `Up` görmelisiniz. `proxy` için `Restarting` yazıyorsa
[Sorun giderme](#sorun-giderme) bölümüne bakın.

**3. Yönetici hesabını hemen oluşturun**

`http://<server>:3000` adresini açın (`<server>` yerine sunucunuzun adını ya da IP adresini yazın). Sayfa İngilizce açılır;
üstteki dil düğmesiyle Türkçeye geçin. Sonra **Yeni kurulum**'u seçip bir kullanıcı adı ve parola belirleyin. Varsayılan
bir parola yoktur.

**4. Yedek parolası belirleyin**

**Sistem ayarları → Yedekler → Yedek parolası belirle** ile parolayı belirleyin, ardından **Zamanlanmış yedeği aç**'a
basın. Bu parolayı DFZ Pass'in dışında bir yerde saklayın. [Neden önemli?](#yedekleme)

**5. İlk kayıtlarınızı ekleyin**

Yeni kurulumda dashboard, adımları **Envanterinizi kurun** başlığı altında gösterir: proje oluşturun, sunucu ekleyin ya
da import edin, üye ekleyin.
Devamı [kullanım kılavuzunda](docs/USER-GUIDE.tr.md).

### Başkalarının erişebildiği bir sunucuda ilk açılış

Kurulumu, sayfa yalnız sunucunun kendisinden açılabiliyorken yapın; başkalarına sonra açın. `cd dfz-pass` komutundan sonra,
`docker compose up -d` komutundan önce `.env` adında bir dosya oluşturup şu iki satırı yazın:

```bash
APP_PORT=127.0.0.1:3000
HTTPS_PORT=127.0.0.1:443
```

Uygulamayı başlatın. Sonra kendi bilgisayarınızdan SSH ile bağlanın ve yine orada `http://localhost:3000` adresini açın:

```bash
ssh -L 3000:127.0.0.1:3000 you@server
```

Yönetici hesabını oluşturun. Ardından bu iki satırı `.env` dosyasından silip `docker compose up -d` komutunu yeniden
çalıştırın; artık başkaları da erişebilir.

Docker portlarını `ufw`'nin önünde açar, bu yüzden `ufw` kuralı onları kapatmaz. Sunucunuz internete açıksa 3000 ve 443
portlarına kimlerin erişebileceğini sağlayıcınızın güvenlik duvarında sınırlayın. Ya da `127.0.0.1` satırlarını bırakıp
öne [kendi proxy'nizi](docs/ADMINISTRATION.tr.md#kendi-proxyniz-varsa) koyun.

## Çevrimdışı kurulum

İnterneti olan bir bilgisayarda tek bir dosya indirin, sunucuya taşıyın ve kurun. Image'lar, compose dosyası ve kurulum
betiği bu dosyanın içindedir; sunucuda hiçbir şey indirilmez.

```bash
# interneti olan bir bilgisayarda
curl -LO https://github.com/devopsfromzero/dfz-pass/releases/latest/download/dfz-pass-offline-amd64.tar.gz
curl -LO https://github.com/devopsfromzero/dfz-pass/releases/latest/download/dfz-pass-offline-amd64.tar.gz.sha256

# sunucuda
sha256sum -c dfz-pass-offline-amd64.tar.gz.sha256
tar xzf dfz-pass-offline-amd64.tar.gz
cd dfz-pass-offline-amd64
./install.sh --no-registry
```

ARM sunucularda `amd64` yerine `arm64` yazın. Image'ları kendi registry'nizden çalıştırmak ve yükseltme yapmak için
[offline/README.tr.md](offline/README.tr.md) dosyasına bakın.

## HTTPS

`https://<server>` ilk açılıştan itibaren geçici bir sertifikayla çalışır, bu yüzden tarayıcı uyarı verir. Kendi
sertifikanızı kullanmak için:

1. **Sistem ayarları → Kurulum ayarları** sayfasında **HTTPS sertifikası** bölümünü açın.
2. **Sertifika (PEM)** alanına önce sunucu sertifikasını, sonra varsa ara sertifikaları, **Özel anahtar (PEM)** alanına
   parolasız anahtarı koyun ve **Sertifikayı yükle**'ye basın. Yeni sertifika birkaç saniyede devreye girer, hiçbir şey
   yeniden başlamaz. Bir dakika sonra tarayıcıya hâlâ eskisi geliyorsa `docker compose restart proxy` komutunu çalıştırın.
3. Sayfayı `https://` adresiyle açın. Uyarı çıkmıyorsa **HTTPS ve proxy** bölümünde **Yalnız HTTPS** ve
   **Güvenli oturum çerezi** ayarlarını açın.

Tarayıcıya yazdığınız ad, sertifikadaki adlar (SAN) arasında olmalı. HTTPS'e geçene kadar parolalar ağınızda şifresiz
dolaşır.

nginx, F5 ya da başka bir proxy'niz zaten var mı? [Kendi proxy'niz varsa](docs/ADMINISTRATION.tr.md#kendi-proxyniz-varsa)
bölümüne bakın.

## LDAP / Active Directory

**Sistem ayarları → LDAP bağlantısı** sayfasını açın. Active Directory için örnek:

| Alan | Değer |
|---|---|
| Adres | `ldaps://dc01.example.test:636` |
| Servis hesabı DN | `CN=svc-dfz-pass,OU=Service,DC=example,DC=test` (salt okunur bir hesap) |
| Base DN | `OU=People,DC=example,DC=test` |
| Kullanıcı filtresi | `(&(objectCategory=person)(objectClass=user)(sAMAccountName={{username}})(!(userAccountControl:1.2.840.113556.1.4.803:=2)))` |
| Kullanıcı adı / Ad soyad / E-posta özniteliği | `sAMAccountName` / `displayName` / `mail` |

Önce **Bağlantıyı test et**'e, sonra **Test et ve kaydet**'e basın. Dizininizin sertifikası kurumunuzun kendi CA'sından
geliyorsa önce o CA'yı **Sistem ayarları → Güvenilen CA'lar** sayfasına ekleyin.

Artık herkes dizin parolasıyla girebilir, ama siz bir projeye ekleyene kadar hiçbir şey göremez. Yerel hesaplar çalışmaya
devam eder; dizin kapalıyken dışarıda kalmazsınız.

## Yedekleme

Yedek, şifreli tek bir dosyadır (`.dfzbak`). Kayıtlı parolaları açan anahtar dahil her şey içindedir. Geri yüklemek için iki
şey gerekir: **dosya ve yedek parolası**. Parola kaybolursa dosyayı kimse açamaz.

1. **Sistem ayarları → Yedekler → Yedek parolası belirle.** Parolayı DFZ Pass'in dışında saklayın: kapalı bir zarfta ya da
   başka bir parola kasasında.
2. **Zamanlanmış yedeği aç**'a ya da **Şimdi yedekle**'ye basın.
3. **Yedekleri başka bir makineye kopyalayın.** Başlangıçta veriyle aynı diskte dururlar:

```bash
docker compose cp app:/backups/. ./backups
```

HTTPS sertifikası yedeğe girmez, onun bir kopyasını kendiniz saklayın.

### Yeni bir sunucuya geri yükleme

Kurulumu yukarıdaki gibi yapın. İlk sayfada **Yeni kurulum** yerine **Yedekten kur**'u seçin, dosyayı ve parolasını verin.
Uygulama yeniden başlar, eski hesaplarınızla girersiniz.

### Var olan bir kurulumun üzerine geri yükleme

Bu işlem kurulumdaki her şeyin yerine yedektekini koyar. **Sistem ayarları → Yedekler** sayfasında listelenen bir yedek için:

```bash
docker compose stop app checker
docker compose run --rm --no-deps app node cli/restore.mjs /backups/<file>.dfzbak
docker compose up -d
```

Dosya başka bir yerden geldiyse onu `./backups` klasörüne koyun ve ikinci satır yerine aşağıdaki iki satırı kullanın.
Uygulama root olarak çalışmadığı için dosyayı okumasına izin vermeniz gerekir; dosyanın içi şifreli kalır.

```bash
chmod -R a+rX backups
docker compose run --rm --no-deps -v "$PWD/backups:/restore:ro" app node cli/restore.mjs /restore/<file>.dfzbak
```

Komut yedek parolasını ve onayınızı sorar, hiçbir şeyi değiştirmeden önce dosyayı denetler. Sonrasında herkesin yeniden
giriş yapması gerekir. HTTPS ve proxy ayarları varsayılana döner; kullanıyorsanız [yeniden açın](#https).

## Yükseltme

1. Yedek alın: **Sistem ayarları → Yedekler → Şimdi yedekle**.
2. Neyin değiştiğini okuyun: [CHANGELOG.md](CHANGELOG.md) (İngilizce).
3. Sonra:

```bash
git pull
docker compose pull
docker compose up -d
```

Sürüm `docker-compose.yml` dosyasında sabittir, yenisine `git pull` ile geçersiniz. Veriniz yerinde kalır, ilk açılışta
yeni sürüme uyarlanır. [Bağlantı kontrolü](docs/ADMINISTRATION.tr.md#bağlantı-kontrolü) kullanıyorsanız son iki
komutta `docker compose`'dan sonra `--profile checks` ekleyin.

**Geri dönmek:** yeni sürümün veritabanı eski sürümde açılmaz. Önceki commit'e dönün, sonra 1. adımda aldığınız yedeği
[geri yükleyin](#var-olan-bir-kurulumun-üzerine-geri-yükleme).

## Kaldırma

```bash
docker compose down        # container'ları kaldırır, veriniz kalır
```

Veriyi de silmek için (**bütün parolalar ve bu sunucudaki yedekler dahil**):

```bash
docker compose down -v     # bunun geri dönüşü yok
```

## Sorun giderme

Önce `docker compose ps` ve `docker compose logs app --tail 50` çıktısına bakın.

| Gördüğünüz | Yapılacak |
|---|---|
| `port is already allocated` ya da `address already in use` | 3000 ya da 443 portunu başka bir program kullanıyor. `.env` dosyasına `APP_PORT=3100` ya da `HTTPS_PORT=8443` yazın, sonra `docker compose up -d` |
| `http://` çalışıyor ama `https://` cevap vermiyor ya da `proxy` için `Restarting` yazıyor | Nedeni `docker compose logs proxy` çıktısındadır |
| Tarayıcı sertifika uyarısı veriyor | [Kendi sertifikanızı yükleyene](#https) kadar normaldir |
| Yüklemeden bir dakika sonra hâlâ eski sertifika geliyor | `docker compose restart proxy` |
| Bir HTTPS ya da proxy ayarını değiştirdikten sonra kimse giremiyor ya da sayfa reddediliyor | Sunucuda `docker compose exec app node cli/settings.mjs reset https-only cookie-secure own-proxy` komutunu çalıştırın, sonra `http://<server>:3000` adresini açın |
| "Kurulum başka bir tarayıcıda sürüyor" yazıyor ve o tarayıcı sizin değil | `docker compose restart app` komutunu çalıştırın. Devam etmeden önce sunucuya kimlerin erişebildiğini öğrenin |
| LDAP: güvenilmeyen CA ya da eksik zincir | Kök ve ara CA'nızı **Güvenilen CA'lar** sayfasına ekleyin |
| Log'da `missing_with_data` yazıyor ve uygulama duruyor | Anahtar dosyası `keys` volume'unda yok. [Yedekten geri yükleyin](#yedekleme); volume'ları silmeyin |
| Windows'ta Git Bash `/backups` gibi yolları değiştiriyor | Önce `export MSYS_NO_PATHCONV=1` çalıştırın ya da PowerShell kullanın |

## Diğer belgeler

- [Kullanım kılavuzu](docs/USER-GUIDE.tr.md): projeler, yetkiler, arama, import, parolalar
- [Yönetim](docs/ADMINISTRATION.tr.md): ayarlar, kendi proxy'niz, anahtarlar, bağlantı kontrolü, API, sınırlar
- [Çevrimdışı kurulum](offline/README.tr.md)
- [Sorun bildirin](https://github.com/devopsfromzero/dfz-pass/issues) · [Güvenlik açığını gizli olarak bildirin](SECURITY.md) (İngilizce)

## Lisans

Bu repodaki dosyalar [MIT lisanslıdır](LICENSE).

DFZ Pass uygulaması container image'ları olarak gelir ve [kendi koşullarına](TERMS.md) tabidir. Açık kaynak değildir, kendi
sunucunuzda çalışır. Koşulların kısa özeti:

- Kişi ya da kurum olarak, kendi yönettiğiniz sunucularda ücretsiz deneyebilirsiniz. Denemenin belirli bir bitiş tarihi
  yoktur.
- Günlük işinizde ya da canlı ortamda düzenli kullanmak için yazılı iznimiz gerekir. İzin istemek için bu repoda bir issue
  açın.
- Image'ları başkasına veremez, yayımlayamaz, satamaz, kiralayamaz, uygulamayı başkalarına hizmet olarak sunamazsınız.
  Tersine mühendislik yapamaz, uygulamayı değiştiremez, ondan başka bir ürün türetemez, adını, logosunu ve bildirimlerini
  kaldıramazsınız. Yasanın size ayrıca tanıdığı haklar saklıdır.
- Veriniz sizindir; uygulama bize hiçbir şey göndermez.
- Uygulama olduğu gibi, garantisiz sunulur. Güvenli çalıştırmak ve yedek almak sizin sorumluluğunuzdadır. Yasanın izin
  verdiği ölçüde, veri kaybı dahil zararlardan sorumlu değiliz.
- Koşullara uymazsanız kullanım hakkınız sona erer ve image'ları silmeniz gerekir. Veriniz yine sizindir.

Bu yalnız bir özettir; bağlayıcı olan [İngilizce metindir](TERMS.md).
