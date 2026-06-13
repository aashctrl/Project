# Install if not already installed
# pip install mysql-connector-python

import pandas as pd
import mysql.connector

# ── 1. Connect to MySQL ──────────────────────────────────────
conn = mysql.connector.connect(
    host="localhost",
    user="root",           # change if different
    password="Aashi#2126",  # your MySQL password
    database="retail_db"
)
cursor = conn.cursor()
print("Connected to MySQL ")

# ── 2. Load CSVs ─────────────────────────────────────────────
trxn = pd.read_csv('Retail_Data_Transactions.csv')
resp = pd.read_csv('Retail_Data_Response.csv')
print(f"Transactions: {len(trxn)} rows | Response: {len(resp)} rows")

# ── 3. Insert into transactions table ────────────────────────
trxn_query = "INSERT INTO transactions (customer_id, trans_date, tran_amount) VALUES (%s, %s, %s)"
trxn_data = list(trxn.itertuples(index=False, name=None))
cursor.executemany(trxn_query, trxn_data)
print(f"Transactions inserted: {cursor.rowcount} rows")

# ── 4. Insert into response table ────────────────────────────
resp_query = "INSERT INTO response (customer_id, response) VALUES (%s, %s)"
resp_data = list(resp.itertuples(index=False, name=None))
cursor.executemany(resp_query, resp_data)
print(f"Response inserted: {cursor.rowcount} rows")

# ── 5. Populate retail_master ─────────────────────────────────
master_query = """
    INSERT INTO retail_master (customer_id, trans_date, tran_amount, response)
    SELECT
        t.customer_id,
        STR_TO_DATE(t.trans_date, '%d-%b-%y'),
        t.tran_amount,
        r.response
    FROM transactions t
    INNER JOIN response r ON t.customer_id = r.customer_id
    WHERE t.tran_amount > 0
"""
cursor.execute(master_query)
print(f"retail_master populated: {cursor.rowcount} rows")

# ── 6. Commit & close ─────────────────────────────────────────
conn.commit()
cursor.close()
conn.close()
print("\nAll done! Database is ready.")