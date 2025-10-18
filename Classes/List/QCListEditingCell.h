//
//  CLTextInputCell.h
//  QuickChecklist
//
//  Created by olive on 09/06/18.
//

#import <UIKit/UIKit.h>

@class MOList;
@protocol QCListEditingCellDelegate;

@interface QCListEditingCell : UITableViewCell

@property (weak, nonatomic) IBOutlet UITextField *textField;
@property (nonatomic, weak) id<QCListEditingCellDelegate> delegate;

- (void)resetCell;
- (void)showList:(MOList*)list;
- (void)flashScrollIndicator;

@end
//-----------------------------------------------------------------------

@protocol QCListEditingCellDelegate

@required
- (void)listEditingCellDidCancel:(QCListEditingCell*)cell;
- (void)listEditingCellNeedsReload:(QCListEditingCell*)cell;
- (void)listEditingCell:(QCListEditingCell*)cell didInputListName:(NSString*)name iconIndex:(NSUInteger)index;
- (void)listEditingCell:(QCListEditingCell*)cell didUpdateListName:(NSString*)name iconIndex:(NSUInteger)index;
- (BOOL)listEditingCell:(QCListEditingCell*)cell canCreateListWithName:(NSString*)name validtionMessage:(NSString**)message;

@end
