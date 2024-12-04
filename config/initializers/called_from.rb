# config/initializers/called_from.rb

module Kernel
  # override due to __called_from__ method removed in ruby further versions https://www.rubydoc.info/gems/aws-ses/0.7.1/Kernel:__called_from__
  def __called_from__
    caller[1][/`([^']+)'/, 1]
  end
end
