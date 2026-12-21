#pragma once
#include <stdint.h>
#include <stddef.h>

// Shared by the Swift model, transport and tests.
enum {
    VPageBytes = 520, VHeaderBytes = 8, VSlotBytes = 4, VSlotCount = 126,
    VLayerCount = 4, VWritableLayers = 2, VMacSelector = 4, VConfigBytes = 136,
    VConfigPage = VLayerCount, VMacFlagOffset = VPageBytes*VConfigPage + VHeaderBytes + 4,
    VImageBytes = VPageBytes*(VLayerCount+1), VReport = 9,
    VReadKeys = 131, VWriteKeys = 3, VReadProfile = 132, VReadBattery = 135,
    VRadioReport = 19, VRadioBytes = 20, VRadioBattery = 74
};
int accessStatus(void);
void requestPermission(void);
int openBoard(void);
void closeBoard(void);
int pageHeader(int page,uint8_t *header);
int getPage(int page,uint8_t *bytes);
int sendPage(int page,const uint8_t *bytes);
int wiredLevel(const uint8_t *data, size_t length);
int radioLevel(const uint8_t *data, size_t length, uint32_t report);
int queryBattery(int *source);
