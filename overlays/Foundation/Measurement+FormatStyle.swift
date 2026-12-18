// Written for Darling from the public Foundation interface (Measurement.FormatStyle and
// MeasurementFormatUnitUsage). Formatting goes through ICU's number formatter with a
// `measure-unit/` skeleton, as swift-foundation's ICUMeasurementNumberFormatter does for durations.
//
// Not done: converting to the locale's preferred unit. Apple's ICU 66 has no `usage/` skeleton, and
// Darling's NSMeasurementFormatter does not format, so `.general` and `.asProvided` both format the
// measurement in its own unit.

@_exported import Foundation // Clang module

/// Selects how a measurement's unit is chosen when it is formatted.
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct MeasurementFormatUnitUsage<UnitType> : Codable, Hashable, Sendable where UnitType : Dimension {
    internal enum Kind : Int, Codable, Hashable, Sendable {
        case general
        case asProvided
    }
    internal var kind: Kind

    internal init(kind: Kind) {
        self.kind = kind
    }

    /// Converts the unit to the one the locale prefers for the kind of measurement.
    public static var general: MeasurementFormatUnitUsage<UnitType> {
        return MeasurementFormatUnitUsage(kind: .general)
    }

    /// Keeps the unit of the measurement as it was given.
    public static var asProvided: MeasurementFormatUnitUsage<UnitType> {
        return MeasurementFormatUnitUsage(kind: .asProvided)
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Measurement where UnitType : Dimension {
    public struct FormatStyle : Foundation.FormatStyle, Sendable {
        public struct UnitWidth : Codable, Hashable, Sendable {
            internal enum Kind : Int, Codable, Hashable, Sendable {
                case wide
                case abbreviated
                case narrow
            }
            internal var kind: Kind

            /// The unit in its full spelling, for example "37.20 kilometers".
            public static var wide: Measurement<UnitType>.FormatStyle.UnitWidth { UnitWidth(kind: .wide) }

            /// The unit abbreviated, for example "37.20 km".
            public static var abbreviated: Measurement<UnitType>.FormatStyle.UnitWidth { UnitWidth(kind: .abbreviated) }

            /// The unit in the shortest form, which may close up the space before it.
            public static var narrow: Measurement<UnitType>.FormatStyle.UnitWidth { UnitWidth(kind: .narrow) }
        }

        public var width: Measurement<UnitType>.FormatStyle.UnitWidth
        public var locale: Locale
        public var numberFormatStyle: FloatingPointFormatStyle<Double>?
        public var usage: MeasurementFormatUnitUsage<UnitType>?

        public init(width: Measurement<UnitType>.FormatStyle.UnitWidth,
                    locale: Locale = .autoupdatingCurrent,
                    usage: MeasurementFormatUnitUsage<UnitType> = .general,
                    numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) {
            self.width = width
            self.locale = locale
            self.usage = usage
            self.numberFormatStyle = numberFormatStyle
        }

        public func locale(_ locale: Locale) -> Measurement<UnitType>.FormatStyle {
            var new = self
            new.locale = locale
            return new
        }

        public func format(_ measurement: Measurement<UnitType>) -> String {
            if let identifier = measurement.unit._icuMeasureUnitIdentifier {
                let icuWidth: ICUMeasurementNumberFormatter.UnitWidth
                switch width.kind {
                case .wide: icuWidth = .wide
                case .abbreviated: icuWidth = .abbreviated
                case .narrow: icuWidth = .narrow
                }
                let skeleton = ICUMeasurementNumberFormatter.skeleton("measure-unit/" + identifier, width: icuWidth, usage: nil, numberFormatStyle: numberFormatStyle)
                if let formatter = ICUMeasurementNumberFormatter.create(for: skeleton, locale: locale),
                   let text = formatter.format(measurement.value) {
                    return text
                }
            }
            // A unit with no ICU identifier here: the number in the style, then the unit's symbol.
            let number = (numberFormatStyle ?? FloatingPointFormatStyle<Double>()).locale(locale).format(measurement.value)
            return number + " " + measurement.unit.symbol
        }

        public typealias FormatInput = Measurement<UnitType>
        public typealias FormatOutput = String
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Measurement where UnitType : Dimension {
    public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == Measurement<UnitType> {
        return style.format(self)
    }

    public func formatted() -> String {
        return FormatStyle(width: .abbreviated).format(self)
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension Foundation.FormatStyle {
    public static func measurement<UnitType>(
        width: Measurement<UnitType>.FormatStyle.UnitWidth,
        usage: MeasurementFormatUnitUsage<UnitType> = .general,
        numberFormatStyle: FloatingPointFormatStyle<Double>? = nil
    ) -> Self where Self == Measurement<UnitType>.FormatStyle, UnitType : Dimension {
        return Measurement<UnitType>.FormatStyle(width: width, usage: usage, numberFormatStyle: numberFormatStyle)
    }
}

// ICU `measure-unit/` identifiers for the units of the common Dimension subclasses, keyed by symbol.
private let _icuIdentifiers: [String: [String: String]] = [
    "length": ["m": "length-meter", "km": "length-kilometer", "cm": "length-centimeter", "mm": "length-millimeter",
               "dm": "length-decimeter", "µm": "length-micrometer", "nm": "length-nanometer", "pm": "length-picometer",
               "in": "length-inch", "ft": "length-foot", "yd": "length-yard", "mi": "length-mile"],
    "mass": ["kg": "mass-kilogram", "g": "mass-gram", "mg": "mass-milligram", "µg": "mass-microgram",
             "lb": "mass-pound", "oz": "mass-ounce", "st": "mass-stone", "t": "mass-metric-ton"],
    "duration": ["s": "duration-second", "min": "duration-minute", "hr": "duration-hour", "ms": "duration-millisecond",
                 "µs": "duration-microsecond", "ns": "duration-nanosecond"],
    "temperature": ["K": "temperature-kelvin", "°C": "temperature-celsius", "°F": "temperature-fahrenheit"],
    "volume": ["L": "volume-liter", "mL": "volume-milliliter", "cL": "volume-centiliter", "dL": "volume-deciliter",
               "ML": "volume-megaliter", "m³": "volume-cubic-meter", "km³": "volume-cubic-kilometer",
               "in³": "volume-cubic-inch", "ft³": "volume-cubic-foot", "yd³": "volume-cubic-yard",
               "mi³": "volume-cubic-mile", "tsp": "volume-teaspoon", "tbsp": "volume-tablespoon",
               "fl oz": "volume-fluid-ounce", "cup": "volume-cup", "pt": "volume-pint", "qt": "volume-quart",
               "gal": "volume-gallon"],
    "speed": ["m/s": "speed-meter-per-second", "km/hr": "speed-kilometer-per-hour", "mph": "speed-mile-per-hour",
              "kn": "speed-knot"],
    "energy": ["J": "energy-joule", "kJ": "energy-kilojoule", "cal": "energy-calorie", "kcal": "energy-kilocalorie",
               "kWh": "energy-kilowatt-hour"],
    "area": ["m²": "area-square-meter", "km²": "area-square-kilometer", "cm²": "area-square-centimeter",
             "ft²": "area-square-foot", "yd²": "area-square-yard", "mi²": "area-square-mile", "ac": "area-acre",
             "ha": "area-hectare"],
    "angle": ["°": "angle-degree", "rad": "angle-radian"],
    "frequency": ["Hz": "frequency-hertz", "kHz": "frequency-kilohertz", "MHz": "frequency-megahertz",
                  "GHz": "frequency-gigahertz"],
    "power": ["W": "power-watt", "kW": "power-kilowatt", "MW": "power-megawatt", "mW": "power-milliwatt",
              "hp": "power-horsepower"],
    "storage": ["bit": "digital-bit", "B": "digital-byte", "KB": "digital-kilobyte", "MB": "digital-megabyte",
                "GB": "digital-gigabyte", "TB": "digital-terabyte", "PB": "digital-petabyte"],
]

extension Dimension {
    fileprivate var _icuMeasureUnitIdentifier: String? {
        let category: String
        switch self {
        case is UnitLength: category = "length"
        case is UnitMass: category = "mass"
        case is UnitDuration: category = "duration"
        case is UnitTemperature: category = "temperature"
        case is UnitVolume: category = "volume"
        case is UnitSpeed: category = "speed"
        case is UnitEnergy: category = "energy"
        case is UnitArea: category = "area"
        case is UnitAngle: category = "angle"
        case is UnitFrequency: category = "frequency"
        case is UnitPower: category = "power"
        case is UnitInformationStorage: category = "storage"
        default: return nil
        }
        return _icuIdentifiers[category]?[symbol]
    }
}
