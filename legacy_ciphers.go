package caddytls

import "crypto/tls"

// RSA key-exchange suites Go classes as insecure, allowed by name only.
// For legacy ESP8266 boxes using BearSSL setCiphersLessSecure().
var legacyCipherSuites = map[string]uint16{
	"TLS_RSA_WITH_AES_128_CBC_SHA": tls.TLS_RSA_WITH_AES_128_CBC_SHA,
	"TLS_RSA_WITH_AES_256_CBC_SHA": tls.TLS_RSA_WITH_AES_256_CBC_SHA,
}
