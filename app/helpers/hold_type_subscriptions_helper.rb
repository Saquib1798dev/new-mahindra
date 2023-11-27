module HoldTypeSubscriptionsHelper
	def prepare_header_detail_hold(params)
		header = ""
		case params[:type]
		when "customer"
			header = "Company Name : " + Company.find(params[:id]).name
		when "contract"
			header = "Contract Name : " + Contract.find(params[:id]).name
		else
			header = ""
		end
		return header
			
	end

	def get_vehicle_number(params)
		if params[:parent_type] == "SubscribedVehicle"
           subscribed_vehicle = SubscribedVehicle.find(params[:id])
           subscribed_vehicle.try(:vehicle).try(:registration_number)
		end
	end
end
