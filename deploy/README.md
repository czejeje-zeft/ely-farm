# Instalasi VPS (Linux)

Ely Farm adalah aplikasi statis. Tidak ada database, Node.js, npm, build server, atau API key yang dibutuhkan. Modelnya berada di repository, dikirim dari Nginx. Pastikan tersedia setidaknya 1 GB ruang ekstra untuk checkout dan versi Git; browser pengunjung yang merender WebGL.

## Docker Compose: paling mudah

Setelah Docker Engine dan Compose plugin terpasang:
```sh
git clone https://github.com/czejeje-zeft/ely-farm.git
cd ely-farm
./deploy-vps.sh
```
Default hanya listen di 127.0.0.1:8080; cocok di belakang reverse proxy yang sudah ada. Untuk akses langsung lewat IP VPS, jika port 8080 tersedia dan firewall diizinkan:
```sh
ELY_BIND=0.0.0.0 ELY_PORT=8080 ./deploy-vps.sh
```
Buka `http://IP-VPS:8080/`. Gunakan HTTPS pada domain/routing reverse proxy jika ingin akses publik permanen. Tidak ada default login; siapa pun yang dapat mencapai endpoint bisa melihat visualisasi. Gunakan binding loopback dan autentikasi di reverse proxy jika tidak ingin publik.

## Update versi
```sh
git pull --ff-only origin main
ELY_BIND=0.0.0.0 ELY_PORT=8080 ./deploy-vps.sh
```
Sesuaikan nilai bind/port dengan konfigurasi sebelumnya; tanpa variabel, installer kembali ke loopback.

## Pemeriksaan Syn / troubleshooting
```sh
docker compose ps
docker compose logs --tail=80 ely-farm
curl -fsS http://127.0.0.1:8080/healthz
curl -fsS http://127.0.0.1:8080/version.json
curl -I http://127.0.0.1:8080/models/upgrade/farm_solar_rack_4x5_v2_lod1.glb
```
Bagikan URL publik / domain saja untuk inspeksi browser. Jangan bagikan password VPS, private key SSH, atau token GitHub di chat. Health endpoint membuktikan Nginx hidup, bukan WebGL atau kualitas visual; versi menunjukkan hash checkout saat menjalankan installer.

## Tanpa Docker
Untuk tes sementara: `python3 -m http.server 8080 --directory dist`. Untuk produksi Nginx native, salin isi dist ke document root khusus, gunakan config Nginx dari folder deploy dengan port dan root yang sesuai, serta siapkan version.json. Jalankan `nginx -t` sebelum reload; jangan timpa server block yang sudah digunakan aplikasi lain.
