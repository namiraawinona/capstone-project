import os
from datetime import datetime, timezone, timedelta
from sqlalchemy import create_engine, Column, Integer, String, Float, Boolean, DateTime, Text, ForeignKey
from sqlalchemy.orm import declarative_base, sessionmaker, relationship

WIB = timezone(timedelta(hours=7))

def get_wib_now():
    return datetime.utcnow() + timedelta(hours=7)

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "indihome.db")
DATABASE_URL = f"sqlite:///{DB_PATH}"

engine = create_engine(DATABASE_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    customer_id = Column(String(50), unique=True, index=True, nullable=False) # '1224 8891 0341'
    name = Column(String(100), nullable=False) # 'Namira Winona'
    password = Column(String(100), nullable=False) # 'password123'
    package_name = Column(String(150), default="IndiHome 100 Mbps + Disney+")
    package_speed = Column(String(50), default="100 Mbps")
    billing_amount = Column(Integer, default=385000)
    billing_status = Column(String(50), default="BELUM_LUNAS") # 'LUNAS' / 'BELUM_LUNAS'
    billing_due_date = Column(String(50), default="20 November 2026")
    modem_ip = Column(String(50), default="192.168.1.1")
    ssid_name = Column(String(100), default="IndiHome-Fiber-5G-Namira")
    ont_status = Column(String(50), default="NORMAL") # 'NORMAL', 'REBOOTING', 'REBOOTED', 'FAULT'
    optical_rx_power = Column(Float, default=-21.5) # dBm (-18 s/d -24 is normal)
    last_reboot_at = Column(DateTime, nullable=True)

    tickets = relationship("Ticket", back_populates="user", cascade="all, delete-orphan")
    devices = relationship("Device", back_populates="user", cascade="all, delete-orphan")

class Ticket(Base):
    __tablename__ = "tickets"

    id = Column(Integer, primary_key=True, index=True)
    ticket_number = Column(String(50), unique=True, index=True, nullable=False) # '#IN-88910'
    customer_id = Column(String(50), ForeignKey("users.customer_id"), nullable=False)
    title = Column(String(200), nullable=False)
    category = Column(String(100), default="Jaringan Fisik")
    priority = Column(String(50), default="Tinggi") # 'Tinggi', 'Sedang', 'Rendah'
    status = Column(String(50), default="Dalam Proses") # 'Dalam Proses', 'Selesai'
    current_step = Column(Integer, default=1) # 1: Diterbitkan, 2: Teknisi Ditugaskan, 3: Penanganan, 4: Selesai
    eta = Column(String(100), default="Maks. 3 Jam Hari Ini")
    technician_name = Column(String(100), default="Bambang S.")
    technician_phone = Column(String(50), default="6281234567890")
    diagnostic_summary = Column(Text, default="Terdeteksi redaman optik tinggi atau kendala sistem.")
    created_at = Column(DateTime, default=get_wib_now)

    user = relationship("User", back_populates="tickets")

class Device(Base):
    __tablename__ = "devices"

    id = Column(Integer, primary_key=True, index=True)
    customer_id = Column(String(50), ForeignKey("users.customer_id"), nullable=False)
    device_name = Column(String(100), nullable=False)
    device_type = Column(String(50), default="smartphone") # 'smartphone', 'laptop', 'tv', 'generic'
    ip_address = Column(String(50), nullable=False)
    mac_address = Column(String(50), nullable=False)
    band = Column(String(50), default="5GHz") # '5GHz', '2.4GHz', 'LAN'
    is_blocked = Column(Boolean, default=False)
    last_active = Column(String(50), default="Aktif sekarang")

    user = relationship("User", back_populates="devices")

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def init_db():
    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        # Seed default user if not exists
        user = db.query(User).filter(User.customer_id == "1224 8891 0341").first()
        if not user:
            user = User(
                customer_id="1224 8891 0341",
                name="Namira Winona",
                password="password123",
                package_name="IndiHome Fiber 100 Mbps + Disney+",
                package_speed="100 Mbps",
                billing_amount=385000,
                billing_status="BELUM_LUNAS",
                billing_due_date="20 November 2026",
                modem_ip="192.168.1.1",
                ssid_name="IndiHome-Fiber-5G-Namira",
                ont_status="NORMAL",
                optical_rx_power=-21.5
            )
            db.add(user)
            db.commit()
            db.refresh(user)

            # Seed initial devices
            devices = [
                Device(customer_id=user.customer_id, device_name="iPhone 15 Pro (Namira)", device_type="smartphone", ip_address="192.168.1.12", mac_address="A4:C3:F0:8A:12:44", band="5GHz"),
                Device(customer_id=user.customer_id, device_name="MacBook Pro M3", device_type="laptop", ip_address="192.168.1.15", mac_address="3C:22:FB:41:99:10", band="5GHz"),
                Device(customer_id=user.customer_id, device_name="Samsung Smart TV 55\"", device_type="tv", ip_address="192.168.1.20", mac_address="D8:50:E6:AA:32:01", band="5GHz"),
                Device(customer_id=user.customer_id, device_name="iPad Air Gen 5", device_type="smartphone", ip_address="192.168.1.25", mac_address="F0:18:98:33:14:B2", band="2.4GHz"),
                Device(customer_id=user.customer_id, device_name="Xiaomi CCTV Ruang Tamu", device_type="generic", ip_address="192.168.1.30", mac_address="88:36:CF:7B:8E:09", band="2.4GHz"),
            ]
            db.add_all(devices)
            db.commit()
            print("Database initialized (Tickets clean and empty for live demo)!")
    finally:
        db.close()

if __name__ == "__main__":
    init_db()
