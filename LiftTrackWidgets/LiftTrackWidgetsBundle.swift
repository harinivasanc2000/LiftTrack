//
//  LiftTrackWidgetsBundle.swift
//  LiftTrackWidgets
//
//  Created by Hari Nivasan Chandrasekaran on 02/05/2026.
//

import WidgetKit
import SwiftUI

@main
struct LiftTrackWidgetsBundle: WidgetBundle {
    var body: some Widget {
        LiftTrackWidgets()
        LiftTrackWidgetsControl()
        LiftTrackWidgetsLiveActivity()
    }
}
