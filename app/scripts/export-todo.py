#!/usr/bin/env python3
import io
import json
import re
import subprocess
import sys
import zipfile
from datetime import datetime
from pathlib import Path
from xml.sax.saxutils import escape

MAIN = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
RELS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
PACKAGE = "http://schemas.openxmlformats.org/package/2006"
TYPE = "application/vnd.openxmlformats-officedocument.spreadsheetml"
HEADER, DATE, DATE_TIME = 1, 2, 3


def text_cell(ref, text, style=0):
    clean = escape(re.sub(r"[\x00-\x1f\ufffe\uffff]", " ", text))
    return f'<c r="{ref}" s="{style}" t="inlineStr"><is><t xml:space="preserve">{clean}</t></is></c>'


def date_cell(ref, stamp):
    if not stamp:
        return ""
    try:
        since = datetime.fromisoformat(stamp) - datetime(1899, 12, 30)
    except ValueError:
        return text_cell(ref, stamp)
    return f'<c r="{ref}" s="{DATE_TIME if "T" in stamp else DATE}"><v>{since.days + since.seconds / 86400:.10f}</v></c>'


def sheet(items):
    titles = ("Task", "Status", "Added", "Completed")
    rows = ["".join(text_cell(f"{col}1", title, HEADER) for col, title in zip("ABCD", titles))]
    for n, item in enumerate(sorted(items, key=lambda item: item["created"]), 2):
        rows.append(text_cell(f"A{n}", item["text"]) + text_cell(f"B{n}", "Done" if item["isDone"] else "To do")
                    + date_cell(f"C{n}", item["created"]) + date_cell(f"D{n}", item["done"]))
    body = "".join(f'<row r="{n}">{cells}</row>' for n, cells in enumerate(rows, 1))
    return (f'<worksheet xmlns="{MAIN}"><sheetViews><sheetView workbookViewId="0">'
            '<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>'
            '<cols><col min="1" max="1" width="60" customWidth="1"/><col min="2" max="2" width="10" customWidth="1"/>'
            '<col min="3" max="4" width="20" customWidth="1"/></cols>'
            f'<sheetData>{body}</sheetData><autoFilter ref="A1:D{len(rows)}"/></worksheet>')


def parts(items):
    yield "[Content_Types].xml", (
        f'<Types xmlns="{PACKAGE}/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        f'<Override PartName="/xl/workbook.xml" ContentType="{TYPE}.sheet.main+xml"/>'
        f'<Override PartName="/xl/worksheets/sheet1.xml" ContentType="{TYPE}.worksheet+xml"/>'
        f'<Override PartName="/xl/styles.xml" ContentType="{TYPE}.styles+xml"/></Types>')
    yield "_rels/.rels", (
        f'<Relationships xmlns="{PACKAGE}/relationships">'
        f'<Relationship Id="rId1" Type="{RELS}/officeDocument" Target="xl/workbook.xml"/></Relationships>')
    yield "xl/workbook.xml", (
        f'<workbook xmlns="{MAIN}" xmlns:r="{RELS}"><sheets><sheet name="To-do" sheetId="1" r:id="rId1"/></sheets></workbook>')
    yield "xl/_rels/workbook.xml.rels", (
        f'<Relationships xmlns="{PACKAGE}/relationships">'
        f'<Relationship Id="rId1" Type="{RELS}/worksheet" Target="worksheets/sheet1.xml"/>'
        f'<Relationship Id="rId2" Type="{RELS}/styles" Target="styles.xml"/></Relationships>')
    yield "xl/styles.xml", (
        f'<styleSheet xmlns="{MAIN}"><numFmts count="2"><numFmt numFmtId="164" formatCode="d mmm yyyy"/>'
        '<numFmt numFmtId="165" formatCode="d mmm yyyy h:mm AM/PM"/></numFmts>'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border/></borders><cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="4">'
        '<xf xfId="0"/><xf fontId="1" xfId="0" applyFont="1"/><xf numFmtId="164" xfId="0" applyNumberFormat="1"/>'
        '<xf numFmtId="165" xfId="0" applyNumberFormat="1"/></cellXfs></styleSheet>')
    yield "xl/worksheets/sheet1.xml", sheet(items)


items = json.load(sys.stdin)
documents = subprocess.run(["xdg-user-dir", "DOCUMENTS"], capture_output=True, text=True, check=True).stdout.strip()
if not documents:
    sys.exit("no Documents folder is set")
folder = Path(documents)
folder.mkdir(parents=True, exist_ok=True)
target = folder / f"To-do {datetime.now():%Y-%m-%d %H.%M.%S}.xlsx"
content = io.BytesIO()
with zipfile.ZipFile(content, "w", zipfile.ZIP_DEFLATED) as book:
    for name, xml in parts(items):
        book.writestr(name, '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>' + xml)
with target.open("xb") as file:
    try:
        file.write(content.getvalue())
        file.flush()
    except OSError:
        target.unlink()
        raise
print(target)
