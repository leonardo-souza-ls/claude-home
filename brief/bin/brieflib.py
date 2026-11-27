"""Shared code for build-brief and render-journal.

Every write goes through write_data(): validate, write a temp file, re-read it,
then atomically replace data/data.json. On any error the old file stays.
"""
import datetime
import json
import os
import re
import sys
import tempfile

sys.dont_write_bytecode = True

HOME = os.path.expanduser('~/Projetos/Lawnstarter/home')
VAULT = os.path.join(HOME, 'vault')
BRIEF = os.path.join(HOME, 'brief')
DATA = os.path.join(BRIEF, 'data', 'data.json')
JUDGEMENT = os.path.join(BRIEF, 'data', 'judgement.json')
JOURNAL_DAYS = 10

EM = '\u2014'
EN = '\u2013'


class BriefError(Exception):
    pass


def clean(s):
    """Plain text rule: no em or en dashes in anything the page shows."""
    if not isinstance(s, str):
        return s
    s = s.replace(' ' + EM + ' ', ', ').replace(EM, ', ')
    return s.replace(' ' + EN + ' ', ' to ').replace(EN, '-')


def clean_all(o):
    if isinstance(o, dict):
        return {k: clean_all(v) for k, v in o.items()}
    if isinstance(o, list):
        return [clean_all(v) for v in o]
    return clean(o)


def now_iso():
    return datetime.datetime.now().astimezone().isoformat(timespec='seconds')


# ---------- journal ----------

def journal_days(n=JOURNAL_DAYS):
    jd = os.path.join(VAULT, 'Journal')
    if not os.path.isdir(jd):
        raise BriefError('journal folder missing: ' + jd)
    files = sorted(f for f in os.listdir(jd) if re.match(r'\d{4}-\d\d-\d\d\.md$', f))[-n:]
    days = []
    for f in reversed(files):
        with open(os.path.join(jd, f), encoding='utf-8') as fh:
            t = fh.read()
        t = re.sub(r'^---\n.*?\n---\n', '', t, flags=re.S).strip()
        m = re.search(r'## TLDR\s*\n+(.+)', t)
        title = (m.group(1).split('. ')[0] if m else f[:-3]).strip().rstrip('.')
        if len(title) > 70:
            title = title[:67].rsplit(' ', 1)[0] + '...'
        days.append({'date': f[:-3], 'title': clean(title), 'markdown': clean(t)})
    return days


# ---------- validation ----------

STATUS = {'live', 'waiting', 'blocked', 'needs'}
KIND = {'review', 'decision', 'question', 'merge'}
HU_TYPE = {'incident', 'decision', 'update', 'thread'}
DATE_RE = re.compile(r'^\d{4}-\d\d-\d\d$')


def _err(errs, path, msg):
    errs.append('%s: %s' % (path, msg))


def _str(errs, path, v, required=True, empty_ok=False):
    if v is None and not required:
        return
    if not isinstance(v, str):
        _err(errs, path, 'must be a string')
    elif not v.strip() and not empty_ok:
        _err(errs, path, 'must not be empty')


def _link(errs, path, v, required=False):
    if v is None:
        if required:
            _err(errs, path, 'missing')
        return
    if not isinstance(v, str):
        _err(errs, path, 'must be a string')
    elif v and not re.match(r'^https?://', v):
        _err(errs, path, 'must be an http(s) URL or empty')
    elif required and not v:
        _err(errs, path, 'must not be empty')


def _list(errs, path, v, maxn=None):
    if not isinstance(v, list):
        _err(errs, path, 'must be a list')
        return []
    if maxn is not None and len(v) > maxn:
        _err(errs, path, 'max %d items, got %d' % (maxn, len(v)))
    out = []
    for i, x in enumerate(v):
        if not isinstance(x, dict):
            _err(errs, '%s[%d]' % (path, i), 'must be an object')
        else:
            out.append(('%s[%d]' % (path, i), x))
    return out


def validate(d, daily=True):
    """Check the documented shape (brief/README.md). daily=True also bans SAMPLE items."""
    errs = []
    if not isinstance(d, dict):
        return ['root: must be an object']
    try:
        datetime.datetime.fromisoformat(d.get('updatedAt', ''))
        if not re.search(r'([+-]\d\d:\d\d|Z)$', d.get('updatedAt', '')):
            _err(errs, 'updatedAt', 'needs a UTC offset')
    except (TypeError, ValueError):
        _err(errs, 'updatedAt', 'must be ISO time with offset')
    if not isinstance(d.get('date'), str) or not DATE_RE.match(d['date']):
        _err(errs, 'date', 'must be YYYY-MM-DD')

    t = d.get('today')
    if not isinstance(t, dict):
        _err(errs, 'today', 'must be an object')
        t = {}
    for p, x in _list(errs, 'today.focus', t.get('focus'), 3):
        _str(errs, p + '.what', x.get('what'))
        _str(errs, p + '.why', x.get('why'))
        _link(errs, p + '.link', x.get('link'), True)
        _str(errs, p + '.tag', x.get('tag'), required=False, empty_ok=True)
    for p, x in _list(errs, 'today.needsYou', t.get('needsYou')):
        if x.get('kind') not in KIND:
            _err(errs, p + '.kind', 'must be one of ' + ','.join(sorted(KIND)))
        _str(errs, p + '.title', x.get('title'))
        _link(errs, p + '.link', x.get('link'), True)
        _str(errs, p + '.note', x.get('note'), required=False, empty_ok=True)
    for p, e in _list(errs, 'today.inFlight', t.get('inFlight')):
        _str(errs, p + '.epic', e.get('epic'))
        _link(errs, p + '.link', e.get('link'))
        for q, x in _list(errs, p + '.items', e.get('items')):
            _str(errs, q + '.key', x.get('key'))
            _str(errs, q + '.title', x.get('title'))
            if x.get('status') not in STATUS:
                _err(errs, q + '.status', 'must be one of ' + ','.join(sorted(STATUS)))
            _str(errs, q + '.label', x.get('label'), required=False, empty_ok=True)
            _link(errs, q + '.link', x.get('link'))
    for p, x in _list(errs, 'today.headsUp', t.get('headsUp')):
        if x.get('type') not in HU_TYPE:
            _err(errs, p + '.type', 'must be one of ' + ','.join(sorted(HU_TYPE)))
        _str(errs, p + '.title', x.get('title'))
        _str(errs, p + '.when', x.get('when'), empty_ok=True)
        _link(errs, p + '.link', x.get('link'))
    for p, x in _list(errs, 'today.followUps', t.get('followUps')):
        _str(errs, p + '.title', x.get('title'))
        _str(errs, p + '.due', x.get('due'), required=False, empty_ok=True)
        _link(errs, p + '.link', x.get('link'))
    for p, x in _list(errs, 'today.watches', t.get('watches')):
        _str(errs, p + '.title', x.get('title'))
        if x.get('status') not in STATUS:
            _err(errs, p + '.status', 'must be one of ' + ','.join(sorted(STATUS)))
        _str(errs, p + '.when', x.get('when'), empty_ok=True)
        _link(errs, p + '.link', x.get('link'))

    g = d.get('growth')
    if not isinstance(g, dict):
        _err(errs, 'growth', 'must be an object')
        g = {}
    for p, x in _list(errs, 'growth.pillars', g.get('pillars')):
        if x.get('n') not in (1, 2, 3, 4, 5):
            _err(errs, p + '.n', 'must be 1-5')
        _str(errs, p + '.name', x.get('name'))
        for k in ('count', 'target'):
            if not isinstance(x.get(k), int) or x.get(k) < 0:
                _err(errs, p + '.' + k, 'must be an int >= 0')
    for p, x in _list(errs, 'growth.opportunities', g.get('opportunities'), 3):
        _str(errs, p + '.title', x.get('title'))
        if x.get('pillar') is not None and x.get('pillar') not in (1, 2, 3, 4, 5):
            _err(errs, p + '.pillar', 'must be 1-5 or absent')
        _str(errs, p + '.why', x.get('why'))
        _link(errs, p + '.link', x.get('link'), True)
        _str(errs, p + '.step', x.get('step'))

    a = d.get('ai')
    if not isinstance(a, dict):
        _err(errs, 'ai', 'must be an object')
        a = {}
    for p, x in _list(errs, 'ai.news', a.get('news'), 5):
        for k in ('headline', 'source', 'what', 'try'):
            _str(errs, p + '.' + k, x.get(k))
        _link(errs, p + '.link', x.get('link'), True)
    for p, x in _list(errs, 'ai.auditor', a.get('auditor')):
        _str(errs, p + '.title', x.get('title'))
        _str(errs, p + '.detail', x.get('detail'), empty_ok=True)

    j = d.get('journal')
    if not isinstance(j, dict):
        _err(errs, 'journal', 'must be an object')
        j = {}
    for p, x in _list(errs, 'journal.days', j.get('days')):
        if not isinstance(x.get('date'), str) or not DATE_RE.match(x['date']):
            _err(errs, p + '.date', 'must be YYYY-MM-DD')
        _str(errs, p + '.title', x.get('title'))
        if not isinstance(x.get('markdown', x.get('html')), str):
            _err(errs, p, 'needs markdown or html')

    s = json.dumps(d, ensure_ascii=False)
    if EM in s:
        _err(errs, 'text', 'contains an em dash')
    if daily and re.search(r'"sample"\s*:\s*true', s):
        _err(errs, 'sample', 'SAMPLE items are not allowed in the daily run')
    return errs


# ---------- write ----------

def read_data(path=DATA):
    with open(path, encoding='utf-8') as fh:
        return json.load(fh)


def write_data(d, path=DATA):
    d = clean_all(d)
    errs = validate(d)
    if errs:
        raise BriefError('data.json shape check failed:\n  ' + '\n  '.join(errs[:40]))
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix='.data-', suffix='.json', dir=folder)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8') as fh:
            json.dump(d, fh, ensure_ascii=False, indent=1)
            fh.write('\n')
            fh.flush()
            os.fsync(fh.fileno())
        errs = validate(read_data(tmp))
        if errs:
            raise BriefError('re-read check failed: ' + '; '.join(errs[:5]))
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)
    finally:
        if os.path.exists(tmp):
            os.unlink(tmp)
    return d


def run_main(fn):
    try:
        fn()
    except BriefError as e:
        print('brief: FAILED, data.json left untouched.\n' + str(e), file=sys.stderr)
        sys.exit(1)
    except Exception as e:  # any surprise also keeps the old file
        print('brief: FAILED (%s: %s), data.json left untouched.' % (type(e).__name__, e), file=sys.stderr)
        sys.exit(1)
