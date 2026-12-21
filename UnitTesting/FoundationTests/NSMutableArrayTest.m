//
//  NSMutableArrayTest.m
//  UnitTests
//
//  Created by H. Nikolaus Schaller on 27.07.17.
//  Copyright 2013 Golden Delicious Computers GmbH&Co. KG. All rights reserved.
//

#import <XCTest/XCTest.h>


@interface NSMutableArrayTest : XCTestCase {
	NSMutableArray *t;
}

@end

@implementation NSMutableArrayTest

- (void) setUp
{
}

- (void) tearDown
{
}

- (void) test01
{
	NSMutableArray *has=[NSMutableArray array];
	XCTAssertNotNil(has, @"");
	XCTAssertEqual([has count], 0, @"");
	XCTAssertThrowsSpecific([has removeObjectsAtIndexes:nil], NSException);
	XCTAssertThrowsSpecific([has insertObjects:t atIndexes:nil], NSException);
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	XCTAssertThrowsSpecific([has insertObjects:nil atIndexes:idx], NSException);
	// FIXME: this is a method of NSArray and not NSMutableArray...
	XCTAssertThrowsSpecific([has objectsAtIndexes:nil], NSException);
}

- (void) test02
{ // indexes are as before removeObjectsAtIndexes begins
	// like at https://developer.apple.com/documentation/foundation/nsmutablearray/1410154-removeobjectsatindexes
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"a", @"two", @"b", @"three", @"four", nil];
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	NSArray *wants;
	[idx addIndex:3];
	[has removeObjectsAtIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test03
{ // indexes are after inserting previous indexes
  // like https://developer.apple.com/documentation/foundation/nsmutablearray/1416482-insertobjects
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *add=[NSArray arrayWithObjects: @"a", @"b", nil];
	NSArray *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	[idx addIndex:3];
	[has insertObjects:add atIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"a", @"two", @"b", @"three", @"four", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test04
{ // indexes may all append to end
  // like https://developer.apple.com/documentation/foundation/nsmutablearray/1416482-insertobjects
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *add=[NSArray arrayWithObjects: @"a", @"b", nil];
	NSArray *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:5];
	[idx addIndex:4];
	[has insertObjects:add atIndexes:idx];
	wants=[NSArray arrayWithObjects: @"one", @"two", @"three", @"four", @"a", @"b", nil];
	XCTAssertEqualObjects(has, wants, @"has: %@", has);
}

- (void) test05
{
	NSMutableArray *has=[NSMutableArray arrayWithObjects: @"one", @"two", @"three", @"four", nil];
	NSArray *gets, *wants;
	NSMutableIndexSet *idx=[NSMutableIndexSet indexSetWithIndex:1];
	[idx addIndex:3];
	gets=[has objectsAtIndexes:idx];
	wants=[NSArray arrayWithObjects: @"two", @"four", nil];
	XCTAssertEqualObjects(gets, wants, @"has: %@", gets);
}

@end

#ifdef __mySTEP__

@interface ArrayAllocationTest : XCTestCase
@end

@implementation ArrayAllocationTest

- (void) testCapacityOverflow
{
	// On the old implementation this count wraps to one pointer's bytes.
	NSUInteger oversized = (NSUInteger) -1 / sizeof(id) + 2;
	id none = nil;
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithCapacity:oversized],
		NSException, NSMallocException, @"capacity multiplication must not wrap");
	// A nil first element avoids reading beyond the test buffer even
	// on the old implementation; the size must be rejected first.
	XCTAssertThrowsSpecificNamed([NSArray arrayWithObjects:&none count:oversized],
		NSException, NSMallocException, @"immutable array size must be checked first");
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithObjects:&none count:oversized],
		NSException, NSMallocException, @"mutable array size must be checked first");
}

- (void) testPartialInitialization
{
	NSObject *object = [NSObject new];
	id objects[2] = { object, nil };
	NSUInteger before = [object retainCount];
	XCTAssertThrowsSpecificNamed([NSArray arrayWithObjects:objects count:2],
		NSException, NSInvalidArgumentException, @"nil element");
	XCTAssertEqual([object retainCount], before, @"immutable array leaked an element");
	XCTAssertThrowsSpecificNamed([NSMutableArray arrayWithObjects:objects count:2],
		NSException, NSInvalidArgumentException, @"nil element");
	XCTAssertEqual([object retainCount], before, @"mutable array leaked an element");
	[object release];
}

- (void) testArrayGrowth
{
	NSMutableArray *append = [NSMutableArray arrayWithCapacity:0];
	NSMutableArray *insert = [NSMutableArray arrayWithCapacity:1];
	NSUInteger i;
	for(i=0; i<128; i++)
		{
		NSNumber *number = [NSNumber numberWithUnsignedInt:(unsigned) i];
		[append addObject:number];
		[insert insertObject:number atIndex:0];
		}
	XCTAssertEqual([append count], (NSUInteger) 128, @"append count");
	XCTAssertEqual([insert count], (NSUInteger) 128, @"insert count");
	for(i=0; i<128; i++)
		XCTAssertEqualObjects([append objectAtIndex:i],
			[insert objectAtIndex:127-i], @"growth damaged array contents");
}

@end

@interface ArrayRangeTest : XCTestCase
@end

@implementation ArrayRangeTest

- (void) testGetObjectsRange
{
	NSArray *array = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	id objects[2] = { nil, nil };
	[array getObjects:objects range:NSMakeRange(1, 2)];
	XCTAssertEqualObjects(objects[0], @"b", @"first object");
	XCTAssertEqualObjects(objects[1], @"c", @"second object");
	[array getObjects:objects range:NSMakeRange(3, 0)];
	XCTAssertThrowsSpecificNamed([array getObjects:objects range:NSMakeRange(3, 1)],
		NSException, NSRangeException, @"range beyond end");
	XCTAssertThrowsSpecificNamed([array getObjects:objects range:NSMakeRange(4, 0)],
		NSException, NSRangeException, @"location beyond end");
}

- (void) testSubarrayRange
{
	NSArray *array = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSArray *tail = [NSArray arrayWithObjects: @"b", @"c", nil];
	XCTAssertEqualObjects([array subarrayWithRange:NSMakeRange(1, 2)], tail,
		@"ordinary subarray");
	XCTAssertEqualObjects([array subarrayWithRange:NSMakeRange(1, (NSUInteger) -1)],
		tail, @"preserve range clipping without adding location and length");
	XCTAssertEqual([[array subarrayWithRange:NSMakeRange(0, 0)] count],
		(NSUInteger) 0, @"empty range");
	XCTAssertEqual([[array subarrayWithRange:NSMakeRange(3, 0)] count],
		(NSUInteger) 0, @"empty range at end");
}

- (void) testReplaceRange
{
	NSArray *original = [NSArray arrayWithObjects: @"a", @"b", @"c", nil];
	NSMutableArray *array = [NSMutableArray arrayWithArray:original];
	XCTAssertThrowsSpecificNamed([array replaceObjectsInRange:NSMakeRange(1, (NSUInteger) -1)
		withObjectsFromArray:[NSArray array]], NSException, NSRangeException,
		@"invalid replacement range");
	XCTAssertEqualObjects(array, original, @"invalid range must leave array unchanged");
}

@end

#endif
