#include "PDFDestinationHelper.h"

void AVPDFAddNamedDestination(CGContextRef context, CFStringRef name, CGPoint point) {
    CGPDFContextAddDestinationAtPoint(context, name, point);
}

void AVPDFSetDestinationRect(CGContextRef context, CFStringRef name, CGRect rect) {
    CGPDFContextSetDestinationForRect(context, name, rect);
}
