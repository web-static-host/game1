"""Find the demo ad's close button using Android's accessibility hierarchy."""

import re
import sys
import xml.etree.ElementTree as ET

nodes = list(ET.parse(sys.argv[1]).iter("node"))
if "--describe" in sys.argv:
    for node in nodes:
        labels = [node.get(key, "") for key in ("text", "content-desc", "resource-id")]
        if any(labels):
            print(" ".join([node.get("bounds", ""), *filter(None, labels)]))
    sys.exit()

close_label = re.compile(r"^(close|dismiss|skip|закрыть|пропустить)\b|^[×✕✖]$", re.IGNORECASE)
close_id = re.compile(r"(close|dismiss|skip)", re.IGNORECASE)
for node in nodes:
    if node.get("enabled") != "true":
        continue
    is_close = close_label.match(node.get("text", "")) or close_label.match(node.get("content-desc", ""))
    if not is_close and not close_id.search(node.get("resource-id", "")):
        continue
    bounds = re.findall(r"\d+", node.get("bounds", ""))
    if len(bounds) == 4:
        left, top, right, bottom = map(int, bounds)
        if right > left and bottom > top:
            print((left + right) // 2, (top + bottom) // 2)
            break
