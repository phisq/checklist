//
//  CloudConstants.h
//  Easy List
//
//  Created by olive on 07/07/18.
//

#import <Foundation/Foundation.h>

FOUNDATION_EXPORT NSString *kRecordTypeList;
FOUNDATION_EXPORT NSString *kRecordTypeItem;
FOUNDATION_EXPORT NSString * kEasyListErrorDomain;
FOUNDATION_EXPORT NSString *PrivateDBCustomRecordZoneName;

typedef enum : NSUInteger {
	ErrorCodeConnectionUnavailable = 0,
	ErrorCodeiCloudAccountStatusIssue,
} CloudManagerErrorCode;


@interface CloudConstants : NSObject

@end
