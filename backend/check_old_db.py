from sqlalchemy import create_engine, text

e = create_engine("postgresql+psycopg://postgres:OLD_PASSWORD@localhost:5432/winglabs")
with e.connect() as c:
    rows = c.execute(text("select id, email, full_name from users order by id")).all()
    print(len(rows), "users in OLD database")
    for r in rows:
        print(" ", r)
