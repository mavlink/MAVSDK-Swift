#!/usr/bin/env python3
"""Build inert localhost test providers for explicitly listed metadata RPCs."""
from pathlib import Path
import re

src = Path("Sources/Mavsdk/Generated")
out = Path("Tests/MavsdkTests/GeneratedAsyncMetadataFixture.swift")
spec = {
    "info": ("Info", "Info", {
        "getIdentification": ['return .with { $0.identification.legacyUid = 114 }'],
        "getProduct": ['return .with { $0.product.productName = "loopback product" }'],
        "getVersion": ['return .with { $0.version.osSwMajor = 42 }'],
        "getSpeedFactor": ['return .with { $0.speedFactor = 0.125 }'],
        "subscribeFlightInformation": [
            'try await responseStream.send(.with { $0.flightInfo.timeBootMs = 11 })',
            'try await responseStream.send(.with { $0.flightInfo.timeBootMs = 12 })',
        ],
    }),
    "core": ("Core", "Core", {
        "subscribeConnectionState": [
            'try await responseStream.send(.with { $0.connectionState.isConnected = true })',
            'try await responseStream.send(.with { $0.connectionState = .init() })',
        ],
    }),
    "component_metadata": ("ComponentMetadata", "ComponentMetadata", {
        "getMetadata": [
            'guard request.compid == 29 else { throw GRPCStatus(code: .notFound) }',
            'return .with { $0.componentMetadataResult = .init(); $0.response.jsonMetadata = "{\\"schema\\":2}" }',
        ],
        "subscribeMetadataAvailable": [
            'try await responseStream.send(.with { $0.data.compid = 29 })',
        ],
    }),
    "param": ("Param", "Param", {
        "getParamInt": ['return .with { $0.value = -12 }'],
        "getParamFloat": ['return .with { $0.value = 1.75 }'],
        "getParamCustom": ['return .with { $0.value = "fixture 雪" }'],
        "getAllParams": ['return .with { $0.params = .init() }'],
    }),
    "log_files": ("LogFiles", "LogFiles", {
        "getEntries": ['return .with { $0.entries = [.with { $0.id = 17 }] }'],
    }),
}
lines = ["// Generated synthetic fixture. Unlisted routes reject every request.", "import GRPC", "@testable import Mavsdk", ""]
for filename, (domain, service, supported) in spec.items():
    prefix = f"Mavsdk_Rpc_{domain}_{service}Service"
    source = (src / f"{filename}.grpc.swift").read_text()
    protocol = source.split(f"internal protocol {prefix}AsyncProvider:", 1)[1].split("\n}", 1)[0]
    lines += [f"final class Async{domain}Fixture: {prefix}AsyncProvider {{",
              f"    let interceptors: {prefix}ServerInterceptorFactoryProtocol? = nil"]
    matched = set()
    for method in re.finditer(r"(?m)^  @Sendable func (\w+)\([\s\S]*?^  \) async throws(?: -> \w+)?", protocol):
        name = method[1]
        if name in supported:
            matched.add(name)
        lines += ["", "".join("  "+row+"\n" for row in method[0].splitlines()).rstrip()+" {"]
        lines += ["        "+row for row in supported.get(name, ['throw GRPCStatus(code: .unimplemented)'])]
        lines += ["    }"]
    if matched != set(supported):
        raise ValueError(f"{domain} fixture mismatch: {sorted(set(supported) - matched)}")
    lines += ["}", ""]
out.write_text("\n".join(lines))
