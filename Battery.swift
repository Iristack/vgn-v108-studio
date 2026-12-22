#if SWIFT_PACKAGE
import V108Device
#endif
import Foundation

// A missing report must never turn into a 0% battery reading.
struct BatterySample {
 let level:Int?
 let source:String
 init(raw:Int,transport:Int){
  level=(0...100).contains(raw) && (1...2).contains(transport) ? raw:nil
  switch raw {
  case -2:source="需输入监控权限"
  case -3:source="检测到多把键盘"
  default:
   switch transport{
   case 1:source=level==nil ? "USB 未返回电量":"USB"
   case 2:source=level==nil ? "2.4 GHz 未响应":"2.4 GHz"
   default:source="未连接"
   }
  }
 }
 static func read()->BatterySample{
  var transport:Int32=0
  let raw=queryBattery(&transport)
  return BatterySample(raw:Int(raw),transport:Int(transport))
 }
}

// Hysteresis avoids repeated notifications if the battery oscillates near the limit.
struct BatteryRule {
 var threshold:Int {didSet{if threshold != oldValue{notified=false}}}
 var notified:Bool
 init(threshold:Int,notified:Bool=false){
  self.threshold=(1...100).contains(threshold) ? threshold:20
  self.notified=notified
 }
 mutating func shouldNotify(_ level:Int?,enabled:Bool)->Bool{
  guard let level=level,(0...100).contains(level) else{return false}
  if level>=min(100,threshold+3){notified=false}
  return enabled && level<threshold && !notified
 }
}
