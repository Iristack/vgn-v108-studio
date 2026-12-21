import pathlib,struct
def block(code,raw): return code.encode()+struct.pack('>I',len(raw)+8)+raw
chunks=b''
for s,c in zip(['16','32','128','256','512','16@2x','32@2x','128@2x','256@2x','512@2x'],['icp4','icp5','ic07','ic08','ic09','ic11','ic12','ic13','ic14','ic10']):
 path='cache/Studio.iconset/icon_'+s.split('@')[0]+'x'+s+'.png'
 chunks+=block(c,pathlib.Path(path).read_bytes())
pathlib.Path('Studio.icns').write_bytes(block('icns',chunks))
