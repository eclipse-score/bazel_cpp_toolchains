/********************************************************************************
 * Copyright (c) 2026 Contributors to the Eclipse Foundation
 *
 * See the NOTICE file(s) distributed with this work for additional
 * information regarding copyright ownership.
 *
 * This program and the accompanying materials are made available under the
 * terms of the Apache License Version 2.0 which is available at
 * https://www.apache.org/licenses/LICENSE-2.0
 *
 * SPDX-License-Identifier: Apache-2.0
 ********************************************************************************/

#include <atomic>
#include <memory>
#include <thread>

int main() {
    auto value = std::make_unique<int>(40);
    std::atomic<int> result{*value};
    std::thread worker([&result] {
        result.fetch_add(2, std::memory_order_relaxed);
    });
    worker.join();
    return result.load(std::memory_order_relaxed) == 42 ? 0 : 1;
}
