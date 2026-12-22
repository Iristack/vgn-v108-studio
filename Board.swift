#if SWIFT_PACKAGE
import V108Device
#endif
import Foundation
import CryptoKit

struct Problem:LocalizedError {
 let message:String
 init(_ s:String){message=s}
 var errorDescription:String? {message}
}
func require(_ ok:Bool,_ why:String)throws{if !ok{throw Problem(why)}}
typealias Code=UInt32
let layers=["基础","Fn","Fn 2","Tap"]
enum Frame {
 static let size=Int(VPageBytes), header=Int(VHeaderBytes), slot=Int(VSlotBytes)
 static let slots=Int(VSlotCount), layers=Int(VLayerCount), image=Int(VImageBytes)
 static func headerBytes(_ page:Int)->[UInt8]{
  var h=[UInt8](repeating:0,count:header)
  precondition(pageHeader(Int32(page),&h)==0)
  return h
 }
}
let editablePages=0..<Int(VWritableLayers)
let deviceQueue=DispatchQueue(label:"local.v108.studio.device",qos:.userInitiated)
let groups=["常用","键盘","媒体","系统","灯光","组合键"]
let fn:Code=0x0d000000
struct Key:Hashable,Identifiable {
 var page:Int
 var slot:Int
 var id:Int {page*Frame.slots+slot}
 var offset:Int {page*Frame.size+Frame.header+slot*Frame.slot}
 var name:String {layers[page]+"  /  "+(byID[slot]?.full ?? String(slot))}
}
let keys=(0..<Frame.layers).flatMap{p in allCaps.map{Key(page:p,slot:$0.id)}}
struct Action:Identifiable {
 var code:Code
 var title:String
 var abbr:String
 var icon:String
 var group:Int
 var id:Code{code}
 init(_ c:Code,_ t:String,_ a:String,_ i:String="",_ g:Int=0){code=c;title=t;abbr=a;icon=i;group=g}
}
let modNames=["左 Control","左 Shift","左 Option","左 Command","右 Control","右 Shift","右 Option","右 Command"]
let symbols=["⌃","⇧","⌥","⌘","⌃","⇧","⌥","⌘"]
func comboText(_ mask:Code)->String{(0..<8).filter{mask & (1 << $0) != 0}.map{symbols[$0]}.joined()}
let normal:[Action]=caps.compactMap{c in
 guard c.code>0 && c.code<256 else{return nil}
 return Action(c.code,c.full,c.label,"",1)
}
let functions:[Action]=[
 .init(0x020000e9,"增大音量","音量+","speaker.wave.3.fill",2),
 .init(0x020000ea,"减小音量","音量−","speaker.wave.1.fill",2),
 .init(0x020000e2,"静音切换","静音","speaker.slash.fill",2),
 .init(0x020000cd,"播放 / 暂停","播放","playpause.fill",2),
 .init(0x020000b6,"上一首","上一首","backward.end.fill",2),
 .init(0x020000b5,"下一首","下一首","forward.end.fill",2),
 .init(0x020000b7,"停止播放","停止","stop.fill",2),
 .init(0x02000070,"调暗屏幕","亮度−","sun.min",3),
 .init(0x0200006f,"调亮屏幕","亮度+","sun.max",3),
 .init(0x0200029f,"调度中心","调度","rectangle.3.group",3),
 .init(0x020002a0,"应用启动","应用","square.grid.3x3.fill",3),
 .init(0x02000221,"聚焦搜索","搜索","magnifyingglass",3),
 .init(0x000a0022,"截屏面板","截屏","camera.viewfinder",3),
 .init(0x00090014,"锁定屏幕","锁屏","lock",3),
 .init(0x0008002b,"切换应用","切换","macwindow.on.rectangle",3),
 .init(0x0001002b,"切换标签页","⌃Tab","square.on.square",3),
 .init(0x00080006,"复制","⌘C","doc.on.doc",3),
 .init(0x00080019,"粘贴","⌘V","doc.on.clipboard",3),
 .init(0x0008001b,"剪切","⌘X","scissors",3),
 .init(0x0008001d,"撤销","⌘Z","arrow.uturn.backward",3),
 .init(0x00080016,"保存","⌘S","square.and.arrow.down",3),
 .init(0x0008002c,"Command + 空格","⌘空格","magnifyingglass",3),
 .init(0x08030100,"调亮背光","背光+","light.max",4),
 .init(0x08030200,"调暗背光","背光−","light.min",4),
 .init(0x08000000,"切换灯效","灯效","lightbulb",4),
 .init(0x08020000,"切换灯色","灯色","paintpalette",4),
 .init(0x08040100,"灯效加速","加速","hare",4),
 .init(0x08040200,"灯效减速","减速","tortoise",4),
 .init(0x08000002,"侧灯效果","侧灯","sparkles",4),
 .init(0x08020002,"侧灯颜色","侧色","swatchpalette",4)]
let modifiers:[Action]=(0..<8).map{Action(1 << (16+$0),modNames[$0],symbols[$0],"",1)}
let allActions=functions+modifiers+[Action(fn,"Fn 层切换","Fn","",1),Action(0,"清除映射","—","minus.circle",1)]+normal
let lookup=Dictionary(allActions.map{($0.code,$0)},uniquingKeysWith:{a,_ in a})
let specials:[Code:String]=[0x08ff0000:"恢复出厂",0x07000008:"2.4G",0x07000005:"蓝牙 1",0x07000006:"蓝牙 2",0x07000007:"蓝牙 3",0x07000030:"电量"]
let favoriteCodes:[Code]=[0x020000e9,0x020000ea,0x020000e2,0x020000cd,0x020000b6,0x020000b5,0x02000070,0x0200006f,0x000a0022,0x00090014,0x00080006,0x00080019]
let favorites=favoriteCodes.compactMap{lookup[$0]}
func fullName(_ code:Code)->String{
 let mask=(code>>16)&255
 if code&0xff00ff00==0,mask != 0,let key=normal.first(where:{$0.code==(code&255)}){
  let mods=modNames.indices.filter{mask & (1 << $0) != 0}.map{modNames[$0]}
  let text=(mods+[key.title]).joined(separator:" + ")
  return lookup[code].map{$0.title+"（"+text+"）"} ?? text
 }
 return code==0 ? "无映射":desc(code).title
}
func desc(_ code:Code)->Action{
 if let a=lookup[code]{return a}
 if let t=specials[code]{return Action(code,t,t)}
 if code&0xff00ff00==0,let key=lookup[code&255]{
  let t=comboText((code>>16)&255)+key.abbr
  return Action(code,t,t)
 }
 return Action(code,String(format:"设备功能 %08X",code),"设备")
}
func known(_ c:Code)->Bool{
 lookup[c] != nil || (c&0xff00ff00==0 && normal.contains{$0.code==c&255})
}
struct Snapshot:Equatable {
 private(set) var raw:[UInt8]
 init(_ data:Data)throws{
  try require(data.count==Frame.image,"文件长度错误。请选择本机 Mac 四层的 2600 字节 .bin 备份。")
  let b=[UInt8](data)
  for i in 0...Frame.layers{
   let start=Frame.size*i
   try require(b[start..<start+Frame.header].elementsEqual(Frame.headerBytes(i)),"页码不匹配。只支持 V108 Mac 模式，已拒绝其他布局。")
  }
  try require(b[Int(VMacFlagOffset)]==1,"请把键盘切到 Mac 模式后再读取。")
  raw=b
 }
 subscript(_ key:Key)->Code {
  get {raw[key.offset..<key.offset+Frame.slot].reduce(Code(0)){$0<<8|Code($1)}}
  set {for j in 0..<Frame.slot{raw[key.offset+j]=UInt8(truncatingIfNeeded:newValue>>(8*(Frame.slot-1-j)))}}
 }
 var data:Data{Data(raw)}
 var digest:String{SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()}
 func diffs(_ other:Snapshot)->[Key]{keys.filter{self[$0] != other[$0]}}
 func sameKeys(_ other:Snapshot)->Bool{raw.prefix(Frame.layers*Frame.size)==other.raw.prefix(Frame.layers*Frame.size)}
 func applying(_ proposed:Snapshot,reference:Snapshot)throws->Snapshot{
  var next=self
  for k in diffs(proposed){
   try require(editablePages.contains(k.page),"隐藏层不可写入。")
   // Validate the reverse direction too, before any page is written.
   try require(known(self[k]) || self[k]==reference[k],"\(k.name) 的原功能无法通过备份恢复，已阻止覆盖。请还原这个键的草稿。")
   let c=proposed[k]
   try require(known(c) || c==reference[k],"\(k.name) 含未识别的目标功能。")
   next[k]=c
  }
  try require(caps.contains{ next[Key(page:0,slot:$0.id)]==fn },"基础层至少要保留一个 Fn 键。请先将 Fn 分配给另一个按键。")
  try require(next.sameKeys(proposed),"检测到隐藏位或非目标数据改变，已中止。")
  return next
 }
 func replacing(page:Int,from intended:Snapshot)->Snapshot{
  var x=self
  for c in allCaps{x[Key(page:page,slot:c.id)]=intended[Key(page:page,slot:c.id)]}
  return x
 }
}
enum Archive {
 static let root=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("V108 Studio/Backups")
 static func save(_ snapshot:Snapshot,tag:String,folder:URL=root)throws->URL{
  try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
  let fmt=DateFormatter();fmt.dateFormat="yyyy-MM-dd HH.mm.ss"
  let name=fmt.string(from:Date())+"  "+tag+"  "+UUID().uuidString.prefix(5)+".bin"
  let u=folder.appendingPathComponent(name)
  try snapshot.data.write(to:u,options:.withoutOverwriting)
  let handle=try FileHandle(forWritingTo:u);try handle.synchronize();try handle.close()
  try require(tryData(u)==snapshot.data,"备份文件无法核对，已停止。")
  try snapshot.digest.write(to:u.appendingPathExtension("sha256"),atomically:true,encoding:.utf8)
  return u
 }
 static func tryData(_ url:URL)->Data?{try? Data(contentsOf:url)}
 struct Import {
  let snapshot:Snapshot
  let verified:Bool
 }
 static func readSnapshot(_ url:URL)throws->Snapshot{
  let size=try url.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey])
  try require(size.isRegularFile==true && size.fileSize==Frame.image,"请选择 2600 字节的 Mac 备份。")
  return try Snapshot(Data(contentsOf:url))
 }
 static func inspect(_ url:URL)throws->Import{
  let snap=try readSnapshot(url)
  let digestURL=url.appendingPathExtension("sha256")
  let parent=url.resolvingSymlinksInPath().deletingLastPathComponent().standardizedFileURL
  let local=root.resolvingSymlinksInPath().standardizedFileURL
  if parent.path==local.path || url.deletingLastPathComponent().standardizedFileURL.path==root.standardizedFileURL.path || FileManager.default.fileExists(atPath:digestURL.path){
   let size=try digestURL.resourceValues(forKeys:[.fileSizeKey,.isRegularFileKey])
   try require(size.isRegularFile==true && (size.fileSize ?? 1025)<=1024,"校验文件格式不正确。")
   let hash=try String(contentsOf:digestURL,encoding:.utf8)
   try require(hash.trimmingCharacters(in:.whitespacesAndNewlines)==snap.digest,"备份校验值不匹配。")
   return Import(snapshot:snap,verified:true)
  }
  return Import(snapshot:snap,verified:false)
 }
 static func load(_ url:URL)throws->Snapshot{
  let result=try inspect(url)
  try require(result.verified,"缺少校验文件。")
  return result.snapshot
 }
}
protocol BoardIO {
 func read()throws->Snapshot
 func push(_ image:Snapshot,page:Int)throws
}
struct USB:BoardIO {
 static func session<T>(_ op:(USB)throws->T)throws->T{
  try require(accessStatus()==0,"请在系统设置中允许 V108 Studio 使用输入监控，再重新读取。")
  let result=openBoard()
  defer{closeBoard()}
  try require(result==0,result==2 ? "检测到多把 V108，请只连接一把。" : "无法打开 V108。请检查 USB 有线连接、权限及其他驱动占用。")
  return try op(USB())
 }
 func read()throws->Snapshot{
  var all=Data()
  for i in 0...Frame.layers{
   var page=[UInt8](repeating:0,count:Frame.size)
   let status=getPage(Int32(i),&page)
   try require(status==0,"读取第 \(i+1) 页失败，请关闭 V HUB 后重试。")
   all.append(contentsOf:page)
  }
  return try Snapshot(all)
 }
 func push(_ image:Snapshot,page:Int)throws{
  try require(editablePages.contains(page),"只能写入基础层和 Fn 层。")
  let code=image.raw.withUnsafeBufferPointer{sendPage(Int32(page),$0.baseAddress!.advanced(by:Frame.size*page))}
  try require(code==0,"设备未确认写入，请重新读取。")
  usleep(850000)
 }
}
func stable(_ dev:BoardIO)throws->Snapshot{
 let first=try dev.read(),second=try dev.read()
 try require(first==second,"连续两次读取不一致。请暂停键盘操作，再重新读取。")
 return second
}
func commit(_ dev:BoardIO,base:Snapshot,proposed:Snapshot,reference:Snapshot,folder:URL=Archive.root)throws->Snapshot{
 var verified=try stable(dev)
 try require(base.sameKeys(verified),"键盘上的配置已变化。请先导出草稿，再重新读取。")
 let target=try verified.applying(proposed,reference:reference)
 let pages=Set(verified.diffs(target).map{$0.page}).sorted()
 try require(!pages.isEmpty,"没有待写入的更改。")
 let saved=try Archive.save(verified,tag:"写入前",folder:folder)
 let disk=try Archive.load(saved)
 try require(disk==verified,"无法核对备份，未写入。")
 for page in pages {
  let now=try stable(dev)
  try require(now==verified,"写入前配置变化，已停止。")
  let next=verified.replacing(page:page,from:target)
  try require(verified.diffs(next).allSatisfy{$0.page==page},"跨层差异，已停止。")
  try dev.push(next,page:page)
  let got=try stable(dev)
  try require(next==got,"回读与预期不符，后续层未写入。请重新读取，必要时从写入前备份恢复。")
  verified=got
 }
 return verified
}
