import Foundation
import CoreLocation

struct DonationCenterGeoModel: Decodable {
    let features: [DonationCenter]
}

struct DonationCenter: Decodable, Identifiable {
    let properties: Properties
    let geometry: Geometry?

    var id: UInt { properties.pk }

    var coordinate: CLLocationCoordinate2D? {
        guard let coordinates = geometry?.coordinates, coordinates.count >= 2 else { return nil }
        let coordinate = CLLocationCoordinate2D(latitude: coordinates[1], longitude: coordinates[0])
        return CLLocationCoordinate2DIsValid(coordinate) ? coordinate : nil
    }

    struct Geometry: Decodable {
        let coordinates: [Double]?
    }

    struct Properties: Decodable {
        let pk: UInt
        let name: String
        let description: String?
        let contactName: String?
        let phone: String?
        let schedule: String?
        let sourceURL: String?
        let address: String?
        let active: Bool?

        enum CodingKeys: String, CodingKey {
            case pk, name, description, phone, schedule, address, active
            case contactName = "contact_name"
            case sourceURL = "source_url"
        }
    }
}
