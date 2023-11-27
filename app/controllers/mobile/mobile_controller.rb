# To change this template, choose Tools | Templates
# and open the template in the editor.

module Mobile
  class MobileController < DesktopController
    #before_filter :login_required
    #--Venky's commit start--
    #before_filter :redirect_if_not_mobile
    before_filter :override_mobile

 		def override_mobile
			#@mobile=true
     		#request.format = :mobile if @mobile && params[:controller] != 'about'
		end
	#--End--
  end
end
