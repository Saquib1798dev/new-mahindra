module Mobile
  class LoadingSupervisorsController < MobileController
  	before_filter :get_document,     :only => [:list_lr_detail, :edit_vehicles, :create_lr, :update_vehicles, :manage_dispatch]
  	before_filter :get_response,     :only => [:update_vehicles]
    def index
    	#@challans = current_company.challans_or_outgoing_lrs.where(:state => Lr::CREATED).where('type = ? OR shipper_id != service_provider_id', 'Challan').order('id DESC').paginate(:page => params[:page])
    	@challans = current_user.loadable_trips(params[:page])
    end

    def list_lr_detail
    	store_location
    end

    def edit_vehicles
    end

    def update_vehicles
		driver1 = Driver.find_by_id_and_mobile_number(params['vehicle']['driver1_id'],"91#{params['vehicle']['driver_mobile_number']}")
		params["driver1_id"] = driver1.try(:id)
		if @document.update_vehicle_number(params['vehicle']['vehicle_number'], params["driver1_id"])
	    	flash[:notice] = "Driver detail was changed successfully."
	    	redirect_to list_lr_detail_path(:id => @document)
	    else
	    	flash[:notice] = "Enter proper vehicle number or mobile number."
	    	render :action => "edit_vehicles"
	    end
    end

    def create_lr
    end

    def manage_dispatch
    	session[:return_to] =  loading_supervisor_path
    	check_list = CheckListResponseHeader.fetch_active("Challan",params[:challan_id])
		if check_list.present?
			if params[:type] == "Manifest"
				redirect_to dispatch_form_manifest_path(params["manifest_id"])
			else
				if @document.find_trip_by_challan.present?
					redirect_to dispatch_form_manifest_path(@document.find_trip_by_challan)
				else
					redirect_to dispatch_form_consignment_path(params["lr"])
				end
			end
		else
			flash[:notice] = "Please fill check list first, before dispatch."
			redirect_to list_lr_detail_path(:id => params[:challan_id])
		end
    end

	protected

	  def get_document
	    @document = current_company.challans.find_by_id(params[:id]) || current_company.outgoing_lrs.find_by_id(params[:id])
	    if @document.blank? && current_company.is_a?(ServiceProvider)
	      @document = current_company.incoming_challans.find_by_id(params[:id]) || current_company.lrs.find_by_id(params[:id])
	    end
	    if @document.blank?
	      flash[:error] = "Sorry, no such page found."
	      redirect_to_referer_or_default(loading_supervisor_path)
	    end
      end

	  def get_response
	    @response             = QuoteServiceProviderResponse.find(params[:response_id])
	    @procurement_request  = @response.request # hack, ideally should be stored in challan
	    c_id                  = current_company_id
	    if @procurement_request.manageable?(c_id) || @response.manageable?(c_id)
	      @requestable = @procurement_request.requestable # hack, ideally should be stored in challan
	    else
	      render "#{Rails.root.to_s}/public/404.html"
	    end
	  end


  end

end