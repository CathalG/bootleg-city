// Draws the stand-in back room pictures, one per racket, as flat lamp-lit
// scenes: assets/art/rackets/<racket_id>.png. A painted picture saved under the
// same name replaces one (prompts: assets/art/rackets/PROMPTS.md), so name the
// ids you want redrawn once painted ones start to land.
// Run from the repo root (needs Playwright):
//   node assets/art/tools/make_racket_standins.js [racket_id ...]
const path = require('path');
const { chromium } = require('playwright');
const OUT = path.join(__dirname, '..', 'rackets');

const rect = (x, y, w, h, f, more = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${f}" ${more}/>`;
const circ = (x, y, r, f, more = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${more}/>`;
const oval = (x, y, rx, ry, f, more = '') => `<ellipse cx="${x}" cy="${y}" rx="${rx}" ry="${ry}" fill="${f}" ${more}/>`;
const shape = (d, f, more = '') => `<path d="${d}" fill="${f}" ${more}/>`;
const line = (d, c, w, more = '') => `<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" ${more}/>`;
const at = (x, y, inner, s = 1, turn = 0) => `<g transform="translate(${x} ${y}) rotate(${turn}) scale(${s})">${inner}</g>`;
const many = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('');

const WOOD = '#6b3f20', WOOD_HI = '#9a6232', WOOD_LO = '#3d2212', BRASS = '#d6a552', BRASS_HI = '#f3cf7c';
const COPPER = '#b5622e', COPPER_HI = '#e59a58', PAPER = '#efe0b8', FELT = '#2f6b4a', FELT_HI = '#418a61';
const RED = '#a8321f', DARK = '#17100b', SKIN = '#d9a273', STEEL = '#7d8583', STEEL_HI = '#b4bcb6';

// ---- rooms and things

const planks = (c, lo) => rect(0, 0, 512, 380, c) + many(9, i => line(`M${i * 64} 0V380`, lo, 3));
const bricks = (c, lo) => rect(0, 0, 512, 380, c) + many(10, r => line(`M0 ${r * 38}H512`, lo, 3) + many(8, i => line(`M${i * 76 + (r % 2) * 38} ${r * 38}v38`, lo, 3)));
const papered = (c, lo) => rect(0, 0, 512, 380, c) + many(12, i => rect(i * 44, 0, 14, 380, lo)) + rect(0, 300, 512, 80, WOOD_LO) + rect(0, 296, 512, 8, WOOD);
const floor = (c = '#2f1c10') => rect(0, 372, 512, 140, c) + many(6, i => line(`M${i * 110 - 30} 512L${120 + i * 55} 372`, '#1d110a', 3));
const lamp = (x, y, shade = '#1f4a35') => line(`M${x} 0V${y}`, DARK, 5) + shape(`M${x - 58} ${y + 44}Q${x - 46} ${y} ${x} ${y}T${x + 58} ${y + 44}Z`, shade) + oval(x, y + 44, 58, 9, '#fff0b4');
const glow = (x, y, r, c = '#ffcf70', o = 0.55) => `<radialGradient id="g${x}-${y}"><stop offset="0" stop-color="${c}" stop-opacity="${o}"/><stop offset="1" stop-color="${c}" stop-opacity="0"/></radialGradient>` + circ(x, y, r, `url(#g${x}-${y})`);

const bottle = (c, label = PAPER) => shape('M-13 0V-58Q-13 -70 -6 -76V-100H6V-76Q13 -70 13 -58V0Z', c) + rect(-13, -46, 26, 24, label) + rect(-7, -106, 14, 9, WOOD) + rect(-9, -64, 4, 58, '#ffffff', 'opacity=".25"');
const glass = shape('M-15 -36H15L11 0H-11Z', '#d9e4d6', 'opacity=".55"') + shape('M-13 -22H13L11 0H-11Z', '#d98a2b');
const suit = { spade: 'M0 -13C4 -5 12 -2 12 5C12 11 4 12 2 7L5 14H-5L-2 7C-4 12 -12 11 -12 5C-12 -2 -4 -5 0 -13Z', heart: 'M0 13C-14 3 -13 -10 -6 -10Q-1 -10 0 -4Q1 -10 6 -10C13 -10 14 3 0 13Z', diamond: 'M0 -14L10 0L0 14L-10 0Z', club: 'M0 -13A6 6 0 0 1 5 -3A6 6 0 1 1 2 6L5 14H-5L-2 6A6 6 0 1 1 -5 -3A6 6 0 0 1 0 -13Z' };
const card = s => rect(-28, -40, 56, 80, '#f7efd9', 'rx="6" stroke="#5b4630" stroke-width="2"') + `<g transform="scale(1.5)">${shape(suit[s], s === 'heart' || s === 'diamond' ? RED : DARK)}</g>`;
const chips = (n, c) => many(n, i => oval(0, -i * 9, 24, 9, '#0008') + oval(0, -i * 9 - 3, 24, 9, c) + oval(0, -i * 9 - 3, 13, 4.5, PAPER));
const die = spots => rect(-34, -34, 68, 68, '#f7efd9', 'rx="12" stroke="#5b4630" stroke-width="3"') + spots.map(([x, y]) => circ(x * 18, y * 18, 7.5, DARK)).join('');
const crate = (w = 110, h = 84) => rect(0, 0, w, h, WOOD_HI) + many(3, i => rect(0, i * h / 3, w, 4, WOOD_LO)) + rect(0, 0, 11, h, WOOD) + rect(w - 11, 0, 11, h, WOOD) + rect(0, 0, w, h, 'none', `stroke="${WOOD_LO}" stroke-width="4"`);
const barrel = shape('M-40 -104Q-56 -52 -40 0H40Q56 -52 40 -104Z', WOOD_HI) + many(3, i => line(`M${-20 + i * 20} -102V-2`, WOOD, 3)) + line('M-46 -84H46M-46 -20H46', DARK, 8) + oval(0, -104, 40, 9, WOOD);
const notes = (c = '#7d9b6a') => rect(-46, -26, 92, 26, c) + many(3, i => line(`M-46 ${-20 + i * 7}H46`, '#4c6641', 2)) + shape('M-46 -26L-32 -40H60L46 -26Z', '#a5bf8c') + shape('M46 -26L60 -40V-14L46 0Z', '#5e7a4f') + rect(-10, -26, 20, 26, PAPER);
const coins = n => many(n, i => oval(0, -i * 7, 17, 6, '#8a6420') + oval(0, -i * 7 - 2, 17, 6, BRASS_HI));
const hat = (c, band) => oval(0, 0, 58, 13, c) + shape('M-34 -2Q-38 -44 -20 -44Q0 -34 20 -44Q38 -44 34 -2Z', c) + shape('M-35 -14H35L34 -2H-34Z', band);
// A man from behind or in shadow, hat on.
const man = (coat, brim = DARK) => shape('M-78 150Q-78 48 -34 36H34Q78 48 78 150Z', coat) + rect(-15, 12, 30, 34, '#a87449') + oval(0, -4, 27, 33, SKIN) + at(0, -20, hat(brim, '#5a2a1c'), 0.86);
const table = (y, top = WOOD_HI) => rect(0, y, 512, 24, top) + rect(0, y + 24, 512, 512 - y, WOOD) + many(5, i => line(`M${i * 120 + 20} ${y + 30}V512`, WOOD_LO, 4));
const felt = (y, ry = 92) => rect(0, 380, 512, 132, WOOD_LO) + oval(256, y + 16, 268, ry, WOOD_LO) + oval(256, y, 264, ry, WOOD) + oval(256, y, 240, ry - 14, FELT) + oval(256, y - 12, 170, ry - 40, FELT_HI);
const water = y => rect(0, y, 512, 512 - y, '#16323a') + many(7, i => line(`M${(i * 97) % 420} ${y + 24 + i * 18}h${60 + (i * 31) % 60}`, '#5d8a8c', 4, 'opacity=".6"'));

// ---- one scene per racket

const SCENES = {
	speakeasy: () => planks('#5a3520', '#43260f') + rect(40, 70, 432, 14, WOOD_LO) + rect(40, 190, 432, 14, WOOD_LO)
		+ many(8, i => at(78 + i * 52, 190, bottle(['#7a3d12', '#28543c', '#a5641c', '#3d2a52'][i % 4]), 0.95))
		+ many(8, i => at(78 + i * 52, 70, bottle(['#28543c', '#a5641c', '#7a3d12'][i % 3]), 0.6))
		+ glow(256, 170, 290) + lamp(256, 20) + table(350) + at(150, 350, bottle('#8a4a14'), 1.5) + at(250, 350, glass, 1.9) + at(332, 350, glass, 1.9)
		+ at(420, 350, shape('M-30 -50H30V0H-30Z', PAPER) + line('M30 -40Q54 -38 46 -18Q42 -8 30 -8', PAPER, 8) + oval(0, -50, 30, 7, '#5a2d10')),
	moonshine_still: () => bricks('#4a3024', '#33201a') + floor() + glow(170, 420, 230, '#ff8a2a', 0.8)
		+ rect(92, 384, 160, 76, '#3a2a24') + shape('M124 460Q120 420 148 432Q150 396 174 404Q190 420 196 408Q222 430 218 460Z', '#ff9a2e') + shape('M146 460Q146 436 170 428Q196 440 194 460Z', '#ffe08a')
		+ shape('M88 384Q60 260 130 238H214Q284 260 256 384Z', COPPER) + shape('M108 372Q88 280 140 250H158Q116 290 130 372Z', COPPER_HI) + line('M92 340H252M96 290H248', '#7d3c18', 5)
		+ shape('M136 240Q140 176 172 170Q204 176 208 240Z', COPPER) + line('M172 172Q176 110 250 112T372 216', COPPER, 24) + line('M176 160Q186 114 250 106T370 206', COPPER_HI, 6)
		+ at(372, 330, shape('M-52 -120H52V60H-52Z', WOOD_HI) + line('M-52 -90H52M-52 30H52', DARK, 8)) + line('M330 236h84M330 262h84M330 288h84M330 314h84', COPPER_HI, 10) + line('M424 366h28v24', COPPER, 10)
		+ line('M452 396v22', '#cfe3df', 5) + at(452, 476, shape('M-24 0V-40Q-24 -52 -12 -54V-64H12V-54Q24 -52 24 -40V0Z', '#cfe3df', 'opacity=".75"')),
	card_games: () => papered('#4c2f26', '#432820') + glow(256, 220, 300) + lamp(256, 40) + at(108, 210, man('#2d2f36'), 1) + at(404, 210, man('#4a3a24', '#3a2c1c'), 1) + felt(400, 108)
		+ at(168, 414, card('spade'), 1.15, -24) + at(212, 398, card('heart'), 1.15, -8) + at(258, 396, card('club'), 1.15, 8) + at(302, 408, card('diamond'), 1.15, 22) + at(386, 430, chips(5, RED)) + at(420, 402, chips(3, '#23415e')) + at(100, 440, glass, 1.4),
	dice_games: () => bricks('#4e3228', '#38231c') + floor('#3a2a20') + glow(256, 330, 280) + shape('M60 396L452 380L500 496L16 504Z', '#7a2c22') + shape('M80 408L438 394L474 480L44 488Z', '#94402f')
		+ at(196, 352, die([[-1, -1], [1, 1], [0, 0], [-1, 1], [1, -1]]), 1.5, -14) + at(330, 384, die([[-1, -1], [1, 1]]), 1.35, 18)
		+ at(420, 452, coins(5), 1.3) + at(82, 464, coins(3), 1.3) + at(256, 476, notes(), 0.8, -5) + shape('M330 0H512V170Q470 180 440 150L380 220Q360 226 356 206L388 130Q350 80 330 0Z', '#2d2f36') + shape('M388 130L440 150L396 224Q372 254 352 236Q344 218 356 200Z', SKIN),
	gambling_den: () => papered('#41301f', '#372817') + glow(256, 230, 300) + lamp(256, 24) + felt(400, 116)
		+ at(206, 330, oval(0, 26, 150, 84, WOOD_LO) + oval(0, 8, 150, 84, WOOD_HI) + oval(0, 6, 126, 68, DARK) + many(18, i => { const a = i * Math.PI / 9, b = a + Math.PI / 9; const p = (t, k) => `${(Math.cos(t) * 126 * k).toFixed(1)} ${(6 + Math.sin(t) * 68 * k).toFixed(1)}`; return shape(`M${p(a, .96)}L${p(b, .96)}L${p(b, .55)}L${p(a, .55)}Z`, i % 2 ? RED : '#241a14', `stroke="${BRASS}" stroke-width="2"`); }) + oval(0, 6, 68, 36, WOOD_HI) + rect(-6, -46, 12, 52, BRASS) + line('M-34 0H34', BRASS_HI, 9) + circ(0, -48, 11, BRASS_HI) + circ(82, 40, 8, '#fff'))
		+ at(410, 400, chips(8, '#23415e')) + at(446, 424, chips(5, RED)) + at(386, 440, chips(4, FELT)),
	numbers_racket: () => planks('#53402c', '#43321f') + rect(70, 44, 372, 200, '#24332c', `stroke="${WOOD_HI}" stroke-width="12"`)
		+ `<g font-family="Limelight, Georgia, serif" font-weight="700" font-size="112" fill="#efe9d2" text-anchor="middle"><text x="148" y="184">4</text><text x="256" y="184">1</text><text x="364" y="184">7</text></g>` + glow(256, 260, 280, '#ffcf70', 0.35) + table(370)
		+ at(150, 380, shape('M-86 40L-66 -60H68L86 40Z', PAPER) + many(5, i => line(`M${-62 + i * 2} ${-42 + i * 17}H${62 - i * 2}`, '#8d7752', 4)), 1, -4) + many(7, i => at(272 + (i % 4) * 44, 420 - Math.floor(i / 4) * 34, rect(-19, -13, 38, 26, '#f7efd9', 'stroke="#8d7752" stroke-width="2"') + line('M-10 -3h20M-10 5h12', '#5b4630', 3), 1, (i * 37) % 40 - 20))
		+ at(446, 372, coins(9), 1.4) + at(180, 356, rect(-70, -5, 120, 11, BRASS) + shape('M50 -5L72 0L50 6Z', DARK), 1, -22),
	prizefight_ring: () => rect(0, 0, 512, 512, '#1c1511') + many(9, i => at(28 + i * 57, 214 + (i % 2) * 16, circ(0, 0, 21, '#4b3626') + at(0, -13, hat('#33251a', '#1a120c'), 0.55) + rect(-32, 20, 64, 70, '#2a1e16'))) + glow(256, 210, 320, '#ffe2a0', 0.6)
		+ shape('M0 400L70 330H442L512 400V512H0Z', '#c8b48a') + shape('M0 420L512 420V512H0Z', '#a8946c') + rect(40, 190, 18, 260, WOOD_HI) + rect(454, 190, 18, 260, WOOD_HI)
		+ at(184, 250, circ(0, -78, 28, SKIN) + shape('M-28 -88Q-24 -114 4 -108Q28 -104 26 -84Q0 -96 -28 -88Z', '#3a2114') + shape('M-36 -44Q0 -58 34 -44L28 48H-28Z', SKIN) + line('M28 -34L74 -22L104 -56', SKIN, 23) + circ(108, -62, 19, SKIN) + line('M-24 -30L10 6L52 -4', '#c48c5e', 22) + circ(58, -6, 18, '#c48c5e') + shape('M-32 44H32L40 100H4L0 76L-6 100H-44Z', RED) + line('M-24 100L-40 168M22 100L34 168', SKIN, 23) + line('M-48 174h24M28 174h28', DARK, 15))
		+ at(344, 250, `<g transform="scale(-1 1)">` + circ(6, -74, 28, '#c08a5c') + shape('M-22 -84Q-18 -110 10 -104Q34 -100 32 -80Q6 -92 -22 -84Z', DARK) + shape('M-36 -42Q0 -54 34 -42L28 48H-28Z', '#c08a5c') + line('M28 -30L50 6L42 -40', '#c08a5c', 22) + circ(42, -46, 18, '#c08a5c') + line('M-20 -28L16 14L30 -24', '#a87449', 21) + circ(30, -28, 17, '#a87449') + shape('M-32 44H32L40 100H4L0 76L-6 100H-44Z', '#23415e') + line('M-24 100L-40 168M22 100L34 168', '#c08a5c', 23) + line('M-48 174h24M28 174h28', DARK, 15) + '</g>')
		+ line('M0 268H512M0 330H512M0 392H512', '#e8dcc0', 8) + lamp(256, 10, '#2b3a33'),
	casino: () => rect(0, 0, 512, 400, '#5a1f22') + many(9, i => shape(`M${i * 60} 0q30 200 0 400h30q30 -200 0 -400z`, '#6f2a2a')) + glow(256, 110, 280, '#ffe7a8', 0.7)
		+ line('M256 0V40', BRASS, 6) + shape('M130 76Q256 150 382 76L352 70Q256 116 160 70Z', BRASS) + many(7, i => { const x = 142 + i * 38, y = 74 + 32 * Math.sin((i + .5) / 7 * Math.PI); return rect(x - 5, y - 34, 10, 26, PAPER) + oval(x, y - 44, 7, 12, '#fff3b8') + line(`M${x} ${y + 6}v20`, '#cfe3df', 4) + shape(`M${x} ${y + 24}l7 11l-7 11l-7 -11z`, '#e6f3ee'); })
		+ felt(410, 112) + at(256, 292, shape('M-84 130Q-80 20 -34 6H34Q80 20 84 130Z', '#14110f') + shape('M-24 6L0 74L24 6Z', '#f4ecd8') + shape('M-20 12L0 22L20 12V34L0 24L-20 34Z', DARK) + oval(0, -30, 28, 36, SKIN) + shape('M-29 -36Q-28 -70 0 -68Q28 -70 29 -36Q14 -54 0 -54T-29 -36Z', '#24160d') + line('M-9 -14Q0 -20 9 -14', '#24160d', 5))
		+ at(196, 430, card('heart'), 0.95, -10) + at(256, 426, card('spade'), 0.95) + at(316, 430, card('diamond'), 0.95, 10) + at(92, 428, chips(9, BRASS)) + at(132, 450, chips(6, RED)) + at(420, 428, chips(10, '#23415e')) + at(380, 452, chips(5, BRASS)),
	brothel: () => papered('#5c2430', '#4d1b27') + floor('#3a1d17') + rect(276, 100, 150, 290, WOOD_LO) + rect(290, 114, 122, 276, WOOD) + rect(304, 130, 94, 100, 'none', `stroke="${WOOD_LO}" stroke-width="5"`) + rect(304, 250, 94, 110, 'none', `stroke="${WOOD_LO}" stroke-width="5"`) + circ(398, 246, 9, BRASS_HI)
		+ glow(170, 150, 250, '#ff5a3c', 0.75) + at(170, 116, line('M-46 60Q-60 20 0 10', BRASS, 7) + shape('M-40 70Q-46 14 0 10Q46 14 40 70Z', '#d8452e') + oval(0, 70, 40, 8, '#ffd9a0') + many(9, i => line(`M${-36 + i * 9} 74v16`, BRASS_HI, 3)))
		+ shape('M0 512V300L60 300V344L120 344V388L180 388V432L240 432V476L300 476V512Z', '#85502c') + shape('M0 300H60V312H0ZM60 344H120V356H60ZM120 388H180V400H120ZM180 432H240V444H180ZM240 476H300V488H240Z', RED) + line('M10 210L300 420', WOOD_HI, 13) + many(5, i => line(`M${28 + i * 60} ${226 + i * 43}v82`, WOOD_HI, 7)) + circ(304, 416, 16, BRASS)
		+ shape('M426 0H512V400Q470 330 474 190Q470 80 426 0Z', '#8c2f33') + line('M486 0Q490 200 498 380', '#6b2026', 7),
	grifters: () => rect(0, 0, 512, 512, '#3b2d22') + glow(256, 200, 310, '#ffcf70', 0.5) + shape('M0 0H250Q300 170 272 512H0Z', '#30343c') + shape('M40 0Q90 240 60 512H100Q130 240 90 0Z', '#282b32') + line('M222 0Q262 210 238 512', '#22252b', 7)
		+ shape('M108 262L250 246L254 280L112 298Z', '#454a54') + shape('M150 200H244V262L150 272Z', '#8a4a24') + shape('M164 212H230V222H164Z', '#7d9b6a') + rect(164, 190, 66, 20, '#a5bf8c')
		+ shape('M512 150V330L402 304L394 176Z', '#6b4a2a') + shape('M404 180L376 184L380 298L408 300Z', PAPER) + shape('M382 190Q320 170 236 214Q220 226 232 234Q280 226 300 226L246 250Q232 262 246 268L318 254Q300 276 310 284Q350 290 384 288Z', SKIN) + line('M236 224Q290 206 332 210M250 260Q296 246 330 240', '#a87449', 4)
		+ at(300, 430, line('M-150 -86Q-90 -20 -14 -34', BRASS_HI, 6, 'stroke-dasharray="3 9"') + circ(30, 0, 50, BRASS) + circ(30, 0, 39, '#f7efd9') + many(12, i => line(`M${30 + 32 * Math.cos(i * Math.PI / 6)} ${32 * Math.sin(i * Math.PI / 6)}l${3 * Math.cos(i * Math.PI / 6)} ${3 * Math.sin(i * Math.PI / 6)}`, DARK, 4)) + line('M30 0V-24M30 0L48 10', DARK, 5) + rect(20, -64, 20, 15, BRASS_HI)),
	counterfeit_press: () => bricks('#3f3a30', '#2f2b23') + floor() + glow(256, 210, 290) + lamp(400, 30) + rect(96, 120, 30, 320, STEEL) + rect(306, 120, 30, 320, STEEL) + rect(100, 120, 8, 320, STEEL_HI) + rect(80, 92, 272, 44, '#4f5856') + rect(80, 92, 272, 9, STEEL_HI)
		+ rect(202, 60, 28, 190, STEEL_HI) + many(6, i => line(`M202 ${146 + i * 15}l28 -8`, '#4f5856', 5)) + line('M80 62H352', DARK, 16) + circ(76, 62, 23, RED) + circ(356, 62, 23, RED) + rect(136, 244, 160, 34, '#4f5856') + rect(136, 244, 160, 8, STEEL_HI) + rect(70, 350, 292, 32, '#4f5856') + rect(70, 350, 292, 8, STEEL_HI) + rect(76, 430, 280, 26, '#3a4240')
		+ rect(130, 326, 172, 26, '#a5bf8c') + many(5, i => rect(138 + i * 33, 331, 26, 15, '#6c8a5a')) + at(438, 460, notes(), 1.1) + at(438, 430, notes(), 1.1) + at(438, 400, notes(), 1.1) + line('M362 210Q430 176 506 214', PAPER, 4) + many(3, i => at(394 + i * 42, 200 + i * 2, rect(-18, 0, 36, 58, '#a5bf8c', 'stroke="#4c6641" stroke-width="3"') + circ(0, 28, 10, '#6c8a5a'))),
	loan_shark: () => papered('#33402f', '#2b3728') + glow(256, 220, 290) + at(256, 176, man('#1f2126'), 1.35) + shape('M230 226L256 262L282 226L272 330H240Z', '#f0e6cf') + shape('M249 238H263L268 320L256 334L244 320Z', RED) + table(362) + at(104, 366, notes(), 1.15) + at(110, 336, notes(), 1.15)
		+ at(272, 408, shape('M-74 32L-58 -40H58L74 32Z', PAPER) + many(4, i => line(`M-46 ${-26 + i * 13}H46`, '#8d7752', 4)) + line('M10 24q10 -12 16 0t18 -2', '#23415e', 4)) + at(420, 396, rect(-62, -8, 124, 16, WOOD_HI, 'rx="7"') + rect(28, -12, 40, 24, WOOD, 'rx="9"'), 1.1, -12),
	insider_trading: () => papered('#283a42', '#22323a') + rect(270, 30, 206, 170, '#0f1a24', `stroke="${WOOD_HI}" stroke-width="12"`) + many(6, i => rect(284 + i * 32, 90 + (i * 47) % 60, 26, 110, '#24323c') + rect(292 + i * 32, 106 + (i * 47) % 60, 6, 9, '#ffd97a')) + glow(190, 230, 280) + table(376)
		+ at(166, 376, rect(-66, -26, 132, 26, WOOD_LO) + rect(-50, -42, 100, 18, BRASS) + shape('M-62 -42Q-62 -178 0 -178T62 -42Z', '#cfe3df', 'opacity=".28"') + circ(-14, -84, 30, BRASS) + circ(-14, -84, 14, WOOD_LO) + circ(28, -92, 22, BRASS_HI) + circ(28, -92, 9, WOOD_LO) + rect(-34, -56, 72, 14, STEEL) + line('M-40 -70Q-46 -150 -10 -164', '#fff', 5, 'opacity=".6"'))
		+ line('M200 306Q262 300 262 352T330 402T250 446T360 486', PAPER, 21) + line('M206 306Q262 302 262 352T330 402T250 446T360 486', '#6b5637', 4, 'stroke-dasharray="11 8"')
		+ at(424, 376, oval(0, 0, 46, 11, DARK) + rect(-11, -120, 22, 118, DARK) + shape('M-10 -120L-46 -150L-34 -176L14 -134Z', '#2b2320') + circ(-44, -164, 22, '#3a302b') + line('M20 -20V-104', BRASS, 13) + shape('M10 -104H30L38 -130H2Z', '#2b2320')),
	teamsters: () => rect(0, 0, 512, 380, '#2a3436') + many(8, i => rect(i * 66, 60 + (i * 53) % 70, 60, 320, '#1f282a')) + rect(0, 372, 512, 140, '#3f3a34') + glow(440, 380, 220, '#ffe2a0', 0.7)
		+ rect(30, 176, 250, 200, WOOD) + many(5, i => rect(30, 176 + i * 42, 250, 7, WOOD_LO)) + at(52, 96, crate(100, 82)) + at(160, 96, crate(100, 82)) + shape('M288 376V188H372Q386 190 390 208L402 262H462Q482 266 484 290V376Z', '#2f5a44') + shape('M304 204H362L376 262H304Z', '#e6d9a8') + circ(334, 236, 15, SKIN) + at(334, 226, hat(DARK, WOOD), 0.42) + rect(402, 272, 78, 8, '#418a61') + circ(478, 306, 17, '#fff0b4', `stroke="${BRASS}" stroke-width="6"`)
		+ rect(16, 372, 484, 20, DARK) + [100, 210, 420].map(x => circ(x, 404, 47, DARK) + circ(x, 404, 27, BRASS) + circ(x, 404, 8, DARK)).join(''),
	brewery: () => bricks('#5a3324', '#43251a') + floor('#3a2a20') + glow(250, 170, 300) + lamp(256, 10)
		+ [120, 330].map(x => at(x, 300, rect(-86, -110, 172, 146, COPPER) + oval(0, 36, 86, 20, '#7d3c18') + shape('M-86 -110Q-70 -176 -18 -186V-226H18V-186Q70 -176 86 -110Z', COPPER) + shape('M-70 -110Q-58 -160 -24 -172L-32 -110ZM-70 -100H-44V34H-70Z', COPPER_HI) + line('M-86 -108H86M-86 -20H86', '#7d3c18', 7) + circ(20, -64, 17, PAPER, `stroke="${BRASS}" stroke-width="5"`) + line('M20 -64L29 -74', RED, 4))).join('')
		+ line('M120 76V40H330V76', COPPER_HI, 13) + at(76, 482, barrel, 1.1) + at(188, 492, barrel, 1.1) + at(440, 486, barrel, 1.15) + at(316, 484, shape('M-36 -74H36L30 0H-30Z', '#d98a2b') + shape('M-44 -74Q-46 -98 -22 -94Q0 -112 20 -94Q46 -98 42 -74Z', '#fff6dc') + line('M34 -60Q66 -56 58 -28Q52 -12 32 -14', '#e9c98d', 9)),
	distillery: () => rect(0, 0, 512, 512, '#26343a') + many(4, i => rect(20 + i * 126, 30, 94, 150, '#4d6970') + line(`M${67 + i * 126} 30v150M${20 + i * 126} 80h94M${20 + i * 126} 130h94`, '#1a2529', 6)) + glow(250, 280, 300)
		+ [[96, 60], [216, 20], [336, 80]].map(([x, y]) => rect(x - 38, y, 76, 420 - y, COPPER) + rect(x - 28, y, 14, 420 - y, COPPER_HI) + oval(x, y, 38, 13, COPPER_HI) + many(Math.floor((400 - y) / 62), i => rect(x - 45, y + 36 + i * 62, 90, 11, '#7d3c18') + circ(x + 8, y + 72 + i * 62, 9, '#ffe9a8'))).join('')
		+ line('M96 60V34H180M254 60H336V80M336 60H440V250', COPPER_HI, 13) + rect(0, 262, 512, 13, DARK) + many(12, i => rect(i * 46, 212, 6, 52, DARK)) + rect(0, 208, 512, 7, DARK) + rect(0, 416, 512, 96, '#1a2327') + at(440, 416, shape('M-54 0V-120Q-54 -170 0 -176Q54 -170 54 -120V0Z', COPPER) + shape('M-40 -8V-118Q-38 -150 -16 -160V-8Z', COPPER_HI))
		+ at(148, 208, circ(0, -66, 13, SKIN) + at(0, -73, hat(WOOD, DARK), 0.4) + shape('M-20 0V-40Q-16 -52 0 -52T20 -40V0Z', '#1f2126')) + at(80, 500, barrel, 0.95) + at(182, 500, barrel, 0.95),
	rum_running: () => rect(0, 0, 512, 512, '#14242e') + circ(396, 92, 44, '#f3e7bd') + glow(396, 92, 180, '#f3e7bd', 0.5) + shape('M0 250V190L60 176L120 204L210 186L270 226L512 236V260H0Z', '#0d181f') + water(250) + many(6, i => line(`M${360 + (i % 2) * 20} ${270 + i * 16}h${70 - i * 6}`, '#f3e7bd', 5, 'opacity=".7"'))
		+ shape('M40 330H470Q452 414 396 424H110Q62 410 40 330Z', '#3f2616') + shape('M40 330H470L466 350H46Z', WOOD_HI) + line('M70 384H440', WOOD_LO, 4) + at(150, 250, crate(104, 82)) + at(262, 250, crate(104, 82)) + at(206, 168, crate(104, 82)) + at(96, 232, man('#1b1a1c', '#241a14'), 0.68) + line('M60 300L8 440', WOOD_HI, 9)
		+ at(420, 236, circ(0, 0, 21, SKIN) + at(0, -12, hat('#3a2c1c', DARK), 0.58) + shape('M-36 98V44Q-30 24 0 22T36 44V98Z', '#3a3a2c')) + glow(478, 270, 90, '#ffcf70', 0.9) + rect(468, 254, 20, 30, '#ffe9a8', `stroke="${DARK}" stroke-width="5"`) + line('M452 288L478 246', DARK, 5) + line('M0 440Q160 424 300 444T512 436', '#5d8a8c', 5, 'opacity=".7"'),
	import_ring: () => rect(0, 0, 512, 512, '#3a4a4e') + glow(130, 120, 260, '#ffcf70', 0.45) + rect(210, 96, 230, 80, '#d8cba4') + many(5, i => circ(238 + i * 44, 136, 12, '#24323c')) + rect(256, 10, 44, 90, RED) + rect(256, 10, 44, 20, DARK) + rect(346, 10, 44, 90, RED) + rect(346, 10, 44, 20, DARK) + shape('M150 172H512V380H226Q170 300 150 172Z', '#1d2427') + shape('M150 172H512V188H153Z', PAPER) + shape('M206 336H512V380H226Z', '#7d2c20') + many(6, i => circ(230 + i * 50, 236, 9, '#8d9a90'))
		+ line('M50 400V20L250 60', BRASS, 12) + line('M50 120L150 40', BRASS, 7) + line('M196 50V226', DARK, 5) + line('M196 226L144 262M196 226L248 262', DARK, 5) + at(142, 258, crate(108, 84)) + rect(0, 392, 512, 120, WOOD) + many(6, i => line(`M${i * 96} 392V512`, WOOD_LO, 5)) + rect(0, 392, 512, 12, WOOD_HI)
		+ at(300, 408, crate(100, 80)) + at(404, 408, crate(100, 80)) + at(352, 326, crate(100, 80)) + at(70, 484, barrel, 1.05) + at(190, 404, man('#2d2f36'), 0.7),
};

// One light for the set: warm grade, dark corners.
const finish = inner => `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 512 512"><defs>
<radialGradient id="edge" cx=".5" cy=".48" r=".72"><stop offset=".45" stop-color="#120a05" stop-opacity="0"/><stop offset="1" stop-color="#120a05" stop-opacity=".82"/></radialGradient>
</defs>
${inner}${rect(0, 0, 512, 512, '#c98a3a', 'opacity=".16" style="mix-blend-mode:multiply"')}${rect(0, 0, 512, 512, 'url(#edge)')}</svg>`;

(async () => {
	const ids = process.argv.length > 2 ? process.argv.slice(2) : Object.keys(SCENES);
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: 512, height: 512 } });
	for (const id of ids) {
		await page.setContent(`<body style="margin:0">${finish(SCENES[id]())}`);
		await page.screenshot({ path: path.join(OUT, id + '.png') });
	}
	await browser.close();
	console.log(ids.length + ' pictures');
})();
