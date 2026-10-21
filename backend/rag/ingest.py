import csv
from pypdf import PdfReader
from rag.config import RAW_DIR


def load_manifest():
    """Read data/raw/manifest.csv into a list of dicts (one per document)."""
    with open(RAW_DIR / "manifest.csv", newline="", encoding="utf-8") as f:
        return list(csv.DictReader(f))


def extract_pages(doc):
    """Extract text page by page, keeping the page number for citations."""
    reader = PdfReader(RAW_DIR / doc["filename"])
    pages = []
    for i, page in enumerate(reader.pages, start=1):
        text = page.extract_text() or ""
        pages.append({"doc_id": doc["doc_id"], "page": i, "text": text})
    return pages
