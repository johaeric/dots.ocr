#!/usr/bin/env python3.11
"""Highlight a bounding box on a PDF page.

Usage:
    python highlight.py <pdf_path> <page_no> <x1> <y1> <x2> <y2> [--out highlight.png]

Example:
    python highlight.py "annual_report.pdf" 0 507 712 1164 777
"""

import argparse
import fitz
from PIL import Image, ImageDraw


def highlight(pdf_path, page_no, bbox, out_path="highlight.png", dpi=200):
    doc = fitz.open(pdf_path)
    page = doc[page_no]
    mat = fitz.Matrix(dpi / 72, dpi / 72)
    pm = page.get_pixmap(matrix=mat, alpha=False)
    img = Image.frombytes("RGB", (pm.width, pm.height), pm.samples)

    x1, y1, x2, y2 = bbox
    draw = ImageDraw.Draw(img, "RGBA")
    draw.rectangle([x1, y1, x2, y2], fill=(255, 255, 0, 80), outline=(255, 180, 0, 255), width=3)

    img.save(out_path)
    print(f"Saved → {out_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Highlight a bbox on a PDF page")
    parser.add_argument("pdf_path", help="Path to the PDF file")
    parser.add_argument("page_no", type=int, help="0-indexed page number")
    parser.add_argument("bbox", type=int, nargs=4, metavar=("x1", "y1", "x2", "y2"),
                        help="Bounding box coordinates from OCR JSON")
    parser.add_argument("--out", default="highlight.png", help="Output image path")
    parser.add_argument("--dpi", type=int, default=200, help="DPI (must match parser, default 200)")
    args = parser.parse_args()

    highlight(args.pdf_path, args.page_no, args.bbox, args.out, args.dpi)
