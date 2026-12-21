import AppKit
for n in [16,32,128,256,512]{
 for r in [1,2]{
  let pixels=n*r
  let bmp=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:pixels,pixelsHigh:pixels,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
  NSGraphicsContext.saveGraphicsState()
  let gc=NSGraphicsContext(bitmapImageRep:bmp)!
  NSGraphicsContext.current=gc
  let s=CGFloat(pixels)/1024;gc.cgContext.scaleBy(x:s,y:s)
  func rect(_ x:Int,_ y:Int,_ w:Int,_ h:Int,_ radius:CGFloat=24)->NSBezierPath{
   NSBezierPath(roundedRect:NSMakeRect(CGFloat(x),CGFloat(y),CGFloat(w),CGFloat(h)),xRadius:radius,yRadius:radius)
  }
  let shadow=NSShadow();shadow.shadowBlurRadius=24*s;shadow.shadowOffset=NSMakeSize(0,-12*s);shadow.shadowColor=NSColor.black.withAlphaComponent(0.3);shadow.set()
  let bg=rect(96,96,832,832,186)
  NSColor.darkGray.setFill();bg.fill();NSShadow().set()
  NSGradient(starting:NSColor(srgbRed:0.14,green:0.13,blue:0.48,alpha:1),ending:NSColor(srgbRed:0.37,green:0.4,blue:1,alpha:1))!.draw(in:bg,angle:67)
  NSColor.white.setFill()
  for row in 0..<3{for i in 0..<(row==2 ? 3:5){
   if row==0 && (1...3).contains(i){continue}
   rect(197+i*130,276+row*132,110,104).fill()
  }}
  rect(327,276,370,104).fill()
  let c=NSBezierPath(ovalIn:NSMakeRect(604,546,200,200))
  NSColor(srgbRed:0.39,green:0.97,blue:0.87,alpha:1).setFill();c.fill()
  NSColor(srgbRed:0.15,green:0.17,blue:0.48,alpha:1).setStroke()
  let line=NSBezierPath();line.move(to:NSPoint(x:704,y:646));line.line(to:NSPoint(x:743,y:685));line.lineWidth=26;line.lineCapStyle = .round;line.stroke()
  NSGraphicsContext.restoreGraphicsState()
  let path="cache/Studio.iconset/icon_\(n)x\(n)"+(r==2 ? "@2x":"")+".png"
  try! bmp.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
 }
}
