# Сайту не нужны камера, микрофон, геолокация и т. п.
Rails.application.config.permissions_policy do |policy|
  policy.camera :none
  policy.microphone :none
  policy.geolocation :none
  policy.usb :none
  policy.payment :none
  policy.gyroscope :none
  policy.accelerometer :none
  policy.magnetometer :none
  policy.fullscreen :self
end
