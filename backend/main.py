import random
import resend
from datetime import datetime, timedelta
from fastapi import FastAPI, HTTPException, Depends
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import create_engine, Column, String, Integer, DateTime
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker, Session
from pydantic import BaseModel

# --- Database Setup (MySQL) ---
# Format: mysql+mysqlconnector://[user]:[password]@[host]/[database_name]
DATABASE_URL = "mysql+mysqlconnector://root:1234@localhost/group7"

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# Define your User table 
class User(Base):
    __tablename__ = "user"
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String(255), unique=True, index=True)
    password = Column(String(255))

Base.metadata.create_all(bind=engine)

app = FastAPI()

# Enable CORS for Flutter [cite: 85]
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Resend API Key [cite: 98, 128]
resend.api_key = "re_dgbyZiLq_EApasgxZnuffsp3Jp9eFCVyp"

# In-memory storage for OTPs [cite: 100]
otp_storage = {}

# --- Dependency ---
def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

# --- Models [cite: 101] ---
class LoginRequest(BaseModel):
    email: str
    password: str

class VerifyRequest(BaseModel):
    email: str
    otp_code: str

# --- Endpoints ---
@app.get("/")
async def root():
    return {"status": "Server is running", "docs": "http://127.0.0.1:8000/docs"}

@app.post("/login")
async def login(request: LoginRequest, db: Session = Depends(get_db)):
    # 1. Search for the user in MySQL [cite: 116]
    user = db.query(User).filter(User.email == request.email, User.password == request.password).first()
    
    if not user:
        raise HTTPException(status_code=401, detail="Invalid email or password")
    
    # 2. Generate 6-digit OTP [cite: 123]
    otp = str(random.randint(100000, 999999))
    otp_storage[request.email] = otp
    
    # 3. Send OTP via Resend [cite: 125, 127]
    try:
        resend.Emails.send({
            "from": "onboarding@resend.dev",
            "to": request.email,
            "subject": "Your Login OTP",
            "html": f"<strong>Hello, your OTP is: {otp}</strong>"
        })
    except Exception as e:
        print(f"Error sending email: {e}")
    
    return {"message": "User found. OTP sent to your email."}

@app.post("/verify-otp")
async def verify_otp(request: VerifyRequest):
    stored_otp = otp_storage.get(request.email)
    if stored_otp and stored_otp == request.otp_code:
        del otp_storage[request.email] # OTP verified, remove from memory [cite: 141]
        return {"message": "Login Successful!", "status": "success"}
    raise HTTPException(status_code=400, detail="Invalid or expired OTP")