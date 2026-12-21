import SwiftUI

struct DesktopCard:View{
 @ObservedObject var power:BatteryController
 private var tint:Color{power.low ? Color(red:1,green:0.65,blue:0.26) : Color(red:0.37,green:0.94,blue:0.81)}
 var body:some View{
  HStack(spacing:18){
   ZStack{
    Circle().stroke(Color.white.opacity(0.13),lineWidth:7)
    if let level=power.sample.level{
     Circle().trim(from:0,to:CGFloat(level)/100)
      .stroke(tint,style:StrokeStyle(lineWidth:7,lineCap:.round)).rotationEffect(.degrees(-90))
    }
    VStack(spacing:1){
     Image(systemName:power.icon).foregroundStyle(tint).font(.system(size:14))
     Text(power.summary).font(.system(size:19,weight:.bold,design:.rounded)).monospacedDigit()
    }
   }.frame(width:78,height:78)
   VStack(alignment:.leading,spacing:6){
    HStack(spacing:6){
     Image(systemName:"keyboard").font(.system(size:15))
     Text("V108").font(.system(size:18,weight:.bold,design:.rounded))
    }
    Text(power.sample.source).font(.system(size:12,weight:.medium)).lineLimit(1).minimumScaleFactor(0.75).foregroundStyle(tint)
    Text(power.lastUpdate.map{"查询  "+$0.formatted(date:.omitted,time:.standard)} ?? "等待查询")
      .font(.system(size:11)).foregroundStyle(.white.opacity(0.74)).lineLimit(1).minimumScaleFactor(0.75)
   }.frame(width:122,alignment:.leading)
  }
  .foregroundStyle(.white)
  .frame(width:256,height:120)
  .background(LinearGradient(colors:[Color(red:0.17,green:0.18,blue:0.38),Color(red:0.09,green:0.10,blue:0.20)],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:23))
  .overlay(RoundedRectangle(cornerRadius:23).strokeBorder(.white.opacity(0.17)))
 }
}

private final class CardSurface:NSView{
 weak var power:BatteryController?
 override func hitTest(_ point:NSPoint)->NSView?{bounds.contains(point) ? self:nil}
 override func acceptsFirstMouse(for event:NSEvent?)->Bool{true}
 override var mouseDownCanMoveWindow:Bool{false}
 override func mouseDown(with event:NSEvent){
  if event.clickCount==2{power?.reopen();return}
  window?.performDrag(with:event)
  window?.saveFrame(usingName:"BatteryCardV1")
 }
 override func rightMouseDown(with event:NSEvent){
  guard let power=power else{return}
  let menu=NSMenu()
  for (title,action) in [("立即刷新",#selector(BatteryController.refresh)),("电量与提醒…",#selector(BatteryController.configure)),("隐藏桌面卡片",#selector(BatteryController.toggleDesktop))]{
   menu.addItem(withTitle:title,action:action,keyEquivalent:"").target=power
  }
  NSMenu.popUpContextMenu(menu,with:event,for:self)
 }
}

final class DesktopPanel:NSPanel{
 init(power:BatteryController){
  let rect=NSRect(x:0,y:0,width:256,height:120)
  super.init(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
  isOpaque=false;backgroundColor = .clear;hasShadow=true;isReleasedWhenClosed=false
  hidesOnDeactivate=false;isFloatingPanel=false
  level=NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopIconWindow))+1)
  collectionBehavior=[.canJoinAllSpaces,.stationary,.ignoresCycle,.fullScreenNone]
  let surface=CardSurface(frame:rect);surface.power=power
  let host=NSHostingView(rootView:DesktopCard(power:power))
  host.frame=rect;surface.addSubview(host)
  surface.toolTip="拖动调整位置，双击打开 V108 Studio，右键查看更多操作"
  contentView=surface
  if !setFrameUsingName("BatteryCardV1") || !NSScreen.screens.contains(where:{$0.visibleFrame.contains(frame)}){resetPosition()}
 }
 func resetPosition(){
  if let visible=NSScreen.main?.visibleFrame{
   setFrameTopLeftPoint(NSPoint(x:visible.minX+28,y:visible.maxY-30))
   saveFrame(usingName:"BatteryCardV1")
  }
 }
 override var canBecomeKey:Bool{false}
 override var canBecomeMain:Bool{false}
}
