platform :ios, '15.0'

target 'AyudaPY' do
  use_frameworks!

  # Keep versions compatible with iOS 15 and Apple silicon simulators.
  pod 'GoogleMaps', '9.4.0'
  pod 'GooglePlaces', '9.4.0'
  pod 'Firebase/Analytics', '11.15.0'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
      # nanopb's C headers use quoted includes, which fail framework module verification.
      if target.name == 'nanopb'
        config.build_settings['ENABLE_MODULE_VERIFIER'] = 'NO'
      end
    end
  end
end
