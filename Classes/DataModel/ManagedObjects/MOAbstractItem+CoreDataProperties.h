//
//  MOAbstractItem+CoreDataProperties.h
//  Easy List
//
//  Created by olive on 17/08/18.
//
//

#import "MOAbstractItem+CoreDataClass.h"


NS_ASSUME_NONNULL_BEGIN

@interface MOAbstractItem (CoreDataProperties)

+ (NSFetchRequest<MOAbstractItem *> *)fetchRequest;

@property (nonatomic) BOOL addedLocally;
@property (nonatomic) BOOL modifiedLocally;
@property (nullable, nonatomic, copy) NSDate *timestamp;
@property (nullable, nonatomic, copy) NSUUID *uuid;
@property (nonatomic) BOOL shared;
@property (nullable, nonatomic, retain) NSData *archivedRecord;

@end

NS_ASSUME_NONNULL_END
