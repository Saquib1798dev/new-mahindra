# Widgets
require 'widgets/core'
require 'widgets/css_template'
require 'widgets/highlightable'
require 'widgets/disableable'

##### Navigation #####
require 'widgets/navigation_item'
require 'widgets/navigation'
require 'widgets/navigation_helper'

##### Tabnav #####
require 'widgets/tab'
require 'widgets/tabnav'
require 'widgets/tabnav_helper'

##### Table #####
require 'widgets/table_helper'

##### Code #####
# not enabled by default because it depends on the Syntax gem
# require 'widgets/code_helper'
# ActionController::Base.helper Widgets::CodeHelper

##### ShowHide #####
require 'widgets/showhide_helper'

##### Tooltip #####
require 'widgets/tooltip_helper'

##### Progressbar #####
require 'widgets/progressbar_helper'

##### Spiffy Corners #####
require 'widgets/spiffy_corners/spiffy_corners_helper'

##### UtilsHelper #####
require 'widgets/utils_helper'

module Widgets
  class Engine < Rails::Engine 
    initializer "widgets" do 
      ActionController::Base.helper Widgets::NavigationHelper
      ActionController::Base.helper Widgets::TabnavHelper
      ActionController::Base.helper Widgets::TableHelper
      ActionController::Base.helper Widgets::ShowhideHelper
      ActionController::Base.helper Widgets::TooltipHelper
      ActionController::Base.helper Widgets::ProgressbarHelper
      ActionController::Base.helper Widgets::SpiffyCorners::SpiffyCornersHelper
      ActionController::Base.helper Widgets::UtilsHelper
    end
  end
end



