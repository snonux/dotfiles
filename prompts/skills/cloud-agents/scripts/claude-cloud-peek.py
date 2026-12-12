#!/usr/bin/env python3
"""Print the last few actions of Claude cloud sessions (read-only).

Usage: claude-cloud-peek.py [-n N] session_id...
Reads the session's events with the user's own Claude OAuth token; never prints it.
"""
import json, os, sys, urllib.request

def get(path, tok, org):
    r = urllib.request.Request('https://api.anthropic.com' + path, headers={
        'Authorization': 'Bearer ' + tok, 'anthropic-version': '2023-06-01',
        'anthropic-beta': 'ccr-byoc-2025-07-29', 'x-organization-uuid': org})
    return json.load(urllib.request.urlopen(r, timeout=30))

def items(ev):
    m = ev.get('message') or {}
    c = m.get('content')
    if isinstance(c, str):
        return [(m.get('role', ev.get('type')), 'text', c)]
    out = []
    for b in c or []:
        t = b.get('type')
        if t == 'text':
            out.append((m.get('role'), 'text', b.get('text', '')))
        elif t == 'tool_use':
            i = b.get('input', {})
            out.append((m.get('role'), 'tool', i.get('description') or i.get('command') or json.dumps(i)[:200]))
    return out

def main():
    args = sys.argv[1:]
    n = 6
    if args[:1] == ['-n']:
        n, args = int(args[1]), args[2:]
    tok = json.load(open(os.path.expanduser('~/.claude/.credentials.json')))['claudeAiOauth']['accessToken']
    org = json.load(open(os.path.expanduser('~/.claude.json'))).get('oauthAccount', {}).get('organizationUuid', '')
    for sid in args:
        s = get(f'/v1/sessions/{sid}', tok, org)
        # The events list is paged (oldest first, has_more/last_id); walk it all.
        evs, after = [], None
        while True:
            page = get(f'/v1/sessions/{sid}/events?limit=1000' + (f'&after_id={after}' if after else ''), tok, org)
            evs += page.get('data', [])
            if not page.get('has_more') or not page.get('last_id') or page.get('last_id') == after:
                break
            after = page['last_id']
        meta = s.get('external_metadata', {})
        print(f"== {sid} status={s.get('session_status') or s.get('status')} conn={s.get('connection_status')} "
              f"branch={meta.get('current_branches')} events={len(evs)} last={evs[-1].get('created_at') if evs else '-'}")
        acts = [(e.get('created_at', '')[11:19], *x) for e in evs for x in items(e) if x[0] == 'assistant']
        for ts, role, kind, txt in acts[-n:]:
            print(f"  {ts} {kind}: {' '.join(txt.split())[:230]}")

main()
