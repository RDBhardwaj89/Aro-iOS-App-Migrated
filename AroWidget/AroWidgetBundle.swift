// 1. File name: AroWidgetBundle.swift
// 2. Version: 2.1
// 3. Purpose: Registry for widgets. Ensures Island is active.

import WidgetKit
import SwiftUI

@main
struct AroWidgetBundle: WidgetBundle {
    var body: some Widget {
        AroWidget()
        AroWidgetLiveActivity()
    }
}
