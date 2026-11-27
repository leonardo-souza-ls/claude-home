/* Pixel sprites. Each sprite is a list of rows; each char is a palette key, "." is empty. */
(function () {
  var P = {
    y: '#ffcd75', o: '#ef7d57', r: '#b13e53', p: '#5d275d', g: '#38b764', l: '#a7f070',
    d: '#257179', b: '#3b5dc9', s: '#41a6f6', c: '#73eff7', w: '#f4f4f4', G: '#94b0c2',
    m: '#566c86', n: '#333c57', k: '#1a1c2c'
  };
  var S = {
    sun: [
      '.....oo.....', '.o...oo...o.', '..o......o..', '....yyyy....', '...yyyyyy...', 'oo.ykyyky.oo',
      'oo.yyyyyy.oo', '...yykkyy...', '....yyyy....', '..o......o..', '.o...oo...o.', '.....oo.....'
    ],
    bigsun: [
      '.......oo.......', '..o....oo....o..', '...o........o...', '......yyyy......', '....yyyyyyyy....',
      '...yyyyyyyyyy...', 'oo.yyyyyyyyyy.oo', 'oo.kkkkyykkkk.oo', '...ykkyyyykky...', '...yyyyyyyyyy...',
      '...yyykkkkyyy...', '....yyyyyyyy....', '......yyyy......', '...o........o...', '..o....oo....o..',
      '.......oo.......'
    ],
    sprout: [
      '............', '.ll......ll.', 'lggl....lggl', 'lgggl..lgggl', '.lgggllgggl.', '..llggggll..',
      '.....gg.....', '.....gg.....', '..oooooooo..', '..roooooor..', '...roooor...', '...rrrrrr...'
    ],
    robot: [
      '.....oo.....', '.....GG.....', '..GGGGGGGG..', '.GwwwwwwwwG.', '.GwkcwwkcwG.', '.GwwwwwwwwG.',
      '.GwwrrrrwwG.', '..GGGGGGGG..', '...mbbbbm...', 'G..mbyybm..G', '...mbbbbm...', '...mm..mm...'
    ],
    book: [
      '............', '.nnnn..nnnn.', 'nwwwwnnwwwwn', 'nwGGwnnwGGwn', 'nwwwwnnwwwwn', 'nwGGwnnwGGwn',
      'nwwwwnnwwwwn', 'nwGGwnnwGGwn', 'nwwwwnnwwwwn', 'nnnnwnnwnnnn', '.rrrrrrrrrr.', '............'
    ],
    flag: ['k.......', 'krrrr...', 'krrrrr..', 'krrrr...', 'k.......', 'k.......', 'k.......', 'kk......'],
    bell: ['...yy...', '..yyyy..', '.yyyyyy.', '.yyyyyy.', '.yyyyyy.', 'yyyyyyyy', '........', '...oo...'],
    alert: ['rrrrrrrr', 'rrrwwrrr', 'rrrwwrrr', 'rrrwwrrr', 'rrrwwrrr', 'rrrrrrrr', 'rrrwwrrr', 'rrrrrrrr'],
    eye: ['........', '..wwww..', '.wwbbww.', 'wwbkkbww', '.wwbbww.', '..wwww..', '........', '........'],
    ask: ['bbbbbbbb', 'bbwwwwbb', 'bbbbbwbb', 'bbbwwwbb', 'bbbwbbbb', 'bbbbbbbb', 'bbbwbbbb', '..bb....'],
    star: ['...yy...', '...yy...', 'yyyyyyyy', '.yyyyyy.', '..yyyy..', '.yy..yy.', 'yy....yy', '........'],
    gem: ['..cccc..', '.cwcccs.', 'cwcccssb', '.ccsssb.', '..cssb..', '...sb...', '........', '........'],
    heart: ['.rr.rr..', 'rwrrrrr.', 'rrrrrrr.', 'rrrrrrr.', '.rrrrr..', '..rrr...', '...r....', '........'],
    quest: ['.oooooo.', 'oyyyyyyo', 'oykkkkyo', 'oyyyyyyo', 'oykkkyyo', 'oyyyyyyo', 'oykkkkyo', '.oooooo.']
  };
  function svg(name) {
    var rows = S[name];
    if (!rows) return '';
    var h = rows.length, w = rows[0].length, out = '';
    for (var y = 0; y < h; y++) {
      var x = 0;
      while (x < w) {
        var ch = rows[y][x];
        if (ch === '.' || !P[ch]) { x++; continue; }
        var run = 1;
        while (x + run < w && rows[y][x + run] === ch) run++;
        out += '<rect x="' + x + '" y="' + y + '" width="' + run + '" height="1" fill="' + P[ch] + '"/>';
        x += run;
      }
    }
    return '<svg class="sprite" viewBox="0 0 ' + w + ' ' + h + '" shape-rendering="crispEdges" aria-hidden="true" focusable="false">' + out + '</svg>';
  }
  window.Sprites = { svg: svg };
  function paint(root) {
    (root || document).querySelectorAll('[data-sprite]').forEach(function (el) {
      if (!el.firstChild) el.innerHTML = svg(el.getAttribute('data-sprite'));
    });
  }
  window.Sprites.paint = paint;
  paint();
})();
