#!/usr/bin/env python3
"""Packages export/web (Godot Web export) into a folder that static hosts with
strict file-type rules can serve: the gzipped engine wasm and the .pck become
base64 JavaScript data files, and a small shim in index.html serves them to the
Godot loader from memory.

Usage: python3 tools/build_web_preview.py export/web /path/to/output
"""
import base64, gzip, shutil, sys
from pathlib import Path

SHIM = '''<script src="engine.wasm.gz.js"></script>
<script src="game.pck.js"></script>
<script>
(function () {
  const b64 = (s) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));
  const realFetch = window.fetch.bind(window);
  async function wasm() {
    const ds = new Blob([b64(window.__JD_WASM_GZ)]).stream().pipeThrough(new DecompressionStream('gzip'));
    return new Uint8Array(await new Response(ds).arrayBuffer());
  }
  window.fetch = async function (input, init) {
    const url = typeof input === 'string' ? input : input.url;
    if (/index\\.wasm(\\?|$)/.test(url)) {
      const buf = await wasm();
      return new Response(buf, { headers: { 'Content-Type': 'application/wasm', 'Content-Length': String(buf.length) } });
    }
    if (/index\\.pck(\\?|$)/.test(url)) {
      const buf = b64(window.__JD_PCK);
      return new Response(buf, { headers: { 'Content-Type': 'application/octet-stream', 'Content-Length': String(buf.length) } });
    }
    return realFetch(input, init);
  };
})();
</script>
'''


def main(src: str, dst: str) -> None:
    s, d = Path(src), Path(dst)
    d.mkdir(parents=True, exist_ok=True)
    for name in ["index.js", "index.audio.worklet.js", "index.png", "index.icon.png", "index.apple-touch-icon.png"]:
        if (s / name).exists():
            shutil.copy(s / name, d / name)
    gz = gzip.compress((s / "index.wasm").read_bytes(), 9)
    (d / "engine.wasm.gz.js").write_text('window.__JD_WASM_GZ="%s";\n' % base64.b64encode(gz).decode())
    (d / "game.pck.js").write_text('window.__JD_PCK="%s";\n' % base64.b64encode((s / "index.pck").read_bytes()).decode())
    html = (s / "index.html").read_text()
    (d / "index.html").write_text(html.replace("</title>", "</title>\n" + SHIM, 1))
    print("web preview written to", d)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
