//
//  QCListAction.h
//  QuickChecklist
//
//  Created by olive on 12/06/18.
//

#import <Foundation/Foundation.h>

typedef enum : NSUInteger {
	EntityTypeList = 0,
	EntityTypeItem
} EntityType;

typedef enum : NSUInteger {
	Insert,
	Edit,
} ListAction;


@interface QCListAction : NSObject

@property (readonly) EntityType entity;
@property (readonly) ListAction action;
@property (readonly) NSUInteger row;
@property (readonly) NSUInteger section;

//Factory Initialisers
+(QCListAction*)insertListActionAtIndexPath:(NSIndexPath*)indexPath;
+(QCListAction*)editListActionAtIndexPath:(NSIndexPath*)indexPath;
+(QCListAction*)insertItemActionAtIndexPath:(NSIndexPath*)indexPath;
+(QCListAction*)editItemActionAtIndexPath:(NSIndexPath*)indexPath;

- (BOOL)isInsertListAction;
- (BOOL)isEditListAction;
- (BOOL)isInsertItemAction;
- (BOOL)isEditItemAction;

@end
