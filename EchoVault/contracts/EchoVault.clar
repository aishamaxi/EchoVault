;; EchoVault - Decentralized Sonic Archive Succession Protocol
;; A sophisticated smart contract system for managing succession protocols 
;; and frequency library distribution in acoustic research operations on the Stacks blockchain

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-RESONATOR-ALREADY-TUNED (err u101))
(define-constant ERR-RESONATOR-NOT-FOUND (err u102))
(define-constant ERR-INVALID-AUDIOPHILE (err u103))
(define-constant ERR-PROTOCOL-ACTIVATED (err u104))
(define-constant ERR-INSUFFICIENT-HARMONICS (err u105))
(define-constant ERR-INVALID-RESONANCE-PERIOD (err u106))
(define-constant ERR-ZERO-AMPLITUDE (err u107))
(define-constant ERR-INVALID-SOUNDKEEPER (err u108))
(define-constant ERR-INVALID-FREQUENCY-TYPE (err u109))
(define-constant ERR-INVALID-WAVEFORM-LOG (err u110))
(define-constant ERR-INVALID-AMPLITUDE-RATIO (err u111))

;; Constants for validation
(define-constant VALID-FREQUENCY-TYPES (list 
    "VOCAL-SAMPLES"
    "ACOUSTIC-GEAR"
    "WAVEFORMS"
    "SYNTHESIZERS"
    "RECORDING-TECH"
    "SONIC-PATENTS"
))

(define-constant MAX-AMPLITUDE-RATIO u100)
(define-constant MIN-AMPLITUDE-RATIO u1)
(define-constant MAX-RESONANCE-PERIOD u31536000) ;; 365 days in seconds
(define-constant MIN-RESONANCE-PERIOD u2592000) ;; 30 days in seconds

;; Data Maps - Core storage structures for EchoVault operations
(define-map echovault-resonators
    principal
    {
        active: bool,
        soundkeeper-apprentice: principal,
        last-protocol-calibration: uint,
        protocol-activated: bool,
        total-amplitude: uint
    }
)

(define-map echovault-harmonists
    { sonic-architect: principal, harmonist: principal }
    {
        frequency-amplitude: uint,
        frequency-type: (string-ascii 14),
        waveform-log: (optional (string-utf8 256))
    }
)

(define-map echovault-architect-status
    principal
    {
        last-tuning: uint,
        resonance-cycle: uint
    }
)

;; Define data variables
(define-data-var master-acoustician principal tx-sender)
(define-data-var minimum-resonance-cycle uint MIN-RESONANCE-PERIOD)
(define-data-var maximum-resonance-cycle uint MAX-RESONANCE-PERIOD)

;; Private validation functions
(define-private (validate-waveform-log (log (optional (string-utf8 256))))
    (match log
        waveform-entry (and 
            (is-some log)
            (< (len waveform-entry) u256)
            (> (len waveform-entry) u0)
            (not (is-eq waveform-entry u""))
        )
        true
    )
)

(define-private (validate-frequency-type (frequency (string-ascii 14)))
    (and
        (not (is-eq frequency ""))
        (is-some (index-of VALID-FREQUENCY-TYPES frequency))
    )
)

(define-private (validate-amplitude-ratio (amplitude uint))
    (and 
        (>= amplitude MIN-AMPLITUDE-RATIO)
        (<= amplitude MAX-AMPLITUDE-RATIO)
    )
)

(define-private (validate-resonance-duration (resonance uint))
    (and 
        (>= resonance MIN-RESONANCE-PERIOD)
        (<= resonance MAX-RESONANCE-PERIOD)
        (> resonance u0)
    )
)

(define-private (sanitize-log (input (string-utf8 256)))
    (let 
        (
            (default-log u"INVALID")
        )
        (if (> (len input) u0)
            input
            default-log
        )
    )
)

(define-private (sanitize-resonance (resonance uint))
    (if (and (>= resonance MIN-RESONANCE-PERIOD) (<= resonance MAX-RESONANCE-PERIOD))
        resonance
        MIN-RESONANCE-PERIOD
    )
)

(define-private (sanitize-amplitude (amplitude uint))
    (if (and (>= amplitude MIN-AMPLITUDE-RATIO) (<= amplitude MAX-AMPLITUDE-RATIO))
        amplitude
        MIN-AMPLITUDE-RATIO
    )
)

;; Public functions - Core EchoVault functionality

;; Establish new sonic archive with EchoVault protocol
(define-public (tune-resonator (soundkeeper-apprentice principal))
    (let
        (
            (sonic-architect tx-sender)
        )
        (asserts! (not (is-eq soundkeeper-apprentice sonic-architect)) ERR-INVALID-SOUNDKEEPER)
        (asserts! (is-none (map-get? echovault-resonators sonic-architect)) ERR-RESONATOR-ALREADY-TUNED)
        (ok (map-set echovault-resonators
            sonic-architect
            {
                active: true,
                soundkeeper-apprentice: soundkeeper-apprentice,
                last-protocol-calibration: block-height,
                protocol-activated: false,
                total-amplitude: u0
            }
        ))
    )
)

;; Assign resonator harmonist with comprehensive input validation
(define-public (appoint-harmonist (harmonist principal) (amplitude uint) (frequency (string-ascii 14)) (log (optional (string-utf8 256))))
    (let
        (
            (sonic-architect tx-sender)
            (resonator-data (unwrap! (map-get? echovault-resonators sonic-architect) ERR-RESONATOR-NOT-FOUND))
            (current-harmonist-data (map-get? echovault-harmonists { sonic-architect: sonic-architect, harmonist: harmonist }))
            (current-amplitude (default-to u0 (get frequency-amplitude current-harmonist-data)))
            (sanitized-amplitude (sanitize-amplitude amplitude))
            (is-valid-amplitude (validate-amplitude-ratio sanitized-amplitude))
        )
        (asserts! (not (is-eq harmonist sonic-architect)) ERR-INVALID-AUDIOPHILE)
        (asserts! (not (get protocol-activated resonator-data)) ERR-PROTOCOL-ACTIVATED)
        (asserts! is-valid-amplitude ERR-ZERO-AMPLITUDE)
        (asserts! (validate-frequency-type frequency) ERR-INVALID-FREQUENCY-TYPE)
        (asserts! (validate-waveform-log log) ERR-INVALID-WAVEFORM-LOG)
        (asserts! (<= (- (+ (get total-amplitude resonator-data) sanitized-amplitude) current-amplitude) MAX-AMPLITUDE-RATIO) ERR-INVALID-AMPLITUDE-RATIO)
        
        ;; Update total amplitude in resonator
        (map-set echovault-resonators
            sonic-architect
            (merge resonator-data { 
                total-amplitude: (- (+ (get total-amplitude resonator-data) sanitized-amplitude) current-amplitude), 
                last-protocol-calibration: block-height
            })
        )
        
        ;; Set harmonist data
        (ok (map-set echovault-harmonists
            { sonic-architect: sonic-architect, harmonist: harmonist }
            {
                frequency-amplitude: sanitized-amplitude,
                frequency-type: frequency,
                waveform-log: log
            }
        ))
    )
)

;; Submit tuning report with enhanced resonance validation
(define-public (conduct-tuning-session (optional-resonance (optional uint)))
    (let
        (
            (sonic-architect tx-sender)
            (current-time block-height)
            (raw-resonance (match optional-resonance
                resonance resonance
                (var-get minimum-resonance-cycle)
            ))
            (sanitized-resonance (sanitize-resonance raw-resonance))
        )
        (asserts! (validate-resonance-duration sanitized-resonance) ERR-INVALID-RESONANCE-PERIOD)
        
        (ok (map-set echovault-architect-status
            sonic-architect
            {
                last-tuning: current-time,
                resonance-cycle: sanitized-resonance
            }
        ))
    )
)

;; Execute EchoVault succession protocol
(define-public (execute-succession-protocol (sonic-architect principal))
    (let
        (
            (soundkeeper tx-sender)
            (resonator-data (unwrap! (map-get? echovault-resonators sonic-architect) ERR-RESONATOR-NOT-FOUND))
            (status-data (unwrap! (map-get? echovault-architect-status sonic-architect) ERR-RESONATOR-NOT-FOUND))
        )
        (asserts! (is-eq soundkeeper (get soundkeeper-apprentice resonator-data)) ERR-ACCESS-DENIED)
        (asserts! (get active resonator-data) ERR-ACCESS-DENIED)
        (asserts! (not (get protocol-activated resonator-data)) ERR-PROTOCOL-ACTIVATED)
        (asserts! (> block-height (+ (get last-tuning status-data) (get resonance-cycle status-data))) ERR-ACCESS-DENIED)
        (asserts! (> (get total-amplitude resonator-data) u0) ERR-INVALID-AUDIOPHILE)
        
        (ok (map-set echovault-resonators
            sonic-architect
            (merge resonator-data { 
                protocol-activated: true,
                active: false,
                last-protocol-calibration: block-height
            })
        ))
    )
)

;; Deactivate resonator from EchoVault network
(define-public (silence-resonator)
    (let
        (
            (sonic-architect tx-sender)
            (resonator-data (unwrap! (map-get? echovault-resonators sonic-architect) ERR-RESONATOR-NOT-FOUND))
        )
        (asserts! (not (get protocol-activated resonator-data)) ERR-PROTOCOL-ACTIVATED)
        (ok (map-set echovault-resonators
            sonic-architect
            (merge resonator-data { 
                active: false,
                last-protocol-calibration: block-height
            })
        ))
    )
)

;; Update soundkeeper apprentice in EchoVault system
(define-public (retune-soundkeeper (new-soundkeeper principal))
    (let
        (
            (sonic-architect tx-sender)
            (resonator-data (unwrap! (map-get? echovault-resonators sonic-architect) ERR-RESONATOR-NOT-FOUND))
        )
        (asserts! (not (is-eq new-soundkeeper sonic-architect)) ERR-INVALID-SOUNDKEEPER)
        (asserts! (not (get protocol-activated resonator-data)) ERR-PROTOCOL-ACTIVATED)
        (ok (map-set echovault-resonators
            sonic-architect
            (merge resonator-data { 
                soundkeeper-apprentice: new-soundkeeper,
                last-protocol-calibration: block-height
            })
        ))
    )
)

;; Read-only functions - EchoVault data access

;; Get resonator details from EchoVault registry
(define-read-only (get-resonator (sonic-architect principal))
    (map-get? echovault-resonators sonic-architect)
)

;; Get harmonist details from EchoVault system
(define-read-only (get-harmonist (sonic-architect principal) (harmonist principal))
    (map-get? echovault-harmonists { sonic-architect: sonic-architect, harmonist: harmonist })
)

;; Check if resonator is vibrating in EchoVault network
(define-read-only (is-resonator-vibrating (sonic-architect principal))
    (match (map-get? echovault-resonators sonic-architect)
        resonator-data (and (get active resonator-data) (not (get protocol-activated resonator-data)))
        false
    )
)

;; Get architect status from EchoVault monitoring
(define-read-only (get-architect-status (sonic-architect principal))
    (map-get? echovault-architect-status sonic-architect)
)

;; Get valid frequency types supported by EchoVault
(define-read-only (get-valid-frequency-types)
    VALID-FREQUENCY-TYPES
)

;; Calculate time since last tuning
(define-private (time-since-last-tuning (sonic-architect principal))
    (match (map-get? echovault-architect-status sonic-architect)
        status-data (- block-height (get last-tuning status-data))
        u0
    )
)