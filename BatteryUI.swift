import SwiftUI
import UserNotifications

final class BatteryController:NSObject,ObservableObject,UNUserNotificationCenterDelegate,NSMenuDelegate{
 private let settings=UserDefaults.standard
 private lazy var center=UNUserNotificationCenter.current()
 private var item:NSStatusItem?
 private var timer:Timer?
 private var desktop:DesktopPanel?
 private let desktopEntry=NSMenuItem()
 @Published var desktopVisible=(UserDefaults.standard.object(forKey:"showDesktopCard") as? Bool) ?? true
 @objc func toggleDesktop(){
  desktopVisible.toggle()
  settings.set(desktopVisible,forKey:"showDesktopCard")
  displayDesktop()
 }
 func displayDesktop(){
  guard item != nil else{return}
  if desktopVisible{
   if desktop==nil{desktop=DesktopPanel(power:self)}
   desktop?.orderFrontRegardless()
  }else{
   desktop?.orderOut(nil);desktop=nil
  }
  desktopEntry.title=desktopVisible ? "隐藏桌面电量卡片":"显示桌面电量卡片"
 }
 func resetPosition(){
  if !desktopVisible{toggleDesktop()}
  desktop?.resetPosition();desktop?.orderFrontRegardless()
 }
 private var pending=false
 private var sending=false
 private var generation=0
 private var rule:BatteryRule
 @Published var sample=BatterySample(raw:-1,transport:0)
 @Published var lastUpdate:Date?
 @Published var error=""
 @Published var enabled:Bool
 @Published var threshold:Int
 @Published var showPanel=false
 @Published var checking=false
 var showWindow:(()->Void)?
 private let menu=NSMenu()
 private let headline=NSMenuItem()
 private let details=NSMenuItem()
 private let pref=NSMenuItem()
 private let footer=NSMenuItem()
 var summary:String{sample.level.map{"\($0)%"} ?? "—"}
 var icon:String{
  guard let n=sample.level else{return "battery.0percent"}
  return "battery.\(n<=10 ? 0:n<38 ? 25:n<63 ? 50:n<88 ? 75:100)percent"
 }
 var low:Bool{sample.level.map{$0<threshold} ?? false}
 override init(){
  let d=UserDefaults.standard
  rule=BatteryRule(threshold:d.integer(forKey:"batteryThreshold"),notified:d.bool(forKey:"lowAlertSent"))
  threshold=rule.threshold
  enabled=d.bool(forKey:"lowAlertEnabled")
  super.init()
 }
 func start(){
  center.delegate=self
  let status=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
  item=status
  menu.delegate=self
  func action(_ title:String,_ selector:Selector){
   let entry=menu.addItem(withTitle:title,action:selector,keyEquivalent:"")
   entry.target=self
  }
  menu.addItem(headline);menu.addItem(details)
  menu.addItem(.separator())
  action("立即刷新",#selector(refresh))
  pref.action=#selector(configure);pref.target=self;menu.addItem(pref)
  menu.addItem(footer)
  menu.addItem(.separator())
  action("打开 V108 Studio",#selector(reopen))
  action("退出 V108 Studio",#selector(quit))
  desktopEntry.action=#selector(toggleDesktop);desktopEntry.target=self
  menu.insertItem(desktopEntry,at:4)
  status.menu=menu;displayDesktop()
  updateStatus()
  let clock=Timer(timeInterval:15,repeats:true){[weak self] _ in self?.refresh()}
  clock.tolerance=1;RunLoop.main.add(clock,forMode:.common);timer=clock
  NSWorkspace.shared.notificationCenter.addObserver(self,selector:#selector(wake),name:NSWorkspace.didWakeNotification,object:nil)
  refresh()
 }
 @objc func wake(){sample=BatterySample(raw:-1,transport:0);lastUpdate=nil;updateStatus();refresh()}
 func updateStatus(){
  let image=NSImage(systemSymbolName:icon,accessibilityDescription:"V108 键盘电量")
  image?.isTemplate=true
  if let button=item?.button{
   button.image=image;button.imagePosition = .imageLeading
   button.title=" "+summary
   button.font = .monospacedDigitSystemFont(ofSize:12,weight:.medium)
   button.toolTip="V108  ·  "+sample.source+"  "+summary
  }
  headline.title="V108    "+summary+"    "+sample.source
  details.title=lastUpdate.map{"上次查询  "+$0.formatted(date:.omitted,time:.standard)} ?? "尚未查询"
  pref.title=enabled ? "低于 \(threshold)% 时提醒…":"设置低电量提醒…"
  footer.isHidden=error.isEmpty;footer.title=error
 }
 func menuWillOpen(_ menu:NSMenu){updateStatus();refresh()}
 @objc func refresh(){
  guard item != nil,!pending else{return}
  pending=true;checking=true
  deviceQueue.async{
   let observation=BatterySample.read()
   DispatchQueue.main.async{
    self.pending=false;self.checking=false
    self.sample=observation;self.lastUpdate=Date()
    self.settings.set(observation.source,forKey:"lastPowerSource")
    self.settings.set(observation.level,forKey:"lastPowerPercent")
    self.settings.set(self.lastUpdate,forKey:"lastPowerCheck")
    self.updateStatus();self.evaluate()
   }
  }
 }
 @objc func reopen(){showWindow?()}
 @objc func configure(){reopen();showPanel=true}
 @objc func quit(){NSApp.terminate(nil)}
 func setThreshold(_ n:Int){
  guard (1...100).contains(n),n != threshold else{return}
  generation+=1;rule.threshold=n;threshold=n
  settings.set(n,forKey:"batteryThreshold");settings.set(false,forKey:"lowAlertSent")
  updateStatus();refresh()
 }
 func setEnabled(_ flag:Bool){
  generation+=1;let token=generation
  if !flag{
   enabled=false;error="";rule.notified=false
   settings.set(false,forKey:"lowAlertEnabled");settings.set(false,forKey:"lowAlertSent")
   center.removePendingNotificationRequests(withIdentifiers:["v108.low"])
   updateStatus();return
  }
  center.requestAuthorization(options:[.alert,.sound]){[weak self] ok,err in
   DispatchQueue.main.async{
    guard let self=self,self.generation==token else{return}
    self.enabled=ok
    self.settings.set(ok,forKey:"lowAlertEnabled")
    self.error=ok ? "":"通知未获允许，请检查系统设置"
    self.updateStatus()
    if ok{self.refresh()}
   }
  }
 }
 func checkPermission(){
  guard item != nil,enabled else{return}
  center.getNotificationSettings{[weak self] s in
   DispatchQueue.main.async{
    guard let self=self,self.enabled else{return}
    if s.authorizationStatus == .denied{
     self.error="通知未获允许，请检查系统设置";self.updateStatus()
    }else if self.error.hasPrefix("通知未获允许"){
     self.error="";self.updateStatus()
    }
   }
  }
 }
 func evaluate(){
  let notify=rule.shouldNotify(sample.level,enabled:enabled)
  settings.set(rule.notified,forKey:"lowAlertSent")
  if notify && !sending{post(test:false)}
 }
 func post(test:Bool){
  guard enabled,!sending else{return}
  let token=generation
  let content=UNMutableNotificationContent()
  content.title=test ? "V108 · 测试通知":"V108 键盘电量低"
  content.body=test ? "低电量提醒已启用，当前阈值为 \(threshold)%。":"当前电量 \(summary)，已低于 \(threshold)%。请及时充电。"
  content.sound = .default
  let request=UNNotificationRequest(identifier:test ? "v108.test":"v108.low",content:content,trigger:nil)
  sending=true
  center.getNotificationSettings{[weak self] state in
   DispatchQueue.main.async{
    guard let self=self else{return}
    guard token==self.generation,self.enabled else{self.sending=false;return}
    guard state.authorizationStatus == .authorized || state.authorizationStatus == .provisional else{
     self.sending=false;self.error="通知未获允许，请检查系统设置";self.updateStatus();return
    }
    self.center.add(request){err in
     DispatchQueue.main.async{
      self.sending=false
      guard self.generation==token else{return}
      self.error=err==nil ? "":"通知发送失败，请检查系统设置"
      if err==nil && !test{
       self.rule.notified=true;self.settings.set(true,forKey:"lowAlertSent")
      }
      self.updateStatus()
     }
    }
   }
  }
 }
 func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler completionHandler:@escaping(UNNotificationPresentationOptions)->Void){
  completionHandler([.banner,.sound])
 }
}
struct BatteryButton:View{
 @ObservedObject var power:BatteryController
 var body:some View{
  Button{power.showPanel=true}label:{
   HStack(spacing:6){
    Image(systemName:power.icon).foregroundStyle(power.low ? .orange:teal)
    Text(power.summary).monospacedDigit()
   }
  }.help("电量与提醒 · "+power.sample.source)
 }
}
struct BatteryPanel:View{
 @ObservedObject var power:BatteryController
 @State private var selection=20
 var body:some View{
  VStack(alignment:.leading,spacing:16){
   HStack{Text("电量与提醒").font(.title2.bold());Spacer()
    Button{power.refresh()}label:{Label("刷新",systemImage:"arrow.clockwise")}.disabled(power.checking)}
   HStack(spacing:14){
    Image(systemName:power.icon).font(.system(size:34)).foregroundStyle(power.low ? .orange:teal)
    VStack(alignment:.leading,spacing:3){
     Text("VGN V108  ·  "+power.sample.source).fontWeight(.medium)
     Text(power.lastUpdate.map{"上次查询  "+$0.formatted(date:.omitted,time:.standard)} ?? "尚未查询").font(.caption).foregroundStyle(muted)
    }
    Spacer()
    Text(power.summary).font(.system(size:27,weight:.semibold,design:.rounded))
   }.padding(16).panel()
   HStack{
    Toggle("在桌面显示电量卡片",isOn:Binding(get:{power.desktopVisible},set:{v in if power.desktopVisible != v{power.toggleDesktop()}})).toggleStyle(.switch)
    Spacer()
    Button("重置位置"){power.resetPosition()}
   }
   Toggle("低电量通知",isOn:Binding(get:{power.enabled},set:power.setEnabled)).toggleStyle(.switch)
   HStack{
    Text("电量低于")
    Slider(value:Binding(get:{Double(selection)},set:{selection=Int($0.rounded())}),in:1...100,step:1)
    Text("\(selection)%").monospacedDigit().frame(width:48)
    Stepper("",value:$selection,in:1...100).labelsHidden()
   }
   Text("每 15 秒查询一次。低于阈值时提醒一次，回升到阈值以上 3 个百分点（最高 100%）后重新启用提醒。").foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
   Text("关闭窗口后仍会在菜单栏监测。退出 V108 Studio 后停止。").font(.callout).foregroundStyle(muted)
   if !power.error.isEmpty{
    HStack{Text(power.error).foregroundStyle(Color.red);Button("通知设置"){NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.Notifications-Settings.extension")!)}}
   }
   Divider()
   HStack{
    Button("发送测试通知"){power.setThreshold(selection);power.post(test:true)}.disabled(!power.enabled)
    Spacer()
    Button("完成"){power.setThreshold(selection);power.showPanel=false}.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
   }
  }.padding(22).frame(width:458).background(paper).foregroundStyle(ink).tint(accent)
   .onAppear{selection=power.threshold;power.checkPermission();power.refresh()}
   .interactiveDismissDisabled()
 }
}
