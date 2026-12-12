"""Cobie Nukem / Storm Run. Original project lettering by Codex for Louis Lehmann.
Art brief WCB-SC1, f3fb435. A fast, legible two-line name at 275 logical px.
An ivory jersey, gold lower line, storm-petrol keyline and tennis-ball flourish
evoke the forbidden field. Preserve the paw counter, slung C and long K leg.
Static transparent title art. No copied fonts, linked assets, filters or input.
Python 3 generates the editable 1000 x 480 SVG. Review at title sizes against
dark skies, with the controls and safe areas owned by the parent menu.
"""
from pathlib import Path

OUT = Path(__file__).resolve().parent
ink = '#061c27'
pine = '#14505a'
foam = '#72a7a4'
milk = '#fff5d7'
frost = '#badbcc'
white = '#fffef2'
gold = '#ffc13b'
sun = '#fff19a'
ember = '#ed7123'

# Each glyph has four directly editable contours: face, lower facet, cut-light, detail.
upper = [
('C',
'M213 34 Q217 48 212 73 L149 81 L150 58 Q150 44 134 46 Q110 48 110 86 L110 127 Q110 149 130 147 Q147 146 150 113 L213 101 Q217 151 190 176 Q167 197 123 198 Q51 200 45 144 L44 118 L15 115 L43 105 L44 81 L-8 79 L47 63 Q60 9 137 6 Q195 3 213 34 Z',
'M49 143 Q79 168 128 161 Q178 154 208 122 Q205 162 180 178 Q161 193 124 194 Q57 197 49 143 Z M148 80 L154 71 L207 58 L208 70 Z',
'M63 53 Q77 12 140 12 Q169 12 185 21 Q93 15 63 53 Z',
'M174 138 L193 121 L184 136 Z'),
('O',
'M224 78 Q224 0 313 0 Q402 0 402 70 L402 111 Q402 193 311 193 Q224 193 224 123 Z M275 86 L275 114 Q275 146 311 146 Q351 146 351 105 L351 79 Q351 45 315 45 Q275 45 275 86 Z',
'M229 132 Q254 160 311 157 Q373 156 398 117 Q392 189 310 189 Q237 189 229 132 Z',
'M237 58 Q243 7 313 6 Q346 6 365 18 Q278 3 237 58 Z',
''),
('B',
'M414 3 L507 2 Q574 1 574 50 Q574 80 547 92 Q578 99 578 134 Q578 191 505 191 L405 191 L414 168 Z M475 42 L475 77 L488 77 Q514 77 514 56 Q514 40 491 41 Z M475 112 L475 151 L491 151 Q518 151 518 130 Q518 112 494 112 Z',
'M417 162 L497 161 Q551 161 574 133 Q572 187 506 187 L413 187 Z M481 86 L507 80 L525 71 L513 86 Z',
'M421 11 L505 8 Q540 8 550 20 L421 18 Z M490 101 L532 96 L553 106 L534 102 Z',
''),
('I',
'M585 2 L663 0 L651 22 L651 165 L657 192 L577 191 L590 169 L590 28 Z',
'M596 160 L647 154 L647 168 L652 188 L584 187 L596 170 Z',
'M592 9 L655 6 L651 15 L595 18 Z',
''),
('E',
'M670 2 L822 -2 L810 46 L732 48 L732 71 L798 66 L791 111 L732 116 L732 143 L812 136 L804 194 L661 191 L670 169 Z',
'M675 166 L805 151 L800 190 L668 187 Z M732 115 L737 105 L789 95 L788 107 Z M732 47 L737 39 L810 28 L807 42 Z',
'M677 9 L814 4 L811 14 L679 18 Z M740 79 L791 73 L790 79 L739 87 Z',
''),
]
lower = [
('N',
'M13 209 L82 203 L125 303 L119 205 L179 203 L176 398 L112 402 L65 296 L72 402 L-1 408 L13 376 L13 240 L-6 233 L13 230 Z',
'M16 357 L65 347 L67 399 L6 403 L16 379 Z M99 359 L173 339 L172 394 L115 398 Z',
'M19 216 L79 208 L97 258 L71 222 L20 226 Z M124 211 L174 208 L174 216 L133 220 L127 254 Z',
''),
('U',
'M190 204 L253 202 L251 328 Q250 349 271 349 Q293 349 293 325 L293 200 L359 197 L354 327 Q352 398 270 399 Q189 400 189 333 Z',
'M194 343 Q214 368 270 364 Q321 360 351 328 Q345 394 270 395 Q201 395 194 343 Z',
'M196 210 L247 207 L245 217 L205 220 L196 304 Z M299 206 L353 202 L351 212 L308 216 L299 276 Z',
''),
('K',
'M369 198 L431 197 L431 269 L485 196 L556 196 L478 286 L540 395 L480 394 L442 328 L431 343 L432 397 L360 399 L369 377 Z',
'M374 352 L428 336 L428 392 L368 394 L374 377 Z M453 339 L500 332 L532 391 L483 390 Z',
'M375 205 L426 202 L425 212 L384 215 L375 288 Z M487 202 L543 201 L529 213 L491 215 L450 261 Z',
''),
('E',
'M558 199 L707 199 L702 249 L619 248 L619 272 L689 268 L685 315 L619 317 L619 344 L702 341 L696 396 L546 395 L558 375 Z',
'M562 358 L696 350 L692 392 L553 391 Z M619 316 L626 307 L682 297 L681 311 Z M620 247 L626 238 L700 232 L698 245 Z',
'M565 206 L700 205 L698 214 L577 217 L565 258 Z M625 278 L683 274 L682 281 L625 286 Z',
''),
('M',
'M718 201 L786 202 L822 286 L856 199 L930 193 L917 218 L926 376 L945 407 L860 401 L861 299 L819 383 L775 298 L779 399 L707 397 L716 374 Z',
'M720 356 L773 348 L775 395 L713 393 L720 376 Z M797 330 L844 326 L819 375 Z M864 349 L920 356 L922 378 L937 402 L864 397 Z',
'M725 208 L781 207 L796 252 L773 219 L733 219 L724 282 Z M862 205 L920 199 L914 211 L866 219 L834 271 Z',
''),
]
parts = ['<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="480" viewBox="0 0 1000 480">']
def path(d, color, stroke=None, width=0):
    if not d:
        return
    line = f' stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round"' if stroke else ''
    parts.append(f'<path d="{d}" fill="{color}" fill-rule="evenodd"{line}/>')
def group(name, matrix=''):
    parts.append(f'<g id="{name}"' + (f' transform="{matrix}"' if matrix else '') + '>')
def end():
    parts.append('</g>')
# Layered outlines have rounded joins for tiny on-screen sizes. Flat fills
# and Bézier paths keep all artwork portable to the Compatibility renderer.
group('storm-run', 'matrix(.919 -.052 -.154 .882 100 69)')
ball = 'M824 103 C824 29 933 29 933 103 C933 175 824 175 824 103 Z'
sweep = 'M824 120 Q875 171 965 64 Q927 171 810 187 Z'
def silhouettes(color, width):
    for d in [ball, sweep]+[glyph[1] for glyph in upper+lower]:
        path(d,color,color,width)
for name,x,y,color,w in [
    ('rim-back',-12,20,foam,25), ('rim-edge',0,0,foam,25),
    ('deep-shadow',-12,20,ink,18), ('shadow-inset',-8,11,pine,17),
    ('keyline',0,0,ink,18)]:
    group(name, f'translate({x} {y})')
    path('M106 208 L169 193 L261 82 L535 63 L741 94 L775 163 L848 152 L877 215 L864 391 L654 391 L414 390 L51 402 L52 274 Z', color, color, w)
    silhouettes(color,w)
    end()
# Keep the counters clean when the mark is reduced to menu size.
group('clean-counters')
path('M263 37 H356 V152 H263 Z M91 54 H143 V139 H91 Z M455 36 H526 V158 H456 Z',ink)
path('M159 163 L246 87 L313 117 L429 104 L589 35 L735 31 L742 178 L838 135 L850 148 L859 221 L865 317 L742 367 L621 371 L535 379 L489 337 L412 375 L328 369 L287 370 L189 318 L90 296 L85 210 L134 175 Z',ink)
path('M171 99 L252 94 L239 142 L155 156 Z M395 38 L435 40 L431 129 L379 123 Z M614 217 L722 218 L720 334 L609 357 Z M716 41 L806 39 L794 160 L724 157 Z',ink)
end()
for collection,body,shade,light in [(upper,milk,frost,white),(lower,gold,ember,sun)]:
    for i,(glyph,d,s,h,a) in enumerate(collection):
        group(('top-' if collection is upper else 'base-') + glyph)
        path(d,body)
        path(s,shade)
        path(h,light)
        path(a,light)
        end()
# Paw-print counter, every toe individually drawn.
group('cobie-print','rotate(-10 313 98)')
path('M289 114 C289 108 297 104 301 96 Q312 79 324 95 C331 103 338 108 338 115 Q337 126 324 124 C312 120 309 120 300 123 Q288 125 289 114 Z',gold)
path('M297 70 C297 55 314 55 313 72 C313 87 297 87 297 70 Z M318 68 C321 52 338 57 333 72 C329 87 314 82 318 68 Z M281 91 C276 79 290 73 295 86 C300 99 285 103 281 91 Z M333 89 C338 75 351 82 345 94 C339 106 328 100 333 89 Z',gold)
end()
group('runaway-ball')
path(ball,'#fce54c')
path('M833 130 Q892 145 923 78 Q945 126 903 150 Q867 168 833 130 Z','#f5a01b')
path('M839 65 Q868 93 870 156 L862 155 Q860 96 833 75 Z M922 69 Q900 70 896 93 Q890 125 927 127 L922 137 Q878 131 886 90 Q890 67 915 61 Z',white)
path('M851 59 Q870 48 898 56 L883 62 L859 65 Z',white)
path('M824 159 Q913 155 965 64 Q936 154 815 183 Z',gold)
path('M840 169 Q911 149 945 106 Q908 156 840 177 Z',ember)
path('M837 30 L926 4 L900 27 Z M930 41 L958 31 L952 42 Z',gold)
end()
# Wind-cut sparkle beyond the upper curve of the C.
path('M55 -27 Q55 13 88 15 Q57 18 54 51 Q52 19 20 17 Q51 13 55 -27 Z',white,ink,7)
path('M55 -27 Q55 13 88 15 Q57 18 54 51 Q52 19 20 17 Q51 13 55 -27 Z',white)
# Two fragments of field paint cutting the left side of the silhouette.
path('M-53 95 L27 89 L26 99 Z M-32 148 L28 142 L30 152 Z M-32 275 L1 271 L1 282 Z',milk)
path('M12 439 Q349 395 904 431 Q434 418 107 450 Z',ink,ink,11)
path('M12 439 Q349 395 904 431 Q434 418 107 450 Z',gold)
path('M30 438 Q176 419 345 421 L90 444 Z',sun)
end()
parts.append('</svg>')
(OUT/'cobie_storm_run.svg').write_text('\n'.join(parts)+'\n', encoding='utf-8')
