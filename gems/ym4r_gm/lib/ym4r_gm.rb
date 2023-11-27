require 'gm_plugin/mapping'
require 'gm_plugin/map'
require 'gm_plugin/control'
require 'gm_plugin/point'
require 'gm_plugin/overlay'
require 'gm_plugin/layer'
require 'gm_plugin/helper'
require 'gm_plugin/geocoding'
require 'gm_plugin/encoder'

module Ym4r
  module GmPlugin
    class Engine < Rails::Engine
      initializer "ym4r_gm" do 
        require 'gm_plugin/key'
      end
    end
  end
end
include Ym4r::GmPlugin
