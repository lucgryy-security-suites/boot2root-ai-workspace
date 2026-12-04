# Technique: Web Enumeration

> Category: Enum | Tags: dirsearch, ffuf, vhost, http
> Source: User methodology, HTB/THM experience

---

## Order of Work

1. Fingerprint the stack (headers, tech, redirects).
2. Add any hostname to `/etc/hosts`, then enumerate IP **and** hostname.
3. Brute-force directories and files with dirsearch.
4. Fuzz vhosts/subdomains with ffuf.
5. Record every hit on the target page → Web Services table.

---

## Step 1: Fingerprint

```bash
curl -s -I http://$TARGET                      # headers: Server, X-Powered-By, redirects
curl -s http://$TARGET | grep -iE 'generator|powered|login|version'
whatweb http://$TARGET                         # tech stack
```

A `301/302` to a hostname (e.g. `box.htb`) means the site only answers on that name:
```bash
echo "$TARGET box.htb" | sudo tee -a /etc/hosts
```
Then run every web tool against both `$TARGET` and the hostname — vhost routing differs.

---

## Step 2: Directory / File Brute-Force (dirsearch)

```bash
dirsearch -u http://$TARGET -o raw/${SESSION}_dirsearch.txt --format plain
```

Useful flags:
- `-e php,html,txt,bak` — extensions to append (match the stack from Step 1)
- `-x 403,404,500` — hide noise status codes
- `-r` — follow directories recursively (depth 1 by default)
- `-w <wordlist>` — custom list; dirsearch ships a good default, so `-w` is optional
- `-t 50` — threads

Recurse a hit, bigger list:
```bash
dirsearch -u http://$TARGET/admin -e php,html -r -o raw/${SESSION}_dirsearch_admin.txt --format plain
dirsearch -u http://$TARGET -w /usr/share/seclists/Discovery/Web-Content/directory-list-2.3-medium.txt \
  -o raw/${SESSION}_dirsearch_big.txt --format plain
```

Always check by hand first: `/robots.txt`, `/sitemap.xml`, `/.git/`, `/backup`, source comments.

---

## Step 3: Vhost / Subdomain Fuzzing (ffuf)

Needs a known base domain (from a cert, redirect, or the room name).

```bash
# Vhosts (same IP, Host header routing) — filter by response size once baseline known
ffuf -u http://$TARGET -H "Host: FUZZ.box.htb" \
  -w /usr/share/seclists/Discovery/DNS/subdomains-top1million-5000.txt \
  -o raw/${SESSION}_ffuf_vhost.json -fs 0

# Directories with ffuf (alternative to dirsearch)
ffuf -u http://$TARGET/FUZZ \
  -w /usr/share/seclists/Discovery/Web-Content/common.txt \
  -o raw/${SESSION}_ffuf_dir.json
```

`-fs <size>`: filter out the default-response size so only real vhosts show. Find the baseline
size from a bogus Host first, then filter it.

---

## Step 4: Record Findings

For each live path/vhost, update `wiki/targets/<name>.md` → **Web Services** table:

| URL | Tech | Notes |
|-----|------|-------|
| http://box.htb/admin | PHP login | default creds? CVE? |

Rank what you found into the Hypotheses section. Login panel + known CMS version → HIGH.

---

## Related Pages

- [[port-scanning]] — finds the web ports first
- [[privesc-linux]] — after the web foothold
