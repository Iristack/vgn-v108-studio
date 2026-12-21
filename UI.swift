import SwiftUI
let ink=Color(red:0.11,green:0.15,blue:0.25)
let muted=Color(red:0.35,green:0.39,blue:0.48)
let accent=Color(red:0.28,green:0.30,blue:0.86)
let paper=Color(red:0.955,green:0.963,blue:0.98)
let rimColor=Color(red:0.85,green:0.87,blue:0.91)
let teal=Color(red:0,green:0.48,blue:0.4)
extension View {
 func panel(_ radius:CGFloat=14)->some View{
  self.background(.white,in:RoundedRectangle(cornerRadius:radius))
   .overlay(RoundedRectangle(cornerRadius:radius).strokeBorder(rimColor,lineWidth:1))
 }
}
struct MapKey:View{
 let cap:Cap
 let value:Code
 let modified:Bool
 let chosen:Bool
 let scale:CGFloat
 let select:()->Void
 @State private var hover=false
 var body:some View{
  let a=desc(value),different=value != cap.code && value != 0
  let fill:Color=chosen ? accent : hover ? Color(red:0.9,green:0.92,blue:1) : (value==0 ? paper : .white)
  Button(action:select){
   VStack(spacing:1){
    Text(cap.label).font(.system(size:(cap.label.count>3 ? 10.5:12)*scale,weight:.semibold))
     .foregroundStyle(chosen ? .white : value==0 ? muted.opacity(0.66) : ink)
    if different{
     Group{if !a.icon.isEmpty{Image(systemName:a.icon)}else{Text(a.abbr)}}
      .font(.system(size:10*scale,weight:.semibold)).foregroundStyle(chosen ? .white : accent)
    }else if value==0 && modified{Text("—").font(.caption)}
   }.lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal,2)
    .frame(width:cap.w*scale,height:cap.h*scale-2)
    .background(fill,in:RoundedRectangle(cornerRadius:6*scale))
    .overlay(RoundedRectangle(cornerRadius:6*scale).strokeBorder(hover ? accent:rimColor.opacity(0.45)))
    .overlay(alignment:.topTrailing){if modified{Circle().fill(.orange).frame(width:6,height:6).padding(3)}}
    .shadow(color:chosen ? accent.opacity(0.65):ink.opacity(0.23),radius:0.4,y:2)
    .contentShape(Rectangle())
  }.buttonStyle(.plain).onHover{hover=$0}.help(cap.full+"  →  "+(value==0 ? "无映射":a.title))
   .accessibilityLabel(cap.full+" "+a.title)
   .position(x:(cap.x+cap.w/2)*scale,y:(cap.y+cap.h/2)*scale)
 }
}
struct Keyboard:View{
 @ObservedObject var m:Model
 var body:some View{
  GeometryReader{geo in
   let s=geo.size.width/955
   ZStack(alignment:.topLeading){
    ForEach(caps){c in
     let k=Key(page:m.page,slot:c.id)
     MapKey(cap:c,value:m.draft[k],modified:m.base[k] != m.draft[k],chosen:m.slot==c.id,scale:s){m.slot=c.id}
    }
    Button{m.slot=120}label:{
     Circle().fill(LinearGradient(colors:[muted,ink],startPoint:.topLeading,endPoint:.bottomTrailing))
      .overlay(Circle().strokeBorder(wheel.contains{$0.id==m.slot} ? accent:Color.white,lineWidth:2))
      .overlay(Capsule().fill(.mint).frame(width:3*s,height:10*s).offset(y:-12*s).rotationEffect(.degrees(42)))
      .shadow(color:ink.opacity(0.25),radius:2,y:2)
    }.buttonStyle(.plain).frame(width:40*s,height:40*s).position(x:935*s,y:20*s).help("选择滚轮按下")
   }
  }.aspectRatio(955.0/274.0,contentMode:.fit)
   .padding(13).background(Color(red:0.85,green:0.87,blue:0.915),in:RoundedRectangle(cornerRadius:16))
 }
}
struct WheelRow:View{
 @ObservedObject var m:Model
 var body:some View{
  HStack(spacing:10){
   Label("滚轮",systemImage:"dial.medium").font(.headline).padding(.horizontal,8)
   ForEach(wheel){c in
    let k=Key(page:m.page,slot:c.id),chosen=m.slot==c.id
    let a=desc(m.draft[k])
    Button{m.slot=c.id}label:{
     HStack(spacing:8){
      Image(systemName:c.id==123 ? "arrow.counterclockwise":c.id==120 ? "circle.inset.filled":"arrow.clockwise")
      Text(c.label).fontWeight(.medium)
      if m.draft[k] != m.base[k]{Circle().fill(.orange).frame(width:6,height:6)}
      Spacer()
      if !a.icon.isEmpty{Image(systemName:a.icon)}
      Text(m.draft[k]==0 ? "无映射":a.title).fontWeight(.semibold).lineLimit(1)
     }.padding(.horizontal,14).frame(height:39).foregroundStyle(chosen ? accent:ink)
      .background(chosen ? accent.opacity(0.08):Color.white,in:RoundedRectangle(cornerRadius:10))
      .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(chosen ? accent:rimColor,lineWidth:chosen ? 1.5:1))
      .contentShape(Rectangle())
    }.buttonStyle(.plain)
   }
  }
 }
}
struct Combo:View{
 @ObservedObject var m:Model
 @State private var mask:Code=8
 @State private var letter:Code=6
 var body:some View{
  VStack(alignment:.leading,spacing:16){
   HStack{
    ForEach(0..<4,id:\.self){i in
     let bit=Code(1)<<i
     Toggle(["⌃ Control","⇧ Shift","⌥ Option","⌘ Command"][i],isOn:Binding(get:{mask&bit != 0},set:{v in if v{mask |= bit}else{mask &= ~bit}})).toggleStyle(.button)
    }
    Text("+")
    Picker("",selection:$letter){ForEach(normal){a in Text(a.title).tag(a.code)}}.labelsHidden().frame(width:145)
   }.controlSize(.large)
   HStack{
    Text("组合键").foregroundStyle(muted)
    Text(fullName((mask<<16)|letter)).font(.headline).lineLimit(2).minimumScaleFactor(0.8)
    Spacer()
    Button("分配给所选键"){m.bind((mask<<16)|letter)}.buttonStyle(.borderedProminent).disabled(mask==0)
   }
  }.padding(.top,6)
 }
}
struct Library:View{
 @ObservedObject var m:Model
 var options:[Action]{
  if !m.search.isEmpty{
   let aliases=["⌃":"Ctrl 控制","⇧":"Shift","⌥":"Alt","⌘":"Cmd Win","⌫":"Backspace 退格","Space":"空格","Enter":"回车"]
   return allActions.filter{($0.title+" "+$0.abbr+" "+(aliases[$0.abbr] ?? "")).localizedCaseInsensitiveContains(m.search)}
  }
  if m.group==0{return favorites}
  return allActions.filter{$0.group==m.group}
 }
 var body:some View{
  VStack(alignment:.leading,spacing:12){
   HStack(spacing:10){
    Picker("",selection:$m.group){
     ForEach(groups.indices,id:\.self){i in Text(groups[i]).tag(i)}
    }.labelsHidden().pickerStyle(.segmented).onChange(of:m.group){_,_ in m.search=""}
    HStack(spacing:5){
     Image(systemName:"magnifyingglass").foregroundStyle(muted)
     TextField("搜索全部功能",text:$m.search).textFieldStyle(.plain)
     if !m.search.isEmpty{Button{m.search=""}label:{Image(systemName:"xmark.circle.fill")}.buttonStyle(.plain)}
    }.padding(.horizontal,9).frame(width:166,height:28).background(paper,in:RoundedRectangle(cornerRadius:7))
   }
   if m.group==5 && m.search.isEmpty{Combo(m:m);Spacer()}
   else{
    ScrollView{
     LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:8),count:4),spacing:8){
      ForEach(options){a in
       let active=m.draft[m.selected]==a.code
       Button{m.bind(a.code)}label:{
        HStack(spacing:7){
         if !a.icon.isEmpty{Image(systemName:a.icon).frame(width:17)}
         Text(a.title).fontWeight(.medium).lineLimit(1).minimumScaleFactor(0.75)
         if active{Image(systemName:"checkmark").font(.caption.bold())}
        }.frame(maxWidth:.infinity).frame(height:34)
         .foregroundStyle(active ? accent:ink)
         .background(active ? accent.opacity(0.09):paper,in:RoundedRectangle(cornerRadius:8))
         .overlay(RoundedRectangle(cornerRadius:8).strokeBorder(active ? accent:Color.clear))
         .contentShape(Rectangle())
       }.buttonStyle(.plain).help("分配「"+a.title+"」到草稿")
      }
     }.padding(.trailing,6)
     if options.isEmpty{Text("没有匹配的功能").foregroundStyle(muted).padding()}
    }.id(String(m.group)+m.search)
   }
  }
 }
}
struct Inspector:View{
 @ObservedObject var m:Model
 var body:some View{
  let k=m.selected,a=desc(m.draft[k])
  HStack(spacing:20){
   VStack(alignment:.leading,spacing:9){
    Text(k.name).foregroundStyle(muted).fontWeight(.medium)
    HStack{
     if !a.icon.isEmpty{Image(systemName:a.icon).foregroundStyle(accent)}
     Text(m.draft[k]==0 ? "无映射":a.title).lineLimit(1).minimumScaleFactor(0.65)
    }.font(.system(size:21,weight:.semibold))
    Text("原功能  "+(m.base[k]==0 ? "无映射":desc(m.base[k]).title)).foregroundStyle(muted).lineLimit(1)
    Spacer(minLength:0)
    Button("还原此键"){m.bind(m.base[k])}.disabled(m.base[k]==m.draft[k])
    Button("使用示例中的功能"){m.bind(m.ref[k])}.disabled(m.ref[k]==m.draft[k])
   }.frame(width:200,alignment:.leading)
   Divider()
   Library(m:m)
  }.padding(16).panel()
 }
}
struct RestoreMenu:View{
 @ObservedObject var m:Model
 var body:some View{
  Menu{
   Button("备份已读取的键位…"){m.save(m.base,"手动")}.disabled(!m.live)
   Button("保存当前草稿…"){m.save(m.draft,"草稿")}
   Button("打开备份文件夹"){
    do{try FileManager.default.createDirectory(at:Archive.root,withIntermediateDirectories:true)
     NSWorkspace.shared.open(Archive.root)}catch{m.tell(error.localizedDescription,true)}
   }
   Divider()
   Button("载入 Mac 备份文件…"){m.choose()}
   Menu("最近的备份与草稿"){
    ForEach(m.files.prefix(12),id:\.self){url in
     Button(url.deletingPathExtension().lastPathComponent){m.load(url)}
    }
   }.disabled(m.files.isEmpty)
  }label:{Label("备份与恢复",systemImage:"clock.arrow.circlepath")}.fixedSize()
 }
}
struct Review:View{
 @ObservedObject var m:Model
 var body:some View{
  let edits=m.changes
  VStack(alignment:.leading,spacing:15){
   Text("核对 \(edits.count) 项键位改动").font(.title2.bold())
   Text("将自动备份当前 Mac 键位，只写入有改动的层。每层写完后回读核对，发生异常立即停止，已写入的层不会自动回滚。").foregroundStyle(muted).fixedSize(horizontal:false,vertical:true)
   if let status=m.importStatus{Text(status).foregroundStyle(status.hasPrefix("缺少") ? Color.orange:teal)}
   if edits.contains(where:{$0.page==0 && [4,5,11,17,53,59,82,83].contains($0.slot)}){
    Text("包含 Mac 修饰键或 Fn 的改动，可能影响应用切换、锁屏等快捷键。").foregroundStyle(Color.red)
   }
   ScrollView{
    ForEach(edits){k in
     HStack{
      Text(k.name).frame(width:170,alignment:.leading)
      Text(fullName(m.base[k])).foregroundStyle(muted).frame(width:175).fixedSize(horizontal:false,vertical:true)
      Image(systemName:"arrow.right")
      Text(fullName(m.draft[k])).foregroundStyle(accent).frame(width:175).fixedSize(horizontal:false,vertical:true)
     }.padding(.vertical,6)
     Divider()
    }
   }.frame(height:min(320,CGFloat(edits.count)*68+12))
   HStack{
    if !m.live{Text("离线草稿，请先读取键盘。").foregroundStyle(muted)}
    Spacer()
    Button("返回编辑"){m.review=false}.keyboardShortcut(.cancelAction)
    Button("确认写入键盘"){m.review=false;m.sync(write:true)}.buttonStyle(.borderedProminent).disabled(!m.live || edits.isEmpty || m.busy)
   }
  }.frame(width:594).padding(24).background(.white).foregroundStyle(ink).tint(accent)
 }
}
struct Main:View{
 let power:BatteryController
 @ObservedObject var m:Model
 var header:some View{
  HStack(spacing:12){
   Image(nsImage:NSApplication.shared.applicationIconImage).resizable().frame(width:43,height:43)
   Text("V108 Studio").font(.system(size:23,weight:.bold,design:.rounded))
   HStack(spacing:6){
    Circle().fill(m.live ? teal:muted).frame(width:7,height:7)
    Text(m.live ? "USB 已读取":"离线快照").font(.callout.weight(.semibold))
   }.foregroundStyle(m.live ? teal:muted).padding(.horizontal,10).padding(.vertical,5).background((m.live ? teal:muted).opacity(0.08),in:Capsule())
   Spacer()
   BatteryButton(power:power)
   Button{m.authorize()}label:{Label(m.needsPermission ? "设置输入监控":"读取键盘",systemImage:m.needsPermission ? "lock.open":"arrow.triangle.2.circlepath")}
   RestoreMenu(m:m)
   Button{m.review=true}label:{Label("写入键盘",systemImage:"arrow.down.to.line")}.buttonStyle(.borderedProminent).disabled(!m.live || !m.dirty)
  }.controlSize(.large)
 }
 var tools:some View{
  HStack(spacing:12){
   Text("Mac").font(.headline)
   Picker("",selection:$m.page){ForEach(editablePages,id:\.self){i in
    Text(layers[i]+(m.changes.contains{$0.page==i} ? " •":"")).tag(i)
   }}.pickerStyle(.segmented).labelsHidden().fixedSize()
   Spacer()
   if m.dirty{
    Button{m.review=true}label:{Label("\(m.changes.count) 项待写入",systemImage:"circle.fill").foregroundStyle(.orange)}.buttonStyle(.plain)
   }else{Text("无待写入改动").foregroundStyle(muted).font(.callout)}
   Divider().frame(height:16)
   Button{m.back()}label:{Image(systemName:"arrow.uturn.backward")}.disabled(m.undo.isEmpty).help("撤销键位改动")
   Button{m.forward()}label:{Image(systemName:"arrow.uturn.forward")}.disabled(m.redo.isEmpty).help("重做键位改动")
   Button("全部还原"){m.stage(m.base)}.disabled(!m.dirty).help("丢弃全部草稿改动，可撤销")
  }.frame(height:28)
 }
 var body:some View{
  VStack(spacing:12){
   header
   tools
   Keyboard(m:m).layoutPriority(2)
   WheelRow(m:m)
   Inspector(m:m).frame(minHeight:194,maxHeight:.infinity)
   HStack(spacing:7){
    if m.busy{ProgressView().controlSize(.small)}
    if !m.note.isEmpty{
     if !m.busy{Image(systemName:m.warning ? "exclamationmark.triangle":"info.circle")}
     Text(m.note).lineLimit(2).minimumScaleFactor(0.85).textSelection(.enabled)
    }
    Spacer()
    Text("VGN V108  ·  USB  ·  Mac").fontWeight(.medium).fixedSize()
   }.font(.system(size:12)).foregroundStyle(m.warning ? Color.red:muted).frame(minHeight:20)
  }.padding(.horizontal,24).padding(.vertical,15).foregroundStyle(ink).tint(accent)
   .background(paper).disabled(m.busy)
   .background(BatterySheet(power:power))
   .sheet(isPresented:$m.review){Review(m:m)}
   .environment(\.colorScheme,.light)
 }
}

struct BatterySheet:View{
 @ObservedObject var power:BatteryController
 var body:some View{Color.clear.sheet(isPresented:$power.showPanel){BatteryPanel(power:power)}}
}
