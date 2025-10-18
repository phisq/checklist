//
//  ZoneManager.h
//  Easy List
//
//  Created by olive on 30/06/18.
//

#import <Foundation/Foundation.h>

@class CKRecordZone, CKDatabase;

@interface RecordZoneManager : NSObject

- (instancetype)initWithRecordZone:(CKRecordZone*)zone database:(CKDatabase*)database;

@end
