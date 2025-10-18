//
//  MOList+CoreDataProperties.h
//  Easy List
//
//  Created by olive on 06/09/18.
//
//

#import "MOList+CoreDataClass.h"


NS_ASSUME_NONNULL_BEGIN

@interface MOList (CoreDataProperties)

+ (NSFetchRequest<MOList *> *)fetchRequest;

@property (nonatomic) int16_t iconIndex;
@property (nullable, nonatomic, copy) NSString *name;
@property (nonatomic) int16_t orderIndex;
@property (nullable, nonatomic, copy) NSString *shareOwnerName;
@property (nonatomic) int64_t sharePermission;

@end

NS_ASSUME_NONNULL_END
