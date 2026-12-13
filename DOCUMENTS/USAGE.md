# 💻 Developer Usage & Integration

The database is a normal SQL Server schema, so any client that speaks T-SQL works:
Prisma, EF Core, Dapper, node-mssql, pyodbc, Go `database/sql`, and so on.

## Connection settings

Start the stack with `./scripts/restore.ps1` (or `restore.sh`) and read the password
from `.env`.

```text
Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;Encrypt=True
```

For a locally installed SQL Server, replace the server with `localhost` or
`localhost\SQLEXPRESS` and use Windows authentication if configured.

> **Do not ship `sa`.** For anything beyond local development create a dedicated login:

```sql
CREATE LOGIN app_user WITH PASSWORD = '<strong-password>';
CREATE USER app_user FOR LOGIN app_user;
ALTER ROLE db_datareader ADD MEMBER app_user;
ALTER ROLE db_datawriter ADD MEMBER app_user;
GRANT EXECUTE ON dbo.Create_User TO app_user;
```

---

## ORMs and drivers

### Prisma (Node.js / TypeScript)

```bash
npx prisma init --datasource-provider sqlserver
```

`.env`:

```dotenv
DATABASE_URL="sqlserver://localhost:1433;database=SocialMediaDB;user=sa;password=<from .env>;encrypt=true;trustServerCertificate=true"
```

```bash
npx prisma db pull      # generate models from the existing schema
npx prisma generate
```

```typescript
const feed = await prisma.content.findMany({
  where: { user_id: 42 },
  orderBy: { creation_date: 'desc' },
  take: 20
});
```

Prisma lowercases and renames identifiers; check the generated model names before
writing queries.

### EF Core (.NET)

```bash
dotnet ef dbcontext scaffold \
  "Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;Encrypt=True" \
  Microsoft.EntityFrameworkCore.SqlServer -o Models
```

### node-mssql

```javascript
import sql from 'mssql';

const pool = await sql.connect({
  server: 'localhost',
  port: 1433,
  database: 'SocialMediaDB',
  user: 'sa',
  password: process.env.MSSQL_SA_PASSWORD,
  options: { encrypt: true, trustServerCertificate: true }
});

const result = await pool.request()
  .input('userId', sql.Int, 42)
  .query('SELECT TOP (20) * FROM dbo.Content WHERE User_ID = @userId ORDER BY Creation_Date DESC');
```

### Python (pyodbc)

```python
import pyodbc

connection = pyodbc.connect(
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost,1433;DATABASE=SocialMediaDB;UID=sa;PWD=<from .env>;"
    "Encrypt=yes;TrustServerCertificate=yes;"
)
```

---

## Common queries

### Home feed (own posts + followed users)

```sql
SELECT TOP (20)
       c.ID, c.User_ID, c.Type, c.Title, c.Content_URL, c.Creation_Date
FROM dbo.Content AS c
WHERE c.User_ID = @userId
   OR EXISTS (
        SELECT 1
        FROM dbo.Follow AS f
        WHERE f.Follower_User_ID = @userId
          AND f.Following_User_ID = c.User_ID
          AND f.Follow_Status = 1
   )
ORDER BY c.Creation_Date DESC;
```

### Comments with author names

```sql
SELECT cm.ID, cm.User_ID, cu.Username, cm.Reply_Comment_ID,
       cm.Content_ID, cm.Comment_Date
FROM dbo.Comment AS cm
JOIN dbo.Customer AS cu ON cu.ID = cm.User_ID
WHERE cm.Content_ID = @contentId
ORDER BY cm.Comment_Date;
```

### Unread notifications

```sql
SELECT TOP (50) *
FROM dbo.Notification
WHERE User_ID = @userId
  AND ISNULL(Read_Status, 0) = 0
ORDER BY Notification_Date DESC;
```

### Bookmarks (migration 001)

```sql
SELECT b.ID, b.Content_ID, b.Collection_ID, b.Created_At, c.Title
FROM dbo.Bookmark AS b
JOIN dbo.Content AS c ON c.ID = b.Content_ID
WHERE b.User_ID = @userId
ORDER BY b.Created_At DESC;
```

### Active stories (migration 002)

```sql
SELECT s.*
FROM dbo.Story AS s
WHERE s.User_ID = @userId
  AND s.Expires_At > GETDATE()
  AND s.Is_Archived = 0
ORDER BY s.Created_At DESC;
```

### Poll results (migration 003)

```sql
SELECT o.ID,
       o.Option_Text,
       o.Vote_Count,
       CAST(100.0 * o.Vote_Count / NULLIF(SUM(o.Vote_Count) OVER (), 0) AS DECIMAL(5, 2)) AS Percentage
FROM dbo.Poll_Option AS o
WHERE o.Poll_ID = @pollId
ORDER BY o.Display_Order, o.ID;
```

### Mentions for a user (migration 004)

```sql
SELECT m.ID, m.Content_ID, m.Comment_ID, m.Message_ID, m.Created_At
FROM dbo.Mention AS m
WHERE m.Mentioned_User_ID = @userId
ORDER BY m.Created_At DESC;
```

### Media renditions for a post (migration 005)

```sql
SELECT m.ID, m.Media_Type, v.Variant, v.Format, v.URL, v.Width, v.Height
FROM dbo.Media AS m
JOIN dbo.Media_Variant AS v ON v.Media_ID = m.ID
WHERE m.Content_ID = @contentId
ORDER BY v.Variant, v.Format;
```

---

## Write examples

### Bookmark a post

```sql
INSERT dbo.Bookmark (User_ID, Content_ID, Collection_ID, Note)
VALUES (@userId, @contentId, @collectionId, NULL);
```

The unique constraint on `(User_ID, Content_ID)` makes this idempotent when wrapped in
`IF NOT EXISTS`.

### Create a poll with options

```sql
BEGIN TRANSACTION;

INSERT dbo.Poll (Content_ID, User_ID, Question, Is_Multiple_Choice, Ends_At)
VALUES (@contentId, @userId, @question, 0, DATEADD(DAY, 1, GETDATE()));

DECLARE @pollId INT = SCOPE_IDENTITY();

INSERT dbo.Poll_Option (Poll_ID, Option_Text, Display_Order) VALUES
(@pollId, @option1, 0),
(@pollId, @option2, 1),
(@pollId, @option3, 2);

COMMIT;
```

### Vote once per option

```sql
INSERT dbo.Poll_Vote (Poll_ID, Option_ID, User_ID)
VALUES (@pollId, @optionId, @userId);

UPDATE dbo.Poll_Option
SET Vote_Count = Vote_Count + 1
WHERE ID = @optionId;
```

The unique constraint `(Option_ID, User_ID)` prevents double voting on the same option.
For single-choice polls, check that the user has no existing vote in that poll first.

### Register a user

Use the repaired procedure and pass a password hash, never plaintext:

```sql
DECLARE @ok BIT, @uid INT;
EXEC dbo.Create_User
  @Procedure_Result = @ok OUTPUT,
  @Customer_Settings_Logs_Location_ID = 1,
  @Settings_Logs_Algorithm_Analytics_User_ID = @uid OUTPUT,
  @Customer_Username = 'ada',
  @Customer_Password = '<argon2id-hash>',
  @Customer_Email = 'ada@example.com',
  @Customer_Phone = 1234567890,
  @Customer_Name = 'Ada',
  @Customer_Surname = 'Lovelace',
  @Customer_Birthday = '1990-01-01',
  @Customer_Gender = 0,
  @Customer_Biography = 'Analytical engines',
  @Settings_Language_ID = 1,
  @Logs_Event_Type = 'Registration',
  @Logs_IP_Address = '127.0.0.1',
  @Logs_Operating_System = 'Windows',
  @Logs_Login_Method = 'Email Password',
  @Algorithm_Type = 'Sorting',
  @Algorithm_Name = 'Default',
  @Algorithm_Description = 'Default ranking';
```

---

## Migrations

`scripts/restore.ps1` and `scripts/restore.sh` apply all migrations automatically.

Manually against a running container:

```bash
docker exec -i social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -x -d SocialMediaDB \
  -i /var/opt/mssql/restore/migrations/MIGRATIONS/001_bookmarks.sql
```

Apply files in numeric order. They are idempotent, so a retry is safe. See
[MIGRATIONS/README.md](../MIGRATIONS/README.md).

---

## Backup and restore

Create a backup inside the container and copy it out:

```bash
docker exec social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C \
  -Q "BACKUP DATABASE SocialMediaDB TO DISK = '/var/opt/mssql/backup/SocialMediaDB.bak' WITH INIT"

docker cp social-media-db:/var/opt/mssql/backup/SocialMediaDB.bak .
```

Restore it into a fresh database:

```sql
RESTORE DATABASE SocialMediaDB_Restored
FROM DISK = '/var/opt/mssql/backup/SocialMediaDB.bak'
WITH MOVE 'SocialMediaDB' TO '/var/opt/mssql/data/SocialMediaDB_Restored.mdf',
     MOVE 'SocialMediaDB_log' TO '/var/opt/mssql/data/SocialMediaDB_Restored_log.ldf',
     RECOVERY;
```

Copy a host backup into the container first with `docker cp`.

---

## Reset the demo

```bash
docker compose down -v
./scripts/restore.ps1
```

This deletes the volume and rebuilds 35 tables, 560 customers and all migrations.

---

## Next steps

- [INSTALLATION.md](INSTALLATION.md) — Docker, SSMS and manual setup
- [DATABASE.md](DATABASE.md) — every table, column and relationship
- [FEATURES.md](FEATURES.md) — feature map and known limitations
- [ERD.md](../DIAGRAMS/ERD.md) — full diagram
