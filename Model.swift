#if SWIFT_PACKAGE
import V108Device
#endif
import SwiftUI
import UniformTypeIdentifiers
func confirm(_ title:String,_ note:String,_ ok:String)->Bool {
 let a=NSAlert();a.messageText=title;a.informativeText=note
 a.addButton(withTitle:ok);a.addButton(withTitle:"取消").keyEquivalent="\u{1b}"
 return a.runModal() == .alertFirstButtonReturn
}
final class Model:ObservableObject {
 let ref:Snapshot
 @Published var base:Snapshot
 @Published var draft:Snapshot
 @Published var live=false
 @Published var busy=false
 @Published var review=false
 @Published var slot=125
 @Published var page=0
 @Published var group=0
 @Published var search=""
 @Published var note="正在准备 Mac 快照…"
 @Published var warning=false
 @Published var needsPermission=false
 typealias Edit=(snapshot:Snapshot,status:String?)
 @Published var undo=[Edit]()
 @Published var redo=[Edit]()
 @Published var files=[URL]()
 @Published var importStatus:String?
 init()throws{
  ref=try Snapshot.macLayout()
  base=ref;draft=ref;refresh()
 }
 var selected:Key{Key(page:page,slot:slot)}
 var changes:[Key]{base.diffs(draft)}
 var dirty:Bool{!base.sameKeys(draft)}
 func refresh(){
  files=((try? FileManager.default.contentsOfDirectory(at:Archive.root,includingPropertiesForKeys:nil)) ?? []).filter{$0.pathExtension=="bin"}.sorted{$0.lastPathComponent>$1.lastPathComponent}
 }
 func tell(_ text:String,_ error:Bool=false){
  note=text;warning=error
 }
 func stage(_ x:Snapshot){
  guard !busy && !draft.sameKeys(x) else{return}
  undo.append((draft,importStatus));redo=[];draft=x;if !dirty{importStatus=nil}
 }
 func bind(_ code:Code){
  var x=draft;x[selected]=code;stage(x)
 }
 func back(){
  if let last=undo.popLast(){redo.append((draft,importStatus));draft=last.snapshot;importStatus=last.status}
 }
 func forward(){
  if let last=redo.popLast(){undo.append((draft,importStatus));draft=last.snapshot;importStatus=last.status}
 }
 func save(_ x:Snapshot,_ label:String){
  do{
   let url=try Archive.save(x,tag:label);refresh()
   tell("已保存「"+url.lastPathComponent+"」")
   NSWorkspace.shared.activateFileViewerSelecting([url])
  }catch{tell(error.localizedDescription,true)}
 }
 func restore(_ snapshot:Snapshot,status:String?=nil){
  var x=base
  for k in keys where editablePages.contains(k.page){x[k]=snapshot[k]}
  do{
   _=try base.applying(x,reference:ref)
   if dirty && !confirm("替换当前草稿？","只载入基础和 Fn 层的可见键位，保留其他层和设备设置。可撤销。","载入"){return}
   stage(x)
   importStatus=dirty ? status:nil
   if let first=changes.first{slot=first.slot;page=first.page;review=true}
   else{tell("载入的键位和当前基准一致。")}
  }catch{tell(error.localizedDescription,true)}
 }
 func load(_ url:URL){
  do{
   let result=try Archive.inspect(url)
   if !result.verified && !confirm("缺少校验文件","仅通过格式检查，无法核对文件是否被更改。仅当你信任该文件时继续。载入后仍需确认才会写入。","仅载入草稿"){return}
   restore(result.snapshot,status:result.verified ? "备份 SHA-256 校验通过":"缺少校验文件，仅通过格式检查")
  }catch{tell(error.localizedDescription,true)}
 }
 func choose(){
  let p=NSOpenPanel();p.allowedContentTypes=[UTType(filenameExtension:"bin") ?? .data];p.prompt="载入草稿"
  if p.runModal() == .OK,let u=p.url{load(u)}
 }
 func authorize(){
  if accessStatus() != 0 {
   requestPermission()
   if accessStatus() != 0{
    needsPermission=true
    tell("请允许 V108 Studio 使用输入监控并重新打开。仅访问配置接口，不记录打字内容。")
    NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")!)
    return
   }
  }
  sync()
 }
 func sync(write:Bool=false){
  guard !busy else{return}
  needsPermission=accessStatus() != 0
  if needsPermission{
   live=false; tell("离线编辑 · 允许输入监控后可读取有线键盘。只访问配置接口，不记录打字内容。")
   return
  }
  if write && (!live || !dirty){return}
  let start=base, goal=draft, reference=ref
  if write{
   do{_=try start.applying(goal,reference:reference)}catch{tell(error.localizedDescription,true);return}
  }
  busy=true
  tell(write ? "正在备份、写入并逐层核对，请勿拔线或操作键盘…" : "正在读取并核对 Mac 四层配置…")
  deviceQueue.async{
   let result=Result{try USB.session{d in
    if write{return try commit(d,base:start,proposed:goal,reference:reference)}
    return try stable(d)
   }}
   DispatchQueue.main.async{
    self.busy=false;self.refresh()
    switch result{
    case .success(let x):
     // Aggregate counts only. No key events or assignments are stored here.
     let slotCodes=(0..<Frame.layers).map{page in (0..<Frame.slots).map{x[Key(page:page,slot:$0)]}}
     UserDefaults.standard.set(slotCodes.map{$0.filter{$0 != 0}.count},forKey:"lastLayerCounts")
     UserDefaults.standard.set(slotCodes[0].contains(0x0d010000),forKey:"lastBaseHasFn2")
     UserDefaults.standard.set(x.digest,forKey:"lastVerifiedSHA256")
     UserDefaults.standard.set(Date(),forKey:"lastVerifiedAt")
     if !write && self.dirty && !start.sameKeys(x) && !confirm("键盘配置与草稿基准不同","重新读取会丢弃当前草稿。取消后可先在备份菜单保存草稿。","丢弃草稿并读取"){
      self.live=false;self.tell("保留原草稿，请保存后重新读取。",true);return
     }
     if write || !self.dirty || !start.sameKeys(x){
      self.draft=x;self.undo=[];self.redo=[];self.importStatus=nil
     }
     self.base=x;self.live=true
     self.tell(write ? "写入完成，已回读核对全部四层。原配置已自动备份。" : "")
    case .failure(let e):
     self.live=false
     self.tell((write ? "已停止，请重新读取并核对备份。":"")+e.localizedDescription,true)
    }
   }
  }
 }
}
