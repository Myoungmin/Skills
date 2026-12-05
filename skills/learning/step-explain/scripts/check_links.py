#!/usr/bin/env python3
"""답 초안(markdown)의 로컬 파일 링크를 검사한다.

링크마다 한 줄을 찍는다.
  OK        파일이 있고 줄번호가 파일 안에 있다. 인용한 줄 원문을 함께 찍는다.
  MISSING   파일이나 폴더가 없다.
  BADLINE   #L 줄번호가 파일 밖이거나, 링크 글자(Stage.cs:42)와 #L 줄번호가 다르다.
  RELATIVE  절대 경로가 아니다.
http(s) 같은 외부 링크, 문서 안 앵커(#제목), 코드 블록 · 인라인 코드 안의 링크는 건너뛴다.

종료 코드: 모두 OK 면 0, 하나라도 문제가 있으면 1, 사용법 오류는 2.

사용: py -3 -I check_links.py <초안.md> [<초안.md> ...]
"""
import os
import re
import sys
from urllib.parse import unquote

LINK_RE = re.compile(r'(?<!!)\[([^\]\n]*)\]\(\s*(<[^>\n]+>|[^)\s]+)(?:\s+"[^"\n]*")?\s*\)')
FRAG_LINE_RE = re.compile(r'^L(\d+)(?:-L?(\d+))?$')
TEXT_LINE_RE = re.compile(r':(\d+)(?:-(\d+))?\s*$')
SCHEME_RE = re.compile(r'^[a-zA-Z][a-zA-Z0-9+.-]+:')   # 두 글자 이상: 드라이브 문자(D:)는 제외
CODE_SPAN_RE = re.compile(r'(`+)(.+?)\1')
FENCE_RE = re.compile(r'^\s*(```|~~~)')
QUOTE_MAX = 100

_line_cache = {}


def read_lines(path):
    if path not in _line_cache:
        with open(path, encoding='utf-8-sig', errors='replace') as f:
            _line_cache[path] = f.read().splitlines()
    return _line_cache[path]


def is_absolute(path):
    if os.name == 'nt':
        return bool(re.match(r'^[a-zA-Z]:[\\/]', path)) or path.startswith(('\\\\', '//'))
    return path.startswith('/')


def iter_links(text):
    """(초안 줄번호, 링크 글자, 대상) 을 낸다. 코드 블록과 인라인 코드는 건너뛴다."""
    in_fence = None
    for no, line in enumerate(text.splitlines(), 1):
        m = FENCE_RE.match(line)
        if m:
            if in_fence is None:
                in_fence = m.group(1)
            elif m.group(1) == in_fence:
                in_fence = None
            continue
        if in_fence:
            continue
        # 링크 글자 안의 `Stage.cs:42` 는 살리고, 링크 밖 인라인 코드는 지운다
        masked = CODE_SPAN_RE.sub(lambda c: ' ' * len(c.group(0)), line)
        for lm in LINK_RE.finditer(masked):
            start, end = lm.span()
            raw = line[start:end]
            real = LINK_RE.match(raw)
            if real:
                yield no, real.group(1).strip('`* '), real.group(2)


def check(target, label):
    """(상태, 설명) 을 돌려준다. 건너뛸 링크면 None."""
    target = target.strip('<>')
    if SCHEME_RE.match(target):
        return None
    path, _, frag = target.partition('#')
    if not path:
        return None
    path = unquote(path)
    if not is_absolute(path):
        return 'RELATIVE', '절대 경로가 아님'
    if not os.path.exists(path):
        return 'MISSING', '파일 없음'

    fm = FRAG_LINE_RE.match(frag)
    tm = TEXT_LINE_RE.search(label)
    if tm and not fm:
        return 'BADLINE', f'링크 글자에 줄번호({tm.group(0).strip()})가 있는데 #L 이 없음'
    if not fm:
        note = '폴더' if os.path.isdir(path) else ('줄번호 없음' if not frag else f'#{frag} 미검사')
        return 'OK', note
    if os.path.isdir(path):
        return 'BADLINE', '폴더에 줄번호'

    start = int(fm.group(1))
    end = int(fm.group(2)) if fm.group(2) else start
    if tm:
        t_start = int(tm.group(1))
        t_end = int(tm.group(2)) if tm.group(2) else t_start
        if (t_start, t_end) != (start, end):
            return 'BADLINE', f'링크 글자 {tm.group(0).strip()} 와 #{frag} 가 다름'
    lines = read_lines(path)
    if start < 1 or end < start or end > len(lines):
        return 'BADLINE', f'파일은 {len(lines)}줄'
    quote = lines[start - 1].strip()
    if len(quote) > QUOTE_MAX:
        quote = quote[:QUOTE_MAX] + '…'
    extra = f' (+{end - start}줄)' if end > start else ''
    return 'OK', f'| {quote}{extra}'


def main(argv):
    for stream in (sys.stdout, sys.stderr):
        try:
            stream.reconfigure(encoding='utf-8', errors='replace')
        except AttributeError:
            pass
    if not argv:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    counts = {'OK': 0, 'MISSING': 0, 'BADLINE': 0, 'RELATIVE': 0}
    for draft in argv:
        try:
            with open(draft, encoding='utf-8-sig', errors='replace') as f:
                text = f.read()
        except OSError as e:
            print(f'초안을 열 수 없음: {draft}: {e}', file=sys.stderr)
            return 2
        if len(argv) > 1:
            print(f'== {draft}')
        for no, label, target in iter_links(text):
            result = check(target, label)
            if result is None:
                continue
            status, note = result
            counts[status] += 1
            print(f'{status:<8} {no:>4}행  {target}  {note}')

    total = sum(counts.values())
    bad = total - counts['OK']
    print(f'링크 {total}개: ' + ', '.join(f'{k} {v}' for k, v in counts.items()))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
