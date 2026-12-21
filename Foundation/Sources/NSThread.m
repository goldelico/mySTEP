/* 
   NSThread.m

   Objects representing a unit of execution within a shared memory space

   Copyright (C) 1996 Free Software Foundation, Inc.

   This file is part of the mySTEP Library and is provided
   under the terms of the GNU Library General Public License.
*/ 

#import <Foundation/NSObjCRuntime.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNotification.h>

#include <unistd.h>
#include <pthread.h>
#include <stdlib.h>
#ifdef __linux__
#include <sys/syscall.h>
#endif

extern void __NSFreeAutoreleasePoolCache(struct autorelease_thread_vars *tv);

// Class variables
static unsigned int __hasEverBeenMultiThreaded = NO;
static BOOL hasRegisteredThread = NO;
static pthread_mutex_t threadStatusLock = PTHREAD_MUTEX_INITIALIZER;

// Use a lock-free flag where the compiler supports it, without libatomic.
#if __GCC_ATOMIC_INT_LOCK_FREE == 2
#define THREAD_STATUS_ATOMIC 1
#elif defined(__GCC_HAVE_SYNC_COMPARE_AND_SWAP_4)
#define THREAD_STATUS_SYNC 1
#endif

// In the fallback these two helpers require threadStatusLock.
static BOOL readThreadStatusLocked(void)
{
#if defined(THREAD_STATUS_ATOMIC)
	return __atomic_load_n(&__hasEverBeenMultiThreaded, __ATOMIC_ACQUIRE);
#elif defined(THREAD_STATUS_SYNC)
	return __sync_val_compare_and_swap(&__hasEverBeenMultiThreaded, NO, NO);
#else
	return __hasEverBeenMultiThreaded;
#endif
}

static void setThreadStatusLocked(void)
{
#if defined(THREAD_STATUS_ATOMIC)
	__atomic_store_n(&__hasEverBeenMultiThreaded, YES, __ATOMIC_RELEASE);
#elif defined(THREAD_STATUS_SYNC)
	__sync_val_compare_and_swap(&__hasEverBeenMultiThreaded, NO, YES);
#else
	__hasEverBeenMultiThreaded = YES;
#endif
}

static BOOL readThreadStatus(void)
{
#if defined(THREAD_STATUS_ATOMIC) || defined(THREAD_STATUS_SYNC)
	return readThreadStatusLocked();
#else
	BOOL result;
	pthread_mutex_lock(&threadStatusLock);
	result = readThreadStatusLocked();
	pthread_mutex_unlock(&threadStatusLock);
	return result;
#endif
}

typedef enum _NSThreadPriority
{
	NSInteractiveThreadPriority,
	NSBackgroundThreadPriority,
	NSLowThreadPriority
} NSThreadPriority;


// Keep Foundation thread identity independent of libobjc's user data.
// The TLS state owns one reference to the NSThread object.
struct thread_state
{
	NSThread *thread;
	BOOL runtimeManaged;
	NSThread *launcher;
	id target;
	id argument;
};

static pthread_key_t threadKey;
static pthread_once_t threadKeyOnce = PTHREAD_ONCE_INIT;

// The main thread object is also valid before that thread enters Foundation.
#if defined(__linux__) || defined(__APPLE__)
static NSThread *mainThread = nil;
static pthread_once_t mainThreadOnce = PTHREAD_ONCE_INIT;

static void createMainThread(void)
{
	mainThread = [NSThread new];
}
#endif

@interface NSThread (ThreadCleanup)
- (void) _finishThread;
@end

static void setThreadState(struct thread_state *state)
{
	if(pthread_setspecific(threadKey, state) != 0)
		abort();
}

static void destroyThreadState(void *data)
{
	struct thread_state *state = data;
	// POSIX clears the key before invoking its destructor. Pool and
	// dictionary cleanup may themselves call currentThread.
	setThreadState(state);
	// The target and argument may autorelease objects in dealloc.
	if((state->target || state->argument) &&
		!state->thread->_autorelease_vars.current_pool)
		[NSAutoreleasePool new];
	[state->target release];
	[state->argument release];
	[state->launcher release];
	[state->thread _finishThread];
	[state->thread release];
	setThreadState(NULL);
	free(state);
}

static void createThreadKey(void)
{
	if(pthread_key_create(&threadKey, destroyThreadState) != 0)
		abort();
}

static struct thread_state *getThreadState(void)
{
	if(pthread_once(&threadKeyOnce, createThreadKey) != 0)
		abort();
	return pthread_getspecific(threadKey);
}

// A known worker or an explicit launch makes the transition permanent.
// Without native main-thread identification, use a second registration.
// No runtime or Foundation callbacks while holding the lock.
static void noteThreadActivity(BOOL knownMultiThreaded)
{
	BOOL notify;
	pthread_mutex_lock(&threadStatusLock);
	notify = !readThreadStatusLocked() && (knownMultiThreaded || hasRegisteredThread);
	if(notify)
		setThreadStatusLocked();
	hasRegisteredThread = YES;
	pthread_mutex_unlock(&threadStatusLock);

	if(notify)
		{
		NSAutoreleasePool *pool = nil;
		struct thread_state *state = getThreadState();
		// Native callers may register before creating their first pool.
		if(!state->thread->_autorelease_vars.current_pool)
			pool = [NSAutoreleasePool new];
		[[NSNotificationCenter defaultCenter]
			postNotificationName:NSWillBecomeMultiThreadedNotification object:nil];
		[pool release];
		}
}

static struct thread_state *registerThread(NSThread *thread)
{
	struct thread_state *state = calloc(1, sizeof(*state));
	NSThread *main;
	if(!state)
		abort();
	state->thread = thread;
	setThreadState(state);
	// A native worker may be the first Foundation caller in the process.
	main = [NSThread mainThread];
	noteThreadActivity(main != nil && thread != main);
	return state;
}

NSThread *__NSCurrentThread(void)
{
	struct thread_state *state = getThreadState();
	if(!state)
		state = registerThread([NSThread isMainThread] ?
			[[NSThread mainThread] retain] : [NSThread new]);
	return state->thread;
}

@implementation NSThread

+ (NSThread *) currentThread		{ return __NSCurrentThread(); }

+ (BOOL) isMainThread
{
#ifdef __linux__
	return syscall(SYS_gettid) == getpid();
#elif defined(__APPLE__)
	return pthread_main_np() != 0;
#else
	// No native main-thread identification on this platform yet.
	return NO;
#endif
}

+ (NSThread *) mainThread
{
#if defined(__linux__) || defined(__APPLE__)
	if(pthread_once(&mainThreadOnce, createMainThread) != 0)
		abort();
	return mainThread;
#else
	return nil;
#endif
}

- (BOOL) isMainThread
{
	return self == [NSThread mainThread];
}

+ (BOOL) isMultiThreaded
{
	// Once true, no TLS lookup or registration is needed for this query.
	if(readThreadStatus())
		return YES;
	__NSCurrentThread(); // an unregistered caller may cause the transition
	return readThreadStatus();
}

- (void) _gsThreadDetach:(id)anArgument
{
	struct thread_state *state = getThreadState();
#ifndef __APPLE__
	id (*imp)(id,SEL,id);
#endif

	if(!state)
		state = registerThread(self);
	else
		state->launcher = self; // a runtime hook already adopted this thread
	state->runtimeManaged = YES;
	// Transfer the retained launch references to the TLS cleanup path.
	state->target = _target;
	_target = nil;
	state->argument = anArgument;
	[NSAutoreleasePool new];
#ifndef __APPLE__
	if ((imp = (id(*)(id, SEL, id))objc_msg_lookup(state->target, _selector)))
		(*imp)(state->target, _selector, state->argument);
	else
#endif
		NSLog(@"Unable to call thread detach method"); // FIX ME exception

	// Clean up before libobjc decrements its own live-thread count.
	destroyThreadState(state);
}

+ (void) detachNewThreadSelector:(SEL)aSelector
						toTarget:(id)aTarget
						withObject:(id)anArgument		// Have the runtime
{										 				// detach the thread
	NSThread *t = [NSThread new];

	t->_target = [aTarget retain];
	anArgument = [anArgument retain];
	t->_selector = aSelector;
	// Mark the process before launching the new thread.
	__NSCurrentThread();
	noteThreadActivity(YES);

	if (objc_thread_detach(@selector(_gsThreadDetach:), t, anArgument) == NULL)
		{
		[t->_target release];
		t->_target = nil;
		[anArgument release];
		[t release];
		NSLog(@"Unable to detach thread (unknown error)"); // FIX ME exception
		}
}

+ (void) sleepUntilDate:(NSDate*)date
{
	NSTimeInterval delay = [date timeIntervalSinceNow];		// delay is the number
														// of seconds remaining 
	while (delay > (30.0 * 60.0))						// in our sleep period
		{
		sleep(30 * 60);									// sleep 30 minutes
		delay = [date timeIntervalSinceNow];
		}

	while (delay > 0)									// sleep may return 
		{												// early because of
		sleep(delay);									// signals
		delay = [date timeIntervalSinceNow];
		}
	// FIXME: use usleep() for sub-seconds precision
}

+ (void) exit
{
	NSThread *t = __NSCurrentThread();
	struct thread_state *state = getThreadState();
	BOOL runtimeManaged = state->runtimeManaged;

	if(!t->_autorelease_vars.current_pool)
		[NSAutoreleasePool new];
	[[NSNotificationCenter defaultCenter] postNotificationName:NSThreadWillExitNotification object:t];
	destroyThreadState(state);
	if(runtimeManaged)
		objc_thread_exit();
	pthread_exit(NULL);
}

- (void) _drainThreadPools
{
	_autorelease_vars.thread_in_dealloc = YES;
	while(_autorelease_vars.current_pool)
		[_autorelease_vars.current_pool release];
	__NSFreeAutoreleasePoolCache(&_autorelease_vars);
}

- (void) _finishThread
{
	// Clean up on the owning thread, even if an observer retains self.
	[self _drainThreadPools];
	while(_dictionary)
		{
		NSMutableDictionary *dictionary = _dictionary;
		// Its contents may autorelease objects during deallocation.
		[NSAutoreleasePool new];
		_dictionary = nil;
		[dictionary release];
		[self _drainThreadPools];
		}
}

- (void) dealloc
{
	[self _drainThreadPools];
	[_dictionary release];
	[super dealloc];
}

- (void) main
{
	NIMP;
}

- (NSMutableDictionary*) threadDictionary
{
	return (_dictionary) ? _dictionary 
						 : (_dictionary = [NSMutableDictionary new]);
}

+ (double) threadPriority { return 0.5; }

+ (BOOL) setThreadPriority:(double) priority;
{
	if(priority < 0.0)
		priority=0.0;
	else if(priority > 1.0)
		priority=1.0;	// limit
	NIMP;
	return NO;
}

@end
