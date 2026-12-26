"""Compatibility patches for FakeNet-NG 3.5 on current Nixpkgs.

Keep TLS output out of the immutable Nix store and use maintained Python
TLS/certificate APIs. The upstream networking and diversion code is untouched.
"""
from pathlib import Path


def replace(path, before, after):
    path = Path(path)
    text = path.read_text()
    if before not in text:
        raise RuntimeError(f"expected source did not match: {path}")
    path.write_text(text.replace(before, after, 1))


base = Path("fakenet/listeners")
for name in ("RawListener", "SMTPListener", "POPListener"):
    path = base / (name + ".py")
    old = (
        "self.server.socket = ssl.wrap_socket(self.server.socket, "
        "keyfile=keyfile_path, certfile=certfile_path, server_side=True, ciphers='RSA')"
        if name == "RawListener"
        else "self.server.socket = ssl.wrap_socket(self.server.socket, "
        "keyfile='privkey.pem', certfile='server.pem', server_side=True, ciphers='RSA')"
    )
    replace(path, old, """ctx = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
            ctx.set_ciphers('RSA')
            ctx.load_cert_chain(certfile=certfile_path, keyfile=keyfile_path)
            self.server.socket = ctx.wrap_socket(self.server.socket, server_side=True)""")

path = base / "ssl_utils/__init__.py"
replace(path, "from OpenSSL import crypto", """from OpenSSL import crypto
import tempfile
import hashlib
from datetime import datetime, timedelta, timezone
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.x509.oid import NameOID""")
replace(path, """cert_dir = self.abs_config_path(self.config.get('cert_dir', None))
        if cert_dir is None:
            raise RuntimeError("cert_dir key is not specified in config")

        if not os.path.isdir(cert_dir):
            os.makedirs(cert_dir)""", """# Generated files cannot live in the read-only Nix store. Use a
        # unique directory, also avoiding deleting a user-provided parent.
        requested = self.config.get('cert_dir', 'configs/temp_certs')
        parent = None
        if requested and requested != 'configs/temp_certs':
            parent = os.path.abspath(requested)
            os.makedirs(parent, exist_ok=True)
        self.config['cert_dir'] = tempfile.mkdtemp(prefix='fakenet-certs-', dir=parent)""")

text = path.read_text()
start = text.index("    def create_cert(")
end = text.index("    def sni_callback(", start)
text = text[:start] + '''    def create_cert(self, cn, ca_cert=None, ca_key=None, cert_dir=None):
        cert_dir = os.path.abspath(cert_dir or self.config['cert_dir'])
        # A client-provided SNI name must never be treated as a filesystem path.
        safe_name = hashlib.sha256(cn.encode("utf-8")).hexdigest()
        cert_file = os.path.join(cert_dir, safe_name + ".crt")
        key_file = os.path.join(cert_dir, safe_name + ".key")
        if os.path.exists(cert_file) and os.path.exists(key_file):
            return cert_file, key_file
        key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
        subject = x509.Name([
            x509.NameAttribute(NameOID.COUNTRY_NAME, "US"),
            x509.NameAttribute(NameOID.COMMON_NAME, cn),
        ])
        is_ca = ca_cert is None or ca_key is None
        if is_ca:
            issuer = subject
            signing_key = key
        else:
            with open(ca_cert, "rb") as stream:
                issuer = x509.load_pem_x509_certificate(stream.read()).subject
            with open(ca_key, "rb") as stream:
                signing_key = serialization.load_pem_private_key(stream.read(), password=None)
        now = datetime.now(timezone.utc)
        builder = (x509.CertificateBuilder().subject_name(subject).issuer_name(issuer)
                   .public_key(key.public_key()).serial_number(x509.random_serial_number())
                   .not_valid_before(now - timedelta(minutes=1))
                   .not_valid_after(now + timedelta(days=300))
                   .add_extension(x509.BasicConstraints(ca=is_ca, path_length=None), critical=True))
        if not is_ca:
            builder = builder.add_extension(x509.SubjectAlternativeName([x509.DNSName(cn)]), critical=False)
        cert = builder.sign(signing_key, hashes.SHA256())
        Path(cert_file).write_bytes(cert.public_bytes(serialization.Encoding.PEM))
        fd = os.open(key_file, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
        with os.fdopen(fd, "wb") as stream:
            stream.write(key.private_bytes(serialization.Encoding.PEM,
                                           serialization.PrivateFormat.TraditionalOpenSSL,
                                           serialization.NoEncryption()))
        return cert_file, key_file

''' + text[end:]
path.write_text(text)
