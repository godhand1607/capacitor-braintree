require 'json'

package = JSON.parse(File.read(File.join(__dir__, 'package.json')))

Pod::Spec.new do |s|
  s.name = 'CapacitorBraintree'
  s.version = package['version']
  s.summary = package['description']
  s.license = package['license']
  s.homepage = package['repository']['url']
  s.author = package['author']
  s.source = { :git => package['repository']['url'], :tag => s.version.to_s }
  s.source_files = 'ios/Sources/**/*.{swift,h,m,c,cc,mm,cpp}'
  s.ios.deployment_target = '14.0'
  s.dependency 'Capacitor'
  s.swift_version = '5.1'

  # Braintree dependencies
  s.dependency 'Braintree', '~> 6.35.0'
  s.dependency 'Braintree/DataCollector', '~> 6.35.0'
  s.dependency 'Braintree/ThreeDSecure', '~> 6.35.0'
  s.dependency 'Braintree/ApplePay', '~> 6.35.0'
end
