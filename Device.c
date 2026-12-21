#include "Device.h"
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/hid/IOHIDLib.h>
#include <IOKit/hidsystem/IOHIDLib.h>
#include <unistd.h>
#include <string.h>
static IOHIDDeviceRef board;
static IOHIDManagerRef manager;
int accessStatus(void){return IOHIDCheckAccess(kIOHIDRequestTypeListenEvent);}
void requestPermission(void){IOHIDRequestAccess(kIOHIDRequestTypeListenEvent);}
static int prop(IOHIDDeviceRef d,CFStringRef key){
 CFNumberRef n=IOHIDDeviceGetProperty(d,key);int x=-1;
 if(n && CFGetTypeID(n)==CFNumberGetTypeID())CFNumberGetValue(n,kCFNumberIntType,&x);
 return x;
}
void closeBoard(void){
 if(board){IOHIDDeviceClose(board,0);CFRelease(board);board=NULL;}
 if(manager){CFRelease(manager);manager=NULL;}
}
static int openInterface(int radio){
 closeBoard();
 manager=IOHIDManagerCreate(NULL,0);if(!manager)return 1;
 int v=0x391d,p=radio ? 0x2a02 : 0x2006;
 CFNumberRef a=CFNumberCreate(NULL,kCFNumberIntType,&v),b=CFNumberCreate(NULL,kCFNumberIntType,&p);
 const void *keys[]={CFSTR("VendorID"),CFSTR("ProductID")},*vals[]={a,b};
 CFDictionaryRef m=CFDictionaryCreate(NULL,keys,vals,2,&kCFTypeDictionaryKeyCallBacks,&kCFTypeDictionaryValueCallBacks);
 IOHIDManagerSetDeviceMatching(manager,m);CFRelease(m);CFRelease(a);CFRelease(b);
 CFSetRef devices=IOHIDManagerCopyDevices(manager);
 if(!devices){closeBoard();return 1;}
 CFIndex n=CFSetGetCount(devices);int matches=0;
 if(n>0 && n<32){
  IOHIDDeviceRef list[n]; CFSetGetValues(devices,(const void**)list);
  for(int i=0;i<n;i++){
   IOHIDDeviceRef d=list[i];CFTypeRef name=IOHIDDeviceGetProperty(d,CFSTR("Product"));
   if(name && CFEqual(name,radio ? CFSTR("VGN V108 2.4G Dongle") : CFSTR("VGN V108")) && prop(d,CFSTR("VendorID"))==v &&
    prop(d,CFSTR("ProductID"))==p && prop(d,CFSTR("MaxInputReportSize"))==(radio ? VRadioBytes:16) &&
    (!radio || (prop(d,CFSTR("MaxOutputReportSize"))==VRadioBytes && prop(d,CFSTR("PrimaryUsagePage"))==0xff02)) &&
    prop(d,CFSTR("MaxFeatureReportSize"))==1032){if(!matches)board=(IOHIDDeviceRef)CFRetain(d);matches++;}
  }
 }
 CFRelease(devices);
 if(matches!=1){closeBoard();return matches?2:1;}
 if(IOHIDDeviceOpen(board,0)){closeBoard();return 3;}
 return 0;
}
int openBoard(void){return openInterface(0);}
int pageHeader(int page,uint8_t *h){
 if(!h || page<0 || page>VConfigPage)return 1;
 int profile=page==VConfigPage;
 unsigned count=profile ? VConfigBytes-VHeaderBytes : VSlotCount*VSlotBytes;
 uint8_t header[VHeaderBytes]={VReport,profile ? VReadProfile:VReadKeys,
   profile ? 0:VMacSelector+page,0,1,0,count&255,count>>8};
 memcpy(h,header,VHeaderBytes);
 return 0;
}
static int request(const uint8_t *req,uint8_t *bytes,CFIndex *n){
 if(!board || !bytes)return 1;
 usleep(45000);memset(bytes,0,VPageBytes);bytes[0]=VReport;*n=VPageBytes;
 if(IOHIDDeviceSetReport(board,kIOHIDReportTypeFeature,VReport,req,VPageBytes))return 2;
 if(IOHIDDeviceGetReport(board,kIOHIDReportTypeFeature,VReport,bytes,n))return 3;
 return 0;
}
int getPage(int page,uint8_t *bytes){
 uint8_t req[VPageBytes]={0};CFIndex n=0;
 if(pageHeader(page,req))return 1;
 int result=request(req,bytes,&n);
 if(result)return result;
 if((n!=VPageBytes && !(page==VConfigPage && n==VConfigBytes))||memcmp(req,bytes,VHeaderBytes))return 4;
 return 0;
}
int sendPage(int page,const uint8_t *bytes){
 if(page<0||page>=VWritableLayers||!bytes)return 1;
 uint8_t req[VPageBytes]={0};
 if(pageHeader(page,req)||memcmp(req,bytes,VHeaderBytes))return 2;
 if(!board)return 3;
 memcpy(req+VHeaderBytes,bytes+VHeaderBytes,VPageBytes-VHeaderBytes);
 req[1]=VWriteKeys;
 return IOHIDDeviceSetReport(board,kIOHIDReportTypeFeature,VReport,req,VPageBytes)?4:0;
}

// The two battery transports use different read-only requests.
// Only one session at a time, serialized with keymap access in Swift.
static const uint8_t batteryHeader[VHeaderBytes]={VReport,VReadBattery,0,0,1,0,2,0};
int wiredLevel(const uint8_t *data,size_t length){
 if(!data || length<VHeaderBytes+2 || memcmp(data,batteryHeader,VHeaderBytes))return -1;
 return data[VHeaderBytes]<=100 ? data[VHeaderBytes]:-1;
}
int radioLevel(const uint8_t *data,size_t length,uint32_t report){
 if(!data || report!=VRadioReport)return -1;
 if(length==VRadioBytes && data[0]==VRadioReport){data++;length--;}
 if(length!=VRadioBytes-1 || data[0]!=VRadioBattery || data[4]>100)return -1;
 return data[4];
}
typedef struct {int level;uint8_t buffer[VRadioBytes];} RadioReply;
static void receiveRadio(void *ctx,IOReturn result,void *sender,IOHIDReportType type,
                         uint32_t report,uint8_t *bytes,CFIndex length){
 (void)sender;
 if(result || type!=kIOHIDReportTypeInput || report!=VRadioReport || length<1)return;
 int level=radioLevel(bytes,(size_t)length,report);
 if(level>=0)((RadioReply*)ctx)->level=level;
}
static int radioBattery(void){
 RadioReply reply={.level=-1};
 uint8_t command[VRadioBytes]={VRadioReport,VRadioBattery,1,0,0,0};
 for(int i=0;i<VRadioBytes-1;i++)command[VRadioBytes-1]+=command[i];
 CFRunLoopRef loop=CFRunLoopGetCurrent();
 CFStringRef mode=CFSTR("V108BatteryQuery");
 IOHIDDeviceRegisterInputReportCallback(board,reply.buffer,sizeof reply.buffer,receiveRadio,&reply);
 IOHIDDeviceScheduleWithRunLoop(board,loop,mode);
 if(!IOHIDDeviceSetReport(board,kIOHIDReportTypeOutput,VRadioReport,command,sizeof command)){
  // Use short bounded waits even if the receiver is present but the keyboard sleeps.
  for(int i=0;i<16 && reply.level<0;i++){
   if(CFRunLoopRunInMode(mode,0.05,false)==kCFRunLoopRunFinished)break;
  }
 }
 IOHIDDeviceUnscheduleFromRunLoop(board,loop,mode);
 IOHIDDeviceRegisterInputReportCallback(board,reply.buffer,sizeof reply.buffer,NULL,NULL);
 closeBoard();
 return reply.level;
}
int queryBattery(int *source){
 if(!source)return -1;
 *source=0;
 if(accessStatus()!=0)return -2;
 int wired=openBoard();
 if(!wired){
  uint8_t req[VPageBytes]={0},data[VPageBytes]={0};
  memcpy(req,batteryHeader,sizeof batteryHeader);
  CFIndex n=0;
  int level=-1;
  for(int attempt=0;attempt<2 && level<0;attempt++){
   if(attempt)usleep(120000);
   if(!request(req,data,&n) && n>0)level=wiredLevel(data,(size_t)n);
  }
  closeBoard();
  *source=1;
  return level;
 }
 if(wired==2)return -3;
 if(wired==3)return -1;
 int radio=openInterface(1);
 if(radio)return radio==2 ? -3:-1;
 *source=2;
 return radioBattery();
}
