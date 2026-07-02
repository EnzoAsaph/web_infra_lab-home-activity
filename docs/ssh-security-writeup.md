# SSH Security: Authentication & Session Encryption

## 1. Asymmetric Cryptography — How SSH Authenticates You

SSH uses **public-key (asymmetric) cryptography** to prove your identity to a server without ever sending a password or secret over the network.

**How it works:**

1. You generate a **key pair**: a private key (kept secret, stays on your machine) and a public key (safe to share, copied to the server).
2. The public key is placed in `~/.ssh/authorized_keys` on the server. This tells the server "anyone who can prove they hold the matching private key is allowed in."
3. When you connect, the server doesn't ask for the private key itself — it sends a challenge. Your SSH client uses the private key to sign that challenge (or, in modern SSH, to sign the exchange transcript), and sends the signature back.
4. The server uses the public key it already has on file to verify the signature. If it checks out, the server knows you hold the private key — without the private key ever leaving your machine or crossing the network.

**Why this is stronger than a password:**
- The private key never travels over the network, so it can't be sniffed, phished, or intercepted in transit.
- Keys are effectively impossible to brute-force (a modern RSA/Ed25519 key has far more entropy than any human-chosen password).
- Compromising the server's `authorized_keys` file only exposes *public* keys, which are useless without the matching private key.
- The private key itself can be further protected with a passphrase and stored in an agent, adding a second local layer of defense.

This asymmetric exchange only happens for **authentication**. Once the server confirms who you are, SSH switches to a different, faster kind of cryptography for the actual data flowing back and forth — which is where symmetric encryption comes in.

## 2. Symmetric Cryptography — How SSH Secures the Session

Asymmetric crypto (RSA, Ed25519, ECDSA) is computationally expensive, so SSH doesn't use it to encrypt the whole session. Instead, right at the start of the connection, the client and server run a **Diffie-Hellman key exchange** to jointly derive a **shared secret** — without ever transmitting that secret itself over the wire.

That shared secret becomes a **symmetric session key**, and from that point on SSH uses fast symmetric ciphers (e.g. `AES-256-GCM`, `ChaCha20-Poly1305`) to encrypt every byte of the session: commands you type, file transfers, output you see. Both sides use the *same* key to encrypt and decrypt, which is why it's "symmetric" — and why it's dramatically faster than asymmetric encryption for bulk data.

**Why split the work this way:**
- Asymmetric crypto proves identity and safely negotiates a secret, but it's slow for large amounts of data.
- Symmetric crypto is fast and efficient for encrypting the ongoing stream of traffic, but on its own it needs a way to safely agree on a shared key first — which is exactly what the Diffie-Hellman exchange (backed by the asymmetric host/user keys) provides.
- SSH also negotiates a MAC (message authentication code) algorithm alongside the cipher, so the session is protected against tampering, not just eavesdropping.
- A **new symmetric session key is generated for every connection** (and periodically re-keyed on long sessions), so even if one session's key were somehow compromised, past and future sessions stay safe.

**In short:** SSH uses asymmetric crypto once, at the start, to authenticate and safely agree on a secret — then hands off to symmetric crypto for the fast, ongoing encryption of the actual session.
