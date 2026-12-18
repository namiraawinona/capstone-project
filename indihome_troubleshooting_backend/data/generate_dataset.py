import csv
import os
import random

# Base samples for each category based on real IndiHome complaint patterns
SAMPLES = {
    "OPTICAL_FAULT": [
        "lampu los modem kedip kedip warna merah tolong bantu",
        "indihome los merah dari tadi pagi internet mati total",
        "kabel optik di tiang depan rumah putus ketabrak truk",
        "redaman fiber optik drop internet gak nyambung lampu los menyala merah",
        "lampu pon mati los merah berkedip terus kenapa ya",
        "los warna merah kelap kelip gak ada sinyal optik sama sekali",
        "internet mati lampu indikator los menyala warna merah",
        "ada perbaikan kabel tembaga atau fiber di area saya lampu los merah",
        "modem indihome saya indikator los kedip merah sejak semalam",
        "kabel fiber optik terlepas dari modem tolong kirim teknisi",
        "los kedap kedip merah tolong dicek dari pusat apakah kabel putus",
        "lampu internet mati tapi lampu los nyala merah terus",
        "sinyal kabel optik hilang lampu pon padam los merah",
        "kabel dropcore hitam di luar rumah putus kena dahan pohon",
        "los kedip merah min tolong segera diperbaiki butuh buat wfh",
        "indikator los menyala merah stabil tidak ada koneksi optik",
        "modem zte lampu los merah kedip kedip cepat",
        "modem hg6243c lampu los nyala merah padam pon",
        "koneksi putus total los merah tolong bantuan teknisi datang",
        "los merah kedap kedip sudah restart berkali kali tetap merah",
        "kabel fiber optik putus digigit tikus lampu los merah",
        "lampu los kedip merah sejak hujan deras kemarin",
        "mohon bantuan internet mati lampu los merah menyala",
        "sinyal merah di modem indihome gak mau hilang",
        "los merah tolong aktivasi ulang sinyal optik dari odp"
    ],
    "CONGESTION_SLOW": [
        "wifi indihome lemot banget buka youtube buffering terus",
        "koneksi lambat parah padahal langganan 100 mbps cuma dapet 5 mbps",
        "ping game mobile legends melonjak 200ms patah patah",
        "banyak perangkat yang nyambung bikin wifi drop dan lelet",
        "speedtest cuma dapet sepersepuluh dari kecepatan paket normal",
        "wifi lemot sekali pas jam malam buat streaming video tersendat",
        "kenapa kecepatan download indihome saya turun drastis ya",
        "koneksi lambat buka google dan zoom meeting putus putus",
        "sinyal wifi penuh tapi browsing lambat banget kayak keong",
        "kecepatan wifi drop jauh di bawah fup tolong dicek bandwidth",
        "wifi lelet banget apa ada gangguan massal jaringan di daerah sini",
        "download file lama banget speed drop parah cuma puluhan kbps",
        "ping tinggi dan packet loss parah saat main valorant",
        "wifi 2.4 ghz lemot apakah harus ganti ke frekuensi 5 ghz",
        "koneksi terasa lambat padahal cuma 2 hp yang terhubung",
        "speed internet lemot tidak sesuai paket langganan bulanan",
        "jaringan indihome lemot banget hari ini tolong optimasi bandwidth",
        "youtube selalu muter muter buffering kualitas video cuma 360p",
        "buka website kantor lambat sekali loading lama",
        "kenapa wifi lemot sekali dari siang sampai sore ini"
    ],
    "ROUTER_SYSTEM_HANG": [
        "wifi terhubung tapi tidak ada koneksi internet no internet access",
        "modem panas sekali dan wifi sering disconnect sendiri",
        "gak bisa konek wifi muncul keterangan connected without internet",
        "modem hang lampu indikator ijo semua tapi gak bisa browsing",
        "perlu restart modem indihome dari jarak jauh bisakah",
        "wifi tersambung tapi ada tanda seru kuning tidak ada internet",
        "modem ont panas banget perlu reboot atau reset",
        "hp saya terhubung ke wifi tapi tidak ada internet sama sekali",
        "wifi suka putus nyambung sendiri setiap 10 menit",
        "lampu indikator lan dan wlan nyala tapi gak dapet ip address dhcp",
        "ip address bentrok wifi connected no internet tolong restart",
        "laptop bisa konek tapi tidak bisa akses internet sama sekali",
        "modem freeze tidak mau respon tolong remote restart perangkat",
        "sinyal wifi hilang timbul dan modem terasa sangat panas",
        "koneksi wifi nyambung tapi gak bisa buka web apapun dns error",
        "lampu modem hijau normal tapi tidak ada data yang masuk",
        "sering putus koneksi wifi secara tiba tiba lalu nyambung lagi",
        "modem butuh di reboot dari sistem indihome karena sering hang",
        "wifi terhubung tanpa akses internet tolong refresh jaringan",
        "modem overheat bikin koneksi wifi putus sendiri"
    ],
    "BILLING_SUSPENSION": [
        "kenapa internet indihome saya tiba tiba diisolir ya",
        "tagihan bulan ini sudah saya bayar tapi internet masih belum aktif",
        "internet mati tertulis laman telkom isolir tagihan jatuh tempo",
        "berapa total tagihan indihome saya bulan ini belum sempat bayar",
        "cara buka isolir indihome setelah pelunasan tagihan online",
        "koneksi dialihkan ke halaman pembayaran tagihan telkom",
        "saya sudah bayar tagihan via bca mobile kenapa masih terisolir",
        "internet terblokir karena telat bayar satu hari tolong aktifkan",
        "mau cek rincian tagihan nomor internet pelanggan saya",
        "muncul notifikasi masa tenggang pembayaran tagihan indihome",
        "status pembayaran lunas tapi internet belum bisa dipakai isolir",
        "cara bayar tagihan indihome yang menunggak lewat m banking",
        "koneksi internet terputus otomatis akibat keterlambatan tagihan",
        "kapan jatuh tempo pembayaran indihome setiap bulannya",
        "buka blokir isolir indihome sekarang saya sudah transfer tagihan",
        "halaman browser selalu mengarah ke web isolir telkom indonesia",
        "kenapa ada denda keterlambatan pada tagihan indihome bulan ini",
        "tolong buka isolir wifi saya sudah kirim bukti struk pembayaran",
        "tagihan indihome saya naik drastis bulan ini tolong penjelasannya",
        "cek status pembayaran indihome atas nama namira"
    ],
    "GENERAL_INQUIRY": [
        "bagaimana cara mengganti kata sandi atau password wifi indihome",
        "mau tanya cara pasang router tambahan atau wifi extender di rumah",
        "cara ganti nama wifi ssid indihome dari hp",
        "mau upgrade paket internet indihome ke 100 mbps caranya gimana",
        "cara cek sisa kuota fup indihome bulan berjalan",
        "bagaimana cara reset password router huawei indihome lewat 192.168.1.1",
        "apakah bisa pasang stb indihome tv tambahan di kamar",
        "cara membatasi perangkat yang terhubung ke jaringan wifi",
        "mau downgrade paket langganan indihome ke 50 mbps",
        "bagaimana cara memindahkan posisi modem indihome ke lantai 2",
        "mau ganti nomor hp yang terdaftar di akun indihome",
        "cara login ke admin modem zte f609 ganti pass wifi",
        "apakah indihome ada promo upgrade kecepatan internet bulan ini",
        "bagaimana cara mengaktifkan frekuensi 5ghz di router zte",
        "mau tambah kecepatan internet sementara speed on demand",
        "cara cek nomor pelanggan indihome saya lupa nomornya",
        "tanya biaya pasang baru indihome untuk rumah baru",
        "bagaimana cara menonaktifkan wps pada modem router",
        "info paket indihome yang include netflix dan disney hotstar",
        "cara blokir orang yang mencuri wifi indihome saya"
    ]
}

# Slang, filler words, prefixes & suffixes for data augmentation
PREFIXES = [
    "", "halo min ", "selamat malam admin ", "siang indihome ", "tolong bantu ", 
    "mau tanya ", "permisi min ", "pagi kak ", "halo kak tolong dong ", "urgent min "
]
SUFFIXES = [
    "", " dong tolong", " ya min makasih", " mohon solusinya", " parah bgt", 
    " tolong bantuannya segera", " ini gimana ya", " tolong teknisi cek", " trims"
]
TYPOS = {
    "indihome": ["indihome", "indihom", "indihomee"],
    "wifi": ["wifi", "wi-fi", "wi fi", "wifii"],
    "merah": ["merah", "mrh", "merahh"],
    "lemot": ["lemot", "lelet", "lola", "lemot bgt", "lambat"],
    "mati": ["mati", "mampus", "padam", "down", "off"],
    "sudah": ["sudah", "udah", "udh"],
    "bisa": ["bisa", "bs", "bisaa"],
    "tidak": ["tidak", "gak", "nggak", "ga"],
    "banget": ["banget", "bgt", "bangeet"]
}

def augment_sentence(text):
    words = text.split()
    augmented_words = []
    for w in words:
        if w in TYPOS and random.random() < 0.35:
            augmented_words.append(random.choice(TYPOS[w]))
        else:
            augmented_words.append(w)
    
    prefix = random.choice(PREFIXES)
    suffix = random.choice(SUFFIXES)
    result = f"{prefix}{' '.join(augmented_words)}{suffix}".strip()
    return result

def main():
    rows = []
    random.seed(42)
    
    # 1. Base dataset rows
    for category, sentences in SAMPLES.items():
        for s in sentences:
            rows.append({"text": s, "category": category})
            
            # 2. Generate augmented variations
            for _ in range(4): # 4 variations per sentence -> 20 * 5 * 5 = ~500 rows
                aug = augment_sentence(s)
                if aug != s:
                    rows.append({"text": aug, "category": category})

    # Shuffle
    random.shuffle(rows)
    
    output_dir = os.path.dirname(os.path.abspath(__file__))
    output_path = os.path.join(output_dir, "dataset_keluhan_indihome.csv")
    
    with open(output_path, mode="w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=["text", "category"])
        writer.writeheader()
        writer.writerows(rows)
        
    print(f"Berhasil men-generate {len(rows)} baris dataset berlabel ke:")
    print(output_path)
    
    # Category summary
    from collections import Counter
    counts = Counter(r["category"] for r in rows)
    for cat, count in counts.items():
        print(f" - {cat}: {count} sampel")

if __name__ == "__main__":
    main()
