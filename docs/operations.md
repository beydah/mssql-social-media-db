# Setup, Usage & Operations Runbook

## 1. Local Setup (Docker)

```powershell
# Windows PowerShell
./scripts/setup.ps1
./scripts/verify.ps1
```

```bash
# macOS / Linux
./scripts/setup.sh
./scripts/verify.sh
```

| Setting | Default |
| :--- | :--- |
| Server | `localhost,1433` (override with `MSSQL_PORT` in `.env`) |
| Database | `SocialMediaDB` |
| Admin User | `sa` (password auto-generated in `.env` as `MSSQL_SA_PASSWORD`) |

## 2. Manual & Backup Setup

- **Restorable backups:** `database/backups/advanced-media.bak` (schema + `Create_User`) and `database/backups/edu-media.bak` (schema + 560 demo customers) can be restored in SSMS, then brought current by running `database/migrations/000`–`017`.
- **SQL-only execution order:** See [`database/README.md`](../database/README.md).

## 3. Calling Views & Stored Procedures

```sql
-- Active home feed with keyset pagination
EXEC dbo.sp_Get_Home_Feed @Viewer_User_ID = 1, @Page_Size = 20, @Before_Content_ID = NULL;

-- Atomic like toggle (updates dbo.Liked + dbo.Content.Like_Count)
DECLARE @liked bit;
EXEC dbo.sp_Toggle_Like @User_ID = 1, @Content_ID = 42, @Is_Liked = @liked OUTPUT;

-- Atomic follow toggle (updates dbo.Follow + Follower_Count / Following_Count)
DECLARE @following bit;
EXEC dbo.sp_Toggle_Follow @Follower_User_ID = 1, @Following_User_ID = 2, @Is_Following = @following OUTPUT;

-- Atomic direct message (handles circular Conversation <-> Message FK)
DECLARE @conv_id int, @msg_id int;
EXEC dbo.sp_Send_Direct_Message
    @Sender_User_ID = 1,
    @Recipient_User_ID = 2,
    @Type = 'txt',
    @Content_URL = 'https://cdn.example.com/dm/hello',
    @Conversation_ID = @conv_id OUTPUT,
    @Message_ID = @msg_id OUTPUT;

-- Active moderation queue ordered by priority
SELECT TOP (25) * FROM dbo.vw_Moderation_Queue ORDER BY Importance_Score DESC, Creation_Date ASC;
```

## 4. ORM & Driver Snippets

### Connection String
```text
Server=localhost,1433;Database=SocialMediaDB;User Id=social_app;Password=<strong-password>;TrustServerCertificate=True;Encrypt=True
```

### Python (`pyodbc`)
```python
import os, pyodbc

conn = pyodbc.connect(
    "DRIVER={ODBC Driver 18 for SQL Server};"
    f"SERVER=localhost,{os.getenv('MSSQL_PORT', '1433')};"
    "DATABASE=SocialMediaDB;UID=social_app;"
    f"PWD={os.environ['APP_DB_PASSWORD']};TrustServerCertificate=yes;"
)
rows = conn.cursor().execute("SELECT TOP (10) Content_ID, Author_Username, Like_Count FROM dbo.vw_Active_Feed").fetchall()
```

### Node.js (`mssql` / Prisma)
```bash
npx prisma db pull
```

## 5. Operations Runbook

- **Reset local database from scratch:**
  ```bash
  docker compose down -v
  ./scripts/setup.sh   # or ./scripts/setup.ps1
  ```
- **Regenerate schema reference & Mermaid ERDs after a migration:**
  ```bash
  python scripts/generate_docs.py
  python scripts/check_docs.py
  python -m pytest -v
  ```
- **Inspect applied migrations & checksums:**
  ```sql
  SELECT Migration, Checksum, Applied_At, Applied_By
  FROM dbo.Schema_Migrations
  ORDER BY Migration;
  ```
- **Checksum mismatch error:** Never edit a migration file that has already run. Restore the original file and add the next numbered script (`018_...sql`).
