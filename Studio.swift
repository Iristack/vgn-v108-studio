#if SWIFT_PACKAGE
import V108Device
#endif
import SwiftUI
@main @MainActor final class Studio:NSObject,NSApplicationDelegate,NSWindowDelegate{
 var window:NSWindow!
 var model:Model!
 let power=BatteryController()
 #if canImport(SideBarKit)
 private var connectionPanel:NSPanel?
 #endif
 static func main(){
  let app=NSApplication.shared
  let delegate=Studio()
  app.setActivationPolicy(.regular);app.delegate=delegate
  withExtendedLifetime(delegate){app.run()}
 }
 func applicationDidFinishLaunching(_ notification:Notification){
  let app=NSApplication.shared
  app.appearance=NSAppearance(named:.aqua)
  do{model=try Model()}catch{
   let message="无法载入 V108 Studio 资源。"+error.localizedDescription
   if CommandLine.arguments.contains("--preview"){fputs(message+"\n",stderr);exit(2)}
   let alert=NSAlert();alert.messageText="启动失败，未访问键盘";alert.informativeText=message;alert.runModal()
   exit(2)
  }
  let menu=NSMenu();app.mainMenu=menu
  let a=NSMenu(title:"V108 Studio")
  a.addItem(withTitle:"关于 V108 Studio",action:#selector(NSApplication.orderFrontStandardAboutPanel(_:)),keyEquivalent:"")
  #if canImport(SideBarKit)
  a.addItem(withTitle:"SideBarKit 连接设置…",action:#selector(showConnection),keyEquivalent:",").target=self
  #endif
  a.addItem(.separator())
  a.addItem(withTitle:"隐藏 V108 Studio",action:#selector(NSApplication.hide(_:)),keyEquivalent:"h")
  a.addItem(withTitle:"退出 V108 Studio",action:#selector(NSApplication.terminate(_:)),keyEquivalent:"q")
  let appItem=NSMenuItem();menu.addItem(appItem);appItem.submenu=a
  let edit=NSMenu(title:"编辑")
  for (title,action,key) in [("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")]{
   edit.addItem(withTitle:title,action:Selector(action),keyEquivalent:key)
  }
  let editItem=NSMenuItem();menu.addItem(editItem);editItem.submenu=edit
  let render=CommandLine.arguments.contains("--preview")
  let small=CommandLine.arguments.contains("--small")
  let maxH=NSScreen.main?.visibleFrame.height ?? 850
  let size=small ? NSSize(width:980,height:684):NSSize(width:1130,height:render ? 770:min(780,max(712,maxH-54)))
  window=NSWindow(contentRect:NSRect(origin:.zero,size:size),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
  window.isReleasedWhenClosed=false;window.delegate=self
  window.title="V108 Studio";window.backgroundColor=NSColor(paper)
  window.titlebarAppearsTransparent=true;window.titleVisibility = .hidden
  window.contentMinSize=NSSize(width:980,height:684)
  let view=NSHostingView(rootView:Main(power:power,m:model))
  view.sizingOptions=[]
  window.contentView=view;window.setContentSize(size);window.center()
  if render{
   model.note=""
   if small{model.slot=17;model.group=5}
   if CommandLine.arguments.contains("--check"){
    #if canImport(SideBarKit)
    BatteryController().checkSideBarMenu()
    #endif
    precondition(!model.live && !model.dirty)
    model.bind(0x020000cd)
    precondition(model.changes==[Key(page:0,slot:125)])
    model.back();precondition(!model.dirty)
    model.forward();precondition(model.dirty)
    model.back()
    var media=model.ref
    media[Key(page:0,slot:123)]=0x020000b6
    media[Key(page:0,slot:125)]=0x020000b5
    model.restore(media)
    precondition(model.review && Set(model.changes.map{$0.slot})==[123,125])
    model.review=false;model.back()
    precondition(!model.dirty && model.base==model.ref)
    var fixture=model.ref
    fixture[Key(page:2,slot:9)]=4
    fixture[Key(page:3,slot:9)]=5
    model.restore(fixture)
    precondition(!model.dirty && !model.review && model.page==0)
    fixture[Key(page:1,slot:9)]=6
    model.restore(fixture)
    precondition(model.review && model.page==1 && model.changes==[Key(page:1,slot:9)])
    model.review=false;model.back()
    precondition(editablePages.map{layers[$0]}==["基础","Fn"])
    for i in editablePages{
     model.page=i
     for j in 0..<6{
      model.group=j;view.layoutSubtreeIfNeeded()
     }
    }
    model.page=0;model.group=0
    print("PASS • offline controls, history, draft restore, hidden-layer import guard, 12 visible panels")
   }
   var target:NSView=view
   if CommandLine.arguments.contains("--card"){
    let panel=NSHostingView(rootView:DesktopCard(power:power))
    window.contentView=panel;window.setContentSize(panel.fittingSize);target=panel
   }
   if CommandLine.arguments.contains("--battery-panel"){
    let panel=NSHostingView(rootView:BatteryPanel(power:power))
    window.contentView=panel;window.setContentSize(panel.fittingSize)
    target=panel
   }
   target.layoutSubtreeIfNeeded()
   guard let rep=target.bitmapImageRepForCachingDisplay(in:target.bounds),
         let path=CommandLine.arguments.last,path.hasSuffix(".png") else{exit(2)}
   target.cacheDisplay(in:target.bounds,to:rep)
   guard let data=rep.representation(using:.png,properties:[:]) else{exit(2)}
   do{try data.write(to:URL(fileURLWithPath:path))}catch{fputs(error.localizedDescription,stderr);exit(2)}
   exit(0)
  }
  power.showWindow={ [weak self] in self?.showMain() }
  showMain()
  if CommandLine.arguments.contains("--setup"){model.authorize()}else{model.sync()}
  power.start()
  #if canImport(SideBarKit)
  if CommandLine.arguments.contains("--sidebar-setup"){showConnection()}
  #endif
 }
 #if canImport(SideBarKit)
 @objc func showConnection(){
  // Keep this small setup panel accessible while switching to the host or System Settings.
  if connectionPanel==nil{
   let panel=NSPanel(contentRect:NSRect(x:0,y:0,width:520,height:320),
                     styleMask:[.titled,.closable],backing:.buffered,defer:false)
   panel.title="V108 Studio · 侧栏连接"
   panel.isReleasedWhenClosed=false;panel.hidesOnDeactivate=false
   panel.isFloatingPanel=true;panel.level = .floating
   panel.collectionBehavior=[.canJoinAllApplications,.canJoinAllSpaces,.fullScreenAuxiliary]
   panel.contentView=NSHostingView(rootView:SideBarSetup(link:power.sideBar,model:model,
    openEditor:{[weak self,weak panel] in
     guard let self else{return}
     if let frame=panel?.screen?.visibleFrame{
      self.window.setFrameOrigin(NSPoint(x:frame.midX-self.window.frame.width/2,y:frame.midY-self.window.frame.height/2))
     }
     panel?.close()
     self.showMain()
    },close:{[weak panel] in panel?.close()}))
   connectionPanel=panel
  }
  guard let panel=connectionPanel else{return}
  if let screen=NSScreen.screens.first(where:{CGDisplayIsBuiltin(CGDirectDisplayID(($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0)) != 0}) ?? NSScreen.main{
   let frame=screen.visibleFrame
   panel.setFrameOrigin(NSPoint(x:frame.midX-panel.frame.width/2,y:frame.midY-panel.frame.height/2))
  }
  panel.makeKeyAndOrderFront(nil)
 }
 #endif
 func showMain(){
  if window?.isMiniaturized==true{window?.deminiaturize(nil)}
  window?.makeKeyAndOrderFront(nil)
  NSApp.activate(ignoringOtherApps:true)
 }
 func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool)->Bool{
  showMain();return true
 }
 func applicationDidBecomeActive(_ notification:Notification){
  guard model != nil,window != nil,!CommandLine.arguments.contains("--preview") else{return}
  power.checkPermission();power.refresh()
  if model.needsPermission && accessStatus()==0 && !model.busy && !model.review{model.sync()}
 }
 func canQuit()->Bool{
  if model.busy{return false}
  return !model.dirty || confirm("放弃未写入的草稿？","键盘上的配置不会变化。可先取消并在备份菜单保存草稿。","放弃草稿")
 }
 func windowShouldClose(_ sender:NSWindow)->Bool{sender.orderOut(nil);return false}
 func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool{false}
 func applicationShouldTerminate(_ sender:NSApplication)->NSApplication.TerminateReply{
  guard model != nil else{return .terminateNow}
  if model.dirty && window?.isVisible != true{showMain()}
  guard canQuit() else{return .terminateCancel}
  #if canImport(SideBarKit)
  if power.sideBar.active{
   Task {
    await power.sideBar.stop()
    sender.reply(toApplicationShouldTerminate:true)
   }
   return .terminateLater
  }
  #endif
  return .terminateNow
 }
}
