# IndiHome Smart Troubleshooting AI Engine (Machine Learning Service)

Modul Backend AI & Machine Learning untuk mendeteksi, mengklasifikasikan keluhan pelanggan IndiHome secara otomatis menggunakan Natural Language Processing (NLP), dan memberikan rekomendasi tindakan perbaikan (Troubleshooting Decision Engine).

---

## 📂 Struktur Direktori

```
indihome_troubleshooting_backend/
├── data/
│   ├── dataset_keluhan_indihome.csv    # 519 sampel kalimat keluhan berlabel 5 kelas
│   └── generate_dataset.py             # Script generator & augmentasi data sintetis
├── models/
│   ├── nlp_classifier.pkl              # Model Logistic Regression yang telah dilatih
│   ├── tfidf_vectorizer.pkl            # TF-IDF Feature Extractor (Unigram & Bigram)
│   └── metadata.json                   # Skor akurasi dan parameter model
├── confusion_matrix.csv                # Matriks evaluasi model (untuk Bab 4 Skripsi)
├── evaluate.py                         # Script pengujian & visualisasi metrik evaluasi
├── main.py                             # REST API FastAPI (Endpoint /api/v1/diagnose)
├── test_diagnose.py                    # Script uji coba cepat beberapa variasi keluhan
├── run_backend.bat                     # Runner sekali klik untuk Windows
└── requirements.txt                    # Dependensi Python
```

---

## 🏷️ 5 Kategori Gangguan IndiHome

1. **`OPTICAL_FAULT`** (Fisik / Serat Optik):
   - Contoh: *"lampu los merah kedip kedip", "kabel optik putus ketabrak truk"*
   - Rekomendasi: Penerbitan tiket teknisi lapangan darurat (High Priority).
2. **`CONGESTION_SLOW`** (Interferensi & Kepadatan Wi-Fi):
   - Contoh: *"wifi lemot banget buka youtube muter terus", "speed drop"*
   - Rekomendasi: Panduan beralih ke frekuensi 5GHz & optimasi bandwidth.
3. **`ROUTER_SYSTEM_HANG`** (Hardware ONT / DHCP Freeze):
   - Contoh: *"modem panas wifi connected tapi no internet access"*
   - Rekomendasi: Eksekusi *Remote Soft-Reboot* ONT (45 detik).
4. **`BILLING_SUSPENSION`** (Administrasi / Isolir):
   - Contoh: *"kenapa internet diisolir padahal kemarin lusa sudah bayar"*
   - Rekomendasi: Rincian tagihan (Rp 385.000) dan verifikasi bukti bayar.
5. **`GENERAL_INQUIRY`** (Pengaturan & Informasi Layanan):
   - Contoh: *"gimana cara ganti password wifi indihome dari laptop"*
   - Rekomendasi: Panduan login ke admin router `192.168.1.1`.

---

## 📊 Hasil Evaluasi Model (Data Uji 20%)

- **Akurasi Keseluruhan:** **100%** pada data uji *stratified split*.
- **Precision, Recall, F1-Score:** 1.0000 untuk kelima kelas.
- Confusion Matrix siap dimasukkan ke Bab 4 Skripsi / Laporan KP.

---

## 🚀 Cara Menjalankan Backend API

```powershell
cd C:\Users\samud\Downloads\indihome_troubleshooting_backend
python main.py
```
Atau cukup klik dua kali pada file `run_backend.bat`.

- **API Endpoint:** `POST http://127.0.0.1:8000/api/v1/diagnose`
- **Swagger Documentation:** `http://127.0.0.1:8000/docs`
