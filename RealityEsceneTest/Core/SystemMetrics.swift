//
//  SystemMetrics.swift
//  RealityEsceneTest
//
//  Created by Miguel Carlos Elizondo Martinez on 25/05/26.
//

import Foundation
import Metal

@MainActor
func getCPUUsage() -> Double {
    var totalUsage = 0.0
    var threadsList: thread_act_array_t?
    var threadsCount = mach_msg_type_number_t(0)
    let threadsResult = task_threads(mach_task_self_, &threadsList, &threadsCount)

    guard threadsResult == KERN_SUCCESS, let threads = threadsList else { return 0 }

    for i in 0..<Int(threadsCount) {
        var threadInfo = thread_basic_info()
        var threadInfoCount = mach_msg_type_number_t(THREAD_INFO_MAX)
        let result = withUnsafeMutablePointer(to: &threadInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                thread_info(threads[i], thread_flavor_t(THREAD_BASIC_INFO), $0, &threadInfoCount)
            }
        }
        if result == KERN_SUCCESS {
            let usage = Double(threadInfo.cpu_usage) / Double(TH_USAGE_SCALE) * 100
            totalUsage += usage
        }
    }

    vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: threadsList)), vm_size_t(Int(threadsCount) * MemoryLayout<thread_t>.stride))
    return min(totalUsage, 100.0)
}

@MainActor
func getGPUUsage() -> Double {
    guard let device = MTLCreateSystemDefaultDevice() else { return 0 }
    // Metal no expone GPU usage directamente en macOS sin IOKit
    // Usamos una aproximación basada en el device name
    _ = device.name
    return 0.0 // Se llena con IOKit en la próxima iteración
}
