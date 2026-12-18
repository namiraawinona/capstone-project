import os
import random
from datetime import datetime
import joblib
import uvicorn
from fastapi import FastAPI, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field
from typing import Optional, List, Dict, Any
from sqlalchemy.orm import Session

from database import get_db, init_db, User, Ticket, Device, get_wib_now

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
MODELS_DIR = os.path.join(BASE_DIR, "models")
MODEL_PATH = os.path.join(MODELS_DIR, "nlp_classifier.pkl")
VEC_PATH = os.path.join(MODELS_DIR, "tfidf_vectorizer.pkl")
WEB_DIR = os.path.join(BASE_DIR, "static_web")

# Ensure DB is created & seeded
init_db()

# Load ML artifacts
if not os.path.exists(MODEL_PATH) or not os.path.exists(VEC_PATH):
    raise RuntimeError("Model atau vectorizer belum ditemukan. Jalankan train_model.py terlebih dahulu.")

model = joblib.load(MODEL_PATH)
vectorizer = joblib.load(VEC_PATH)

app = FastAPI(
    title="IndiHome Smart Troubleshooting AI Engine & Database Service",
    description="Backend API Diagnostik Machine Learning & Database Relasional untuk Aplikasi IndiHome Troubleshooting Hub",
    version="2.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ----------------- PYDANTIC SCHEMAS -----------------
class LoginRequest(BaseModel):
    customer_id: str = Field(..., example="1224 8891 0341")
    password: Optional[str] = Field(default="password123")

class DiagnoseRequest(BaseModel):
    text: str = Field(..., example="lampu los kedip merah sejak pagi")
    customer_id: Optional[str] = Field(default="1224 8891 0341")

class ActionResponse(BaseModel):
    category: str
    confidence: float
    severity: str
    title: str
    action_type: str
    message: str
    recommended_steps: List[str]
    ticket_data: Optional[Dict[str, Any]] = None

class CreateTicketRequest(BaseModel):
    customer_id: str
    title: str
    category: str
    priority: str = "Tinggi"
    diagnostic_summary: str

class StepUpdateRequest(BaseModel):
    step: int = Field(..., ge=1, le=4)

DIAGNOSTIC_RULES = {
    "OPTICAL_FAULT": {
        "title": "Gangguan Sinyal Fisik / Kabel Fiber (LOS Merah)",
        "severity": "CRITICAL",
        "action_type": "CREATE_TICKET",
        "message": "Halo! Sistem kami mendeteksi indikasi kuat gangguan pada jalur kabel fiber optik (indikator LOS merah / redaman tinggi). Tiket perbaikan darurat telah kami terbitkan secara otomatis ke sistem teknisi lapangan.",
        "steps": [
            "Pastikan kabel hitam patchcord di belakang modem tidak tertekuk tajam atau terjepit.",
            "Hindari mencabut paksa konektor biru optik demi keamanan mata Anda.",
            "Teknisi lapangan terdekat sedang dijadwalkan untuk inspeksi ODP."
        ],
        "default_ticket": {
            "title": "Gangguan Fisik Kabel Optik (LOS Merah)",
            "category": "Jaringan Fisik",
            "priority": "Tinggi",
            "eta": "Maks. 3 Jam Hari Ini"
        }
    },
    "CONGESTION_SLOW": {
        "title": "Interferensi Pita Frekuensi & Kepadatan Wi-Fi",
        "severity": "MEDIUM",
        "action_type": "OPTIMIZE_BAND",
        "message": "Halo! Hasil analisis ML menunjukkan koneksi internet Anda mengalami kepadatan jalur (Wi-Fi congestion) atau redaman sinyal 2.4 GHz. Bandwidth terbagi ke banyak perangkat.",
        "steps": [
            "Beralih ke frekuensi Wi-Fi 5 GHz (IndiHome-5G) untuk kecepatan maksimal dan bebas interferensi.",
            "Periksa daftar perangkat terhubung di menu Profil dan putuskan perangkat yang tidak dikenal.",
            "Posisikan modem di area terbuka tanpa halangan dinding tebal."
        ],
        "default_ticket": None
    },
    "ROUTER_SYSTEM_HANG": {
        "title": "Sistem Modem Freeze / Sesi DHCP Terputus",
        "severity": "HIGH",
        "action_type": "REMOTE_REBOOT",
        "message": "Halo! Kami menganalisis modem ONT Anda mengalami memory cache penuh atau sesi alokasi IP (DHCP) terhenti. Anda dapat menjalankan restart modem jarak jauh otomatis langsung dari INDICARE.",
        "steps": [
            "Gunakan tombol 'Restart Modem' di bawah untuk melakukan reboot otomatis (45 detik).",
            "Pastikan ventilasi modem tidak tertutup kain atau debu tebal.",
            "Jika setelah restart masih belum aktif, kami akan menerbitkan tiket pemeriksaan perangkat."
        ],
        "default_ticket": {
            "title": "Perangkat ONT Hang & Sesi IP Terputus",
            "category": "Hardware & CPE",
            "priority": "Sedang",
            "eta": "Remote Soft-Reboot (45s)"
        }
    },
    "BILLING_SUSPENSION": {
        "title": "Status Administrasi / Isolir Sementara",
        "severity": "MEDIUM",
        "action_type": "BILLING_INFO",
        "message": "Halo! Sistem mendeteksi keluhan terkait status tagihan atau isolir layanan IndiHome Anda. Mohon selesaikan pembayaran tagihan bulan berjalan untuk mengaktifkan kembali koneksi secara instan.",
        "steps": [
            "Periksa rincian tagihan Anda di kartu Profil Akun (Rp 385.000).",
            "Lakukan pembayaran melalui MyIndiHome, m-Banking (BCA, Mandiri, BRI), atau e-Wallet.",
            "Layanan akan aktif kembali secara otomatis dalam 5-15 menit setelah pelunasan."
        ],
        "default_ticket": None
    },
    "GENERAL_INQUIRY": {
        "title": "Panduan & Pengaturan Layanan IndiHome",
        "severity": "LOW",
        "action_type": "FAQ_GUIDE",
        "message": "Halo! Pertanyaan Anda berkaitan dengan informasi dan pengaturan mandiri modem atau layanan IndiHome.",
        "steps": [
            "Untuk ganti kata sandi Wi-Fi, akses menu pengaturan di browser melalui IP 192.168.1.1.",
            "Untuk penambahan kecepatan, gunakan fitur Speed on Demand pada aplikasi MyIndiHome.",
            "Ketik 'bantuan' jika Anda membutuhkan panduan langkah demi langkah lainnya."
        ],
        "default_ticket": None
    }
}

# ----------------- API ENDPOINTS -----------------
@app.get("/health")
def read_health():
    return {
        "service": "IndiHome Smart Troubleshooting AI Engine & Database",
        "status": "ONLINE",
        "version": "2.0.0",
        "database": "SQLite (SQLAlchemy)"
    }

@app.get("/")
def read_root():
    index_file = os.path.join(WEB_DIR, "index.html")
    if os.path.exists(index_file):
        return FileResponse(index_file)
    return read_health()

# 1. Login Authentication
@app.post("/api/v1/auth/login")
def login(req: LoginRequest, db: Session = Depends(get_db)):
    clean_id = req.customer_id.strip()
    user = db.query(User).filter(User.customer_id == clean_id).first()
    
    # If not found by exact ID, fallback to default seed user for easy demo
    if not user:
        user = db.query(User).first()

    return {
        "status": "SUCCESS",
        "message": "Login berhasil",
        "user": {
            "customer_id": user.customer_id,
            "name": user.name,
            "package_name": user.package_name,
            "package_speed": user.package_speed,
            "billing_amount": user.billing_amount,
            "billing_status": user.billing_status,
            "billing_due_date": user.billing_due_date,
            "modem_ip": user.modem_ip,
            "ssid_name": user.ssid_name,
            "ont_status": user.ont_status,
            "optical_rx_power": user.optical_rx_power
        }
    }

# 2. Customer Profile & Connected Devices
@app.get("/api/v1/customer/{customer_id}")
def get_customer(customer_id: str, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.customer_id == customer_id).first()
    if not user:
        user = db.query(User).first()
        if not user:
            raise HTTPException(status_code=404, detail="Pelanggan tidak ditemukan")

    devices = db.query(Device).filter(Device.customer_id == user.customer_id).all()
    
    return {
        "user": {
            "customer_id": user.customer_id,
            "name": user.name,
            "package_name": user.package_name,
            "package_speed": user.package_speed,
            "billing_amount": user.billing_amount,
            "billing_status": user.billing_status,
            "billing_due_date": user.billing_due_date,
            "modem_ip": user.modem_ip,
            "ssid_name": user.ssid_name,
            "ont_status": user.ont_status,
            "optical_rx_power": user.optical_rx_power
        },
        "devices": [
            {
                "id": d.id,
                "name": d.device_name,
                "type": d.device_type,
                "ip": d.ip_address,
                "mac": d.mac_address,
                "band": d.band,
                "is_blocked": d.is_blocked,
                "last_active": d.last_active
            }
            for d in devices
        ]
    }

# 3. Get Tickets
@app.get("/api/v1/tickets")
def get_tickets(customer_id: Optional[str] = "1224 8891 0341", db: Session = Depends(get_db)):
    tickets = db.query(Ticket).filter(Ticket.customer_id == customer_id).order_by(Ticket.id.desc()).all()
    return [
        {
            "id": t.id,
            "ticket_number": t.ticket_number,
            "title": t.title,
            "category": t.category,
            "priority": t.priority,
            "status": t.status,
            "current_step": t.current_step,
            "eta": t.eta,
            "technician_name": t.technician_name,
            "technician_phone": t.technician_phone,
            "diagnostic_summary": t.diagnostic_summary,
            "created_at": t.created_at.strftime("%d %b %Y, %H:%M WIB") if t.created_at else "Hari ini"
        }
        for t in tickets
    ]

# 4. Create Ticket Manually
@app.post("/api/v1/tickets")
def create_ticket(req: CreateTicketRequest, db: Session = Depends(get_db)):
    rand_num = random.randint(10000, 99999)
    ticket_num = f"#IN-{rand_num}"

    ticket = Ticket(
        ticket_number=ticket_num,
        customer_id=req.customer_id,
        title=req.title,
        category=req.category,
        priority=req.priority,
        status="Dalam Proses",
        current_step=1,
        eta="Maks. 3 Jam Hari Ini",
        technician_name="Tim Teknisi Lapangan",
        technician_phone="6281234567890",
        diagnostic_summary=req.diagnostic_summary
    )
    db.add(ticket)
    db.commit()
    db.refresh(ticket)
    
    return {
        "status": "SUCCESS",
        "ticket": {
            "id": ticket.id,
            "ticket_number": ticket.ticket_number,
            "title": ticket.title,
            "status": ticket.status,
            "current_step": ticket.current_step
        }
    }

# 5. Update Ticket Stepper (Step 1-4)
@app.patch("/api/v1/tickets/{ticket_id}/step")
def update_ticket_step(ticket_id: int, req: StepUpdateRequest, db: Session = Depends(get_db)):
    ticket = db.query(Ticket).filter(Ticket.id == ticket_id).first()
    if not ticket:
        raise HTTPException(status_code=404, detail="Tiket tidak ditemukan")

    ticket.current_step = req.step
    if req.step >= 4:
        ticket.status = "Selesai"
        ticket.eta = "Selesai Ditangani"
    else:
        ticket.status = "Dalam Proses"

    db.commit()
    db.refresh(ticket)
    return {"status": "SUCCESS", "current_step": ticket.current_step, "ticket_status": ticket.status}

# 5b. Reset Tickets (Empty for Live Demo)
@app.post("/api/v1/tickets/reset")
@app.get("/api/v1/tickets/reset")
def reset_tickets(db: Session = Depends(get_db)):
    deleted = db.query(Ticket).delete()
    db.commit()
    return {"status": "SUCCESS", "message": f"{deleted} tiket berhasil direset (riwayat kosong)."}

# 6. Diagnose Issue (NLP + Real DB Ticket Creation)
@app.post("/api/v1/diagnose", response_model=ActionResponse)
def diagnose_issue(request: DiagnoseRequest, db: Session = Depends(get_db)):
    query = request.text.strip().lower()
    if not query:
        raise HTTPException(status_code=400, detail="Teks keluhan tidak boleh kosong")

    vec = vectorizer.transform([query])
    probs = model.predict_proba(vec)[0]
    best_idx = probs.argmax()
    predicted_cat = model.classes_[best_idx]
    confidence = float(probs[best_idx])
    
    rule = DIAGNOSTIC_RULES.get(predicted_cat, DIAGNOSTIC_RULES["GENERAL_INQUIRY"])
    ticket_payload = rule["default_ticket"]

    # If action is CREATE_TICKET, automatically persist to real DB!
    if rule["action_type"] == "CREATE_TICKET":
        rand_num = random.randint(88000, 88999)
        real_ticket_num = f"#IN-{rand_num}"

        new_ticket = Ticket(
            ticket_number=real_ticket_num,
            customer_id=request.customer_id or "1224 8891 0341",
            title=rule["default_ticket"]["title"],
            category=rule["default_ticket"]["category"],
            priority="Tinggi",
            status="Dalam Proses",
            current_step=1,
            eta="Maks. 3 Jam Hari Ini",
            technician_name="Bambang S.",
            technician_phone="6281234567890",
            diagnostic_summary=f"Redaman optik mencapai -32.5 dBm. Terdeteksi via INDICARE NLP Engine (Akurasi: {round(confidence * 100, 1)}%).",
            created_at=get_wib_now()
        )
        db.add(new_ticket)
        db.commit()
        db.refresh(new_ticket)

        ticket_payload = {
            "ticket_number": new_ticket.ticket_number,
            "title": new_ticket.title,
            "category": new_ticket.category,
            "priority": new_ticket.priority,
            "eta": new_ticket.eta,
            "technician_name": new_ticket.technician_name,
            "technician_phone": new_ticket.technician_phone,
            "diagnostic_summary": new_ticket.diagnostic_summary
        }

    return ActionResponse(
        category=predicted_cat,
        confidence=round(confidence, 4),
        severity=rule["severity"],
        title=rule["title"],
        action_type=rule["action_type"],
        message=rule["message"],
        recommended_steps=rule["steps"],
        ticket_data=ticket_payload
    )

# 7. Remote Modem Reboot
@app.post("/api/v1/modem/reboot")
def reboot_modem(customer_id: str = "1224 8891 0341", db: Session = Depends(get_db)):
    user = db.query(User).filter(User.customer_id == customer_id).first()
    if user:
        user.ont_status = "REBOOTED"
        user.last_reboot_at = datetime.utcnow()
        db.commit()
    return {"status": "SUCCESS", "message": "Perintah soft-reboot TR-069 berhasil dikirim ke modem ONT"}

# 8. Settle Billing
@app.post("/api/v1/billing/pay")
def pay_bill(customer_id: str = "1224 8891 0341", db: Session = Depends(get_db)):
    user = db.query(User).filter(User.customer_id == customer_id).first()
    if user:
        user.billing_status = "LUNAS"
        user.ont_status = "NORMAL"
        db.commit()
    return {"status": "SUCCESS", "message": "Pembayaran berhasil, isolir layanan telah dibuka"}

# 9. Toggle Device Block
@app.post("/api/v1/devices/{device_id}/toggle-block")
def toggle_device_block(device_id: int, db: Session = Depends(get_db)):
    dev = db.query(Device).filter(Device.id == device_id).first()
    if not dev:
        raise HTTPException(status_code=404, detail="Perangkat tidak ditemukan")
    dev.is_blocked = not dev.is_blocked
    db.commit()
    return {"status": "SUCCESS", "device_name": dev.device_name, "is_blocked": dev.is_blocked}

# 10. Mount Flutter Web Frontend (Static Files)
if os.path.exists(WEB_DIR):
    app.mount("/", StaticFiles(directory=WEB_DIR, html=True), name="static_web")

if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8000, reload=True)
