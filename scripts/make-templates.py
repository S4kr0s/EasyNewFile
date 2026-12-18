#!/usr/bin/env python3
"""Writes the built-in empty Office documents to Resources/Templates.

    python3 -m venv /tmp/venv && /tmp/venv/bin/pip install python-docx openpyxl python-pptx
    /tmp/venv/bin/python scripts/make-templates.py

Each file is a valid, empty document with its author, dates and other metadata cleared, so the
templates in the repository carry nothing personal and new files start blank.
"""
import datetime
import pathlib

import docx
import openpyxl
import pptx
import pptx.util

OUT = pathlib.Path(__file__).resolve().parent.parent / "Resources" / "Templates"
DATE = datetime.datetime(2026, 1, 1)


def clear_office(props):
    """python-docx and python-pptx core properties: blank text, one fixed date, no optional fields."""
    for name in ("author", "last_modified_by", "title", "subject", "keywords", "comments", "category"):
        setattr(props, name, "")
    props.created = props.modified = DATE
    props.revision = 1
    for child in list(props._element):
        if child.tag.rsplit("}", 1)[-1] in ("identifier", "language", "lastPrinted", "contentStatus", "version"):
            props._element.remove(child)


def clear_workbook(props):
    """openpyxl document properties: no creator. openpyxl stamps the modified date itself when saving."""
    props.creator = props.lastModifiedBy = ""
    props.created = DATE


def main():
    OUT.mkdir(parents=True, exist_ok=True)

    document = docx.Document()
    clear_office(document.core_properties)
    document.save(OUT / "Empty.docx")

    workbook = openpyxl.Workbook()
    clear_workbook(workbook.properties)
    workbook.save(OUT / "Empty.xlsx")

    presentation = pptx.Presentation()
    # 16:9, like a new PowerPoint presentation. python-pptx's default is 4:3, so its master and layout
    # placeholders are stretched horizontally to stay centred.
    scale = 12192000 / presentation.slide_width
    presentation.slide_width = pptx.util.Emu(12192000)
    presentation.slide_height = pptx.util.Emu(6858000)
    for part in [presentation.slide_master, *presentation.slide_layouts]:
        for shape in part.shapes:
            if shape.width:
                shape.left, shape.width = round(shape.left * scale), round(shape.width * scale)
    presentation._element.sldSz.attrib.pop("type", None)  # python-pptx's default says screen4x3
    clear_office(presentation.core_properties)
    presentation.save(OUT / "Empty.pptx")

    for name in ("Empty.docx", "Empty.xlsx", "Empty.pptx"):
        print(OUT / name)


if __name__ == "__main__":
    main()
