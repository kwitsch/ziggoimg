// Command cgo calls C code. It shows that the image can cross-compile it.
package main

/*
#cgo LDFLAGS: -lm
#include <math.h>
#include <pthread.h>

static double root(double x) { return sqrt(x); }

static void *answer(void *arg) { *(int *)arg = 42; return NULL; }

static int answer_from_thread(void) {
	int result = 0;
	pthread_t thread;
	if (pthread_create(&thread, NULL, answer, &result) != 0) return -1;
	pthread_join(thread, NULL);
	return result;
}
*/
import "C"

import (
	"fmt"
	"runtime"
)

func main() {
	fmt.Println(runtime.GOOS, runtime.GOARCH, C.root(16), C.answer_from_thread())
}
