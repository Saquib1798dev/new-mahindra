# To change this template, choose Tools | Templates
# and open the template in the editor.

module Mobile
  class MobileController < DesktopController
    #before_action :login_required
    #--Venky's commit start--
    #before_action :redirect_if_not_mobile
    before_action :override_mobile

 		def override_mobile
			#@mobile=true
     		#request.format = :mobile if @mobile && params[:controller] != 'about'
		end
	#--End--
  end
end
