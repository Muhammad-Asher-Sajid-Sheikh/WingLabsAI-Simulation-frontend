from sqlalchemy import select
from app.db.session import SessionLocal
from app.models.user import User

email = "mairaasghar181@gmail.com"
db = SessionLocal()
u = db.scalar(select(User).where(User.email == email))
print("USED - already registered" if u else "NOT USED - email is free")
if u:
    print("  id:", u.id, "| name:", u.full_name)
