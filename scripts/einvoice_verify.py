"""تحقق مستقل من الفاتورة الموقعة (تطبيع lxml وتوقيع OpenSSL، لا كود .NET الذي بناها).

الاستعمال: python3 -I scripts/einvoice_verify.py <فاتورة.xml>...
"""
import base64
import hashlib
import subprocess
import sys
import tempfile
from pathlib import Path

from lxml import etree

NS = {
    "inv": "urn:oasis:names:specification:ubl:schema:xsd:Invoice-2",
    "cac": "urn:oasis:names:specification:ubl:schema:xsd:CommonAggregateComponents-2",
    "cbc": "urn:oasis:names:specification:ubl:schema:xsd:CommonBasicComponents-2",
    "ext": "urn:oasis:names:specification:ubl:schema:xsd:CommonExtensionComponents-2",
    "ds": "http://www.w3.org/2000/09/xmldsig#",
}


def tlv(data: bytes) -> dict[int, bytes]:
    out, i = {}, 0
    while i < len(data):
        tag, length = data[i], data[i + 1]
        out[tag] = data[i + 2:i + 2 + length]
        i += 2 + length
    return out


def check(path: Path) -> list[str]:
    problems = []
    doc = etree.parse(str(path), etree.XMLParser(resolve_entities=False, no_network=True))
    text = lambda xpath: doc.xpath(xpath, namespaces=NS)[0].text  # noqa: E731

    stripped = etree.parse(str(path), etree.XMLParser(resolve_entities=False, no_network=True))
    for xpath in ("/inv:Invoice/ext:UBLExtensions", "/inv:Invoice/cac:Signature",
                  "/inv:Invoice/cac:AdditionalDocumentReference[cbc:ID='QR']"):
        for node in stripped.xpath(xpath, namespaces=NS):
            node.getparent().remove(node)
    canonical = etree.tostring(stripped, method="c14n", exclusive=False, with_comments=False)
    digest = base64.b64encode(hashlib.sha256(canonical).digest()).decode()

    declared = text("//ds:Reference[@Id='invoiceSignedData']/ds:DigestValue")
    if digest != declared:
        problems.append(f"invoice hash: computed {digest}, declared {declared}")

    qr = tlv(base64.b64decode(text("//cac:AdditionalDocumentReference[cbc:ID='QR']//cbc:EmbeddedDocumentBinaryObject")))
    if sorted(qr) != list(range(1, 10)):
        problems.append(f"QR tags: {sorted(qr)}")
    if qr.get(6, b"").decode() != digest:
        problems.append("QR tag 6 is not the invoice hash")
    if qr.get(4, b"").decode() != text("//cac:LegalMonetaryTotal/cbc:PayableAmount"):
        problems.append("QR tag 4 is not the payable amount")

    with tempfile.TemporaryDirectory() as tmp:
        tmpdir = Path(tmp)
        cert = base64.b64decode(text("//ds:X509Certificate"))
        (tmpdir / "cert.der").write_bytes(cert)
        (tmpdir / "hash.bin").write_bytes(base64.b64decode(digest))
        (tmpdir / "sig.der").write_bytes(base64.b64decode(text("//ds:SignatureValue")))
        subprocess.run(["openssl", "x509", "-inform", "DER", "-in", tmpdir / "cert.der", "-pubkey", "-noout", "-out", tmpdir / "pub.pem"],
                       check=True)
        curve = subprocess.run(["openssl", "pkey", "-pubin", "-in", tmpdir / "pub.pem", "-text", "-noout"],
                               check=True, capture_output=True, text=True).stdout
        if "secp256k1" not in curve:
            problems.append("certificate key is not on secp256k1")
        verified = subprocess.run(["openssl", "dgst", "-sha256", "-verify", tmpdir / "pub.pem", "-signature", tmpdir / "sig.der",
                                   tmpdir / "hash.bin"], capture_output=True, text=True)
        if verified.returncode != 0:
            problems.append("ECDSA signature does not verify: " + verified.stdout + verified.stderr)
        spki = subprocess.run(["openssl", "pkey", "-pubin", "-in", tmpdir / "pub.pem", "-outform", "DER"], check=True, capture_output=True).stdout
        if qr.get(8) != spki:
            problems.append("QR tag 8 is not the certificate's public key")
    return problems


def main() -> int:
    failed = False
    for name in sys.argv[1:]:
        problems = check(Path(name))
        print(("OK    " if not problems else "FAIL  ") + name)
        for p in problems:
            print("      " + p)
        failed |= bool(problems)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
