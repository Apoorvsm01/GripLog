//
//  Item.swift
//  StacksOnStacks
//
//  Created by Apoorv Mahajan on 12/11/26.
//

import Foundation
import SwiftData

@Model
final class Item {
    var timestamp: Date
    
    init(timestamp: Date) {
        self.timestamp = timestamp
    }
}
