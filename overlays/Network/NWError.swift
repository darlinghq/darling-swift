//===----------------------------------------------------------------------===//
//
// This source file is part of the Swift.org open source project
//
// Copyright (c) 2018 Apple Inc. and the Swift project authors
// Licensed under Apache License v2.0 with Runtime Library Exception
//
// See https://swift.org/LICENSE.txt for license information
// See https://swift.org/CONTRIBUTORS.txt for the list of Swift project authors
//
//===----------------------------------------------------------------------===//

import Darwin
import Foundation
import Security
import _SwiftNetworkOverlayShims

// nw_error_domain_wifi_aware, from <Network/error.h>. The constant itself is
// gated on macOS 26 by the SDK, so it is spelled out for the domain check.
private let nwErrorDomainWiFiAware = 4

// The user info key the system framework puts the error's message under.
private let nwErrorUserInfoDescriptionKey = "NSDescription"

/// NWError is a type to deliver error codes relevant to NWConnection and NWListener objects.
/// Generic connectivity errors will be delivered in the posix domain, resolution errors will
/// be delivered in the dns domain, and security errors will be delivered in the tls domain.
@available(macOS 10.14, iOS 12.0, watchOS 5.0, tvOS 12.0, *)
public enum NWError: Error, CustomDebugStringConvertible, Equatable, Sendable {

	/// The error code will be a POSIX error as defined in <sys/errno.h>
	case posix(POSIXErrorCode)

	/// The error code will be a DNSServiceErrorType error as defined in <dns_sd.h>
	case dns(DNSServiceErrorType)

	/// The error code will be a TLS error as defined in <Security/SecureTransport.h>
	case tls(OSStatus)

	/// The error code will be a Wi-Fi Aware error. The system framework gates
	/// this case on macOS 26; the case itself is always present here so that
	/// the symbol exists on every system.
	case wifiAware(Int32)

	// Exported in the system framework's ABI but absent from its public
	// interface, so it stays internal here.
	@usableFromInline
	internal init(_ nw: nw_error_t) {
		switch nw_error_get_error_domain(nw) {
		case Network.nw_error_domain_posix:
			if let errorCode = POSIXErrorCode(rawValue: nw_error_get_error_code(nw)) {
				self = .posix(errorCode)
			} else {
				self = .posix(.EINVAL)
			}
		case Network.nw_error_domain_dns:
			self = .dns(DNSServiceErrorType(nw_error_get_error_code(nw)))
		case Network.nw_error_domain_tls:
			self = .tls(OSStatus(nw_error_get_error_code(nw)))
		default:
			// nw_error_domain_wifi_aware, spelled out because the Swift
			// importer gates the constant on macOS 26.
			if Int(nw_error_get_error_domain(nw).rawValue) == nwErrorDomainWiFiAware {
				self = .wifiAware(Int32(nw_error_get_error_code(nw)))
			} else {
				self = .posix(.EINVAL)
			}
		}
	}

	internal init?(_ nw: nw_error_t?) {
		guard let nw = nw else {
			return nil
		}
		self.init(nw)
	}

	public var debugDescription: String {
		switch self {
		case .posix(let posixError):
			let maxLen = 128
			let storage = UnsafeMutablePointer<Int8>.allocate(capacity: maxLen)
			var asString = "Unknown"
			if strerror_r(posixError.rawValue, storage, maxLen) == 0 {
				asString = String(cString: storage)
			}
			storage.deallocate()
			return String("\(posixError): \(asString)")
		case .dns(let dnsError):
			return String("\(dnsError): \(String(cString: nwlog_get_string_for_dns_service_error(Int32(dnsError))))")
		case .tls(let tlsError):
			return String("\(tlsError): \(String(describing: SecCopyErrorMessageString(Int32(tlsError), nil)))")
		case .wifiAware(let errorCode):
			return String("Wi-Fi Aware error \(errorCode)")
		}
	}
}

/// The error as an NSError. The domains are the system framework's: POSIX
/// errors are NSPOSIXErrorDomain, DNS errors are kNWErrorDomainDNS, TLS errors
/// are NSOSStatusErrorDomain, and the message is carried under NSDescription.
@available(macOS 13.3, iOS 16.4, watchOS 9.4, tvOS 16.4, *)
extension NWError: CustomNSError {

	public var _domain: String {
		switch self {
		case .posix:
			return NSPOSIXErrorDomain
		case .dns:
			return "kNWErrorDomainDNS"
		case .tls:
			return NSOSStatusErrorDomain
		case .wifiAware:
			return "kNWErrorDomainWiFiAware"
		}
	}

	public var errorCode: Int {
		switch self {
		case .posix(let posixError):
			return Int(posixError.rawValue)
		case .dns(let dnsError):
			return Int(dnsError)
		case .tls(let tlsError):
			return Int(tlsError)
		case .wifiAware(let errorCode):
			return Int(errorCode)
		}
	}

	public var errorUserInfo: [String: Any] {
		switch self {
		case .posix(let posixError):
			return [nwErrorUserInfoDescriptionKey: String(cString: strerror(posixError.rawValue))]
		case .dns(let dnsError):
			return [nwErrorUserInfoDescriptionKey: String(cString: nwlog_get_string_for_dns_service_error(Int32(dnsError)))]
		case .tls(let tlsError):
			if let message = SecCopyErrorMessageString(Int32(tlsError), nil) {
				return [nwErrorUserInfoDescriptionKey: message as String]
			}
			return [nwErrorUserInfoDescriptionKey: "OSStatus \(tlsError)"]
		case .wifiAware(let errorCode):
			return [nwErrorUserInfoDescriptionKey: "Wi-Fi Aware error \(errorCode)"]
		}
	}
}
