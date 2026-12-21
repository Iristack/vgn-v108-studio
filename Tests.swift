import Foundation
final class Fake:BoardIO{
 var current:Snapshot
 var pages=[Int]()
 var corrupt=false
 init(_ s:Snapshot){current=s}
 func read()throws->Snapshot{current}
 func push(_ s:Snapshot,page:Int)throws{
  pages.append(page);current=current.replacing(page:page,from:s)
  if corrupt{current[Key(page:0,slot:8)]=0}
 }
}
@main enum Tests {
 static func main()throws{
  let ref=try Snapshot.macLayout()
  var media=ref
  media[Key(page:0,slot:123)]=0x020000b6
  media[Key(page:0,slot:125)]=0x020000b5
  precondition(ref.digest=="3ba7e1f715f4523d0760aaac63f12d089ae9e9bdb9880435517128d374cda213")
  precondition(keys.count==440 && Set(keys.map{$0.id}).count==440 && byID.count==110)
  precondition(Set(ref.diffs(media).map{$0.slot})==[123,125])
  for c in wheel{precondition(ref[Key(page:0,slot:c.id)]==c.code)}
  let dir=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("cache/test-"+UUID().uuidString)
  let f=try Archive.save(ref,tag:"test",folder:dir)
  let saved=try Archive.load(f)
  let external=dir.appendingPathComponent("external.bin")
  try ref.data.write(to:external)
  let unverified=try Archive.inspect(external)
  precondition(!unverified.verified && unverified.snapshot==ref)
  precondition((try? Archive.load(external))==nil)
  let verified=try Archive.inspect(f)
  precondition(verified.verified)
  precondition(fullName(0x0008001e) != fullName(0x00080059))
  precondition(fullName(0x00080004) != fullName(0x00800004))
  precondition(favorites.map{$0.code}==favoriteCodes && Set(favoriteCodes).count==12)
  precondition(Frame.headerBytes(0)==[9,131,4,0,1,0,248,1])
  precondition(Frame.headerBytes(3)==[9,131,7,0,1,0,248,1])
  precondition(Frame.headerBytes(4)==[9,132,0,0,1,0,128,0])
  precondition(Frame.size==520 && Frame.slots==126 && Frame.image==2600)
  for page in [2,3] {
   let header=Frame.headerBytes(page)
   precondition(sendPage(Int32(page),header)==1)
  }
  var unknown=ref
  unknown[Key(page:0,slot:9)]=0x7f123456
  let protectedBoard=Fake(unknown)
  precondition((try? commit(protectedBoard,base:unknown,proposed:ref,reference:ref,folder:dir))==nil)
  precondition(protectedBoard.pages.isEmpty)
  var harmless=unknown
  harmless[Key(page:1,slot:9)]=4
  let changed=try commit(protectedBoard,base:unknown,proposed:harmless,reference:ref,folder:dir)
  let back=try commit(protectedBoard,base:changed,proposed:unknown,reference:ref,folder:dir)
  precondition(back==unknown)
  testBattery()

  precondition(saved==ref)
  try media.data.write(to:f)
  precondition((try? Archive.load(f))==nil)
  var invalid=ref.data;invalid[2]=0
  precondition((try? Snapshot(invalid))==nil)
  invalid=ref.data;invalid[2092]=0
  precondition((try? Snapshot(invalid))==nil)
  invalid=ref.data;invalid[8+87*4] ^= 1
  let hidden=try Snapshot(invalid)
  precondition((try? ref.applying(hidden,reference:ref))==nil)
  for k in keys{
   var draft=ref
   draft[k]=ref[k]==4 ? 5:4
   if k.page>=2 {
    precondition((try? ref.applying(draft,reference:ref))==nil)
    continue
   }
   if k.page==0 && k.slot==59{
    precondition((try? ref.applying(draft,reference:ref))==nil)
    draft[Key(page:0,slot:65)]=fn
   }
   let got=try ref.applying(draft,reference:ref)
   let restored=try got.applying(ref,reference:ref)
   precondition(restored==ref)
   precondition(got==draft && got.diffs(ref).contains(k))
   var other=got;other[k]=0xffffffff
   precondition((try? got.applying(other,reference:ref))==nil)
  }
  var original=ref
  original[Key(page:2,slot:9)]=4
  original[Key(page:3,slot:9)]=5
  let fake=Fake(original)
  var proposed=ref
  for p in 0..<2{proposed[Key(page:p,slot:9)]=0x00080006}
  precondition((try? commit(fake,base:original,proposed:proposed,reference:ref,folder:dir))==nil && fake.pages.isEmpty)
  var safe=original
  for p in editablePages{safe=safe.replacing(page:p,from:proposed)}
  let got=try commit(fake,base:original,proposed:safe,reference:ref,folder:dir)
  precondition(got==safe && fake.pages==[0,1] && got.raw.suffix(1560)==original.raw.suffix(1560))
  fake.pages=[]
  precondition((try? commit(fake,base:ref,proposed:proposed,reference:ref,folder:dir))==nil && fake.pages.isEmpty)
  fake.current=ref;fake.corrupt=true
  precondition((try? commit(fake,base:ref,proposed:proposed,reference:ref,folder:dir))==nil && fake.pages==[0])
  print("PASS • reverse mapping, unknown action, names, favorites, checksum, C guards")
  print("PASS • 220 editable, 220 protected, Fn guard, snapshot integrity, Mac-only, drift, two-layer commit and failure stop")
 }
}

func testBattery(){
 var usb:[UInt8]=[9,135,0,0,1,0,2,0,0,0]
 var rf=[UInt8](repeating:0,count:20)
 rf[0]=19;rf[1]=74
 for n in [0,1,19,20,50,100,101,255] {
  usb[8]=UInt8(n);rf[5]=UInt8(n)
  let expected=Int32(n>100 ? -1:n)
  precondition(wiredLevel(usb,usb.count)==expected)
  precondition(radioLevel(rf,rf.count,19)==expected)
  precondition(radioLevel(Array(rf.dropFirst()),19,19)==expected)
 }
 rf[5]=70;usb[8]=70
 precondition(radioLevel(rf,20,4) == -1 && radioLevel(rf,5,19) == -1)
 precondition(wiredLevel(usb,8) == -1)
 usb[1]=131;rf[1]=65
 precondition(wiredLevel(usb,10) == -1 && radioLevel(rf,20,19) == -1)
 precondition(BatterySample(raw:-2,transport:1).level==nil)
 precondition(BatterySample(raw:0,transport:0).level==nil)
 precondition(BatterySample(raw:0,transport:2).level==0)
 var rule=BatteryRule(threshold:20)
 precondition(!rule.shouldNotify(20,enabled:true))
 precondition(!rule.shouldNotify(19,enabled:false))
 precondition(rule.shouldNotify(19,enabled:true))
 rule.notified=true
 for n:Int? in [19,0,nil,20,22,19] {precondition(!rule.shouldNotify(n,enabled:true))}
 precondition(!rule.shouldNotify(23,enabled:true))
 precondition(rule.shouldNotify(10,enabled:true))
 rule.notified=true;rule.threshold=100
 precondition(rule.shouldNotify(99,enabled:true))
 rule.notified=true
 precondition(!rule.shouldNotify(100,enabled:true) && !rule.notified)
 print("PASS • battery USB and radio parsers, threshold, hysteresis, offline and re-arm")
}
