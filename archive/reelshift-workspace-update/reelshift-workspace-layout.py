"""Streamline the installed ReelShift workspace; maximize to the display work area."""
from pathlib import Path
import re
import sys

ASSETS = Path(__file__).resolve().parent / 'Workspace-Layout'
MARKER = 'id="reelshift-workspace-layout-script"'
CSS_MARKER = '/* ReelShift streamlined workspace v1'


def update_main(source: str) -> str:
    """Use the existing active-display work-area dimensions, without entering fullscreen."""
    old = r'const windowWidth = Math\.min\(width,\s*1600\);\s*const windowHeight = Math\.min\(height,\s*1080\);'
    new = 'const windowWidth = width;\n  const windowHeight = height;'
    if source.count(new) == 1:
        return source
    if len(re.findall(old, source)) != 1:
        raise ValueError('Could not locate the expected normal window sizing in main.js.')
    if 'screen.getDisplayNearestPoint(screen.getCursorScreenPoint()).workArea' not in source:
        raise ValueError('Could not verify that the window is sized to a display work area.')
    return re.sub(old, new, source, count=1)


def update_html(html: str) -> str:
    if MARKER in html:
        if html.count(MARKER) != 1 or html.count(CSS_MARKER) != 1:
            raise ValueError('Partial or duplicate workspace layout installation.')
        return html
    if CSS_MARKER in html:
        raise ValueError('Partial workspace layout installation.')
    for anchor in ('id="workspace"', 'id="mediaPreviews"', 'id="sourceMedia"', 'id="dtBox"',
                   'id="filmstrip"', 'id="applyResultBtn"', 'id="batchStatus"',
                   'class="editing-panels"', 'class="filmstrip-wrap swap-wrap"',
                   'id="h3Director"', 'id="hdRefs"', 'id="hdBeats"', 'id="hdStyle"',
                   'id="reelshift-director-help-script"'):
        if anchor not in html:
            raise ValueError('Expected app or Director control missing: ' + anchor)
    for anchor in ('</style>\n</head>', '</body>'):
        if html.count(anchor) != 1:
            raise ValueError('Expected unique layout integration anchor: ' + anchor)
    css=(ASSETS/'workspace.css').read_text()
    js=(ASSETS/'workspace.js').read_text()
    if '</script' in js.lower():
        raise ValueError('Unexpected closing script tag in layout source.')
    html=html.replace('</style>\n</head>',css+'\n</style>\n</head>',1)
    return html.replace('</body>','<script '+MARKER+'>\n'+js+'\n</script>\n</body>',1)


def update_app(path: Path):
    main_path,html_path=path/'main.js',path/'index.html'
    # Compute both revisions before touching the staged app.
    main,html=main_path.read_text(),html_path.read_text()
    next_main,next_html=update_main(main),update_html(html)
    if next_main!=main:main_path.write_text(next_main)
    if next_html!=html:html_path.write_text(next_html)
    print('ReelShift workspace and normal maximized startup integrated.')


if __name__=='__main__':
    update_app(Path(sys.argv[1]))
