#!/usr/bin/env python3
# lint.py: does everything asked of main / player / other parts by name exist?
import re,os
R='/home/user/gale-isles/scripts/'
src={f[:-3]:open(R+f).read() for f in os.listdir(R) if f.endswith('.gd')}
def members(name,seen=()):
    s=src.get(name,''); out=set(re.findall(r'^(?:static )?func (\w+)',s,re.M))|set(re.findall(r'^(?:@\w+(?:\([^)]*\))? )?(?:static )?var (\w+)',s,re.M))|set(re.findall(r'^const (\w+)',s,re.M))|set(re.findall(r'^signal (\w+)',s,re.M))
    m=re.search(r'^extends "res://scripts/(\w+)\.gd"',s,re.M)
    if m: out|=members(m.group(1))
    return out
M=members('main')
builtin=set('''add_child get_tree get_world_3d set get has_method call has_meta set_meta get_meta remove_child get_node get_viewport get_children name is_inside_tree process_mode call_deferred queue_free create_tween get_node_or_null add_to_group is_in_group connect set_deferred remove_meta get_parent visible global_position position rotation global_transform transform global_rotation scale velocity move_and_slide is_on_floor is_on_wall reparent rotate_y basis set_process set_physics_process look_at to_global to_local collision_mask collision_layer get_script layer top_level get_slide_collision get_slide_collision_count floor_snap_length up_direction find_child has_node'''.split())
# which script main keeps under which name
own={}
for v,cls in re.findall(r'^\t+(\w+) = (\w+)Script\.new\(\)',src['main'],re.M):
    m=re.search(r'const %sScript = preload\("res://scripts/(\w+)\.gd"\)'%cls,src['main'])
    if m: own[v]=m.group(1)
own['player']='player'; own['boat']='boat'
bad={}
for f,s in src.items():
    if f=='main': 
        for v,m in re.findall(r'(?<![\w.])(\w+)\.(\w+)',s):
            if v in own and m not in members(own[v]) and m not in builtin: bad.setdefault((v,m),set()).add(f)
        continue
    for m in re.findall(r'(?<![\w.])main\.(\w+)',s):
        if m not in M and m not in builtin: bad.setdefault(('main',m),set()).add(f)
    for v,m in re.findall(r'(?<![\w.])main\.(\w+)\.(\w+)',s):
        if v in own and m not in members(own[v]) and m not in builtin: bad.setdefault((v,m),set()).add(f)
    if re.search(r'\bplayer = main\.player',s):
        for m in re.findall(r'(?<![\w.])player\.(\w+)',s):
            if m not in members('player') and m not in builtin: bad.setdefault(('player',m),set()).add(f)
import sys
if len(sys.argv)>1:
    T='/home/user/gale-isles/tools/'; out={}
    for f in sorted(os.listdir(T)):
        if not f.endswith('.gd'): continue
        s=open(T+f).read()
        for m in re.findall(r'(?<![\w.])main\.(\w+)',s):
            if m not in M and m not in builtin and m not in ('gd','tscn'): out.setdefault(f,set()).add(m)
        for v,m in re.findall(r'(?<![\w.])main\.(\w+)\.(\w+)',s):
            if v in own and m not in members(own[v]) and m not in builtin: out.setdefault(f,set()).add(v+'.'+m)
        for m in re.findall(r'main\.set\("(\w+)"',s):
            if m not in M: out.setdefault(f,set()).add('set:'+m)
        for m in re.findall(r'action_press\("(\w+)"',s):
            if '"%s"'%m not in src['main']: out.setdefault(f,set()).add('key:'+m)
        for m in re.findall(r'res://scripts/(\w+)\.gd',s):
            if m not in src: out.setdefault(f,set()).add('script:'+m)
    for f in out: print(f,sorted(out[f]))
    sys.exit()
for k,v in sorted(bad.items()): print('.'.join(k),sorted(v))
