"""Style the Word template for the report (word/reference.docx).

Starts from pandoc's default reference.docx and sets a calm, readable look:
Lato text, forest-green headings, soft captions and a honey-coloured callout (Block Text).

    pandoc -o word/reference.docx --print-default-data-file reference.docx
    python3 word/make_reference.py
"""
import re
import shutil
import tempfile
import zipfile
from pathlib import Path

ref = Path(__file__).with_name("reference.docx")
tmp = Path(tempfile.mkdtemp())
with zipfile.ZipFile(ref) as z:
    z.extractall(tmp)
p = tmp / "word" / "styles.xml"
s = p.read_text(encoding="utf-8")

lato = '<w:rFonts w:ascii="Lato" w:eastAsia="Lato" w:hAnsi="Lato" w:cs="Lato" />'
s = re.sub(r'<w:rFonts w:asciiTheme="[^"]*"[^/]*/>', lato, s)
s = s.replace('w:val="4F81BD"', 'w:val="3F6B52"').replace('w:val="345A8A"', 'w:val="3F6B52"')
s = s.replace('<w:sz w:val="24" />\n        <w:szCs w:val="24" />', '<w:sz w:val="22" />\n        <w:szCs w:val="22" />', 1)


def patch(style_id, ppr=None, rpr=None):
    global s
    m = re.search(r'(<w:style [^>]*w:styleId="%s">)(.*?)(</w:style>)' % style_id, s, re.S)
    body = m.group(2)
    if ppr is not None:
        body = re.sub(r"<w:pPr>.*?</w:pPr>", "", body, flags=re.S) + "<w:pPr>%s</w:pPr>" % ppr
    if rpr is not None:
        body = re.sub(r"<w:rPr>.*?</w:rPr>", "", body, flags=re.S) + "<w:rPr>%s</w:rPr>" % rpr
    s = s[: m.start()] + m.group(1) + body + m.group(3) + s[m.end():]


green = '<w:color w:val="3F6B52" />'
patch("Title", '<w:keepNext /><w:spacing w:before="240" w:after="120" /><w:jc w:val="left" />',
      lato + '<w:b />' + green + '<w:sz w:val="52" /><w:szCs w:val="52" />')
patch("Subtitle", '<w:spacing w:before="0" w:after="240" /><w:jc w:val="left" />',
      lato + '<w:color w:val="6B665C" /><w:sz w:val="28" /><w:szCs w:val="28" />')
patch("Author", '<w:spacing w:before="0" w:after="0" /><w:jc w:val="left" />',
      lato + '<w:color w:val="3D3A35" /><w:sz w:val="22" />')
patch("Date", '<w:spacing w:before="0" w:after="360" /><w:jc w:val="left" />',
      lato + '<w:color w:val="6B665C" /><w:sz w:val="22" />')
patch("Heading1", '<w:keepNext /><w:keepLines /><w:spacing w:before="480" w:after="160" /><w:outlineLvl w:val="0" />',
      lato + '<w:b />' + green + '<w:sz w:val="34" /><w:szCs w:val="34" />')
patch("Heading2", '<w:keepNext /><w:keepLines /><w:spacing w:before="280" w:after="100" /><w:outlineLvl w:val="1" />',
      lato + '<w:b /><w:color w:val="5E8A64" /><w:sz w:val="26" /><w:szCs w:val="26" />')
patch("BodyText", '<w:spacing w:before="0" w:after="160" w:line="300" w:lineRule="auto" />', None)
patch("Caption", '<w:spacing w:before="60" w:after="240" />',
      lato + '<w:i /><w:color w:val="6B665C" /><w:sz w:val="19" /><w:szCs w:val="19" />')
patch("BlockText",
      '<w:pBdr><w:left w:val="single" w:sz="24" w:space="10" w:color="E0953A" /></w:pBdr>'
      '<w:shd w:val="clear" w:color="auto" w:fill="FBF3E2" />'
      '<w:spacing w:before="160" w:after="160" w:line="300" w:lineRule="auto" /><w:ind w:left="300" w:right="300" />',
      lato + '<w:color w:val="3D3A35" />')
p.write_text(s, encoding="utf-8")

out = ref.with_suffix(".tmp.docx")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in sorted(tmp.rglob("*")):
        if f.is_file():
            z.write(f, f.relative_to(tmp).as_posix())
shutil.move(out, ref)
shutil.rmtree(tmp)
print("styled", ref)
