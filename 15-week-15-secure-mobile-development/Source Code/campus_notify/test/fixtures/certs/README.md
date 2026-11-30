# Sertifikat KHUSUS TEST

Dibuat dengan `openssl` untuk `test/pinning_test.dart`. Private key di folder ini
hanya untuk server HTTPS lokal di dalam test, **bukan** kunci produksi.

| File | Isi |
|---|---|
| `pinned_ca.pem` | CA yang di-pin aplikasi (salinan ada di `assets/certs/api_ca.pem`) |
| `pinned_server.pem/.key` | Sertifikat `localhost` yang ditandatangani CA ter-pin |
| `rogue_ca.pem` | CA penyerang |
| `rogue_server.pem/.key` | Sertifikat `localhost` yang ditandatangani CA penyerang |
