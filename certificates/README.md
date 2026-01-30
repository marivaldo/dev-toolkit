# Certificates - Digital Certificate Scripts

Scripts for handling digital certificates (A1, SSL, etc).

---

## pfx-to-crt-key.sh

Converts PFX (PKCS#12) file to certificate (.crt) and private key (.key).

### When to use

- When you have an A1 certificate in .pfx format and need separate files
- To configure certificates on web servers (Apache, Nginx)
- For use with libraries that require separate .crt and .key files
- For API integrations that require certificates (e.g., NFe, NFSe, payment gateways)

### Usage

```bash
# Basic - generates .crt and .key (encrypted)
bash ~/Projects/own/dev-toolkit/certificates/pfx-to-crt-key.sh ~/certificate.pfx

# With decrypted key (for servers that don't support encrypted keys)
bash ~/Projects/own/dev-toolkit/certificates/pfx-to-crt-key.sh ~/certificate.pfx --decrypt-key
```

### Practical example

```bash
# Convert company certificate
bash ~/Projects/own/dev-toolkit/certificates/pfx-to-crt-key.sh ~/18252546000103.pfx

# Output:
# - ~/18252546000103.crt (certificate)
# - ~/18252546000103.key (encrypted private key)
```

### Generated files

| File | Description |
|------|-------------|
| `*.crt` | Public certificate (can be shared) |
| `*.key` | Encrypted private key (password protected) |
| `*_decrypted.key` | Unencrypted private key (use with caution!) |

### Security notes

- **Never share .key files** - they contain your private key
- The decrypted key (`*_decrypted.key`) should be protected with restricted permissions:
  ```bash
  chmod 600 ~/certificate_decrypted.key
  ```
- Keep a secure backup of the original .pfx file

### Requirements

- `openssl` installed on the system

### Equivalent commands (manual)

If you prefer to run manually:

```bash
# Extract certificate
openssl pkcs12 -in certificate.pfx -clcerts -nokeys -out certificate.crt

# Extract private key (encrypted)
openssl pkcs12 -in certificate.pfx -nocerts -out certificate.key

# Remove encryption from key (optional)
openssl rsa -in certificate.key -out certificate_decrypted.key
```

---

**Created:** 2026-01-29
