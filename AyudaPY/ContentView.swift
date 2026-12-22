//
//  ContentView.swift
//  AyudaPY
//
//  Created by Victor on 4/9/20.
//  Copyright © 2020 VCORVA. All rights reserved.
//

import SwiftUI


import CoreLocation
import Foundation

struct ContentView: View {
    @EnvironmentObject var appStore : AppStore
    @State var bottomState = CGSize.zero
    @ObservedObject var locationManager = LocationManager()
    
    @State var showDetailsFull = false
    @State var showMenu = true
    
    @ObservedObject var helpDetailsViewModel = HelpDetailsViewModel()
    
    var body: some View {
        ZStack {
            VStack {
                VStack {
                    Image("logoHeader")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 25)
                        .offset(y:-25)
                }
                .padding()
                .frame(maxWidth:.infinity)
                .frame(height: 100)
                .background(LinearGradient(gradient: Gradient(colors: [Color(#colorLiteral(red: 1, green: 1, blue: 1, alpha: 1)),Color(#colorLiteral(red: 1, green: 1, blue: 1, alpha: 0))]), startPoint: .top, endPoint: .bottom))
                Spacer()
            }
            
            VStack {
                Spacer()
                MenuView(showMenu: $showMenu)
                    .onTapGesture {
                        self.showMenu = false
                }
            }.padding(.bottom,32)
            
            VStack {
                Spacer()
                MenuButtonView()
                    .opacity(showMenu ? 0 : 1)
                    .blur(radius: showMenu ? 10:0)
                    .scaleEffect(x: showMenu ? 0:1, y: showMenu ? 1:1, anchor: .center)
                    .animation(Animation.spring(response: 0.5, dampingFraction: 0.6, blendDuration: 0).delay(showMenu ? 0:0.2), value: showMenu)
                    .onTapGesture {
                        self.showMenu = true
                }
                
            }.padding(.bottom,32)
            
            MapView(helpDetailsViewModel: helpDetailsViewModel, showMenu: $showMenu, locationManager: locationManager)
                .edgesIgnoringSafeArea(.bottom)
                .frame(maxHeight:.infinity)
                .zIndex(-1)

            if let copyrightURL = URL(string: "https://www.openstreetmap.org/copyright") {
                Link("© OpenStreetMap contributors", destination: copyrightURL)
                    .font(.caption2)
                    .foregroundColor(.primary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color(.systemBackground).opacity(0.8))
                    .cornerRadius(4)
                    .padding(.trailing, 8)
                    .padding(.bottom, 4)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }

            AyudaDetalleView(helpDetailsViewModel:helpDetailsViewModel, showDetailsFull:$showDetailsFull)
                .offset(x: 0, y: helpDetailsViewModel.showDetails ? (UIScreen.main.bounds.size.height*0.52) : 1000)
                .offset(y:bottomState.height)
                .animation(.timingCurve(0.2, 0.80, 0.2, 1, duration: 0.4), value: helpDetailsViewModel.showDetails)
                .animation(.timingCurve(0.2, 0.80, 0.2, 1, duration: 0.4), value: bottomState)
                .animation(.timingCurve(0.2, 0.80, 0.2, 1, duration: 0.4), value: showDetailsFull)
                .gesture(
                    DragGesture().onChanged{ value in
                        self.bottomState = value.translation
                        if self.showDetailsFull{
                            self.bottomState.height += -(UIScreen.main.bounds.size.height*0.52)
                        }
                        if self.bottomState.height < -(UIScreen.main.bounds.size.height*0.52){
                            self.bottomState.height = -(UIScreen.main.bounds.size.height*0.52)
                        }
                    }
                    .onEnded{ value in
                        if self.bottomState.height > 50{
                            self.showMenu = true
                            self.helpDetailsViewModel.clear()
                        }
                        if (self.bottomState.height < -100 && !self.showDetailsFull) || (self.bottomState.height < -250 && self.showDetailsFull){
                            self.bottomState.height = -(UIScreen.main.bounds.size.height*0.52)
                            self.showDetailsFull = true
                        }else{
                            self.bottomState = .zero
                            self.showDetailsFull = false
                        }
                    }
            )
            
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
