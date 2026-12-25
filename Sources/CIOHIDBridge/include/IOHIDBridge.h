#ifndef IOHID_BRIDGE_H
#define IOHID_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/// Opaque handle wrapping an IOKit NXEventHandle.
typedef struct EMHIDConnection EMHIDConnection;

/// Signed 16.16 fixed-point representation of -1.0 (0xFFFF0000),
/// which instructs IOHIDEventSystem to disable mouse acceleration curves.
extern const int32_t kEMDisabledAccelerationFixed;

/// Opens a new connection to the IOKit HID event status driver.
/// Returns NULL if opening fails.
EMHIDConnection *em_hid_open(void);

/// Closes and frees a connection previously returned by em_hid_open().
void em_hid_close(EMHIDConnection *conn);

/// Reads the current HIDMouseAcceleration value as a signed 16.16 fixed-point integer
/// and converts it to a double (e.g. -1.0 when disabled, 0.875 for standard scaling).
bool em_hid_get_mouse_acceleration(EMHIDConnection *conn, double *out_value);

/// Sets HIDMouseAcceleration using exact signed 16.16 fixed-point IOFixed encoding
/// via IOHIDSetParameter, avoiding the ARM64 unsigned float-to-int saturation bug
/// in Apple's IOHIDSetAccelerationWithKey when passing negative values like -1.0.
bool em_hid_set_mouse_acceleration(EMHIDConnection *conn, double value);

#ifdef __cplusplus
}
#endif

#endif /* IOHID_BRIDGE_H */
