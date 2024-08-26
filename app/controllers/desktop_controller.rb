# To change this template, choose Tools | Templates
# and open the template in the editor.

class DesktopController < ApplicationController
  before_action :login_required
  #before_action :redirect_if_mobile
end
