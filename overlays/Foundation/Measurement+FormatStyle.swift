// Written for Darling from the public Foundation interface (Measurement.FormatStyle and
// MeasurementFormatUnitUsage). Formatting goes through ICU's number formatter with a
// `measure-unit/` skeleton, as swift-foundation's ICUMeasurementNumberFormatter does for durations.
//
// Known deviation from Apple: `.general` (the default usage) does not convert to the locale's preferred
// unit. Apple's ICU 66 has no `usage/` skeleton, and Darling's NSMeasurementFormatter does not format, so
// `.general` and `.asProvided` both format the measurement in its own unit. Units with no ICU identifier
// here ignore `width` and print the number and the unit's symbol.

@_exported import Foundation // Clang module

/// Selects how a measurement's unit is chosen when it is formatted.
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
public struct MeasurementFormatUnitUsage<UnitType> : Codable, Hashable, Sendable where UnitType : Dimension {
    internal enum Kind : Int, Codable, Hashable, Sendable {
        case general
        case asProvided
        case road
        case workout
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

// Like `.general`, these two do not convert: the measurement is formatted in its own unit.
@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension MeasurementFormatUnitUsage where UnitType == UnitLength {
    public static var road: MeasurementFormatUnitUsage<UnitLength> { MeasurementFormatUnitUsage(kind: .road) }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension MeasurementFormatUnitUsage where UnitType == UnitEnergy {
    public static var workout: MeasurementFormatUnitUsage<UnitEnergy> { MeasurementFormatUnitUsage(kind: .workout) }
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

// ICU `measure-unit/` identifiers for the units of the common Dimension subclasses. A unit is matched by
// its class, symbol and converter (the symbol alone is not enough: Darling's symbols differ from Apple's in places ("km/h",
// "kB") and the imperial and US volume units share symbols, while cubic decimeters, cubic centimeters
// and frames per second share a converter with liters, milliliters and hertz).
private let _icuUnits: [(unit: Dimension, identifier: String)] = [
    (UnitLength.meters, "length-meter"), (UnitLength.kilometers, "length-kilometer"),
    (UnitLength.centimeters, "length-centimeter"), (UnitLength.millimeters, "length-millimeter"),
    (UnitLength.decimeters, "length-decimeter"), (UnitLength.micrometers, "length-micrometer"),
    (UnitLength.nanometers, "length-nanometer"), (UnitLength.picometers, "length-picometer"),
    (UnitLength.inches, "length-inch"), (UnitLength.feet, "length-foot"),
    (UnitLength.yards, "length-yard"), (UnitLength.miles, "length-mile"),
    (UnitMass.kilograms, "mass-kilogram"), (UnitMass.grams, "mass-gram"), (UnitMass.milligrams, "mass-milligram"),
    (UnitMass.micrograms, "mass-microgram"), (UnitMass.pounds, "mass-pound"), (UnitMass.ounces, "mass-ounce"),
    (UnitMass.stones, "mass-stone"), (UnitMass.metricTons, "mass-metric-ton"),
    (UnitDuration.seconds, "duration-second"), (UnitDuration.minutes, "duration-minute"),
    (UnitDuration.hours, "duration-hour"), (UnitDuration.milliseconds, "duration-millisecond"),
    (UnitDuration.microseconds, "duration-microsecond"), (UnitDuration.nanoseconds, "duration-nanosecond"),
    (UnitTemperature.kelvin, "temperature-kelvin"), (UnitTemperature.celsius, "temperature-celsius"),
    (UnitTemperature.fahrenheit, "temperature-fahrenheit"),
    (UnitVolume.liters, "volume-liter"), (UnitVolume.milliliters, "volume-milliliter"),
    (UnitVolume.centiliters, "volume-centiliter"), (UnitVolume.deciliters, "volume-deciliter"),
    (UnitVolume.megaliters, "volume-megaliter"), (UnitVolume.cubicMeters, "volume-cubic-meter"),
    (UnitVolume.cubicKilometers, "volume-cubic-kilometer"), (UnitVolume.cubicInches, "volume-cubic-inch"),
    (UnitVolume.cubicFeet, "volume-cubic-foot"), (UnitVolume.cubicYards, "volume-cubic-yard"),
    (UnitVolume.cubicMiles, "volume-cubic-mile"), (UnitVolume.teaspoons, "volume-teaspoon"),
    (UnitVolume.tablespoons, "volume-tablespoon"), (UnitVolume.fluidOunces, "volume-fluid-ounce"),
    (UnitVolume.cups, "volume-cup"), (UnitVolume.pints, "volume-pint"), (UnitVolume.quarts, "volume-quart"),
    (UnitVolume.gallons, "volume-gallon"), (UnitVolume.imperialGallons, "volume-gallon-imperial"),
    (UnitSpeed.metersPerSecond, "speed-meter-per-second"), (UnitSpeed.kilometersPerHour, "speed-kilometer-per-hour"),
    (UnitSpeed.milesPerHour, "speed-mile-per-hour"), (UnitSpeed.knots, "speed-knot"),
    (UnitEnergy.joules, "energy-joule"), (UnitEnergy.kilojoules, "energy-kilojoule"),
    (UnitEnergy.calories, "energy-calorie"), (UnitEnergy.kilocalories, "energy-kilocalorie"),
    (UnitEnergy.kilowattHours, "energy-kilowatt-hour"),
    (UnitArea.squareMeters, "area-square-meter"), (UnitArea.squareKilometers, "area-square-kilometer"),
    (UnitArea.squareCentimeters, "area-square-centimeter"), (UnitArea.squareFeet, "area-square-foot"),
    (UnitArea.squareYards, "area-square-yard"), (UnitArea.squareMiles, "area-square-mile"),
    (UnitArea.acres, "area-acre"), (UnitArea.hectares, "area-hectare"),
    (UnitAngle.degrees, "angle-degree"), (UnitAngle.radians, "angle-radian"),
    (UnitFrequency.hertz, "frequency-hertz"), (UnitFrequency.kilohertz, "frequency-kilohertz"),
    (UnitFrequency.megahertz, "frequency-megahertz"), (UnitFrequency.gigahertz, "frequency-gigahertz"),
    (UnitPower.watts, "power-watt"), (UnitPower.kilowatts, "power-kilowatt"), (UnitPower.megawatts, "power-megawatt"),
    (UnitPower.milliwatts, "power-milliwatt"), (UnitPower.horsepower, "power-horsepower"),
    (UnitInformationStorage.bits, "digital-bit"), (UnitInformationStorage.bytes, "digital-byte"),
    (UnitInformationStorage.kilobytes, "digital-kilobyte"), (UnitInformationStorage.megabytes, "digital-megabyte"),
    (UnitInformationStorage.gigabytes, "digital-gigabyte"), (UnitInformationStorage.terabytes, "digital-terabyte"),
    (UnitInformationStorage.petabytes, "digital-petabyte"),
]

extension Dimension {
    fileprivate var _icuMeasureUnitIdentifier: String? {
        for (known, identifier) in _icuUnits where type(of: known) == type(of: self) && known.symbol == symbol {
            let mine = converter, theirs = known.converter
            if mine.baseUnitValue(fromValue: 0) == theirs.baseUnitValue(fromValue: 0),
               mine.baseUnitValue(fromValue: 1) == theirs.baseUnitValue(fromValue: 1) {
                return identifier
            }
        }
        return nil
    }
}
