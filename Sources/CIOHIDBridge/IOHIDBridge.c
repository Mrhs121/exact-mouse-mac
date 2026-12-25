#include "IOHIDBridge.h"

#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/hidsystem/IOHIDLib.h>
#include <IOKit/hidsystem/event_status_driver.h>
#include <math.h>
#include <stdlib.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

const int32_t kEMDisabledAccelerationFixed = -65536; // 0xFFFF0000 (-1.0 in 16.16 IOFixed)

struct EMHIDConnection {
    NXEventHandle handle;
};

static CFStringRef em_mouse_accel_key(void) {
    return CFSTR(kIOHIDMouseAccelerationType);
}

EMHIDConnection *em_hid_open(void) {
    NXEventHandle handle = NXOpenEventStatus();
    if (handle == 0) {
        return NULL;
    }
    EMHIDConnection *conn = (EMHIDConnection *)malloc(sizeof(EMHIDConnection));
    if (conn == NULL) {
        NXCloseEventStatus(handle);
        return NULL;
    }
    conn->handle = handle;
    return conn;
}

void em_hid_close(EMHIDConnection *conn) {
    if (conn == NULL) {
        return;
    }
    if (conn->handle != 0) {
        NXCloseEventStatus(conn->handle);
        conn->handle = 0;
    }
    free(conn);
}

bool em_hid_get_mouse_acceleration(EMHIDConnection *conn, double *out_value) {
    if (conn == NULL || conn->handle == 0 || out_value == NULL) {
        return false;
    }

    int32_t raw_fixed = 0;
    IOByteCount size = (IOByteCount)sizeof(raw_fixed);
    kern_return_t kr = IOHIDGetParameter(
        conn->handle,
        em_mouse_accel_key(),
        (IOByteCount)sizeof(raw_fixed),
        &raw_fixed,
        &size
    );

    if (kr != KERN_SUCCESS || size != sizeof(raw_fixed)) {
        return false;
    }

    *out_value = ((double)raw_fixed) / 65536.0;
    return true;
}

bool em_hid_set_mouse_acceleration(EMHIDConnection *conn, double value) {
    if (conn == NULL || conn->handle == 0 || !isfinite(value)) {
        return false;
    }

    int32_t raw_fixed;
    if (value < 0.0) {
        raw_fixed = kEMDisabledAccelerationFixed;
    } else {
        double scaled = llround(value * 65536.0);
        if (scaled > (double)INT32_MAX) {
            raw_fixed = INT32_MAX;
        } else {
            raw_fixed = (int32_t)scaled;
        }
    }

    kern_return_t kr = IOHIDSetParameter(
        conn->handle,
        em_mouse_accel_key(),
        &raw_fixed,
        (IOByteCount)sizeof(raw_fixed)
    );
    return kr == KERN_SUCCESS;
}

#pragma clang diagnostic pop
