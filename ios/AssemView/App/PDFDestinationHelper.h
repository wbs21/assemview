#ifndef PDF_DESTINATION_HELPER_H
#define PDF_DESTINATION_HELPER_H

#include <CoreGraphics/CoreGraphics.h>

void AVPDFAddNamedDestination(CGContextRef context, CFStringRef name, CGPoint point);
void AVPDFSetDestinationRect(CGContextRef context, CFStringRef name, CGRect rect);

#endif
