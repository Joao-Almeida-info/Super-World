"""Desenha os icones originais dos botoes (SVG, traco branco)."""
W = 'fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"'; F = 'fill="#fff"'
I = {
 "atk": f'<path {F} d="M34 44c0-6 9-8 12-2 1-8 13-8 14-1 3-6 13-4 13 3 5-3 12 0 11 7l-3 22c-2 13-10 21-23 21-15 0-24-9-25-22-1-7 1-9 8-10l12-1c5-1 5-8 0-8H41c-5 0-7-4-7-9z"/><path {W} stroke-width="5" d="M96 34l12-9M101 52h15M96 70l12 8"/>',
 "dodge": f'<circle {F} cx="76" cy="27" r="10"/><path {W} stroke-width="10" d="M68 46L52 66l18 14-4 24M52 66L34 88M68 46l22 12 10-10"/><path {W} stroke-width="5" d="M14 40h26M10 58h22M16 76h12"/>',
 "blk": f'<path {W} d="M64 18l38 13v27c0 25-15 42-38 52-23-10-38-27-38-52V31z"/><path {F} d="M64 34v60c-15-8-24-20-24-37V42z"/>',
 "pulo": f'<path {F} d="M64 16l34 36H78v26H50V52H30z"/><path {W} d="M34 98h60"/>',
 "fly": f'<path {F} d="M20 78C44 74 66 58 82 26c4 14 1 26-6 36 12-2 22-8 30-18-1 24-20 44-46 48-14 2-28-3-40-14z"/><path {W} stroke-width="5" d="M24 104h40M74 104h14"/>',
 "ki": f'<path {F} d="M64 12c4 18 26 28 26 58 0 20-12 34-26 34S38 90 38 70c0-10 5-17 10-22 1 8 4 12 8 13-4-18 0-34 8-49z"/><path fill="#1b2340" d="M64 64c3 8 11 12 11 23 0 8-5 13-11 13s-11-5-11-13c0-10 8-14 11-23z"/>',
 "blast": f'<circle {F} cx="80" cy="50" r="22"/><path {W} d="M52 62L18 82M48 46L22 54M66 78L44 104"/>',
 "beam": f'<path {F} d="M14 50h58c4-14 14-22 28-22 12 0 18 16 18 36s-6 36-18 36c-14 0-24-8-28-22H14c-4 0-4-28 0-28z"/><path fill="#1b2340" d="M24 60h52v8H24z"/>',
 "tp": f'<path {W} d="M40 24v80M56 16v96" stroke-dasharray="14 12"/><path {F} d="M86 20a10 10 0 110 20 10 10 0 010-20zM74 48h24l4 32h-8l-3 30H81l-3-30h-8z"/>',
 "lock": f'<circle {W} cx="64" cy="64" r="30"/><path {W} d="M64 14v24M64 90v24M14 64h24M90 64h24"/><circle {F} cx="64" cy="64" r="8"/>',
 "heal": f'<path {W} d="M52 18h24M56 18v24L36 78c-8 16 2 30 16 30h24c14 0 24-14 16-30L72 42V18"/><path {F} d="M42 80h44c5 12-2 20-10 20H52c-8 0-15-8-10-20z"/>',
 "menu": f'<path {F} d="M42 28h14v72H42zM72 28h14v72H72z"/>',
 "espada": f'<path {F} d="M104 16l6 6-4 16-52 52-16-16 52-52z"/><path {W} stroke-width="9" d="M30 66l32 32M44 84L22 106"/>',
 "use": f'<path {F} d="M22 26h84c5 0 8 3 8 8v44c0 5-3 8-8 8H66l-24 22V86H22c-5 0-8-3-8-8V34c0-5 3-8 8-8z"/><path fill="#1b2340" d="M34 50h10v12H34zM59 50h10v12H59zM84 50h10v12H84z"/>',
}
for k, v in I.items(): open(f'icons/{k}.svg', 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">{v}</svg>')
