# Security Policy

`SocialMediaDB` enforces defense-in-depth at the database layer while remaining honest about controls that belong in the application or infrastructure tier.

## Built-In Database Protections

1. **Password Hashing Column (`015`):** `Customer.Password_Hash` (`varchar(255)`) accommodates Argon2id, scrypt, and bcrypt hashes. Hash passwords in the application tier before invoking `dbo.Create_User` — never store plaintext secrets.
2. **Dynamic Data Masking (`015`):** `Customer.Email` (`email()`), `Customer.Phone` (`partial(3, "*****", 2)`), and `User_Logs.IP_Address` (`default()`) are masked at query time. [`database/security/roles.sql`](../database/security/roles.sql) explicitly executes `DENY UNMASK TO smdb_reader;` so analytical/read-only accounts cannot read raw PII.
3. **Least-Privilege Roles (`database/security/roles.sql`):**
   - `smdb_reader`: `SELECT` on `dbo`, `UNMASK` explicitly denied.
   - `smdb_writer`: DML on `dbo`, explicitly denied writes to `dbo.Schema_Migrations`.
   - `smdb_executor`: `EXECUTE` on `dbo` stored procedures.
4. **No Payment Card Storage (`012`):** Legacy `AD.Card_*` columns were removed in favor of `AD.Payment_Token` (opaque PSP reference).
5. **Zero Committed Secrets:** `.env` is ignored by `.gitignore` and verified by `tests/test_security.py`.

## Production Deployment Checklist

- Enable **Transparent Data Encryption (TDE)** and **TLS** (`Encrypt=True;TrustServerCertificate=False`) on production SQL Server instances.
- Use **Always Encrypted** for regulated columns requiring DBA-opaque confidentiality (DDM is display obfuscation, not cryptographic isolation).
- Disable or rotate the `sa` account and connect applications solely via dedicated scoped logins.

## Reporting a Vulnerability

Please open a private GitHub Security Advisory on `beydah/mssql-social-media-db` before public disclosure.
