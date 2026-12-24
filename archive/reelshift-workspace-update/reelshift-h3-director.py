"""Install or upgrade the H3 Director and its contextual examples. Idempotent."""
from pathlib import Path
import sys

ASSETS = Path(__file__).resolve().parent / "H3-Director"


def install_base(html: str) -> str:
    if 'id="h3DirectorModes"' in html:
        for marker in ('id="h3Director"', 'ReelShiftDirectorEngine', 'reelshift-director-save'):
            if marker not in html:
                raise ValueError("Incomplete existing H3 Director installation.")
        return html

    for marker in ('id="h3SidebarBody"', 'id="h3Controls"', 'id="h3Preview"',
                   'id="h3Validation"', 'id="h3Save"'):
        if html.count(marker) != 1:
            raise ValueError("Requires the ReelShift December 5 Split Build update: missing " + marker)

    def replace(old, new):
        nonlocal html
        if html.count(old) != 1:
            raise ValueError("Expected unique integration anchor: " + old[:100])
        html = html.replace(old, new, 1)

    # The existing form remains intact, including its audio and shot-cut workflow.
    replace('      <form id="h3Form">', (ASSETS / "director.html").read_text() + '\n      <form id="h3Form">')
    replace('</style>\n</head>', (ASSETS / "director.css").read_text() + '\n</style>\n</head>')
    # Use the existing template form and its local persistence instead of duplicating a library.
    replace('  function loadH3Template(template){', '''  document.addEventListener('reelshift-director-save', event => {
    if (typeof event.detail?.prompt !== 'string' || !event.detail.prompt.trim()) return;
    editingPromptId = null;
    renderPromptsPanel();
    setActiveTab('prompts');
    showPromptForm({model:'MiniMax H3 Ref2VA', prompt:event.detail.prompt, kind:'Reference to video'});
  });

  function loadH3Template(template){''')
    replace("    if (draftStarted && !confirm('Replace your current builder draft with this template?')) return;",
            "    if (draftStarted && !confirm('Replace your current builder draft with this template?')) return;\n"
            "    document.dispatchEvent(new Event('reelshift-director-classic'));")
    # Existing model guides are inside the Classic Builder controls.
    replace("    const guide = document.getElementById('buildModelGuides');\n    guide.open = true;",
            "    document.dispatchEvent(new Event('reelshift-director-classic'));\n"
            "    const guide = document.getElementById('buildModelGuides');\n    guide.open = true;")
    scripts = '\n'.join((ASSETS / name).read_text() for name in ('director-engine.js', 'director-ui.js'))
    if '</script' in scripts.lower():
        raise ValueError("Unexpected closing script tag in Director source.")
    replace('</body>', '<script>\n' + scripts + '\n</script>\n</body>')
    return html

 
def add_example_help(html: str) -> str:
    marker = 'id="reelshift-director-help-script"'
    css_marker = '/* H3 Director contextual prompt examples.'
    if marker in html:
        if html.count(marker) != 1 or html.count(css_marker) != 1:
            raise ValueError("Incomplete or duplicate Director help installation.")
        return html
    if css_marker in html:
        raise ValueError("Incomplete existing Director help installation.")
    for anchor in ('id="h3Director"', 'id="hdPreset"', 'id="hdBeats"',
                   'id="hdRefs"', 'data-beat-field', 'data-ref-field'):
        if anchor not in html:
            raise ValueError("Missing expected Director control: " + anchor)
    for anchor in ('</style>\n</head>', '</body>'):
        if html.count(anchor) != 1:
            raise ValueError("Expected unique help integration anchor: " + anchor)
    css = (ASSETS / 'director-help.css').read_text()
    scripts = '\n'.join((ASSETS / name).read_text() for name in
                        ('director-help-data.js', 'director-help-ui.js'))
    if '</script' in scripts.lower():
        raise ValueError("Unexpected closing script tag in Director help source.")
    html = html.replace('</style>\n</head>', css + '\n</style>\n</head>', 1)
    html = html.replace('</body>', '<script id="reelshift-director-help-script">\n' + scripts +
                        '\n</script>\n</body>', 1)
    return html


def update(html: str) -> str:
    # Keep the existing user's Director and Classic Builder source intact.
    # A v1 installation is upgraded by adding just the help layer.
    return add_example_help(install_base(html))


if __name__ == '__main__':
    path = Path(sys.argv[1]) / 'index.html'
    original = path.read_text()
    revised = update(original)
    if revised != original:
        path.write_text(revised)
        print("H3 Director with contextual examples integrated successfully.")
    else:
        print("H3 Director contextual examples are already installed.")
