import SwiftUI
import CoreData
import MapKit

struct MapView: View {
    @State private var selectedDonationCenter: DonationCenter?
    @ObservedObject var helpDetailsViewModel: HelpDetailsViewModel
    @Binding var showMenu: Bool
    @ObservedObject var locationManager: LocationManager

    var body: some View {
        OpenStreetMapView(
            helpDetailsViewModel: helpDetailsViewModel,
            showMenu: $showMenu,
            locationManager: locationManager,
            selectedDonationCenter: $selectedDonationCenter
        )
        .sheet(item: $selectedDonationCenter) { center in
            DonationCenterDetailView(center: center)
        }
    }
}

// Use native map interactions with OpenStreetMap as the replacement basemap.
struct OpenStreetMapView: UIViewRepresentable {
    private static let defaultCoordinate = CLLocationCoordinate2D(latitude: -25.2637, longitude: -57.5759)

    @FetchRequest(fetchRequest: HelpItem.getAllHelpItems()) var helpItemsDataBase: FetchedResults<HelpItem>
    @ObservedObject var helpDetailsViewModel: HelpDetailsViewModel
    @Binding var showMenu: Bool
    @ObservedObject var locationManager: LocationManager
    @Binding var selectedDonationCenter: DonationCenter?

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsCompass = false
        mapView.showsBuildings = false
        mapView.isPitchEnabled = false
        mapView.pointOfInterestFilter = .excludingAll
        mapView.showsUserLocation = locationManager.userAuthorizedGeo
        mapView.cameraZoomRange = MKMapView.CameraZoomRange(
            minCenterCoordinateDistance: 250,
            maxCenterCoordinateDistance: 60_000
        )
        let coordinate = locationManager.userAuthorizedGeo
            ? locationManager.userLocation?.coordinate ?? Self.defaultCoordinate
            : Self.defaultCoordinate
        mapView.setRegion(MKCoordinateRegion(center: coordinate, latitudinalMeters: 12_000, longitudinalMeters: 12_000), animated: false)
        mapView.addOverlay(OpenStreetMapTileOverlay(), level: .aboveLabels)

        let trackingButton = MKUserTrackingButton(mapView: mapView)
        trackingButton.translatesAutoresizingMaskIntoConstraints = false
        trackingButton.backgroundColor = .systemBackground
        trackingButton.layer.cornerRadius = 8
        mapView.addSubview(trackingButton)
        NSLayoutConstraint.activate([
            trackingButton.trailingAnchor.constraint(equalTo: mapView.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            trackingButton.topAnchor.constraint(equalTo: mapView.safeAreaLayoutGuide.topAnchor, constant: 60)
        ])
        context.coordinator.trackingButton = trackingButton

        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(OpenStreetMapCoordinator.didTapMap))
        tap.cancelsTouchesInView = false
        tap.delegate = context.coordinator
        mapView.addGestureRecognizer(tap)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        let isAuthorized = locationManager.userAuthorizedGeo
        let permissionWasRevoked = mapView.showsUserLocation && !isAuthorized
        mapView.showsUserLocation = isAuthorized
        coordinator.trackingButton?.isHidden = !isAuthorized || showMenu
        if permissionWasRevoked {
            mapView.setUserTrackingMode(.none, animated: false)
            mapView.setCenter(Self.defaultCoordinate, animated: true)
        } else if isAuthorized, coordinator.followUser, let location = locationManager.userLocation {
            if coordinator.lastUserLocation?.distance(from: location) ?? .greatestFiniteMagnitude > 1 {
                coordinator.lastUserLocation = location
                mapView.setCenter(location.coordinate, animated: true)
            }
        }
        coordinator.refreshHelpIcons(on: mapView)
    }

    func makeCoordinator() -> OpenStreetMapCoordinator {
        OpenStreetMapCoordinator(self)
    }

    static func dismantleUIView(_ mapView: MKMapView, coordinator: OpenStreetMapCoordinator) {
        coordinator.cancelRequests()
        mapView.delegate = nil
    }
}

final class OpenStreetMapTileOverlay: MKTileOverlay {
    private let session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(memoryCapacity: 32 * 1024 * 1024, diskCapacity: 256 * 1024 * 1024, diskPath: "OpenStreetMapTiles")
        configuration.requestCachePolicy = .useProtocolCachePolicy
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        configuration.httpAdditionalHeaders = ["User-Agent": "AyudaPY/\(version) (+https://ayudapy.org)"]
        return URLSession(configuration: configuration)
    }()

    init() {
        super.init(urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png")
        canReplaceMapContent = true
        minimumZ = 0
        maximumZ = 19
    }

    override func loadTile(at path: MKTileOverlayPath, result: @escaping (Data?, Error?) -> Void) {
        session.dataTask(with: url(forTilePath: path)) { data, response, error in
            if let error = error {
                result(nil, error)
            } else if let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode), let data = data {
                result(data, nil)
            } else {
                result(nil, URLError(.badServerResponse))
            }
        }.resume()
    }

    deinit {
        session.invalidateAndCancel()
    }
}

final class HelpMapAnnotation: MKPointAnnotation {
    let item: HelpRequestGeoModel.Features

    init(item: HelpRequestGeoModel.Features, coordinate: CLLocationCoordinate2D) {
        self.item = item
        super.init()
        self.coordinate = coordinate
        title = "¡Hola! Soy \(item.name())"
    }
}

final class DonationMapAnnotation: MKPointAnnotation {
    let center: DonationCenter

    init(center: DonationCenter, coordinate: CLLocationCoordinate2D) {
        self.center = center
        super.init()
        self.coordinate = coordinate
        title = center.properties.name
        subtitle = String(localized: "Centro de donaciones")
    }
}

final class OpenStreetMapCoordinator: NSObject, MKMapViewDelegate, UIGestureRecognizerDelegate {
    var parent: OpenStreetMapView
    var followUser = true
    var lastUserLocation: CLLocation?
    weak var trackingButton: MKUserTrackingButton?
    private var helpMarkers: [HelpMapAnnotation] = []
    private var donationMarkers: [DonationMapAnnotation] = []
    private var donationTask: Task<Void, Never>?
    private var viewportID = UUID()
    private var selectedMarkerID: UInt?
    private var restoringSelection = false

    init(_ parent: OpenStreetMapView) {
        self.parent = parent
    }

    func cancelRequests() {
        donationTask?.cancel()
        viewportID = UUID()
    }

    deinit {
        donationTask?.cancel()
    }

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        if let tileOverlay = overlay as? MKTileOverlay {
            return MKTileOverlayRenderer(tileOverlay: tileOverlay)
        }
        return MKOverlayRenderer(overlay: overlay)
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        if let marker = annotation as? HelpMapAnnotation {
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: "help") ?? MKAnnotationView(annotation: marker, reuseIdentifier: "help")
            view.annotation = marker
            view.canShowCallout = true
            configureHelpView(view, marker: marker)
            return view
        }
        if let marker = annotation as? DonationMapAnnotation {
            let view = mapView.dequeueReusableAnnotationView(withIdentifier: "donation") as? MKMarkerAnnotationView
                ?? MKMarkerAnnotationView(annotation: marker, reuseIdentifier: "donation")
            view.annotation = marker
            view.markerTintColor = .systemPurple
            view.glyphImage = UIImage(systemName: "gift.fill")
            view.displayPriority = .required
            return view
        }
        return nil
    }

    private func configureHelpView(_ view: MKAnnotationView, marker: HelpMapAnnotation) {
        let savedItem = parent.helpItemsDataBase.first { $0.idPedido == "\(marker.item.properties?.pk ?? 0)" }
        let imageName = savedItem?.isAttended == true ? "pinCheckedGMAPS"
            : savedItem?.isPendingList == true ? "pinFavGMAPS" : "pinGMAPS"
        view.image = UIImage(named: imageName)
        view.centerOffset = CGPoint(x: 0, y: -(view.image?.size.height ?? 0) / 2)
    }

    func refreshHelpIcons(on mapView: MKMapView) {
        for marker in helpMarkers {
            if let view = mapView.view(for: marker) {
                configureHelpView(view, marker: marker)
            }
        }
    }

    func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
        guard !restoringSelection else { return }
        if let marker = view.annotation as? DonationMapAnnotation {
            followUser = false
            mapView.setUserTrackingMode(.none, animated: false)
            parent.showMenu = false
            parent.helpDetailsViewModel.clear()
            selectedMarkerID = nil
            parent.selectedDonationCenter = marker.center
            mapView.deselectAnnotation(marker, animated: false)
        } else if let marker = view.annotation as? HelpMapAnnotation, let helpID = marker.item.properties?.pk {
            followUser = false
            mapView.setUserTrackingMode(.none, animated: false)
            parent.showMenu = false
            selectedMarkerID = helpID
            parent.helpDetailsViewModel.get(helpID: helpID)
            mapView.setRegion(MKCoordinateRegion(center: marker.coordinate, latitudinalMeters: 500, longitudinalMeters: 500), animated: true)
        }
    }

    func mapView(_ mapView: MKMapView, didChange mode: MKUserTrackingMode, animated: Bool) {
        followUser = mode != .none
    }

    func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
        // Ignore programmatic recentering; only browsing gestures dismiss details.
        let isGesture = mapView.subviews.contains { subview in
            (subview.gestureRecognizers ?? []).contains { $0.state == .began || $0.state == .changed }
        }
        if isGesture {
            followUser = false
            selectedMarkerID = nil
            parent.showMenu = false
            parent.helpDetailsViewModel.clear()
        }
    }

    @objc func didTapMap() {
        selectedMarkerID = nil
        parent.helpDetailsViewModel.clear()
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        var view = touch.view
        while let current = view {
            if current is MKAnnotationView || current is UIControl { return false }
            view = current.superview
        }
        return true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
        true
    }

    func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
        let rect = mapView.visibleMapRect
        let southWest = MKMapPoint(x: rect.minX, y: rect.maxY).coordinate
        let northEast = MKMapPoint(x: rect.maxX, y: rect.minY).coordinate
        let boundaryBox = "\(southWest.longitude),\(southWest.latitude),\(northEast.longitude),\(northEast.latitude)"
        let requestID = UUID()
        viewportID = requestID

        Api().getHelpRequestGeo(withBoundaryBox: boundaryBox) { [weak self, weak mapView] result in
            guard let self = self, let mapView = mapView, self.viewportID == requestID,
                  let features = result.features else { return }
            self.restoringSelection = true
            mapView.removeAnnotations(self.helpMarkers)
            self.helpMarkers = features.compactMap { item in
                guard let coordinates = item.geometry?.coordinates, coordinates.count >= 2 else { return nil }
                let coordinate = CLLocationCoordinate2D(latitude: coordinates[1], longitude: coordinates[0])
                guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
                return HelpMapAnnotation(item: item, coordinate: coordinate)
            }
            mapView.addAnnotations(self.helpMarkers)
            if let selectedID = self.selectedMarkerID,
               let selected = self.helpMarkers.first(where: { $0.item.properties?.pk == selectedID }) {
                mapView.selectAnnotation(selected, animated: false)
            }
            self.restoringSelection = false
        }

        donationTask?.cancel()
        donationTask = Task { @MainActor [weak self, weak mapView] in
            do {
                let centers = try await Api().getDonationCentersGeo(withBoundaryBox: boundaryBox)
                try Task.checkCancellation()
                guard let self = self, let mapView = mapView, self.viewportID == requestID else { return }
                mapView.removeAnnotations(self.donationMarkers)
                self.donationMarkers = centers.compactMap { center in
                    guard center.properties.active != false, let coordinate = center.coordinate else { return nil }
                    return DonationMapAnnotation(center: center, coordinate: coordinate)
                }
                mapView.addAnnotations(self.donationMarkers)
            } catch {
                guard !Task.isCancelled else { return }
                print("Could not load donation centers: \(error)")
            }
        }
    }
}
