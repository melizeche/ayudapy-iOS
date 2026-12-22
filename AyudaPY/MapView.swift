//
//  MapView.swift
//  AyudaPY
//
//  Created by Victor on 4/14/20.
//  Copyright © 2020 VCORVA. All rights reserved.
//

import SwiftUI
import CoreData
import CoreLocation
import GoogleMaps

struct MapView: View {
    @State private var selectedDonationCenter: DonationCenter?
    
    @ObservedObject var helpDetailsViewModel:HelpDetailsViewModel
    @Binding var showMenu:Bool
    @ObservedObject var locationManager:LocationManager
    
    var body: some View{
        GoogleMapView(helpDetailsViewModel:helpDetailsViewModel, showMenu: $showMenu, locationManager: locationManager, selectedDonationCenter: $selectedDonationCenter)
            .sheet(item: $selectedDonationCenter) { center in
                DonationCenterDetailView(center: center)
            }
    }
    
}

struct GoogleMapView: UIViewRepresentable{
    private static let defaultCoordinate = CLLocationCoordinate2D(latitude: -25.2637, longitude: -57.5759)

    @FetchRequest(fetchRequest: HelpItem.getAllHelpItems()) var helpItemsDataBase:FetchedResults<HelpItem>
    @ObservedObject var helpDetailsViewModel:HelpDetailsViewModel
    @State var followUser:Bool = true
    var lm = CLLocationManager()
    
    @Binding var showMenu:Bool
    @ObservedObject var locationManager:LocationManager
    
    @Binding var selectedDonationCenter: DonationCenter?

    func makeUIView(context: Context) -> GMSMapView {
        // Start in Asunción until an authorized user location is available.
        let coordinate = locationManager.userAuthorizedGeo
            ? locationManager.userLocation?.coordinate ?? Self.defaultCoordinate
            : Self.defaultCoordinate
        let camera = GMSCameraPosition.camera(withLatitude: coordinate.latitude, longitude: coordinate.longitude, zoom: 12)
        let options = GMSMapViewOptions()
        options.camera = camera
        let mapView = GMSMapView(options: options)
        mapView.setMinZoom(11, maxZoom: 22)
        mapView.isMyLocationEnabled = locationManager.userAuthorizedGeo
        mapView.settings.myLocationButton = locationManager.userAuthorizedGeo && !showMenu
        mapView.settings.scrollGestures = true
        mapView.settings.zoomGestures = true
        mapView.settings.rotateGestures = true
        mapView.settings.tiltGestures = true
        mapView.isIndoorEnabled = false
        mapView.settings.compassButton = false
        mapView.delegate = context.coordinator
        return mapView
    }

    func updateUIView(_ mapView: GMSMapView, context: Self.Context) {
        context.coordinator.parent = self
        let isAuthorized = locationManager.userAuthorizedGeo
        let permissionWasRevoked = mapView.isMyLocationEnabled && !isAuthorized
        mapView.isMyLocationEnabled = isAuthorized
        mapView.settings.myLocationButton = isAuthorized && !showMenu

        // Recenter only on permission loss so browsing without permission stays usable.
        if permissionWasRevoked {
            mapView.animate(toLocation: Self.defaultCoordinate)
        }
        
        if locationManager.userAuthorizedGeo
        {
            if followUser
            {
                if let myLocation = locationManager.userLocation
                {
                    mapView.animate(toLocation: myLocation.coordinate)
                }
            }
        }
        
    }
    
    func makeCoordinator() -> GMapsCoordinator {
        Coordinator(self)
    }
}

class GMapsCoordinator: NSObject, GMSMapViewDelegate {
    var parent: GoogleMapView
    var isMakingCall: Bool = false
    var selectedMarkerID: UInt = 0
    private var helpMarkers: [GMSMarker] = []
    private var donationMarkers: [GMSMarker] = []
    private var donationTask: Task<Void, Never>?

    // The gift silhouette and purple background distinguish centers from help pins.
    private lazy var donationIcon: UIImage = {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 40)).image { _ in
            UIColor.systemPurple.setFill()
            UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 38, height: 38)).fill()
            UIColor.white.setStroke()
            let border = UIBezierPath(ovalIn: CGRect(x: 1, y: 1, width: 38, height: 38))
            border.lineWidth = 2
            border.stroke()
            let symbol = UIImage(systemName: "gift.fill")?
                .withTintColor(.white, renderingMode: .alwaysOriginal)
            symbol?.draw(in: CGRect(x: 9, y: 9, width: 22, height: 22))
        }
    }()

    deinit {
        donationTask?.cancel()
    }
    init(_ parent: GoogleMapView) {
        self.parent = parent
    }
    
    func mapView(_ mapView: GMSMapView, didTap marker: GMSMarker) -> Bool {
        if let center = marker.userData as? DonationCenter {
            parent.followUser = false
            parent.showMenu = false
            parent.helpDetailsViewModel.clear()
            selectedMarkerID = 0
            parent.selectedDonationCenter = center
            return true
        }
        guard let helpItem = marker.userData as? HelpRequestGeoModel.Features else { return false }
        guard let helpID = helpItem.properties?.pk else { return false }
        self.parent.followUser = false
        self.parent.showMenu = false
        self.parent.helpDetailsViewModel.get(helpID: helpID)
        selectedMarkerID = helpID
        CATransaction.begin()
        CATransaction.setValue(1.0, forKey: kCATransactionAnimationDuration)
        mapView.animate(toLocation: marker.position)
        mapView.animate(toZoom: 17)
        CATransaction.commit()
        
        return false
    }
    
    func mapView(_ mapView: GMSMapView, willMove gesture: Bool) {
        if(gesture){
            self.selectedMarkerID = 0
            self.parent.followUser = false
            self.parent.showMenu = false
            self.parent.helpDetailsViewModel.clear()
        }
    }
    
    func mapView(_ mapView: GMSMapView, didTapAt coordinate: CLLocationCoordinate2D) {
        
        self.parent.helpDetailsViewModel.clear()
           
    }
    
    func mapView(_ mapView: GMSMapView, didChange position: GMSCameraPosition) {
        
    }
    
    func mapView(_ mapView: GMSMapView, idleAt position: GMSCameraPosition) {
        loadDonationCenters(on: mapView)
    }

    private func loadDonationCenters(on mapView: GMSMapView) {
        let region = mapView.projection.visibleRegion()
        let bounds = GMSCoordinateBounds(region: region)
        let boundaryBox = "\(bounds.southWest.longitude),\(bounds.southWest.latitude),\(bounds.northEast.longitude),\(bounds.northEast.latitude)"

        // A newer viewport supersedes the previous request.
        donationTask?.cancel()
        donationTask = Task { @MainActor [weak self, weak mapView] in
            do {
                let centers = try await Api().getDonationCentersGeo(withBoundaryBox: boundaryBox)
                try Task.checkCancellation()
                guard let self = self, let mapView = mapView else { return }
                self.donationMarkers.forEach { $0.map = nil }
                self.donationMarkers = centers.compactMap { center in
                    guard center.properties.active != false, let coordinate = center.coordinate else { return nil }
                    let marker = GMSMarker(position: coordinate)
                    marker.icon = self.donationIcon
                    marker.groundAnchor = CGPoint(x: 0.5, y: 0.5)
                    marker.title = center.properties.name
                    marker.snippet = String(localized: "Centro de donaciones")
                    marker.userData = center
                    marker.zIndex = 1
                    marker.map = mapView
                    return marker
                }
            } catch {
                guard !Task.isCancelled else { return }
                // Keep existing centers visible on a transient network failure.
                print("Could not load donation centers: \(error)")
            }
        }
    }
    
    func mapViewDidFinishTileRendering(_ mapView: GMSMapView) {
        let reducedSquareScreenSizeAmount = (mapView.layer.frame.width-(mapView.layer.frame.width*0.8))/2
        let centerY = mapView.layer.frame.height / 2
        
        let startY = centerY - ((mapView.layer.frame.width+reducedSquareScreenSizeAmount)/2)
        let endY = centerY + ((mapView.layer.frame.width+reducedSquareScreenSizeAmount)/2)
        
        //  Limitamos el area... hacemos que sea cuadrado y con márgenes horizontales
        let northEast = mapView.projection.coordinate(for: CGPoint(x: mapView.layer.frame.width - reducedSquareScreenSizeAmount, y: startY))
        let southWest = mapView.projection.coordinate(for: CGPoint(x: reducedSquareScreenSizeAmount, y: endY))
        
        let rect = GMSMutablePath()
        rect.add(CLLocationCoordinate2D(latitude: northEast.latitude, longitude: northEast.longitude))
        rect.add(CLLocationCoordinate2D(latitude: northEast.latitude, longitude: southWest.longitude))
        rect.add(CLLocationCoordinate2D(latitude: southWest.latitude, longitude: southWest.longitude))
        rect.add(CLLocationCoordinate2D(latitude: southWest.latitude, longitude: northEast.longitude))
        
        #if DEBUG
        let polygon = GMSPolygon(path: rect)
        polygon.fillColor = UIColor(red: 208/255, green: 2/255, blue: 27/255, alpha: 0.1)
        polygon.strokeWidth = 0
        //polygon.map = mapView
        #endif
        
        if self.isMakingCall
        {
            return
        }
        
        self.isMakingCall = true
        
        Api().getHelpRequestGeo(withBoundaryBox:  "\(northEast.longitude),\(northEast.latitude),\(southWest.longitude),\(southWest.latitude)"){ (result) in
            self.isMakingCall = false
            self.helpMarkers.forEach { $0.map = nil }
            self.helpMarkers.removeAll()
            
            result.features!.forEach{ item in
                
                guard let lat = item.geometry?.coordinates?[1] else { return }
                guard let lon = item.geometry?.coordinates?[0] else { return }
                
                let position = CLLocationCoordinate2D(latitude: lat, longitude: lon)
                let marker = GMSMarker(position: position)
                
                marker.icon = UIImage(named: self.checkIconType(id: "\(item.properties?.pk ?? UInt(0))"))
                marker.title = "¡Hola! Soy \(item.name())"
                marker.userData = item
                marker.map = mapView
                self.helpMarkers.append(marker)
                if(self.selectedMarkerID == item.properties?.pk)
                {
                    marker.map?.selectedMarker = marker
                }
            }
           
        }
    }
    
    func checkIconType(id:String) -> String
    {
        let find = parent.helpItemsDataBase.filter({$0.idPedido == id})
        guard let item = find.first else { return "pinGMAPS" }
        if item.isAttended { return "pinCheckedGMAPS" }
        if item.isPendingList { return "pinFavGMAPS" }
        return "pinGMAPS"
    }
}
