# To change this template, choose Tools | Templates
# and open the template in the editor.

class DesktopController < ApplicationController
  before_filter :login_required
  #before_filter :redirect_if_mobile
end
