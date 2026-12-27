"""The cosmetics studio as a small window: pick a type, colours and a pattern, then Preview or Make. No terminal needed.

It only writes a recipe and runs cosmetics.py with it, so window and command line always do the same."""
import os, sys, re, json, time, queue, signal, threading, subprocess, importlib.util
import tkinter as tk
from tkinter import ttk, filedialog, colorchooser, messagebox
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); WINDOWS = sys.platform == 'win32'
WORK = os.environ.get('GG_WORK') or os.path.join(os.path.expanduser('~'), 'ghostgirl_studio'); OUT = os.path.join(WORK, 'studio', 'out'); MINE = os.path.join(WORK, 'studio', 'recipes')
MODULES = ('numpy', 'scipy', 'PIL', 'embreex', 'skimage')
BG, CARD, FIELD, TEXT, SOFT, PINK, DARK = '#221c33', '#2d2543', '#3a3056', '#f1ebfb', '#a79cc4', '#e79ac0', '#2a1626'; FONT = 'Segoe UI' if WINDOWS else 'DejaVu Sans'
KINDS = (('dress', 'Dress'), ('hair', 'Hair'), ('shoes', 'Shoes'), ('headpiece', 'Headpiece')); START = dict(headpiece='dba08f', dress='c9b6ef', hair='c9c4e6', shoes='a3122f')


def label(k): return k.replace('_', ' ').capitalize()
def slug(name): return re.sub(r'[^a-z0-9]+', '_', name.lower()).strip('_')[:31]


def command(what, files, *options): return [sys.executable, '-u', os.path.join(HERE, 'cosmetics.py'), what, *files, *options]


class Job:
    """One run of a program, read line by line without stopping the window."""
    def __init__(s, args):
        s.lines = queue.Queue(); s.stopped = False; own = dict(creationflags=subprocess.CREATE_NO_WINDOW) if WINDOWS else dict(start_new_session=True)
        s.p = subprocess.Popen(args, cwd=HERE, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, encoding='utf-8', errors='replace', env={**os.environ, 'GG_WORK': WORK, 'PYTHONIOENCODING': 'utf-8'}, **own); threading.Thread(target=s.read, daemon=True).start()

    def read(s):
        for l in s.p.stdout: s.lines.put(l.rstrip())
        s.lines.put(s.p.wait())

    def stop(s):
        if s.p.poll() is not None: return
        s.stopped = True                                         # with its helpers, one per core
        if WINDOWS: subprocess.run(['taskkill', '/T', '/F', '/PID', str(s.p.pid)], creationflags=subprocess.CREATE_NO_WINDOW, capture_output=True)
        else: os.killpg(s.p.pid, signal.SIGTERM)


class Window(tk.Tk):
    def __init__(s):
        super().__init__(); s.title('Ghost Girl Studio'); s.geometry('1180x760'); s.minsize(980, 640); s.configure(bg=BG); s.job = None; s.kind = 'dress'; s.r = {k: {'name': '', 'kind': k} for k, _ in KINDS}; s.shots = {}; s.frames = []; s.tick = None; s.catalog = ''; s.log = []
        s.option_add('*Font', (FONT, 10)); s.option_add('*Button.highlightThickness', 0); s.option_add('*Entry.highlightThickness', 0); s.option_add('*TCombobox*Listbox.background', FIELD); s.option_add('*TCombobox*Listbox.foreground', TEXT); st = ttk.Style(s); st.theme_use('clam')
        st.configure('TCombobox', fieldbackground=FIELD, background=FIELD, foreground=TEXT, arrowcolor=TEXT, bordercolor=CARD, lightcolor=FIELD, darkcolor=FIELD); st.map('TCombobox', fieldbackground=[('readonly', FIELD)], foreground=[('readonly', TEXT)], selectbackground=[('readonly', FIELD)], selectforeground=[('readonly', TEXT)]); st.configure('TProgressbar', background=PINK, troughcolor=FIELD, bordercolor=BG)
        s.protocol('WM_DELETE_WINDOW', s.close); gone = [m for m in MODULES if importlib.util.find_spec(m) is None]
        s.first(gone) if gone else s.build()

    # ------------------------------------------------------------------ small pieces
    def text(s, parent, t, color=TEXT, size=10, bold=False, **k): return tk.Label(parent, text=t, bg=parent['bg'], fg=color, font=(FONT, size, 'bold' if bold else 'normal'), **k)

    def button(s, parent, t, do, main=False, **k): return tk.Button(parent, text=t, command=do, bg=PINK if main else FIELD, fg=DARK if main else TEXT, activebackground='#f3bbd6' if main else '#4a3e6c', activeforeground=DARK if main else TEXT, disabledforeground='#8a7f9f', relief='flat', bd=0, padx=12, pady=6, cursor='hand2', font=(FONT, 10, 'bold' if main else 'normal'), **k)

    def row(s, t):
        f = tk.Frame(s.form, bg=CARD); f.pack(fill='x', pady=3); s.text(f, t, SOFT, width=13, anchor='w').pack(side='left'); return f

    def choice(s, t, values, now, do):
        f = s.row(t); names = [label(v) for v in values]; c = ttk.Combobox(f, values=names, state='readonly', width=18); c.current(values.index(now) if now in values else 0); c.pack(side='left'); c.bind('<<ComboboxSelected>>', lambda e: do(values[c.current()])); c.bind('<MouseWheel>', lambda e: 'break'); return c

    def swatch(s, t, get, put, needed=False):
        """A colour: click to choose, x to leave it as the base has it."""
        f = s.row(t); b = tk.Button(f, width=16, relief='flat', bd=0, pady=3, cursor='hand2'); x = tk.Button(f, text='×', relief='flat', bd=0, bg=CARD, fg=SOFT, activebackground=CARD, activeforeground=TEXT, cursor='hand2')
        def show():
            v = get(); light = v and sum(int(v[i:i + 2], 16) * w for i, w in ((0, .3), (2, .6), (4, .1))) > 140; b.config(text='#' + v if v else 'as the original', bg='#' + v if v else FIELD, fg=(DARK if light else TEXT) if v else SOFT, activebackground='#' + v if v else FIELD); x.pack(side='left', padx=4) if v and not needed else x.pack_forget()
        def pick():
            c = colorchooser.askcolor('#' + (get() or START[s.kind]), title=t, parent=s)[1]
            if c: put(c.lstrip('#')); show()
        b.config(command=pick); x.config(command=lambda: (put(None), show())); b.pack(side='left'); show()

    def slider(s, t, lo, hi, step, now, do):
        f = s.row(t); n = s.text(f, '', width=4); n.pack(side='right'); read = lambda v: int(float(v)) if step == 1 else round(float(v), 2)
        w = tk.Scale(f, from_=lo, to=hi, resolution=step, orient='horizontal', length=165, width=12, sliderlength=22, showvalue=False, bg=PINK, troughcolor=FIELD, highlightthickness=0, bd=0, activebackground='#f3bbd6', sliderrelief='flat', command=lambda v: (n.config(text=read(v)), do(read(v)))); w.set(now); n.config(text=read(now)); w.pack(side='left')

    def tickbox(s, parent, t, on, do): v = tk.BooleanVar(s, on); c = tk.Checkbutton(parent, text=t, variable=v, command=lambda: do(v.get()), bg=parent['bg'], fg=TEXT, selectcolor=FIELD, activebackground=parent['bg'], activeforeground=TEXT, highlightthickness=0, bd=0); c.v = v; c.pack(side='left', padx=(0, 8)); return c

    # ------------------------------------------------------------------ the first start
    def first(s, gone):
        f = s.intro = tk.Frame(s, bg=BG); f.pack(expand=True); s.text(f, 'Ghost Girl Studio', size=20, bold=True).pack(pady=8); s.text(f, 'The first start needs a few free helper packages from the internet.\nMissing: ' + ', '.join(gone), SOFT, justify='center').pack(pady=8); s.say = s.text(f, '', SOFT, wraplength=700); b = s.button(f, 'Install them', None, True); b.pack(pady=12); s.say.pack()
        def go(): b.config(state='disabled'); s.run([sys.executable, '-u', '-m', 'pip', 'install', '-r', os.path.join(HERE, 'requirements.txt')], done)
        def done(ok):
            if ok: importlib.invalidate_caches(); f.destroy(); s.build()
            else: b.config(state='normal', text='Try again'); s.say.config(text='That did not work:\n' + '\n'.join(s.log[-6:]))
        b.config(command=go); s.bar = None

    # ------------------------------------------------------------------ the window
    def build(s):
        global recipes; import recipes
        left = tk.Frame(s, bg=CARD, width=390); left.pack(side='left', fill='y'); left.pack_propagate(False); s.text(left, 'Ghost Girl Studio', size=15, bold=True).pack(anchor='w', padx=16, pady=(14, 8))
        f = tk.Frame(left, bg=CARD); f.pack(fill='x', padx=16); s.tabs = {}
        for k, t in KINDS: s.tabs[k] = s.button(f, t, lambda k=k: s.show(k)); s.tabs[k].pack(side='left', expand=True, fill='x', padx=(0, 4))
        foot = tk.Frame(left, bg=CARD); foot.pack(side='bottom', fill='x', padx=16, pady=12); s.form = None; s.left = left
        a = tk.Frame(foot, bg=CARD); a.pack(fill='x'); s.go = [s.button(a, 'Preview', lambda: s.make(True), True), s.button(a, 'Make the sheets', lambda: s.make(False), True)]; [b.pack(side='left', expand=True, fill='x', padx=(0, 4)) for b in s.go]
        a = tk.Frame(foot, bg=CARD); a.pack(fill='x', pady=(8, 4)); s.install = s.tickbox(a, 'Put the finished sheets into the game', False, lambda v: None)
        for pair in ((('Open recipe…', s.open), ('Save recipe…', s.save)), (('Several at once…', s.several), ('Load model kit…', s.kit))):
            a = tk.Frame(foot, bg=CARD); a.pack(fill='x', pady=2)
            for t, do in pair: b = s.button(a, t, do); b.pack(side='left', expand=True, fill='x', padx=(0, 4)); s.go.append(b)
        right = tk.Frame(s, bg=BG); right.pack(side='left', fill='both', expand=True, padx=16, pady=14); top = tk.Frame(right, bg=BG); top.pack(fill='x'); s.views = {}
        for k, t in (('poses', 'In the game'), ('turn', 'All around'), ('run', 'Running')): s.views[k] = s.button(top, t, lambda k=k: s.view(k), state='disabled'); s.views[k].pack(side='left', padx=(0, 4))
        s.folder = s.button(top, 'Open folder', s.reveal, state='disabled'); s.folder.pack(side='right')
        low = tk.Frame(right, bg=BG); low.pack(side='bottom', fill='x'); s.canvas = tk.Label(right, bg='#342e4e', fg=SOFT, text='Choose your colours and press Preview.'); s.canvas.pack(fill='both', expand=True, pady=10); s.canvas.bind('<Configure>', lambda e: s.later())
        a = tk.Frame(low, bg=BG); a.pack(fill='x'); s.bar = ttk.Progressbar(a, maximum=100); s.bar.pack(side='left', fill='x', expand=True); s.halt = s.button(a, 'Stop', lambda: s.job and s.job.stop(), state='disabled'); s.halt.pack(side='left', padx=(8, 0)); a = tk.Frame(low, bg=BG); a.pack(fill='x', pady=(8, 0)); s.say = s.text(a, '', SOFT, justify='left', anchor='w', wraplength=560); s.say.pack(side='left', fill='x', expand=True); s.copy = s.button(a, 'Copy wardrobe line', s.clip); s.show('dress')

    def show(s, kind):
        """The inputs of one type; every one writes straight into its recipe."""
        s.kind = kind; r = s.r[kind]; [b.config(bg=PINK if k == kind else FIELD, fg=DARK if k == kind else TEXT) for k, b in s.tabs.items()]
        if s.form: s.form.destroy()
        s.form = tk.Frame(s.left, bg=CARD); s.form.pack(fill='both', expand=True, padx=16, pady=10); f = s.row('Name'); v = tk.StringVar(s, r.get('name', '')); e = tk.Entry(f, textvariable=v, bg=FIELD, fg=TEXT, insertbackground=TEXT, relief='flat', width=22); e.pack(side='left', ipady=4); s.name = v; v.trace_add('write', lambda *a: r.__setitem__('name', v.get()))
        def put(d, k): return lambda x: d.pop(k, None) if x is None else d.__setitem__(k, x)
        base = 'from' if kind == 'dress' else 'style'; s.choice('Starts from' if kind not in ('hair', 'headpiece') else 'Style', recipes.BASES[kind], r.get(base), put(r, base) if kind != 'headpiece' else s.restyle)
        if kind == 'hair': return s.swatch('Colour', lambda: r.get('color'), put(r, 'color'))
        colors = r.setdefault('colors', {})
        for k in recipes.colors(kind, r.get(base)): s.swatch(label(k) if k != 'skirt_low' else 'Skirt, below', lambda k=k: colors.get(k), put(colors, k))
        if kind == 'headpiece': s.slider('Size', .7, recipes.LARGEST.get(r.get('style'), 1.3), .05, r.get('size', 1), lambda x: put(r, 'size')(None if x == 1 else x)); return s.choice('Light', recipes.LIGHTS, r.get('light', 'moonlit' if r.get('style') == 'halo' else 'soft'), put(r, 'light'))
        if kind == 'shoes':
            s.choice('Material', ('as the original', 'satin', 'patent', 'glass'), r.get('material'), lambda x: put(r, 'material')(None if x == 'as the original' else x))
            now = {True: 'with', False: 'without'}.get(r.get('pearl')); s.choice('Pearl', ('as the original', 'with', 'without'), now, lambda x: put(r, 'pearl')({'with': True, 'without': False}.get(x))); return
        s.swatch('Lace hem', lambda: r.get('lace'), put(r, 'lace')); s.slider('Puffed sleeves', 0, 1, .05, r.get('puff', 0), lambda x: put(r, 'puff')(x or None)); p = r.get('pattern')
        def pattern(x): r.pop('pattern', None) if x == 'none' else r.__setitem__('pattern', {**dict(color='ffffff', on=['skirt'], count=12), **r.get('pattern', {}), 'type': x}); s.show(kind)
        s.choice('Pattern', ('none', *recipes.PATTERNS), p['type'] if p else 'none', pattern)
        if not p: return
        s.swatch('Its colour', lambda: p.get('color'), put(p, 'color'), True); s.slider('How many', 4, 24, 1, p.get('count', 16), put(p, 'count')); f = s.row('Where'); on = p.setdefault('on', ['skirt'])
        for k in recipes.PLACES: s.tickbox(f, k, k in on, lambda v, k=k: (on.append(k) if v else on.remove(k)))

    def restyle(s, style):
        """Another headpiece has other parts; colours both have are kept."""
        r = s.r['headpiece']; r['style'] = style; r['colors'] = {k: v for k, v in r.get('colors', {}).items() if k in recipes.colors('headpiece', style)}; s.show('headpiece')

    # ------------------------------------------------------------------ recipes
    def recipe(s):
        """The recipe as it stands, or None after saying what is missing."""
        r = json.loads(json.dumps(s.r[s.kind])); r['name'] = r.get('name', '').strip(); r['id'] = r.get('id') if r.get('id') and s.r[s.kind].get('was') == r['name'] else slug(r['name']); r.pop('was', None)
        if not r.get('colors', 1): r.pop('colors')
        if not r['name']: s.tell('Give it a name first.', True); return None
        if r.get('pattern') and not r['pattern'].get('on'): s.tell('Tick where the pattern goes, or set the pattern to None.', True); return None
        bad = recipes.problems(r)
        if bad: s.tell('That name is taken or cannot be used. Try one that starts with a letter and has at least two.' if any(b.startswith('"id"') for b in bad) else '\n'.join(bad), True); return None
        return r

    def ready(s, looks):
        gone = sorted({q for r in looks for q in recipes.needs(r) if not os.path.exists(os.path.join(WORK, q))})
        if gone: s.tell('Her model is not on this computer yet (' + ', '.join(gone) + '). Press "Load model kit…" and choose kit.zip. Shoes and headpieces work without it.', True)
        return not gone

    def make(s, preview):
        r = s.recipe()
        if not r or not s.ready([r]): return
        os.makedirs(MINE, exist_ok=True); p = os.path.join(MINE, r['id'] + '.json')
        with open(p, 'w', encoding='utf-8') as f: json.dump(r, f, indent=1)
        s.start([p], [r], preview)

    def start(s, files, looks, preview):
        t = time.time(); s.catalog = ''; s.copy.pack_forget(); put = s.install.v.get() and not preview
        def done(ok):
            if not ok: return s.tell('Stopped.' if s.job.stopped else 'That did not work:\n' + '\n'.join(s.log[-5:]), not s.job.stopped)
            home = OUT if len(looks) > 1 else os.path.join(OUT, looks[0]['id']); names = dict(poses='gallery.png') if len(looks) > 1 else dict(poses='poses.png', turn='turn.png', run='run.gif'); s.shots = {k: q for k, n in names.items() if os.path.exists(q := os.path.join(home, n)) and os.path.getmtime(q) > t - 2}; s.home = home
            [b.config(state='normal' if k in s.shots else 'disabled') for k, b in s.views.items()]; s.folder.config(state='normal'); s.view('poses'); i = next((i for i, l in enumerate(s.log) if l.startswith('for autoload/cosmetics.gd')), None); took = f'{time.time() - t:.0f} seconds'
            if preview: return s.tell(f'Preview ready in {took}.')
            s.catalog = '\n'.join(l for l in s.log[i:] if not l.startswith('for autoload/')) if i is not None else ''; s.copy.pack(side='right', padx=8); s.tell(f'Sheets ready in {took}' + (' and put into the game. Copy the wardrobe line into CATALOG in autoload/cosmetics.gd, then open Godot once.' if put else '. Happy with it? Tick "Put the finished sheets into the game" and make it again.'))
        s.run(command('make', files, *(['--preview'] if preview else []), *(['--install'] if put else [])), done)

    def load(s, path):
        try:
            with open(path, encoding='utf-8-sig') as f: q = json.load(f)
        except (OSError, ValueError) as e: return s.tell(f'{os.path.basename(path)} cannot be read: {e}', True)
        q = q if isinstance(q, list) else [q]; bad = [e for r in q for e in recipes.problems(r)]
        if bad or not q: return s.tell(os.path.basename(path) + ': ' + '\n'.join(bad or ['nothing in it']), True)
        for r in q: r['name'] = r.get('name') or label(r['id']); s.r[r['kind']] = {**r, 'was': r['name']}
        s.show(q[0]['kind']); s.tell('Opened ' + ', '.join(r['name'] for r in q) + '.')

    def open(s): p = filedialog.askopenfilename(parent=s, title='Open a recipe', initialdir=MINE if os.path.isdir(MINE) else os.path.join(HERE, 'examples'), filetypes=[('Recipes', '*.json')]); p and s.load(p)

    def save(s):
        r = s.recipe(); p = r and filedialog.asksaveasfilename(parent=s, title='Save the recipe', initialfile=r['id'] + '.json', defaultextension='.json', filetypes=[('Recipes', '*.json')])
        if p:
            with open(p, 'w', encoding='utf-8') as f: json.dump(r, f, indent=1)
            s.tell('Saved ' + p)

    def several(s):
        files = filedialog.askopenfilenames(parent=s, title='Choose all the recipes for this update', filetypes=[('Recipes', '*.json')])
        if not files: return
        looks = []
        for p in files:
            try:
                with open(p, encoding='utf-8-sig') as f: q = json.load(f)
            except (OSError, ValueError) as e: return s.tell(f'{os.path.basename(p)} cannot be read: {e}', True)
            q = q if isinstance(q, list) else [q]; bad = [e for r in q for e in recipes.problems(r)]
            if bad: return s.tell(os.path.basename(p) + ': ' + '\n'.join(bad), True)
            looks += q
        if not looks or not s.ready(looks): return
        a = messagebox.askyesnocancel('Several at once', f'{len(looks)} looks. Only preview them?\n\nYes: preview, quick.\nNo: make all the sheets, a few minutes for each.', parent=s)
        if a is not None: s.start(list(files), looks, a)

    def kit(s): p = filedialog.askopenfilename(parent=s, title='Choose kit.zip', filetypes=[('Model kit', '*.zip')]); p and s.run(command('kit', ['load', p]), lambda ok: s.tell('Her model is loaded.' if ok and os.path.exists(os.path.join(WORK, 'lite.npz')) else 'That zip does not hold her model.', not ok))

    # ------------------------------------------------------------------ running and showing
    def tell(s, t, bad=False): s.say.config(text=t, fg='#ff9d9d' if bad else SOFT)

    def run(s, args, done):
        if s.job: return
        s.log = []; s.job = Job(args); s.tell('Starting …')
        if s.bar: s.bar.config(mode='indeterminate'); s.bar.start(15); s.halt.config(state='normal'); [b.config(state='disabled') for b in s.go]
        def poll():
            try:
                while True:
                    l = s.job.lines.get_nowait()
                    if isinstance(l, int):
                        if s.bar: s.bar.stop(); s.bar.config(mode='determinate', value=0); s.halt.config(state='disabled'); [b.config(state='normal') for b in s.go]
                        done(l == 0); s.job = None; return
                    if not l or 'loop gap' in l or 'max leg' in l: continue
                    s.log.append(l); m = re.match(r'\s*(\d+)/(\d+), about (\d+) s left', l)
                    if m and s.bar: a, b, c = map(int, m.groups()); s.bar.stop(); s.bar.config(mode='determinate', value=100 * a / b); s.tell(f'Drawing {a} of {b}, about ' + (f'{c // 60 + 1} minutes' if c > 90 else f'{c} seconds') + ' left')
                    elif l.startswith('solving'): s.tell('Working out how she moves. Only needed the first time …')
                    elif ' pictures for ' in l: s.tell('Drawing …')
                    elif l.startswith('building'): s.tell('Building the shoe. Only needed the first time …')
                    elif not s.bar: s.tell(l[:160])
            except queue.Empty: pass
            s.after(100, poll)
        poll()

    def later(s):
        if s.tick: s.after_cancel(s.tick)
        s.tick = s.after(120, lambda: s.shots and s.view(s.now))

    def view(s, k):
        from PIL import Image, ImageTk, ImageSequence
        if s.tick: s.after_cancel(s.tick); s.tick = None
        if k not in s.shots: return
        s.now = k; [b.config(bg=PINK if q == k else FIELD, fg=DARK if q == k else TEXT) for q, b in s.views.items()]; w, h = max(s.canvas.winfo_width() - 8, 200), max(s.canvas.winfo_height() - 8, 200); im = Image.open(s.shots[k]); pics = []
        for f in ImageSequence.Iterator(im):
            f = f.convert('RGB')
            if k != 'run' and f.width > 1600 and len(s.shots) > 1: f = fold(f)
            z = min(w / f.width, h / f.height, 1.5); pics.append(ImageTk.PhotoImage(f.resize((max(1, int(f.width * z)), max(1, int(f.height * z))), Image.LANCZOS)))
        s.frames = pics; wait = im.info.get('duration', 60); im.close()
        def step(i=0):
            s.canvas.config(image=s.frames[i], text='')
            if len(s.frames) > 1: s.tick = s.after(wait, lambda: step((i + 1) % len(s.frames)))
        step()

    def reveal(s): os.startfile(s.home) if WINDOWS else subprocess.Popen(['open' if sys.platform == 'darwin' else 'xdg-open', s.home])
    def clip(s): s.clipboard_clear(); s.clipboard_append(s.catalog); s.tell('Copied. Paste it into CATALOG in autoload/cosmetics.gd.')

    def close(s):
        if s.job and not messagebox.askokcancel('Ghost Girl Studio', 'It is still working. Stop and close?', parent=s): return
        if s.job: s.job.stop()
        s.destroy()


def fold(im):
    """A long strip as two rows, so that she is large enough to judge."""
    from PIL import Image
    n = 6 if im.width == 2400 else 4; w = im.width // n; h = im.height - 34; out = Image.new('RGB', (w * n // 2, h * 2 + 34), im.getpixel((im.width - 1, 0))); out.paste(im.crop((0, 0, w * n // 2, 34 + h)), (0, 0)); out.paste(im.crop((w * n // 2, 34, im.width, 34 + h)), (0, 34 + h)); return out


def main():
    if WINDOWS:
        try: import ctypes; ctypes.windll.shcore.SetProcessDpiAwareness(1)
        except (AttributeError, OSError): pass
    Window().mainloop()


if __name__ == '__main__': main()
