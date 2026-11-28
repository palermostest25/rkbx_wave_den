#pragma once
// The computer's power, for Wave as the only screen (appliance mode): what the Start menu would do, had it one.
// Each returns why it couldn't, or an empty string.

#include <QString>

namespace wave::host::power {

QString sleep();        // the computer's sleep (or, on a computer with only Modern Standby, its screen off: it then sleeps)
QString restart();
QString shutDown();
QString desktop();      // Windows' own desktop and taskbar, for maintenance (Explorer, started in this session)

}  // namespace wave::host::power
