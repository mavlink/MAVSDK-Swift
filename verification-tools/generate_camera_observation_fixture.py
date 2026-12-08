#!/usr/bin/env python3
"""Inert loopback provider; only reviewed read-only streams can reply."""
import re,sys
from pathlib import Path
source=Path(sys.argv[1]).read_text().split('internal protocol Mavsdk_Rpc_Camera_CameraServiceProvider:',1)[1].split('\n}',1)[0]
allowed={'subscribeVideoStreamInfo':'VideoStreamInfo','subscribeCaptureInfo':'CaptureInfo','subscribeStorage':'Storage','subscribeCameraList':'CameraList','subscribeMode':'Mode','subscribeCurrentSettings':'CurrentSettings','subscribePossibleSettingOptions':'PossibleSettingOptions'}
lines=['// Generated test fixture. All other routes return unimplemented.','import GRPC','import NIO','@testable import Mavsdk','','final class CameraObservationFixture: Mavsdk_Rpc_Camera_CameraServiceProvider {','    let interceptors: Mavsdk_Rpc_Camera_CameraServiceServerInterceptorFactoryProtocol? = nil','    var status: GRPCStatus = .ok','    var photoComponent: Int32?','    var photoReply = Mavsdk_Rpc_Camera_ListPhotosResponse()', '    var photoResponseDelay: TimeAmount?', '    var settingReply = Mavsdk_Rpc_Camera_GetSettingResponse()']
for name,typ in allowed.items():
 lines.append(f'    var {name}Replies: [Mavsdk_Rpc_Camera_{typ}Response] = []')
covered=set()
for row in (r.strip() for r in source.splitlines()):
 if not row.startswith('func '): continue
 name=re.match(r'func (\w+)\(',row)[1]
 lines+=['',f'    {row} {{']
 if name in allowed:
  covered.add(name)
  lines += [f'        {name}Replies.reduce(context.eventLoop.makeSucceededFuture(())) {{ chain, reply in','            chain.flatMap { context.sendResponse(reply) }','        }.map { self.status }']
 elif name == 'getSetting':
  lines += ['        context.eventLoop.makeSucceededFuture(settingReply)']
 elif name == 'listPhotos':
  lines += ['        guard request.componentID == photoComponent else {',
            '            return context.eventLoop.makeFailedFuture(GRPCStatus(code: .invalidArgument))',
            '        }',
            '        if let delay = photoResponseDelay {', '            let reply = photoReply', '            return context.eventLoop.scheduleTask(in: delay) { reply }.futureResult', '        }', '        return context.eventLoop.makeSucceededFuture(photoReply)']
 else:
  lines += ['        context.eventLoop.makeFailedFuture(GRPCStatus(code: .unimplemented))']
 lines += ['    }']
assert covered==set(allowed)
Path(sys.argv[2]).write_text('\n'.join(lines+['}'])+'\n')
